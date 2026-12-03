# -*- coding: utf-8 -*-
"""gifs_cc.py - GIFs lado a lado: hoje (se) | novo (se) | novo (ne), por animacao, no fundo do salao, escala 2x (LANCZOS).
python -I gifs_cc.py <tiras_grade> <pasta_saida>"""
import os, sys
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
grade, saida = sys.argv[1:3]
os.makedirs(saida, exist_ok=True)
# Tempos fiéis ao actor_sprites.json e combat_enemies.json
SPEC = {
    "idle": (4, 6),
    "andar": (4, 8),
    "aviso": (4, 6.67),
    "ataque": (4, 8),
    "brecha": (3, 5),
    "dano": (2, 6),
    "morte": (6, 8),
}
BG = (42, 44, 54, 255)
crop = (20, 64, 212, 252)
esc = 2
w, h = (crop[2] - crop[0]) * esc, (crop[3] - crop[1]) * esc
for a, (n, fps) in SPEC.items():
    tiras = [
        Image.open(os.path.join(ROOT, "assets", "art", "characters", f"char_cordacurta_{a}_se_256.png")).convert("RGBA"),
        Image.open(os.path.join(grade, f"char_cordacurta_{a}_se_256.png")).convert("RGBA"),
        Image.open(os.path.join(grade, f"char_cordacurta_{a}_ne_256.png")).convert("RGBA"),
    ]
    labels = [f"{a} hoje se", f"{a} novo se", f"{a} novo ne"]
    quadros = []
    for k in range(n):
        im = Image.new("RGBA", (w * 3, h), BG)
        dr = ImageDraw.Draw(im)
        for j, t in enumerate(tiras):
            q = t.crop((k * 256, 0, k * 256 + 256, 256)).crop(crop).resize((w, h), Image.LANCZOS)
            im.alpha_composite(q, (j * w, 0))
            dr.text((j * w + 6, 4), f"{labels[j]} q{k}", fill=(255, 255, 0, 255))
        quadros.append(im.convert("RGB"))
    quadros[0].save(
        os.path.join(saida, f"{a}_hoje_x_novo.gif"),
        save_all=True, append_images=quadros[1:],
        duration=int(round(1000.0 / fps)), loop=0, optimize=True,
    )
print("GIFS_CC_OK", saida)
