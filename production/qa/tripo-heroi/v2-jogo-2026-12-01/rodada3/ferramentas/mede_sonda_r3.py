# -*- coding: utf-8 -*-
"""mede_sonda_r3.py - processa os quadros da sonda com pos_r3, mede ciano e tinta interna e gera folha 3x."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

R3 = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-heroi\v2-jogo-2026-12-01\rodada3"
sys.path.insert(0, os.path.join(R3, "ferramentas"))
import pos_r3 as P3

OUT = sys.argv[1]
PNG_OUT = sys.argv[2]

info = json.load(open(os.path.join(OUT, "info_e2.json"), encoding="utf-8"))
cab = {}
for an, lst in info["e2"]["diag"].items():
    for it in lst:
        cab[f"{an}_{it['_dir']}_{it['k']:02d}"] = it["cabeca_px"]

casos = [
    ("idle", "se", 0), ("idle", "ne", 0), ("idle", "ne", 6),
    ("ataque3", "ne", 6), ("ataque3", "ne", 7), ("ataque3", "ne", 8),
    ("morte", "ne", 7), ("morte", "ne", 10), ("morte", "ne", 14), ("morte", "ne", 15), ("morte", "ne", 18),
]
yy, xx = np.mgrid[0:256, 0:256]
frs = {}
for an, d, k in casos:
    key = f"{an}_{d}_{k:02d}"
    c2, _, _ = P3.processa_quadro(os.path.join(OUT, key), protege_ciano=0.7, cabeca_px=cab[key])
    frs[key] = c2
    hx, hy = cab[key]
    perto = ((xx - hx) ** 2 + (yy - hy) ** 2) <= 34 ** 2
    f16 = c2.astype(np.int16)
    rr, gg, bb, al = f16[..., 0], f16[..., 1], f16[..., 2], f16[..., 3] > 200
    cy = perto & al & (bb >= 145) & (gg >= 135) & ((np.minimum(gg, bb) - rr) >= 45)
    wh = perto & al & (yy < hy + 14) & (~cy) & (rr > 155) & (gg > 155) & (bb > 165) & (np.abs(rr - bb) < 40)
    miolo = ndimage.binary_erosion(al, iterations=3)
    L1 = (0.299 * c2[..., 0] + 0.587 * c2[..., 1] + 0.114 * c2[..., 2]) / 255.0
    tinta_cab = int((((xx - hx) ** 2 + (yy - hy) ** 2 <= 28 ** 2) & (yy < hy + 10) & miolo & (L1 < 0.15)).sum())
    pct = 100.0 * cy.sum() / max(1, cy.sum() + wh.sum())
    print(f"{key:16s}: ciano={int(cy.sum()):3d} px  branco={int(wh.sum()):3d} px  pct={pct:5.1f}%  tinta_miolo={tinta_cab:2d}")

S = 192
out = Image.new("RGBA", (len(casos) * S, S + 22), (22, 32, 58, 255))
dr = ImageDraw.Draw(out)
for i, (an, d, k) in enumerate(casos):
    key = f"{an}_{d}_{k:02d}"
    c2 = frs[key]
    hx, hy = cab[key]
    x0, y0 = int(round(hx)) - 32, int(round(hy)) - 32
    crop = np.zeros((64, 64, 4), np.uint8)
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(256, x0 + 64), min(256, y0 + 64)
    crop[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = c2[sy0:sy1, sx0:sx1]
    out.alpha_composite(Image.fromarray(crop, "RGBA").resize((S, S), Image.NEAREST), (i * S, 22))
    dr.text((i * S + 4, 4), f"{an} {d} q{k}", fill=(244, 234, 213, 255))
out.convert("RGB").save(PNG_OUT)
print("SONDA_OK", PNG_OUT)
