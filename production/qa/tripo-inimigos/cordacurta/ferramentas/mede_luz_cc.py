# -*- coding: utf-8 -*-
"""mede_luz_cc.py - mede mediana/p10/p90 de L* (CIELAB), pixels acima do teto #B9B2A0 (L* 73),
e altura/margens reais das tiras finais do Corda-Curta.
python -I mede_luz_cc.py <tiras_grade> <saida.json>"""
import sys, os, json
import numpy as np
from PIL import Image


def lin(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def Lstar(rgb):
    y = 0.2126 * lin(rgb[..., 0]) + 0.7152 * lin(rgb[..., 1]) + 0.0722 * lin(rgb[..., 2])
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)


g, out = sys.argv[1:3]
res = {"tiras": {}, "resumo": {}}
tot_px = 0
tot_acima = 0
borda_ruim = []
for f in sorted(os.listdir(g)):
    if not f.endswith("_256.png") or "_n_" in f:
        continue
    im = np.asarray(Image.open(os.path.join(g, f)).convert("RGBA")).astype(np.float32) / 255.0
    a = im[..., 3] > 0.9
    l = Lstar(im[..., :3])
    ink = l < 8.0
    m = a & ~ink
    acima = a & (l > 73.5)
    tot_px += int(a.sum())
    tot_acima += int(acima.sum())
    chave = f.replace("char_cordacurta_", "").replace("_256.png", "")
    # Mede altura e margem de cada quadro de 256
    nq = im.shape[1] // 256
    qinfo = []
    for k in range(nq):
        sub = im[:, k * 256:(k + 1) * 256, 3] > 0.05
        ys, xs = np.where(sub)
        if len(ys):
            t, b, e, dr = int(ys.min()), int(ys.max()), int(xs.min()), int(xs.max())
            mg = min(t, 255 - b, e, 255 - dr)
            qinfo.append({"q": k, "topo": t, "base": b, "alto": b - t + 1, "margem_min": mg})
            if mg < 2:
                borda_ruim.append(f"{chave}_q{k}(mg={mg})")
    res["tiras"][chave] = {
        "L_mediana": round(float(np.median(l[m])), 1),
        "L_p10": round(float(np.percentile(l[m], 10)), 1),
        "L_p90": round(float(np.percentile(l[m], 90)), 1),
        "pixels": int(m.sum()),
        "acima_L73_5": int(acima.sum()),
        "quadros": qinfo,
    }
se = float(np.mean([v["L_mediana"] for k, v in res["tiras"].items() if k.endswith("_se")]))
ne = float(np.mean([v["L_mediana"] for k, v in res["tiras"].items() if k.endswith("_ne")]))
res["resumo"] = {
    "L_media_se": round(se, 1),
    "L_media_ne": round(ne, 1),
    "pct_acima_teto_L73_5": round(100.0 * tot_acima / max(tot_px, 1), 4),
    "quadros_margem_menor_2px": borda_ruim,
}
with open(out, "w", encoding="utf-8") as fh:
    json.dump(res, fh, indent=1)
print("LUZ_CC_OK", json.dumps(res["resumo"]))
for k, v in res["tiras"].items():
    altos = [q["alto"] for q in v["quadros"]]
    mgs = [q["margem_min"] for q in v["quadros"]]
    print(f"  {k:12s} L_med={v['L_mediana']:4.1f} p90={v['L_p90']:4.1f} acima73={v['acima_L73_5']:3d} alto={min(altos)}..{max(altos)} mg_min={min(mgs)}")
