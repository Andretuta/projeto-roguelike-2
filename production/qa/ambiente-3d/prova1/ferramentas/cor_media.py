#!/usr/bin/env python3
"""cor_media.py - media de cor (L, C, h em CIELAB/LCh) dos pixels opacos de cada peca, mais os 3 tons
(quantis 15/50/85 de L) e o histograma de matiz; usado para casar a rampa de 3 tons com a peca 2D de hoje.
  python -I cor_media.py arquivo.png [...] [--json saida.json]"""
import json, math, sys
import numpy as np
from PIL import Image

def srgb_to_lab(rgb):
    c = rgb / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ M.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    L = 116 * f[:, 1] - 16
    a = 500 * (f[:, 0] - f[:, 1]); b = 200 * (f[:, 1] - f[:, 2])
    return L, a, b

def stats(path):
    im = np.asarray(Image.open(path).convert("RGBA")).reshape(-1, 4).astype(np.float64)
    m = im[:, 3] > 200
    L, a, b = srgb_to_lab(im[m, :3])
    am, bm = a.mean(), b.mean()
    C = math.hypot(am, bm); h = math.degrees(math.atan2(bm, am)) % 360
    q = np.percentile(L, [15, 50, 85])
    return {"arquivo": path.replace("\\", "/").split("/")[-1], "px": int(m.sum()), "L": round(float(L.mean()), 2),
            "C": round(C, 2), "h": round(h, 1), "C_px_media": round(float(np.hypot(a, b).mean()), 2),
            "L_q15_50_85": [round(float(x), 1) for x in q],
            "rgb_media": [int(x) for x in im[m, :3].mean(0)]}

if __name__ == "__main__":
    args = sys.argv[1:]; out = None
    if "--json" in args:
        i = args.index("--json"); out = args[i + 1]; args = args[:i] + args[i + 2:]
    res = [stats(p) for p in args]
    for r in res:
        print(json.dumps(r, ensure_ascii=False))
    if out:
        json.dump(res, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
