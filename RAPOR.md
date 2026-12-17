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
| İç, chunk = ____ | | | |
| İç içe / task + taskloop (Z4) | | | |
| + `simd` (İ1) | | | |

[Tabloların yorumu: hızlanmanın nerede doygunluğa ulaştığı, Karp–Flatt e değerinin p ile nasıl değiştiği ve bunun nedeni.]

## 5. Doğruluk ve geri bulma

**Tablo 7. Geri bulma (D-dogrulama, SDE ≥ 7)**

| Sürüm | S/N 5–10 | S/N 10–15 | S/N 15–25 | Tümü | Yanlış alarm | Süre (s), p = P_fiz |
|---|---|---|---|---|---|---|
| Seri referans | 12/27 (0,44) | 31/36 (0,86) | 52/61 (0,85) | 95/124 (0,77) | 1/70 (0,014) | — |
| Paralel (son strateji) | 12/27 (0,44) | 31/36 (0,86) | 52/61 (0,85) | 95/124 (0,77) | 1/70 (0,014) | [sunucuda ölçülecek] |
| Paralel + `--onbin 10` (İ3) | 12/27 (0,44) | 31/36 (0,86) | 52/61 (0,85) | 95/124 (0,77) | 1/70 (0,014) | [sunucuda ölçülecek] |

[Paralel sürümün seri sürümle aynı adayları verip vermediği; `--onbin` kullanıldıysa geri bulmadaki değişim.]

## 6. Gerçek veri sonucu

**Tablo 8. Dilim sonucu**

| Alan | Sentetik prova | Gerçek sektör |
|---|---|---|
| Grup / sektör | 01 / sentetik | |
| Dilimdeki TIC sayısı / indirilen / atlanan | 100 / – / – | — |
| Toplam nokta sayısı | 1.695.280 | |
| Süre (s), p = P_fiz | | |
| Güçlü aday sayısı | 66 | |
| Bilinen TOI geri bulma (bulunan / dilimdeki) | 32/35 | |
| `yanlis_pozitif_adayi` / `incelenecek` | 14 / 23 | |

**Tablo 9. İnceleme formları özeti**

| TIC | Periyot (g) | Derinlik (ppm) | SDE | Bayraklar | Grubun kararı | Diğer grubun kararı |
|---|---|---|---|---|---|---|
| | | | | | | |
| | | | | | | |

[Dilimde öne çıkan adaylar ve inceleme formlarındaki kararların gerekçesi.]

## 7. Tartışma

**Derleme ve platform.** Dizüstünde (macOS) Apple clang `-fopenmp` seçeneğini desteklemediğinden derleme Homebrew gcc-16 ile yapılmıştır. Bu platformda libgomp thread bağlamayı desteklemediği için `OMP_PLACES` ve `OMP_PROC_BIND` etkisiz kalmıştır; bu nedenle P/E çekirdek farkına ilişkin yorum sunucu ölçümlerine dayandırılmıştır.

**Önceden binleme (İ3).** `--onbin 10`, D kümesinde dizüstü ölçümünde süreyi 48,6 s'den 14,2 s'ye (yaklaşık 3,4 kat) indirmiş, geri bulma oranı ise değişmemiştir (95/124, 0,766). 2 dakikalık örneklemin 10 dakikalık kutulara indirilmesi, bu sentetik kümede tespit duyarlılığını etkilememiştir.

**Geri bulmadaki zayıf noktalar.** Geri bulma S/N 5–10 aralığında 0,44'e düşmektedir. En belirgin kayıp `aktif_gezegen` senaryosundadır (9/23, 0,39): güçlü leke dönmesi detrend adımını zorlamaktadır. Sistematik sinyallerin 14/19'unda momentum boşaltma periyodu (ya da harmoniği) bulunmuş, örten çiftlerin 27/27'si bayraklanmıştır. Daha fazla zaman olsaydı aktif yıldızlar için detrend penceresinin uyarlanması denenebilirdi.

**Sınıf provası.** 100 yıldızlık sentetik dilimde bilinen TOI geri bulma 32/35, güçlü aday sayısı 66'dır; gerçek sektör sonuçları Tablo 8'in ikinci sütunundadır.

## 8. Görev dağılımı

**Tablo 10. Görev dağılımı**

| Öğrenci (ad, no: ilk 2 ve son 3 hane, ör. 23\*\*\*490) | Üstlendiği adımlar (Z/İ) | Ortak işe katkısı (indirme, prova, inceleme) |
|---|---|---|
| Cemile Yerlikaya, 24\*\*\*839 | İ4 (paralel detrend) | D seri referansı ve doğrulama, `--onbin 10` (İ3), sınıf provası, gerçek dilim, katalog, inceleme formları, veri atıfları |
| | | |
| | | |

## 9. Hazır kod ve yapay zekâ beyanı

**Yapay zekâ:** Claude (Anthropic) bu çalışmada şu işlerde kullanılmıştır: terminal komutlarının ve RAPOR.md'ye tablo satırı ekleyen küçük Python betiklerinin hazırlanması, §7 Tartışma ve video Problem bölümü metinlerinin taslağı, hata ayıklama (gcc-16 derlemesi, Drive indirmesi). Sayısal sonuçlar grubun kendi koşularından alınmış ve kontrol edilmiştir.

**Hazır kod:** `bls_seri.c`, `ortak/bench.h` ve `kod/*.py` yardımcı araçları ödev deposundan geldiği gibi kullanılmıştır, değiştirilmemiştir.

## Veri atıfları

- This work includes data collected by the TESS mission. Funding for the TESS mission is provided by NASA's Science Mission Directorate.
- TESS SPOC 2 dakikalık ışık eğrileri, MAST: doi:10.17909/t9-nmc8-f686
- G. R. Ricker vd., "Transiting Exoplanet Survey Satellite (TESS)," JATIS, 1(1), 014003, 2015.
- J. M. Jenkins vd., "The TESS science processing operations center," Proc. SPIE 9913, 2016.
- This research has made use of the Exoplanet Follow-up Observation Program (ExoFOP; doi:10.26134/ExoFOP5) website, which is operated by the California Institute of Technology, under contract with the National Aeronautics and Space Administration under the Exoplanet Exploration Program.
