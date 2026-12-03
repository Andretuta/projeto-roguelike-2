#!/usr/bin/env python3
"""reempacota_e3.py - refaz o atlas único do herói a partir das tiras de 256 (cor + relevo) já acabadas,
trocando as tiras de cor de algumas animações (ex.: o ataque1 com rastro assado). Usa as funções de
recorte e empacotamento do pos_r5.py, então o formato é o mesmo (trimmed_atlas_v1). Onde a cor nova tem
pixel e o relevo não tinha (o rastro), o relevo vira plano, virado para a câmera (128,128,255).

  python -I reempacota_e3.py --tiras <tiras_grade> --troca <pasta com char_heroi_<anim>_<d>_256.png> \
      --anims idle:12,...  --saida <pasta>
"""
import argparse
import importlib.util
import json
import os

import numpy as np
from PIL import Image

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
spec = importlib.util.spec_from_file_location("pos_r5", os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5",
                                                                      "ferramentas", "pos_r5.py"))
P = importlib.util.module_from_spec(spec)
spec.loader.exec_module(P)

ap = argparse.ArgumentParser()
ap.add_argument("--tiras", required=True)
ap.add_argument("--troca", required=True)
ap.add_argument("--anims", required=True)
ap.add_argument("--saida", required=True)
a = ap.parse_args()
os.makedirs(a.saida, exist_ok=True)


def quadros(path, n, modo):
    im = np.asarray(Image.open(path).convert(modo))
    cols = im.shape[1] // 256
    return [im[(k // cols) * 256:(k // cols + 1) * 256, (k % cols) * 256:(k % cols + 1) * 256] for k in range(n)]


itens = []
for sp in a.anims.split(","):
    anim, n = sp.split(":")
    n = int(n)
    for d in ("se", "ne"):
        pc = os.path.join(a.troca, f"char_heroi_{anim}_{d}_256.png")
        trocou = os.path.exists(pc)
        cs = quadros(pc if trocou else os.path.join(a.tiras, f"char_heroi_{anim}_{d}_256.png"), n, "RGBA")
        ns = quadros(os.path.join(a.tiras, f"char_heroi_{anim}_{d}_n_256.png"), n, "RGB")
        for k in range(n):
            nn = ns[k].copy()
            if trocou:
                orig = quadros(os.path.join(a.tiras, f"char_heroi_{anim}_{d}_256.png"), n, "RGBA")[k]
                novo = (cs[k][..., 3] > 8) & (orig[..., 3] <= 8)
                nn[novo] = (128, 128, 255)
            cc, cn_half, box = P.recorta_quadro(cs[k], nn, margem=2)
            itens.append((f"{anim}_{d}_{k:02d}", cc, cn_half, box))
uc, un, rects = P.empacota_prateleira(itens, max_w=2048, pad=4)
Image.fromarray(uc, "RGBA").save(os.path.join(a.saida, "char_heroi_atlas_unico.png"), optimize=True)
Image.fromarray(un, "RGB").save(os.path.join(a.saida, "char_heroi_atlas_unico_n.png"), optimize=True)
uh, uw = uc.shape[:2]
anims = {}
for sp in a.anims.split(","):
    anim, n = sp.split(":")
    anims[anim] = {d: [rects[f"{anim}_{d}_{k:02d}"] for k in range(int(n))] for d in ("se", "ne")}
json.dump({"schema": "trimmed_atlas_v1", "art": "heroi", "frame_px": 256, "pivot_px": [128, 224], "size": [uw, uh],
           "normal_scale": 0.5, "animations": anims},
          open(os.path.join(a.saida, "char_heroi_atlas_unico.json"), "w", encoding="utf-8"), indent=1)
vram = uw * uh * 4 + (uw // 2) * (uh // 2) * 4
print(f"REEMPACOTA_OK {uw}x{uh} vram={vram / 1048576:.2f}MB")
