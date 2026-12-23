#!/usr/bin/env python3
"""hizlanma_ciz.py: sonuc/olcumler.csv'den hızlanma grafiği (S = T_seri / T_p, medyan).
   Kullanım: sekil/ içinde  python3 hizlanma_ciz.py   -> hizlanma.png"""
import csv, os
from collections import defaultdict
from statistics import median
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

D = os.path.dirname(os.path.abspath(__file__))
g = defaultdict(list)
with open(os.path.join(D, "..", "sonuc", "olcumler.csv"), newline="") as fp:
    for r in csv.DictReader(fp):
        if r["dogru"] == "1":
            g[r["girdi"], r["yontem"], int(r["p"])].append(float(r["sure_s"]))
P = [1, 2, 4, 6, 8, 12]
SERI = [("dis_dynamic1", "Dış, dynamic,1", "#257de0", "o"),
        ("ic_periyot", "İç (periyot)", "#f47230", "s"),
        ("son_hibrit", "Son strateji (hibrit)", "#00b894", "^")]
plt.rcParams.update({"font.size": 10, "text.color": "#222", "axes.labelcolor": "#555",
                     "xtick.color": "#555", "ytick.color": "#555"})
fig, ax = plt.subplots(1, 3, figsize=(11, 4.1), sharey=True)
for a, (d, ad) in zip(ax, [("G1-ffi.lcb", "G1: 64 kısa yıldız"), ("G2-karisik.lcb", "G2: 8 karışık yıldız"),
                           ("G3-uzun.lcb", "G3: 1 uzun yıldız")]):
    ts = median(g[d, "seri", 1])
    a.plot([1, 8], [1, 8], color="#999", lw=1, ls="--", label="İdeal, S = p")
    for y, etiket, renk, isaret in SERI:
        a.plot(P, [ts / median(g[d, y, p]) for p in P], color=renk, lw=2, marker=isaret, ms=8,
               mec="white", mew=1.5, label=etiket)
    a.axvline(8, color="#bbb", lw=0.8, zorder=0)
    a.text(8.15, 0.15, "P_fiz", color="#555", fontsize=9)
    a.set_title(ad, fontsize=11, loc="left")
    a.set_xlabel("Thread sayısı p")
    a.set_xticks(P); a.set_xlim(0.5, 12.6); a.set_ylim(0, 8.4)
    a.grid(axis="y", color="#e6e6e6", lw=0.8); a.set_axisbelow(True)
    for s in ("top", "right"):
        a.spines[s].set_visible(False)
ax[0].set_ylabel("Hızlanma S = T_seri / T_p")
h, l = ax[0].get_legend_handles_labels()
fig.legend(h, l, loc="upper center", ncol=4, frameon=False)
fig.tight_layout(rect=(0, 0, 1, 0.92))
fig.savefig(os.path.join(D, "hizlanma.png"), dpi=150)
