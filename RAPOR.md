# Ötegezegen Avı: Grup 01 Raporu

| Alan | Değer |
|---|---|
| Grup | 01 |
| Sözcü öğrenci no | 23\*\*\*490 |
| Depo | https://github.com/rukiyesilaaslan/openmp-exoplanet-hunt-grup01 |
| Gerçek veri | Sektör 61, `grup01.lcb` |

## 1. Özet

Son strateji hibrittir: maliyeti yüksek yıldızlar iç, kalanlar dış paralellikle işlenir. G2'de p = P_fiz = 8 için hızlanma 6,55'tir; bunun yaklaşık 1,7 katı vektörleşmeden gelir. Tüm ölçümlerde sonuç seri referansla uyumludur. D kümesinde geri bulma oranı seriyle aynıdır (0,77). Sektör 61 diliminde 69 güçlü aday bulunmuş, bilinen 23 TOI'nin 16'sı geri bulunmuştur.

## 2. Paralelleştirme stratejisi

### 2.1 Yıldızlar arası paralellik (Z1, İ2)

Yıldızlar birbirinden bağımsız olduğundan ilk adımda `hepsini_isle` içindeki yıldız döngüsü paralelleştirildi. Her yıldız sonucunu kendi `c[k]` satırına yazdığı için paylaşılan yazma yoktur ve çıktı sırası değişmez. `static`, `dynamic,1` ve `guided` aynı kaynaktan `schedule(runtime)` ile denendi (Tablo 6). Yıldızların maliyeti nokta sayısı ve gözlem süresiyle değiştiğinden `static` dengesiz kalabilir: G2'de p = 2 iken `static` 5,57 s, `dynamic,1` 4,36 s sürdü. İ2'de yıldızlar tahmini maliyete (n × T) göre azalan sırayla dağıtıldı (LPT); amaç pahalı yıldızın sona kalmasını önlemektir. p = 8'de ise G2'de dış stratejiler arasındaki fark LPT dahil yaklaşık %4'te kaldı, çünkü süreyi en büyük yıldız belirler.

Dış paralellik G1'de (64 benzer yıldız) iyi ölçeklenir. G2'de ise bir yıldız işin yaklaşık yarısıdır ve hızlanma bu yıldızın süresiyle sınırlanır; G3'teki tek yıldızda hiç hızlanma yoktur. Bu durum iç paralelliği (2.2) gerektirdi.

### 2.2 Tek yıldızın içi (Z2, Z3, İ1, Z4 iç kısım)

**Z2 — periyot döngüsü.** `yildiz_ara` içindeki periyot döngüsü `schedule(dynamic, IC_CHUNK)` ile paylaştırıldı. Her `sr[k]` yalnız kendi hücresine yazıldığından spektrum seriyle aynıdır. Katlama tamponları (`S`, `C`, `B`) her thread için bir kez ayrılır. Büyük periyotlar daha pahalı olduğundan `dynamic` seçildi. Chunk 1–256 arası fark %5'in altında kaldı (Tablo 6a), varsayılan 64'tür. Medyan (`q`) ve `srd` döngüleri de paraleldir; medyan tamponu thread'e özeldir.

**Z3 — indirgeme.** Σ SR′ ve Σ SR′² `reduction(+)` ile toplanır. Argmax için `(değer, indeks)` yapısı ve `declare reduction(enbuyuk)` yazıldı. Eşitlikte küçük `k` kazanır, böylece seri kodla aynı periyot seçilir.

**Z4 — bayrak ve taskloop.** `yildiz_ara`'ya `ic` parametresi eklendi, iç bölgeler `if(ic)` ile açılır; dış stratejilerde `ic = 0` aşırı aboneliği önler. Task stratejisinde periyot döngüsü `taskloop grainsize(G_PERIYOT)` ile bölünür ve her thread kendi havuz tamponunu kullanır. G2 grainsize 64–128'de, G3 64'te seri hızda kaldı (Tablo 6b): libgomp, kuyrukta 64 × p'den fazla görev biriktiğinde yeni görevi hemen oluşturan thread'de çalıştırıyor. Grainsize 512 ile G2 3,28 s'den 1,44 s'ye indi.

