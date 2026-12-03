#!/usr/bin/env python3
"""folha_jogo_r3.py - monta comparativo dentro do jogo (Casa dos Pesos):
heroi 2D atual (esquerda) vs heroi 3D Rodada 3 (direita), em centro e perto da lanterna.
"""
import json
import os
import sys
from PIL import Image, ImageDraw

r3 = sys.argv[1]  # production/qa/tripo-heroi/rodada3
driver = sys.argv[2]  # opengl3 ou opengl3_angle
saida = sys.argv[3]

cel_w, cel_h = 340, 220
cols = [("se", 0), ("se", 2), ("se", 4), ("ne", 0), ("ne", 2), ("ne", 4)]
lugares = [("centro", "Centro da sala (Casa dos Pesos)"), ("luz", "Perto da lanterna (relevo _n_)")]

W = len(cols) * cel_w
H = len(lugares) * (cel_h + 24)
out = Image.new("RGB", (W, H), (18, 22, 34))
d = ImageDraw.Draw(out)

for r_idx, (lug, titulo) in enumerate(lugares):
    pasta = os.path.join(r3, "fotos-%s-%s" % (driver, lug))
    with open(os.path.join(pasta, "lado.json"), encoding="utf-8") as fh:
        meta = json.load(fh)
    hx, hy = meta["tela_heroi"]
    tx, ty = meta["tela_3d"]
    cx = int(round((hx + tx) * 0.5))
    cy = int(round((hy + ty) * 0.5)) - 42
    y0 = r_idx * (cel_h + 24)
    for c_idx, (dire, q) in enumerate(cols):
        im = Image.open(os.path.join(pasta, "lado-%s-q%d.png" % (dire, q))).convert("RGB")
        x1 = max(0, min(im.width - cel_w, cx - cel_w // 2))
        y1 = max(0, min(im.height - cel_h, cy - cel_h // 2))
        rec = im.crop((x1, y1, x1 + cel_w, y1 + cel_h))
        x_dst = c_idx * cel_w
        out.paste(rec, (x_dst, y0 + 24))
        d.text((x_dst + 6, y0 + 5), "%s · %s q%d (esq: 2D | dir: 3D R3)" % (lug, dire, q), fill=(240, 225, 185))

out.save(saida)
print("FOLHA_JOGO_OK", saida, out.size)
