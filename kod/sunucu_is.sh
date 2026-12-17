#!/bin/bash
# Grup 01 sunucu işi: kuyrukta TEK iş olarak çalışır.  Kullanım: kod/ içinde  ./sunucu_is.sh
set -e
cd "$(dirname "$0")"
mkdir -p ../sonuc
export OMP_PLACES=cores OMP_PROC_BIND=close
PFIZ=$(lscpu -p=socket,core | grep -v '^#' | sort -u | wc -l)

# 0) Tablo 1 için ortam bilgisi
{ echo "### lscpu"; lscpu; echo "### numa"; numactl -H 2>/dev/null || echo yok
  echo "### gcc"; gcc --version | head -1; echo "### clang"; clang --version 2>/dev/null | head -1 || echo yok
} > ../sonuc/ortam.txt

# 1) GCC: G1-G3 tüm stratejiler, tüm p (Tablo 2-6)
make clean && make veri ref stratejiler bls_nosimd
./olc.sh

# 2) Derleyici ekseni: Clang ile son strateji (Tablo 1 ve araştırma ekseni)
if command -v clang >/dev/null; then
  make clean && make CC=clang bls_seri bls_paralel
  PROG="bls_paralel" EKSTRA="" ./olc.sh
  make clean && make stratejiler
fi

# 3) D kümesi (Tablo 7) ve İ3 önceden binleme: ayrı CSV'ye
export BENCH_CSV=../sonuc/olcumler_veri.csv
OMP_NUM_THREADS=$PFIZ ./bls_paralel -i D-dogrulama.lcb -o ../sonuc/D_adaylar.csv --olc
OMP_NUM_THREADS=$PFIZ ./bls_paralel -i D-dogrulama.lcb -o /tmp/D_onbin.csv --onbin 10 --olc
python3 degerlendir.py --aday ../sonuc/D_adaylar.csv --gercek D-dogrulama_gercek.csv
python3 degerlendir.py --aday /tmp/D_onbin.csv --gercek D-dogrulama_gercek.csv

# 4) Sınıf provası (Tablo 8, 1. sütun): CEMILE'NIN KOMUTU BURAYA
# OMP_NUM_THREADS=$PFIZ ./bls_paralel -i prova_grup01.lcb -o ../sonuc/prova_grup01.csv --olc

# 5) Gerçek dilim: paralel sürümle BİR KEZ (seri sürüm dilimin tamamında çalıştırılmaz)
python3 lcb.py grup01.lcb
OMP_NUM_THREADS=$PFIZ ./bls_paralel -i grup01.lcb -o ../sonuc/adaylar_grup01_s61.csv --olc
python3 katalog_birlestir.py ../sonuc/adaylar_grup01_s61.csv --toi toi.csv -o katalog_grup01.csv
echo "İŞ BİTTİ"