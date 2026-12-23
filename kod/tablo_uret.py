#!/usr/bin/env python3
"""tablo_uret.py — sonuc/ altındaki çıktılardan RAPOR.md için Tablo 5, 7, 8, 9'u üretir.

  python3 tablo_uret.py --pfiz 8        -> ../sonuc/tablolar.md

Eksik ölçümler "—" olarak yazılır; hiçbir değer tahmin edilmez.
"""
import argparse, csv, os, re
from statistics import median

S = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sonuc")


def csv_oku(ad):
    yol = os.path.join(S, ad)
    if not os.path.exists(yol):
        return []
    with open(yol, newline="") as fp:
        return list(csv.DictReader(fp))


def metin(ad):
    yol = os.path.join(S, ad)
    if not os.path.exists(yol):
        return ""
    with open(yol, encoding="utf-8") as fp:
        return fp.read()


def sure(satirlar, girdi, yontem, p=None):
    v = [float(r["sure_s"]) for r in satirlar
         if r["girdi"] == girdi and r["yontem"] == yontem and r["dogru"] == "1"
         and (p is None or int(r["p"]) == p)]
    return median(v) if v else None


def vir(x, n=3):
    return "—" if x is None else f"{x:.{n}f}".replace(".", ",")


def kf(o, girdi, yontem, p):
    ts, tp = sure(o, girdi, "seri"), sure(o, girdi, yontem, p)
    if not ts or not tp or p < 2:
        return None
    return (tp / ts - 1 / p) / (1 - 1 / p)


def tablo5(pfiz):
    o = csv_oku("olcumler.csv")
    out = ["**Tablo 5. Karp–Flatt deneysel seri payı e = (1/S − 1/p) / (1 − 1/p)**", "",
           "| p | G2, son strateji: e | G3, iç: e | G3, iç + paralel detrend (İ4): e |", "|---|---|---|---|"]
    for ad, p in [("2", 2), ("4", 4), ("8", 8), (f"P_fiz = {pfiz}", pfiz)]:
        out.append(f"| {ad} | {vir(kf(o, 'G2-karisik.lcb', 'son_hibrit', p))} "
                   f"| {vir(kf(o, 'G3-uzun.lcb', 'ic_seri_detrend', p))} "
                   f"| {vir(kf(o, 'G3-uzun.lcb', 'ic_periyot', p))} |")
    return out


def geri_bulma(aday):
    """degerlendir.py ile aynı ölçüt: SDE >= 7 ve |P/P_g - 1| < 0,005."""
    yol = os.path.join(os.path.dirname(os.path.abspath(__file__)), "D-dogrulama_gercek.csv")
    a = {r["tic"]: r for r in aday}
    if not a or not os.path.exists(yol):
        return ["—"] * 5
    say = {k: [0, 0] for k in (5, 10, 15, "t", "y")}
    with open(yol, newline="") as fp:
        for r in csv.DictReader(fp):
            x = a.get(r["tic"])
            if x is None:
                continue
            tespit = float(x["sde"]) >= 7
            if r["senaryo"] in ("gezegen", "aktif_gezegen"):
                snr = float(r["snr_hedef"])
                bul = tespit and abs(float(x["periyot_g"]) / float(r["periyot"]) - 1) < 0.005
                for k in (5 if snr < 10 else 10 if snr < 15 else 15, "t"):
                    say[k][0] += bul
                    say[k][1] += 1
            elif r["senaryo"] == "sinyalsiz":
                say["y"][0] += tespit
                say["y"][1] += 1
    return [f"{b}/{t} ({vir(b / t, 3 if k == 'y' else 2)})" if t else "—" for k, (b, t) in say.items()]


