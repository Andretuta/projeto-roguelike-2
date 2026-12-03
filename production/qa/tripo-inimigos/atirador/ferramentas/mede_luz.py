"""mede_luz.py - mediana de L* (CIELAB) nos pixels opacos de dentro (sem a tinta de contorno) das tiras finais, por animação/direção.
python -I mede_luz.py <tiras_grade> <saida.json>"""
import sys, os, json
import numpy as np
from PIL import Image
def lin(c):
    c = np.clip(c, 0, 1); return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def L(rgb):
    y = 0.2126 * lin(rgb[..., 0]) + 0.7152 * lin(rgb[..., 1]) + 0.0722 * lin(rgb[..., 2])
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)
g, out = sys.argv[1:3]
res = {}
for f in sorted(os.listdir(g)):
    if not f.endswith("_256.png") or "_n_" in f: continue
    im = np.asarray(Image.open(os.path.join(g, f)).convert("RGBA")).astype(np.float32) / 255
    a = im[..., 3] > 0.9
    l = L(im[..., :3]); ink = l < 8
    m = a & ~ink
    res[f.replace("char_atirador_", "").replace("_256.png", "")] = {"L_mediana": round(float(np.median(l[m])), 1), "L_p10": round(float(np.percentile(l[m], 10)), 1), "L_p90": round(float(np.percentile(l[m], 90)), 1), "pixels": int(m.sum())}
json.dump(res, open(out, "w"), indent=1)
for k, v in res.items(): print(k, v)
se = np.mean([v["L_mediana"] for k, v in res.items() if k.endswith("_se")]); ne = np.mean([v["L_mediana"] for k, v in res.items() if k.endswith("_ne")])
print("MEDIA se", round(float(se), 1), "ne", round(float(ne), 1))
