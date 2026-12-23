#!/bin/bash
# Grup 01 sunucu işi: kuyrukta TEK iş olarak çalışır.  Kullanım: kod/ içinde  ./sunucu_is.sh
# Gerekenler: kod/grup01.lcb, kod/toi.csv (Drive'dan), numpy, scipy (şekiller için matplotlib).
# Yalnız veri hattı (D, prova, gerçek dilim, katalog, inceleme), dizüstünde de çalışır:
#   ATLA_OLCUM=1 ./sunucu_is.sh        (macOS: CC=gcc-16 ATLA_OLCUM=1 ./sunucu_is.sh)
set -eo pipefail
cd "$(dirname "$0")"
mkdir -p ../sonuc
export OMP_PLACES=${OMP_PLACES:-cores} OMP_PROC_BIND=${OMP_PROC_BIND:-close}
if command -v lscpu >/dev/null; then
  PFIZ=$(lscpu -p=socket,core | grep -v '^#' | sort -u | wc -l); PMANT=$(nproc)
else
  PFIZ=$(sysctl -n hw.physicalcpu); PMANT=$(sysctl -n hw.logicalcpu)
fi
PFIZ=$((PFIZ))
PAKET=${GRUP_PAKET:-grup01.lcb}
TOI=${TOI:-toi.csv}

# Ön denetim: saatlerce ölçümden sonra değil, en başta dur
for f in "$PAKET" "$TOI"; do
  [ -f "$f" ] || { echo "EKSİK: kod/$f (ödevin Drive klasöründen indirilecek)"; exit 1; }
done
python3 -c "import numpy, scipy" || { echo "EKSİK: numpy/scipy"; exit 1; }
python3 -c "import matplotlib" 2>/dev/null || echo "UYARI: matplotlib yok, inceleme şekilleri üretilmeyecek"

if [ -z "$ATLA_OLCUM" ]; then
  # 0) Tablo 1 için ortam bilgisi
  { echo "### lscpu"; lscpu; echo "### numa"; numactl -H 2>/dev/null || echo yok
    echo "### gcc"; gcc --version | head -1; echo "### clang"; clang --version 2>/dev/null | head -1 || echo yok
  } > ../sonuc/ortam.txt

  # Önceki koşunun ölçümleri medyana karışmasın
  for f in olcumler olcumler_gs olcumler_clang; do
    if [ -f ../sonuc/$f.csv ]; then mv ../sonuc/$f.csv ../sonuc/$f.csv.eski; fi
  done

  # 1) GCC: G1-G3 tüm stratejiler, tüm p (Tablo 2-6)
  make clean && make veri ref stratejiler bls_nosimd
  ./olc.sh

  # 1a) Tablo 5 (İ4): seri detrend'li iç strateji p = 2, 4, 8'de de gerekli
  for p in 2 4 8; do
    if [ $p -le $PMANT ] && [ $p -ne $PFIZ ]; then
      BENCH_CSV=../sonuc/olcumler.csv OMP_NUM_THREADS=$p ./bls_ic_seridetrend -i G3-uzun.lcb -o /tmp/p.csv --olc --ref G3-uzun_seri.csv || echo "HATA seri_detrend p=$p"
    fi
  done

  # 1b) Tablo 6a/6b: chunk 1 ve taskloop grainsize taraması, p = P_fiz (--olc medyanı), ayrı CSV
  gcc -O3 -march=native -fopenmp -fno-trapping-math -I../ortak -o bls_ic_c1 bls_paralel.c -lm \
      -DSTRATEJI=3 -DIC_CHUNK=1 -DYONTEM_ADI=\"ic_chunk1\"
  for gs in 64 128 256 2048; do
    gcc -O3 -march=native -fopenmp -fno-trapping-math -I../ortak -o bls_task_gs$gs bls_paralel.c -lm \
        -DSTRATEJI=5 -DG_PERIYOT=$gs -DYONTEM_ADI=\"task_taskloop_gs$gs\"
  done
  for g in G2-karisik G3-uzun; do
    for b in bls_ic_c1 bls_task_gs64 bls_task_gs128 bls_task_gs256 bls_task bls_task_gs2048; do
      BENCH_CSV=../sonuc/olcumler_gs.csv OMP_NUM_THREADS=$PFIZ ./$b -i $g.lcb -o /tmp/p.csv --olc --ref ${g}_seri.csv || echo "HATA $g $b"
    done
  done
  python3 degerlendir.py --olcum ../sonuc/olcumler_gs.csv
  rm -f bls_ic_c1 bls_task_gs*

  # 2) Derleyici ekseni: Clang ile son strateji. Ayrı CSV (GCC medyanlarına karışmasın)
  if command -v clang >/dev/null; then
    make clean
    if make CC=clang bls_seri bls_paralel; then
      BENCH_CSV=../sonuc/olcumler_clang.csv PROG="bls_paralel" EKSTRA="" ./olc.sh
    else
      echo "UYARI: clang ile derlenemedi, derleyici ekseni atlandı"
    fi
    make clean && make stratejiler bls_seri bls_paralel
  fi
