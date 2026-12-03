"""folha_final.py - folha de conferência: por animação, linhas  hoje(se) / novo(se) / novo(ne), no fundo escuro do salão.
python -I folha_final.py <tiras_grade> <saida.png> [escala=1] [anims=...]"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
grade, saida = sys.argv[1], sys.argv[2]
kv = dict(a.split("=", 1) for a in sys.argv[3:])
esc = int(kv.get("escala", "1"))
SPEC = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 3, "dano": 2, "morte": 6}
anims = kv["anims"].split(",") if "anims" in kv else list(SPEC)
BG = (42, 44, 54, 255)
crop = (40, 70, 216, 240)  # recorte útil do quadro 256 (176x170)
w, h = (crop[2] - crop[0]) * esc, (crop[3] - crop[1]) * esc
maxn = max(SPEC[a] for a in anims)
linhas = []
for a in anims:
    for rot, base in (("hoje se", os.path.join(ROOT, "assets", "art", "characters", f"char_atirador_{a}_se_256.png")),
                      ("novo se", os.path.join(grade, f"char_atirador_{a}_se_256.png")),
                      ("novo ne", os.path.join(grade, f"char_atirador_{a}_ne_256.png"))):
        if os.path.exists(base):
            linhas.append((a, rot, Image.open(base).convert("RGBA")))
im = Image.new("RGBA", (w * maxn, h * len(linhas)), BG)
d = ImageDraw.Draw(im)
for i, (a, rot, tira) in enumerate(linhas):
    n = SPEC[a]
    for k in range(n):
        q = tira.crop((k * 256, 0, k * 256 + 256, 256)).crop(crop)
        if esc != 1:
            q = q.resize((w, h), Image.NEAREST)
        im.alpha_composite(q, (k * w, i * h))
    d.text((3, i * h + 2), f"{a} {rot}", fill=(255, 255, 0, 255))
im.convert("RGB").save(saida)
print("FOLHA", im.size)
