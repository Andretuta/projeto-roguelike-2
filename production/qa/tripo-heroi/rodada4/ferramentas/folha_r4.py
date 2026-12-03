#!/usr/bin/env python3
"""folha_r4.py - monta prancha de inspecao visual das 7 animacoes 3D do heroi (se e ne)."""
import os
import sys
from PIL import Image, ImageDraw

TIRAS = sys.argv[1]
SAIDA = sys.argv[2]

ANIMS = [
    ("idle", 6),
    ("corrida", 8),
    ("ataque1", 4),
    ("ataque2", 4),
    ("ataque3", 6),
    ("esquiva", 4),
    ("morte", 6),
]

CELL = 160
COLS = 8
ROWS = len(ANIMS) * 2
PAD_L = 130
W = PAD_L + COLS * CELL
H = ROWS * CELL

bg = Image.new("RGBA", (W, H), (24, 34, 62, 255))
dr = ImageDraw.Draw(bg)

row = 0
for anim, nq in ANIMS:
    for d in ("se", "ne"):
        p = os.path.join(TIRAS, f"char_heroi_{anim}_{d}_256.png")
        im = Image.open(p).convert("RGBA")
        # linha de chao y=224 -> no CELL
        gy = row * CELL + int(round(224 * CELL / 256))
        dr.line([(PAD_L, gy), (W, gy)], fill=(70, 95, 140, 160), width=1)
        dr.text((10, row * CELL + CELL // 2 - 8), f"{anim}_{d}", fill=(240, 232, 210, 255))
        for k in range(nq):
            fr = im.crop((k * 256, 0, (k + 1) * 256, 256)).resize((CELL, CELL), Image.LANCZOS)
            bg.alpha_composite(fr, (PAD_L + k * CELL, row * CELL))
        row += 1

os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
bg.convert("RGB").save(SAIDA)
print("FOLHA_R4_OK", SAIDA)
