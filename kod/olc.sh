#!/bin/bash
# Grup 01 ölçüm betiği. Kullanım: kod/ klasöründe  ./olc.sh
# Önce bir kez: make veri && make ref && make stratejiler
# Değiştirilebilir: PLER="1 6" PROG="bls_ic" BENCH_CSV=/tmp/x.csv ./olc.sh
set -e
mkdir -p ../sonuc
export BENCH_CSV=${BENCH_CSV:-../sonuc/olcumler.csv}
export OMP_PLACES=${OMP_PLACES:-cores} OMP_PROC_BIND=${OMP_PROC_BIND:-close}
PFIZ=$(lscpu -p=socket,core | grep -v '^#' | sort -u | wc -l)
PMANT=$(nproc)
PLER=${PLER:-$(printf "%s\n" 1 2 4 8 16 $PFIZ $PMANT | awk -v m=$PMANT '$1<=m' | sort -n -u)}
PROG=${PROG-"bls_dis_static bls_dis_dyn bls_dis_guided bls_dis_lpt bls_ic bls_icice bls_hibrit bls_paralel"}
EKSTRA=${EKSTRA-"bls_ic_c16 bls_ic_c256 bls_ic_seridetrend bls_nosimd"}
GIRDILER=${GIRDILER:-"G1-ffi G2-karisik G3-uzun"}
echo "P_fiz=$PFIZ P_mant=$PMANT p listesi: $(echo $PLER) kayıt: $BENCH_CSV"

for g in $GIRDILER; do
  echo "== $g seri"
  OMP_NUM_THREADS=1 ./bls_seri -i $g.lcb -o /tmp/s.csv --olc --ref ${g}_seri.csv
  for b in $PROG; do
    for p in $PLER; do
      echo "== $g $b p=$p"
      OMP_NUM_THREADS=$p ./$b -i $g.lcb -o /tmp/p.csv --olc --ref ${g}_seri.csv || echo "HATA $g $b p=$p"
    done
  done
  # chunk ve detrend karşılaştırması: yalnız p = P_fiz (Tablo 5 ve 6)
  for b in $EKSTRA; do
    echo "== $g $b p=$PFIZ"
    OMP_NUM_THREADS=$PFIZ ./$b -i $g.lcb -o /tmp/p.csv --olc --ref ${g}_seri.csv || echo "HATA $g $b"
  done
done
python3 degerlendir.py --olcum "$BENCH_CSV"