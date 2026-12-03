# -*- coding: utf-8 -*-
"""folha_final_cc.py - folhas de conferencia do Corda-Curta: hoje (se) / novo (se) / novo (ne),
no fundo escuro do salao (#2A2C36), para todas as 7 animacoes.
python -I folha_final_cc.py <tiras_grade> <saida.png> [escala=1] [anims=...]"""
import sys, os
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
grade, saida = sys.argv[1], sys.argv[2]
kv = dict(a.split("=", 1) for a in sys.argv[3:])
esc = int(kv.get("escala", "1"))
SPEC = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 4, "brecha": 3, "dano": 2, "morte": 6}
anims = kv["anims"].split(",") if "anims" in kv else list(SPEC)
BG = (42, 44, 54, 255)
crop = (20, 64, 212, 252)  # recorte util de 192x188 contendo todas as poses sem cortar nada
w, h = (crop[2] - crop[0]) * esc, (crop[3] - crop[1]) * esc
maxn = max(SPEC[a] for a in anims)
linhas = []
for a in anims:
    for rot, base in (
        ("hoje se", os.path.join(ROOT, "assets", "art", "characters", f"char_cordacurta_{a}_se_256.png")),
        ("novo se", os.path.join(grade, f"char_cordacurta_{a}_se_256.png")),
        ("novo ne", os.path.join(grade, f"char_cordacurta_{a}_ne_256.png")),
    ):
        if os.path.exists(base):
            linhas.append((a, rot, Image.open(base).convert("RGBA")))
im = Image.new("RGBA", (w * maxn, h * len(linhas)), BG)
d = ImageDraw.Draw(im)
for i, (a, rot, tira) in enumerate(linhas):
    n = SPEC[a]
    for k in range(n):
        q = tira.crop((k * 256, 0, k * 256 + 256, 256)).crop(crop)
        if esc != 1:
            q = q.resize((w, h), Image.LANCZOS)
        im.alpha_composite(q, (k * w, i * h))
    d.text((4, i * h + 3), f"{a} {rot}", fill=(255, 255, 0, 255))
os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
im.convert("RGB").save(saida)
print("FOLHA_CC_OK", saida, im.size)
