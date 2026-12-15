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

**Z2 — periyot döngüsü.** `yildiz_ara` içindeki periyot döngüsü (`k = 0..nf−1`) `#pragma omp parallel` + `omp for schedule(dynamic, IC_CHUNK)` ile paralelleştirildi. Her `sr[k]` yalnız kendi hücresine yazıldığı ve aynı işlem sırasıyla hesaplandığı için spektrum seri sürümle bit düzeyinde aynıdır. Katlama tamponları (`S`, `C`, `B`) paylaşılırsa thread'ler birbirinin kutularını bozar; bu yüzden her thread kendi tamponunu paralel bölgenin içinde **bir kez** ayırır (her iterasyonda `malloc` yapılmaz). Bir adımın maliyeti kutu sayısıyla, yani periyotla artar: küçük `k` (kısa periyot) ucuz, büyük `k` pahalıdır. `static` dağıtımda pahalı son parça tek thread'e kalacağından `dynamic` seçildi. G3'te chunk 1, 16, 64 ve 256 arasındaki fark %5'in altında kaldı (Tablo 6a): her adım O(N) iş içerdiğinden zamanlama yükü ihmal edilebilir. Varsayılan chunk = 64 bırakıldı.

Spektrum düzeltmedeki medyan döngüsü (`q`) ve `srd` döngüsü de paralel; `secim_d` tamponu yerinde karıştırdığı için medyan tamponu (`tp`) thread'e özeldir.

**Z3 — indirgeme.** SDE için Σ SR′ ve Σ SR′² `reduction(+:top,top2)` ile toplanır. Argmax için `(değer, indeks)` çiftinden oluşan `EnIyi` yapısı ve kullanıcı tanımlı `declare reduction(enbuyuk)` yazıldı. Seri kod `>` ile ilk maksimumu seçtiğinden birleştirme kuralı "büyük değer kazanır, eşitlikte küçük `k` kazanır" olarak kuruldu; aksi hâlde eşit tepelerde farklı periyot seçilip `dogru = 0` alınırdı. Toplama sırası değiştiği için SDE son basamaklarda kayabilir (izin verilen fark < 10⁻³).

**Z4 — bayrak ve taskloop.** `yildiz_ara`'ya `ic` parametresi eklendi; iç bölgelerin tamamı `if(ic)` ile açılır. Dış stratejilerde `ic = 0` verilerek aşırı abonelik önlenir. Task stratejisinde (STRATEJI 5) periyot döngüsü `taskloop grainsize(G_PERIYOT)` ile parçalanır; her parça kendi thread'inin önceden ayrılmış havuz tamponunu (`havuz[omp_get_thread_num()]`) kullanır. Parça içinde zamanlama noktası olmadığından bir parça çalışırken thread değişmez.

Grainsize ölçümünde beklenmeyen bir sonuç çıktı (Tablo 6b): 64–256 arası değerlerde G2 ve G3 neredeyse seri hızda kaldı. Sebep libgomp'un davranışıdır: kuyrukta 64 × p'den fazla görev biriktiğinde yeni görev ertelenmez, onu oluşturan thread'de hemen çalıştırılır. G3'te ≈ 51 000 periyot, grainsize 128 ile ≈ 400 parça eder ve p = 6 için 384 sınırını aşar; taskloop fiilen seriye düşer. Grainsize 512 ile G2, 3,41 s'den 1,32 s'ye indi; seçilen değer 512'dir. Sınır p ile değiştiğinden değer sunucuda yeniden doğrulanmalıdır.

**İ1 — simd.** `bls_periyot` içindeki katlama döngüsü ikiye bölündü: (1) faz ve kutu indeksini hesaplayan döngü dallanmasız yazılıp `#pragma omp simd` ile işaretlendi, sonuç `B[i]` dizisine yazılır; (2) `S[B[i]] += x[i]` saçılımlı toplaması ayrı döngüde seri kalır, çünkü farklı noktalar aynı kutuya düşebilir. Toplama sırası değişmediğinden sonuç seriyle bit düzeyinde aynıdır. İlk denemede GCC döngüyü vektörleştirmedi: `floor()` ve double→int dönüşümü kayan nokta istisna bayraklarını koruma kuralı (`-ftrapping-math`) yüzünden engelleniyordu. Paralel hedeflere `-fno-trapping-math` eklendi; bu bayrak yalnızca istisna bayraklarını etkiler, tüm girdilerde sonuçlar referansla uyumlu kaldı. G3'te (iç, p = 4) süre 6,8 s'den 4,3 s'ye indi.

`-fopt-info-vec` çıktısı (`bls_periyot`):

```
bls_paralel.c:245: optimized: loop vectorized using 32 byte vectors   (kutu indeksi, simd)
bls_paralel.c:251: missed: not vectorized                             (saçılımlı toplama)
bls_paralel.c:255: optimized: loop vectorized using 32 byte vectors   (halka kopyası)
bls_paralel.c:256: missed: not vectorized                             (önek toplamı, döngü taşıyan bağımlılık)
bls_paralel.c:269: optimized: loop vectorized using 32 byte vectors   (kutu tarama, -DKUTU_SIMD=1)
bls_paralel.c:278: missed: not vectorized: control flow in loop       (ilk j araması, break)
```

Kutu tarama döngüsü de dallanmasız yazıldı (`-DKUTU_SIMD=1`): birinci geçişte geçersiz pencereler seçimle 0 güç alır ve `#pragma omp simd reduction(max:gmax)` ile en büyük güç bulunur; güç bu sürede iyileştiyse ikinci geçişte onu veren ilk `j` aranır, böylece eşitlikte küçük `j` kuralı korunur. Döngü vektörleşti ve tüm girdilerde sonuçlar uyumlu kaldı, ancak daha **yavaş** çıktı (p = 6, `bls_ic`: G1 1,43 → 2,11 s, G2 1,36 → 1,50 s, G3 0,66 → 0,68 s). Dallı sürüm pahalı bölmeyi yalnız iyileşme olduğunda yapar ve bu dal nadiren alındığı için iyi tahmin edilir; dallanmasız sürüm her pencerede bölme yapar. Bu yüzden son sürümde varsayılan dallı taramadır (`KUTU_SIMD = 0`).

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