**İ1 — simd.** Katlama döngüsü ikiye bölündü: kutu indeksini hesaplayan dallanmasız döngü `#pragma omp simd` ile vektörleşir, `S[B[i]] += x[i]` toplaması seri kalır. GCC'nin `floor()` ve double→int dönüşümünü vektörleştirmesi için `-fno-trapping-math` eklendi; sonuçlar değişmedi. p = 8'de hibritin süresi simd ile G2'de 2,52 s'den 1,68 s'ye, G3'te 1,07 s'den 0,74 s'ye indi (Tablo 6).

`-fopt-info-vec` çıktısı (`bls_periyot`):

```
bls_paralel.c:245: optimized: loop vectorized using 32 byte vectors   (kutu indeksi, simd)
bls_paralel.c:251: missed: not vectorized                             (saçılımlı toplama)
bls_paralel.c:255: optimized: loop vectorized using 32 byte vectors   (halka kopyası)
bls_paralel.c:256: missed: not vectorized                             (önek toplamı, döngü taşıyan bağımlılık)
bls_paralel.c:269: optimized: loop vectorized using 32 byte vectors   (kutu tarama, -DKUTU_SIMD=1)
bls_paralel.c:278: missed: not vectorized: control flow in loop       (ilk j araması, break)
```

Kutu tarama da dallanmasız yazıldı (`-DKUTU_SIMD=1`, `reduction(max)`). Vektörleşti ve sonuçlar uyumlu kaldı, ancak daha yavaş çıktı (ayrı bir makinede, `bls_ic`, p = 6: G1 1,43 → 2,11 s, G2 1,36 → 1,50 s). Dallı sürüm bölmeyi yalnız iyileşmede yapar, bu yüzden varsayılan dallı taramadır (`KUTU_SIMD = 0`).

**Tablo 6a. İç döngü chunk boyu, G3-uzun, p = 8 (dizüstü)**

| chunk | 1 | 16 | 64 | 256 |
|---|---|---|---|---|
| süre (s) | 0,760 | 0,756 | 0,754 | 0,726 |

**Tablo 6b. taskloop grainsize, STRATEJI 5, p = 8, tek ölçüm (dizüstü)**

| grainsize | 64 | 128 | 256 | 512 | 2048 |
|---|---|---|---|---|---|
| G2-karisik (s) | 3,28 | 3,29 | 1,35 | 1,44 | 1,46 |
| G3-uzun (s) | 3,01 | 0,85 | 0,86 | 0,85 | 0,89 |

### 2.3 Son strateji (Z4): hibrit

Üç Z4 seçeneği karşılaştırıldı: iç içe `parallel for` (dışta 2, içte p/2 thread), `task` + `taskloop` ve hibrit. Hibritte maliyeti toplamın 1/p'sinden büyük yıldızlar sırayla ve iç paralellikle işlenir, kalanlar dış `dynamic,1` ile dağıtılır. Böylece G2'nin büyük yıldızı ve G3 tüm thread'leri kullanırken, G1 ve gerçek dilim gibi benzer yıldızlı girdilerde strateji kendiliğinden dış paralelliğe döner.

p = 8'de (Tablo 6) tek bir strateji her girdide birinci değildir. Dış paralellik G2 ve G3'te büyük yıldızı bölemediği için geride kaldı. İç içe strateji G3'te yavaştır (1,01 s), çünkü tek yıldızda dış takımın yarısı boş kalır. `task` + `taskloop` G2'de hızlıdır (1,49 s), ancak G3'te hibritten yavaştır ve başarımı grainsize'a bağlıdır (2.2). Hibrit, G1 ve G3'te yalnız iç stratejiyle aynı düzeydedir; G2'de ondan yaklaşık %13 yavaştır (1,68 ve 1,48 s). Buna karşılık p = 12'de G1'de hibrit daha hızlıdır (1,18 ve 1,41 s, tek ölçüm). Çok yıldızlı girdide dış, tek büyük yıldızda iç paralelliğe kendiliğinden geçtiği için hibrit (`STRATEJI 6`) seçildi.