else
  make bls_seri bls_paralel
fi

# 3) D kümesi (Tablo 7): seri referansla uyum, geri bulma ve İ3
make D-dogrulama.lcb
rm -f ../sonuc/olcumler_veri.csv ../sonuc/olcumler_onbin.csv
if [ ! -f D_seri.csv ]; then
  echo "== D seri referansı (birkaç dakika)"
  OMP_NUM_THREADS=1 ./bls_seri -i D-dogrulama.lcb -o D_seri.csv
fi
BENCH_CSV=../sonuc/olcumler_veri.csv OMP_NUM_THREADS=$PFIZ ./bls_paralel -i D-dogrulama.lcb -o ../sonuc/D_adaylar.csv --olc
BENCH_CSV=../sonuc/olcumler_onbin.csv OMP_NUM_THREADS=$PFIZ ./bls_paralel -i D-dogrulama.lcb -o D_onbin.csv --onbin 10 --olc
{ echo "### D paralel"; python3 degerlendir.py --aday ../sonuc/D_adaylar.csv --ref D_seri.csv --gercek D-dogrulama_gercek.csv
  echo "### D onbin 10"; python3 degerlendir.py --aday D_onbin.csv --gercek D-dogrulama_gercek.csv
} | tee ../sonuc/dogruluk_D.txt

# 4) Sınıf provası (Tablo 8, 1. sütun)
python3 sentetik_uret.py --yildiz 1700 --grup 1 --toplam 17 -o prova_grup01.lcb \
    --gercek prova_grup01_gercek.csv --toi prova_toi.csv
OMP_NUM_THREADS=$PFIZ ./bls_paralel -i prova_grup01.lcb -o ../sonuc/prova_grup01.csv 2>&1 | tee ../sonuc/log_prova.txt
python3 katalog_birlestir.py ../sonuc/prova_grup01.csv --toi prova_toi.csv \
    -o ../sonuc/katalog_prova_grup01.csv 2>&1 | tee ../sonuc/log_katalog_prova.txt

# 5) Gerçek dilim: paralel sürümle BİR KEZ (seri sürüm dilimin tamamında çalıştırılmaz)
python3 lcb.py "$PAKET"
OMP_NUM_THREADS=$PFIZ ./bls_paralel -i "$PAKET" -o ../sonuc/adaylar_grup01_s61.csv 2>&1 | tee ../sonuc/log_dilim.txt
# dilim denetimi: her 20. yıldız seri kodla
python3 lcb.py "$PAKET" --adim 20 -o grup01_adim20.lcb
OMP_NUM_THREADS=1 ./bls_seri -i grup01_adim20.lcb -o grup01_adim20_seri.csv
python3 degerlendir.py --aday ../sonuc/adaylar_grup01_s61.csv --ref grup01_adim20_seri.csv | tee ../sonuc/dogruluk_dilim.txt
python3 katalog_birlestir.py ../sonuc/adaylar_grup01_s61.csv --toi "$TOI" \
    -o ../sonuc/katalog_grup01.csv 2>&1 | tee ../sonuc/log_katalog.txt

# 6) İnceleme formları (elle doldurulmuş formların üstüne yazılmaz) ve rapor tabloları
if ls ../inceleme/TIC_*.md >/dev/null 2>&1; then
  echo "inceleme/ dolu: formlar yeniden üretilmedi"
else
  python3 inceleme_formu.py --katalog ../sonuc/katalog_grup01.csv --paket "$PAKET" \
      --durum incelenecek -o ../inceleme
fi
python3 tablo_uret.py --pfiz $PFIZ
echo "İŞ BİTTİ. Geri gönderilecekler: sonuc/ ve inceleme/ klasörleri"
