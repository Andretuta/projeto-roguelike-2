# -*- coding: utf-8 -*-
"""camada_cabeca_vigia.py - camada da cabeca com vidro trincado (so onde difere do corpo).
python -I camada_cabeca_vigia.py <pasta_frames_base> <pasta_frames_trinca> <saida_atlas_prefixo> [dirs=se]
Compara quadro a quadro (512 px finais, ja com contorno): o recorte e a caixa dos pixels que mudaram."""
import json, os, sys, glob
import numpy as np
from PIL import Image
base, trinca, saida = sys.argv[1], sys.argv[2], sys.argv[3]
dirs = (sys.argv[4].split("=")[1] if len(sys.argv) > 4 else "se").split(",")
itens, relat = [], {}
for f in sorted(glob.glob(os.path.join(trinca, "*_512.png"))):
    nome = os.path.basename(f)[:-8]
    if nome.split("_")[-2] not in dirs and nome.rsplit("_", 2)[1] not in dirs:
        continue
    fb = os.path.join(base, nome + "_512.png")
    if not os.path.exists(fb):
        continue
    a = np.asarray(Image.open(fb).convert("RGBA")).astype(int)
    b = np.asarray(Image.open(f).convert("RGBA")).astype(int)
    dif = (np.abs(a - b).max(-1) > 6)
    if not dif.any():
        relat[nome] = None
        continue
    ys, xs = np.where(dif)
    x0, y0, x1, y1 = max(0, xs.min() - 1) & ~1, max(0, ys.min() - 1) & ~1, min(512, xs.max() + 2), min(512, ys.max() + 2)
    x1, y1 = min(512, (x1 + 1) & ~1), min(512, (y1 + 1) & ~1)
    itens.append((nome, b[y0:y1, x0:x1].astype(np.uint8), (int(x0), int(y0), int(x1 - x0), int(y1 - y0))))
# empacota em prateleiras
itens.sort(key=lambda t: -t[2][3])
W = 1024
x = y = pad = 2
row_h = 0
pos = {}
for nome, img, (ox, oy, w, h) in itens:
    if x + w + pad > W:
        y += row_h + pad
        x, row_h = pad, 0
    pos[nome] = (x, y)
    x += w + pad
    row_h = max(row_h, h)
H = ((y + row_h + pad + 3) // 4) * 4
atlas = np.zeros((H, W, 4), np.uint8)
rects = {}
for nome, img, (ox, oy, w, h) in itens:
    px, py = pos[nome]
    atlas[py:py + h, px:px + w] = img
    rects[nome] = {"x": px, "y": py, "w": w, "h": h, "ox": ox, "oy": oy}
Image.fromarray(atlas, "RGBA").save(saida + ".png", optimize=True)
anims = {}
for nome, r in rects.items():
    anim, d, k = nome.rsplit("_", 2)
    anims.setdefault(anim, {}).setdefault(d, {})[int(k)] = r
for anim in anims:
    for d in anims[anim]:
        anims[anim][d] = [anims[anim][d][k] for k in sorted(anims[anim][d])]
json.dump({"schema": "trimmed_atlas_v1", "art": "vigia_cabeca_f2", "frame_px": 512, "pivot_px": [256, 468],
           "size": [W, H], "sem_relevo": True, "animations": anims, "quadros_sem_diferenca": [n for n, r in relat.items() if r is None]},
          open(saida + ".json", "w", encoding="utf-8"), indent=1)
soma = sum(t[2][2] * t[2][3] for t in itens)
print("CABECA_OK", json.dumps({"quadros": len(itens), "px_medios": round(soma / max(1, len(itens))), "atlas": [W, H], "png_kb": round(os.path.getsize(saida + ".png") / 1024, 1)}))
