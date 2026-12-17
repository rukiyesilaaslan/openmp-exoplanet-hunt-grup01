# Ötegezegen Avı: Grup NN Raporu

> Bu dosya bir şablondur. Köşeli parantez içindeki açıklamalar silinip yerine grubun metni yazılmalıdır. Tablolar dışındaki metin toplamda en çok 1500 kelime olmalıdır. Şekiller `sekil/` klasörüne konmalı ve rapora `![Şekil 1](sekil/...)` biçiminde eklenmelidir.

| Alan | Değer |
|---|---|
| Grup | NN |
| Sözcü öğrenci no | 23\*\*\*490 biçiminde |
| Depo | https://github.com/kullanici/openmp-exoplanet-hunt-grupNN |
| Gerçek veri | Sektör 61, `grupNN.lcb` |

## 1. Özet

[3–5 cümle: seçilen son strateji, G2'de p = P_fiz için elde edilen hızlanma, D kümesindeki geri bulma oranı ve dilimde bulunan güçlü aday sayısı.]

## 2. Paralelleştirme stratejisi

[Z1–Z4 adımlarının nasıl gerçeklendiği anlatılmalıdır. Z4 kararı ölçümle gerekçelendirilmelidir: hangi strateji neden seçilmiştir, diğerleri hangi girdide neden geride kalmıştır. Yapılan ileri adımlar (İ1–İ5) belirtilmelidir.]

### 2.x Tek yıldızın içi (Z2, Z3, İ1, Z4 iç kısım)

**Z2 — periyot döngüsü.** `yildiz_ara` içindeki periyot döngüsü `schedule(dynamic, IC_CHUNK)` ile paylaştırıldı. Her `sr[k]` yalnız kendi hücresine yazıldığından spektrum seriyle aynıdır. Katlama tamponları (`S`, `C`, `B`) her thread için bir kez ayrılır. Büyük periyotlar daha pahalı olduğundan `dynamic` seçildi. Chunk 1–256 arası fark %5'in altında kaldı (Tablo 6a), varsayılan 64'tür. Medyan (`q`) ve `srd` döngüleri de paraleldir; medyan tamponu thread'e özeldir.

**Z3 — indirgeme.** Σ SR′ ve Σ SR′² `reduction(+)` ile toplanır. Argmax için `(değer, indeks)` yapısı ve `declare reduction(enbuyuk)` yazıldı. Eşitlikte küçük `k` kazanır, böylece seri kodla aynı periyot seçilir.

**Z4 — bayrak ve taskloop.** `yildiz_ara`'ya `ic` parametresi eklendi, iç bölgeler `if(ic)` ile açılır; dış stratejilerde `ic = 0` aşırı aboneliği önler. Task stratejisinde periyot döngüsü `taskloop grainsize(G_PERIYOT)` ile bölünür ve her thread kendi havuz tamponunu kullanır. Grainsize 64–256'da G2 ve G3 seri hızda kaldı (Tablo 6b): libgomp, kuyrukta 64 × p'den fazla görev biriktiğinde yeni görevi hemen oluşturan thread'de çalıştırıyor. Grainsize 512 ile G2 3,41 s'den 1,32 s'ye indi.

**İ1 — simd.** Katlama döngüsü ikiye bölündü: kutu indeksini hesaplayan dallanmasız döngü `#pragma omp simd` ile vektörleşir, `S[B[i]] += x[i]` toplaması seri kalır. GCC'nin `floor()` ve double→int dönüşümünü vektörleştirmesi için `-fno-trapping-math` eklendi; sonuçlar değişmedi. G3'te (iç, p = 4) süre 6,8 s'den 4,3 s'ye indi.

`-fopt-info-vec` çıktısı (`bls_periyot`):

```
bls_paralel.c:245: optimized: loop vectorized using 32 byte vectors   (kutu indeksi, simd)
bls_paralel.c:251: missed: not vectorized                             (saçılımlı toplama)
bls_paralel.c:255: optimized: loop vectorized using 32 byte vectors   (halka kopyası)
bls_paralel.c:256: missed: not vectorized                             (önek toplamı, döngü taşıyan bağımlılık)
bls_paralel.c:269: optimized: loop vectorized using 32 byte vectors   (kutu tarama, -DKUTU_SIMD=1)
bls_paralel.c:278: missed: not vectorized: control flow in loop       (ilk j araması, break)
```

Kutu tarama da dallanmasız yazıldı (`-DKUTU_SIMD=1`, `reduction(max)`). Vektörleşti ve sonuçlar uyumlu kaldı, ancak daha yavaş çıktı (p = 6: G1 1,43 → 2,11 s, G2 1,36 → 1,50 s). Dallı sürüm bölmeyi yalnız iyileşmede yapar, bu yüzden varsayılan dallı taramadır (`KUTU_SIMD = 0`).

**Tablo 6a. İç döngü chunk boyu, G3-uzun, `bls_ic`, p = 4 (geliştirme makinesi)**

| chunk | 1 | 16 | 64 | 256 |
|---|---|---|---|---|
| süre (s) | 3,02 | 3,16 | 3,19 | 3,17 |

**Tablo 6b. taskloop grainsize, STRATEJI 5, p = 6, 3 tekrarın ortalaması (geliştirme makinesi)**

| grainsize | 64 | 128 | 256 | 512 | 2048 |
|---|---|---|---|---|---|
| G2-karisik (s) | 3,40 | 3,37 | 3,36 | 1,35 | 1,41 |
| G3-uzun (s) | 3,41 | 3,28 | 0,81 | 0,81 | 0,85 |

## 3. Ölçüm ortamı

**Tablo 1. Ölçüm ortamı**

| Alan | Değer |
|---|---|
| Sunucu / işlemci modeli | |
| Fiziksel çekirdek / mantıksal işlemci / NUMA düğümü | |
| Çekirdek türleri (ör. P/E) ve frekans | |
| Derleyiciler ve sürümleri | |
| Derleme bayrakları | |
| `OMP_PLACES` / `OMP_PROC_BIND` | |
| Tekrar sayısı / raporlanan istatistik | |

## 4. Süre ve hızlanma

**Tablo 2. Süre (s), girdi: ______ , derleyici: ______** (G1, G2, G3 için ayrı tablo)

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 4 | | | | | |
| 8 | | | | | |
| 16 | | | | | |
| P_fiz = | | | | | |
| P_mant = | | | | | |

**Tablo 3. Hızlanma S = T_seri / T_p ve verim E = S / p, p = P_fiz**

| Girdi | Dış dyn.: S | Dış dyn.: E | İç: S | İç: E | Son strateji: S | Son strateji: E |
|---|---|---|---|---|---|---|
| G1-ffi | | | | | | |
| G2-karisik | | | | | | |
| G3-uzun | | | | | | |

**Tablo 4. Verim hızı, p = P_fiz, son strateji.** "Katlama hızı" = Σ (n_kullanilan × n_periyot) / süre; çıktı CSV'sinden hesaplanmaktadır.

| Girdi | yıldız/s | katlama hızı (10⁹ nokta·periyot/s) |
|---|---|---|
| G1-ffi | | |
| G2-karisik | | |
| G3-uzun | | |

**Tablo 5. Karp–Flatt deneysel seri payı e = (1/S − 1/p) / (1 − 1/p)**

| p | G2, son strateji: e | G3, iç: e | G3, iç + paralel detrend (İ4): e |
|---|---|---|---|
| 2 | | | |
| 4 | | | |
| 8 | | | |
| P_fiz | | | |

**Tablo 6. Schedule ve strateji karşılaştırması, p = P_fiz, süre (s)**

| Strateji | G1-ffi | G2-karisik | G3-uzun |
|---|---|---|---|
| Dış, `static` | | | |
| Dış, `dynamic,1` | | | |
| Dış, `guided` | | | |
| Dış, LPT + `dynamic,1` (İ2) | | | |
| İç, chunk = 64 | | | |
| İç içe / task + taskloop (Z4) | | | |
| + `simd` (İ1) | | | |

[Tabloların yorumu: hızlanmanın nerede doygunluğa ulaştığı, Karp–Flatt e değerinin p ile nasıl değiştiği ve bunun nedeni.]

## 5. Doğruluk ve geri bulma

**Tablo 7. Geri bulma (D-dogrulama, SDE ≥ 7)**

| Sürüm | S/N 5–10 | S/N 10–15 | S/N 15–25 | Tümü | Yanlış alarm | Süre (s), p = P_fiz |
|---|---|---|---|---|---|---|
| Seri referans | | | | | | — |
| Paralel (son strateji) | | | | | | |
| Paralel + `--onbin 10` (İ3) | | | | | | |

[Paralel sürümün seri sürümle aynı adayları verip vermediği; `--onbin` kullanıldıysa geri bulmadaki değişim.]

## 6. Gerçek veri sonucu

**Tablo 8. Dilim sonucu**

| Alan | Sentetik prova | Gerçek sektör |
|---|---|---|
| Grup / sektör | | |
| Dilimdeki TIC sayısı / indirilen / atlanan | | — |
| Toplam nokta sayısı | | |
| Süre (s), p = P_fiz | | |
| Güçlü aday sayısı | | |
| Bilinen TOI geri bulma (bulunan / dilimdeki) | | |
| `yanlis_pozitif_adayi` / `incelenecek` | | |

**Tablo 9. İnceleme formları özeti**

| TIC | Periyot (g) | Derinlik (ppm) | SDE | Bayraklar | Grubun kararı | Diğer grubun kararı |
|---|---|---|---|---|---|---|
| | | | | | | |
| | | | | | | |

[Dilimde öne çıkan adaylar ve inceleme formlarındaki kararların gerekçesi.]

## 7. Tartışma

[Karşılaşılan sorunlar, beklenmeyen sonuçlar ve daha fazla zaman olsaydı denenecekler.]

## 8. Görev dağılımı

**Tablo 10. Görev dağılımı**

| Öğrenci (ad, no: ilk 2 ve son 3 hane, ör. 23\*\*\*490) | Üstlendiği adımlar (Z/İ) | Ortak işe katkısı (indirme, prova, inceleme) |
|---|---|---|
| | | |
| | | |
| | | |

## 9. Hazır kod ve yapay zekâ beyanı

[Hazır koddan ya da yapay zekâ araçlarından alınan her parça burada belirtilmelidir: hangi dosya, hangi kısım, hangi araç. Kullanılmadıysa "Kullanılmamıştır." yazılmalıdır.]