def tablo7(pfiz):
    out = ["**Tablo 7. Geri bulma (D-dogrulama, SDE ≥ 7)**", "",
           f"| Sürüm | S/N 5–10 | S/N 10–15 | S/N 15–25 | Tümü | Yanlış alarm | Süre (s), p = {pfiz} |",
           "|---|---|---|---|---|---|---|"]
    seri_yol = os.path.join(os.path.dirname(os.path.abspath(__file__)), "D_seri.csv")
    seri = []
    if os.path.exists(seri_yol):
        with open(seri_yol, newline="") as fp:
            seri = list(csv.DictReader(fp))
    for ad, aday, olcum in [("Seri referans", seri, None),
                            ("Paralel (son strateji)", csv_oku("D_adaylar.csv"), "olcumler_veri.csv"),
                            ("Paralel + `--onbin 10` (İ3)", None, "olcumler_onbin.csv")]:
        if aday is None:
            yol = os.path.join(os.path.dirname(os.path.abspath(__file__)), "D_onbin.csv")
            aday = []
            if os.path.exists(yol):
                with open(yol, newline="") as fp:
                    aday = list(csv.DictReader(fp))
        t = sure(csv_oku(olcum), "D-dogrulama.lcb", "son_hibrit", pfiz) if olcum else None
        out.append(f"| {ad} | " + " | ".join(geri_bulma(aday)) + f" | {vir(t, 1)} |")
    return out


def dilim(log, klog, aday, katalog):
    kat = csv_oku(katalog)
    m = re.search(r"(\d+) yıldız, (\d+) nokta", metin(log))
    s = re.search(r"süre: ([\d.]+) s", metin(log))
    toi = re.search(r"TOI geri bulma: (\d+/\d+)", metin(klog))
    yp = sum(r["durum"] == "yanlis_pozitif_adayi" for r in kat)
    inc = sum(r["durum"] == "incelenecek" for r in kat)
    return {
        "tic": f"{m.group(1)} / {len(csv_oku(aday))} işlendi" if m else "—",
        "nokta": f"{int(m.group(2)):,}".replace(",", ".") if m else "—",
        "sure": vir(float(s.group(1)), 1) if s else "—",
        "guclu": str(sum(r["guclu"] == "1" for r in kat)) if kat else "—",
        "toi": toi.group(1) if toi else "—",
        "durum": f"{yp} / {inc}" if kat else "—",
    }


def tablo8(pfiz):
    a = dilim("log_prova.txt", "log_katalog_prova.txt", "prova_grup01.csv", "katalog_prova_grup01.csv")
    b = dilim("log_dilim.txt", "log_katalog.txt", "adaylar_grup01_s61.csv", "katalog_grup01.csv")
    out = ["**Tablo 8. Dilim sonucu**", "", "| Alan | Sentetik prova | Gerçek sektör |", "|---|---|---|",
           "| Grup / sektör | 01 / sentetik | 01 / 61 |"]
    for ad, k in [("Dilimdeki TIC sayısı", "tic"), ("Toplam nokta sayısı", "nokta"),
                  (f"Süre (s), p = {pfiz}", "sure"), ("Güçlü aday sayısı", "guclu"),
                  ("Bilinen TOI geri bulma (bulunan / dilimdeki)", "toi"),
                  ("`yanlis_pozitif_adayi` / `incelenecek`", "durum")]:
        out.append(f"| {ad} | {a[k]} | {b[k]} |")
    return out


def tablo9():
    out = ["**Tablo 9. İnceleme formları özeti**", "",
           "| TIC | Periyot (g) | Derinlik (ppm) | SDE | Bayraklar | Grubun kararı | Diğer grubun kararı |",
           "|---|---|---|---|---|---|---|"]
    for r in [r for r in csv_oku("katalog_grup01.csv") if r["durum"] == "incelenecek"][:40]:
        out.append(f"| {r['tic']} | {vir(float(r['periyot_g']), 4)} | {float(r['derinlik_ppm']):.0f} "
                   f"| {vir(float(r['sde']), 1)} | {r['bayraklar'] or 'yok'} | | |")
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pfiz", type=int, required=True)
    p = ap.parse_args().pfiz
    with open(os.path.join(S, "tablolar.md"), "w", encoding="utf-8") as fp:
        for t in (tablo5(p), tablo7(p), tablo8(p), tablo9()):
            fp.write("\n".join(t) + "\n\n")
    print("yazıldı: sonuc/tablolar.md")


if __name__ == "__main__":
    main()