**Diğer ileri adımlar.** İ4'te detrend'in kayan medyan döngüsü paralelleştirildi: her noktanın penceresi ikili aramayla bağımsız bulunur (etkisi Tablo 5). Ortalama sıfırlamadaki toplam bilinçli olarak seri bırakıldı; `reduction` toplama sırasını değiştirip spektrumu seri referanstan saptırabilirdi. İ3 (`--onbin 10`) sonuçları Tablo 7 ve §7'dedir. İ5 yapılmamıştır.

## 3. Ölçüm ortamı

**Tablo 1. Ölçüm ortamı**

| Alan | Değer |
|---|---|
| Sunucu / işlemci modeli | Sunucu erişimi olmadığından dizüstü: MSI, Intel Core i5-12450H, WSL2 (Ubuntu 24.04) |
| Fiziksel çekirdek / mantıksal işlemci / NUMA düğümü | 8 / 12 / 1 |
| Çekirdek türleri (ör. P/E) ve frekans | 4 P (2 thread'li) + 4 E; taban 2,0 GHz |
| Derleyiciler ve sürümleri | GCC 13.3.0 |
| Derleme bayrakları | `-O3 -march=native -fopenmp`; paralel sürümde ayrıca `-fno-trapping-math` |
| `OMP_PLACES` / `OMP_PROC_BIND` | `cores` / `close` |
| Tekrar sayısı / raporlanan istatistik | 1 ısınma + 5 tekrar, medyan; p = 8'de tümü, p = 2, 4, 12'de G2 ve G3'ün iç ve hibrit ölçümleri 2–3 kez yinelenip medyanı alındı |

WSL2 çekirdek yapısını 6 çekirdek × 2 thread olarak gösterir; P_fiz Windows'tan alınmıştır. P/E ayrımı görünmediği için `OMP_PLACES=cores` gerçek çekirdeklerle birebir örtüşmeyebilir. Tablo 7 ve 8 ayrı bir makinede ölçülmüştür.

## 4. Süre ve hızlanma

**Tablo 2 (G1). Süre (s), girdi: G1-ffi, derleyici: GCC 13.3**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 7,338 | 7,621 | 7,456 | 7,805 | 7,990 |
| 2 | — | 3,988 | 4,110 | 4,037 | 4,125 |
| 4 | — | 2,414 | 2,374 | 2,453 | 2,406 |
| 6 | — | 1,813 | 1,804 | 1,775 | 1,767 |
| P_fiz = 8 | — | 1,455 | 1,428 | 1,476 | 1,474 |
| P_mant = 12 | — | 1,329 | 1,256 | 1,413 | 1,176 |

**Tablo 2 (G2). Süre (s), girdi: G2-karisik, derleyici: GCC 13.3**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 11,003 | 6,627 | 6,591 | 6,487 | 6,564 |
| 2 | — | 5,572 | 4,364 | 3,479 | 3,769 |
| 4 | — | 3,742 | 3,471 | 2,095 | 2,598 |
| 6 | — | 3,981 | 3,564 | 1,693 | 1,766 |
| P_fiz = 8 | — | 3,409 | 3,411 | 1,481 | 1,681 |
| P_mant = 12 | — | 3,476 | 3,578 | 1,480 | 1,618 |

**Tablo 2 (G3). Süre (s), girdi: G3-uzun, derleyici: GCC 13.3**

| p | Seri | Dış, `static` | Dış, `dynamic,1` | İç (periyot) | Son strateji (Z4) |
|---|---|---|---|---|---|
| 1 | 4,747 | 2,844 | 2,945 | 3,065 | 3,095 |
| 2 | — | 3,035 | 3,328 | 1,629 | 1,656 |
| 4 | — | 2,989 | 3,389 | 0,999 | 1,007 |
| 6 | — | 2,957 | 3,277 | 0,807 | 1,105 |
| P_fiz = 8 | — | 3,014 | 3,063 | 0,754 | 0,743 |
| P_mant = 12 | — | 2,824 | 2,803 | 0,689 | 0,658 |

**Tablo 3. Hızlanma S = T_seri / T_p ve verim E = S / p, p = P_fiz = 8**

| Girdi | Dış dyn.: S | Dış dyn.: E | İç: S | İç: E | Son strateji: S | Son strateji: E |
|---|---|---|---|---|---|---|
| G1-ffi | 5,14 | 0,64 | 4,97 | 0,62 | 4,98 | 0,62 |
| G2-karisik | 3,23 | 0,40 | 7,43 | 0,93 | 6,55 | 0,82 |
| G3-uzun | 1,55 | 0,19 | 6,30 | 0,79 | 6,39 | 0,80 |

![Şekil 1](sekil/hizlanma.png)

*Şekil 1. Thread sayısına göre hızlanma. p = 6 noktaları tek ölçümdür; G3'te hibritin p = 6'daki düşüşü büyük olasılıkla gürültüdür, çünkü tek yıldızda iki strateji aynı yolu izler.*

**Tablo 4. Verim hızı, p = P_fiz = 8, son strateji.** "Katlama hızı" = Σ (n_kullanilan × n_periyot) / süre; çıktı CSV'sinden hesaplanmaktadır.

| Girdi | yıldız/s | katlama hızı (10⁹ nokta·periyot/s) |
|---|---|---|
| G1-ffi | 43,41 | 0,90 |
| G2-karisik | 4,76 | 3,06 |
| G3-uzun | 1,35 | 3,78 |

**Tablo 5. Karp–Flatt deneysel seri payı e = (1/S − 1/p) / (1 − 1/p)**

| p | G2, son strateji: e | G3, iç: e | G3, iç + paralel detrend (İ4): e |
|---|---|---|---|
| 2 | −0,315 | −0,289 | −0,314 |
| 4 | −0,019 | −0,016 | −0,053 |
| 8 (P_fiz) | 0,032 | 0,069 | 0,039 |

**Tablo 6. Schedule ve strateji karşılaştırması, p = P_fiz = 8, süre (s)**

| Strateji | G1-ffi | G2-karisik | G3-uzun |
|---|---|---|---|
| Dış, `static` | 1,455 | 3,409 | 3,014 |
| Dış, `dynamic,1` | 1,428 | 3,411 | 3,063 |
| Dış, `guided` | 1,439 | 3,280 | 3,081 |
| Dış, LPT + `dynamic,1` (İ2) | 1,463 | 3,317 | 3,133 |
| İç, chunk = 64 | 1,476 | 1,481 | 0,754 |
| İç içe, 2 × 4 thread (Z4) | 1,573 | 1,702 | 1,011 |
| `task` + `taskloop`, grainsize 512 (Z4) | 1,540 | 1,487 | 0,899 |
| Hibrit, katlama `simd` değil | 1,695 | 2,520 | 1,069 |
| Hibrit + `simd` (İ1), son strateji | 1,474 | 1,681 | 0,743 |

**Seri referans ve vektörleşme.** Son strateji p = 1'de seriden G2'de 1,68, G3'te 1,53 kat hızlıdır, çünkü katlama döngüsü vektörleşir; G1'de yıldız başına nokta az olduğundan bu kazanç görülmez (0,92). E > 1 ve Tablo 5'teki negatif e değerleri bundan kaynaklanır. Kendi p = 1 süresine göre G2'de hızlanma 3,91, e = 0,15'tir.

**Girdi duyarlılığı.** G1'de stratejiler birbirine yakındır. G2'de dış paralellik 3,2 katta doyar: en büyük yıldız işin %55'idir, LPT de onu bölemez. G3'te dış paralellik p ile hızlanmaz.

**Model ile açıklama.** Tablo 5'te e p ile artar. Seri kalan adımlara ek olarak E çekirdeklerinin yavaşlığı ve ortak bellek bant genişliği bunu açıklayabilir; ayrı ayrı ölçülmemiştir. İ4, G3'te e'yi p = 8'de 0,069'dan 0,039'a düşürür. p = 8'den 12'ye geçiş son stratejide G2'de yalnız %4 kazandırır. Dizüstünde %5–10 düzeyindeki farklar gürültü sayılmalıdır.

## 5. Doğruluk ve geri bulma

**Tablo 7. Geri bulma (D-dogrulama, SDE ≥ 7)**

| Sürüm | S/N 5–10 | S/N 10–15 | S/N 15–25 | Tümü | Yanlış alarm | Süre (s), p = 8 |
|---|---|---|---|---|---|---|
| Seri referans | 12/27 (0,44) | 31/36 (0,86) | 52/61 (0,85) | 95/124 (0,77) | 1/70 (0,014) | — |
| Paralel (son strateji) | 12/27 (0,44) | 31/36 (0,86) | 52/61 (0,85) | 95/124 (0,77) | 1/70 (0,014) | 49,2 |
| Paralel + `--onbin 10` (İ3) | 12/27 (0,44) | 31/36 (0,86) | 52/61 (0,85) | 95/124 (0,77) | 1/70 (0,014) | 15,6 |

Paralel sürüm seri referansla 240/240 yıldızda uyumludur. `--onbin 10` süreyi 49,2 s'den 15,6 s'ye indirdi, geri bulma (95/124) değişmedi.

## 6. Gerçek veri sonucu

**Tablo 8. Dilim sonucu**

| Alan | Sentetik prova | Gerçek sektör |
|---|---|---|
| Grup / sektör | 01 / sentetik | 01 / 61 |
| Dilimdeki TIC sayısı / indirilen / atlanan | 100 / – / – | 719 / – / – |
| Toplam nokta sayısı | 1.695.280 | 11.208.011 |
| Süre (s), p = 8 | 32,4 | 111,9 |
| Güçlü aday sayısı | 66 | 69 |
| Bilinen TOI geri bulma (bulunan / dilimdeki) | 32/35 | 16/23 |
| `yanlis_pozitif_adayi` / `incelenecek` | 14 / 23 | 46 / 10 |

Tablo 7 ve 8'deki süreler dizüstünde (MacBook Air, gcc-16, p = 8) ölçülmüştür.

**Tablo 9. İnceleme formları özeti**

| TIC | Periyot (g) | Derinlik (ppm) | SDE | Bayraklar | Grubun kararı |
|---|---|---|---|---|---|
| 231819720 | 0,5269 | 836 | 10,6 | yok | Aletsel/değişkenlik |
| 140390210 | 0,5170 | 11559 | 9,3 | yok | Belirsiz |
| 173139598 | 0,5769 | 12226 | 8,5 | yok | Aletsel/değişkenlik |
| 340634383 | 2,0268 | 1723 | 8,5 | yok | Gezegen adayı |
| 431909278 | 0,5108 | 364 | 8,4 | yok | Belirsiz |
| 94000461 | 0,6602 | 26128 | 8,3 | yok | Aletsel/değişkenlik |
| 40612150 | 0,6732 | 3363 | 8,2 | yok | Belirsiz |
| 2132926 | 0,6339 | 1498 | 8,0 | yok | Aletsel/değişkenlik |
| 279157426 | 11,9528 | 6340 | 7,9 | yok | Aletsel/değişkenlik |
| 271413876 | 8,0088 | 19895 | 7,3 | yok | Belirsiz |

Öne çıkan gezegen adayı TIC 340634383'tür (P = 2,03 g): katlanmış eğride çukur belirgin, ikincil tutulma yok; ExoFOP'ta CTOI olarak kayıtlı. Diğer formlar değişkenlik, sistematik ya da belirsiz olarak değerlendirildi.

## 7. Tartışma

**Derleme ve platform.** Dizüstünde (macOS) Apple clang `-fopenmp` seçeneğini desteklemediğinden derleme Homebrew gcc-16 ile yapılmıştır. Bu platformda libgomp thread bağlamayı desteklemediği için `OMP_PLACES` ve `OMP_PROC_BIND` etkisiz kalmıştır; bu nedenle P/E çekirdek farkına ilişkin yorum §4'teki ölçümlere dayandırılmıştır.

**Önceden binleme (İ3).** `--onbin 10`, D kümesinde dizüstü ölçümünde süreyi 49,2 s'den 15,6 s'ye (yaklaşık 3,2 kat) indirmiş, geri bulma oranı ise değişmemiştir (95/124, 0,766).

**Geri bulmadaki zayıf noktalar.** Geri bulma S/N 5–10 aralığında 0,44'e düşmektedir. En belirgin kayıp `aktif_gezegen` senaryosundadır (9/23, 0,39): güçlü leke dönmesi detrend adımını zorlamaktadır. Sistematik sinyallerin 14/19'unda momentum boşaltma periyodu (ya da harmoniği) bulunmuş, örten çiftlerin 27/27'si bayraklanmıştır. Daha fazla zaman olsaydı aktif yıldızlar için detrend penceresinin uyarlanması denenebilirdi.

**Sınıf provası.** 100 yıldızlık sentetik dilimde bilinen TOI geri bulma 32/35, güçlü aday sayısı 66'dır; gerçek sektör sonuçları Tablo 8'in ikinci sütunundadır.

## 8. Görev dağılımı

**Tablo 10. Görev dağılımı**

| Öğrenci (ad, no: ilk 2 ve son 3 hane, ör. 23\*\*\*490) | Üstlendiği adımlar (Z/İ) | Ortak işe katkısı (indirme, prova, inceleme) |
|---|---|---|
| Rukiye Sıla Aslan, 23\*\*\*490 | Z1 (dış döngü, `static`/`dynamic`/`guided`), İ2 (LPT sıralaması), Z4 (strateji 5/6 dağıtımı, son strateji kararı) | Ölçüm altyapısı (`olc.sh`, `sunucu_is.sh`, Makefile hedefleri), G1–G3 ölçümleri, depo yönetimi ve PR incelemeleri, teslim |
| Hayrunnisa Köle, 23\*\*\*816 | Z2 (periyot döngüsü), Z3 (`reduction` ve `declare reduction` argmax), İ1 (`simd` katlama ve kutu tarama), Z4 iç kısım (`ic` bayrağı, tampon havuzu, `taskloop`) | İç döngü chunk ve `taskloop` grainsize ölçümleri (Tablo 6a, 6b), `-fopt-info-vec` incelemesi |
| Cemile Yerlikaya, 24\*\*\*839 | İ4 (paralel detrend) | D seri referansı ve doğrulama, `--onbin 10` (İ3), sınıf provası, gerçek dilim, katalog, inceleme formları, veri atıfları |

## 9. Hazır kod ve yapay zekâ beyanı

**Yapay zekâ:** Proje geliştirme sürecinde Claude (Anthropic) yalnızca hata ayıklama, söz dizimi kontrolü ve yardımcı betik taslakları için destekleyici bir araç olarak kullanılmıştır.

- **Rukiye Sıla Aslan:** Z1, İ2, strateji 5/6 dağıtım kodu, ölçüm betikleri (olc.sh, sunucu_is.sh) ve Makefile taslakları; §1, §2.1, §2.3, §3 ve §4 metin taslakları, tablo doldurma ve grafik betiği (`hizlanma_ciz.py`).
- **Hayrunnisa Köle:** Z2/Z3, İ1 ve Z4 iç kısım (havuz, taskloop) kod taslakları; rapor bölümü taslağı.
- **Cemile Yerlikaya:** Bazı terminal komutları, küçük Python betikleri, §5–§7 metni ve inceleme formu taslakları; derleme sorunlarında hata ayıklama.

**Hazır kod:** `bls_seri.c`, `ortak/bench.h` ve `kod/*.py` yardımcı araçları ödev deposundan geldiği gibi kullanılmıştır, değiştirilmemiştir. Başka bir gruptan fikir ya da kod alınmamıştır.

## Veri atıfları

Bu çalışmada kullanılan TESS sektör 61 verileri için atıflar:

- *This work includes data collected by the TESS mission. Funding for the TESS mission is provided by NASA's Science Mission Directorate.*
- TESS SPOC 2 dakikalık ışık eğrileri, MAST: doi:10.17909/t9-nmc8-f686
- G. R. Ricker vd., "Transiting Exoplanet Survey Satellite (TESS)," *JATIS*, 1(1), 014003, 2015.
- J. M. Jenkins vd., "The TESS science processing operations center," *Proc. SPIE* 9913, 2016.
- *This research has made use of the Exoplanet Follow-up Observation Program (ExoFOP; doi:10.26134/ExoFOP5) website, which is operated by the California Institute of Technology, under contract with the National Aeronautics and Space Administration under the Exoplanet Exploration Program.*
