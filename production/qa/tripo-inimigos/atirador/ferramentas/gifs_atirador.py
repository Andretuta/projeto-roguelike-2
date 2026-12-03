"""gifs_atirador.py - GIFs lado a lado: hoje (se) | novo (se) | novo (ne), por animação, no fundo escuro do salão, escala 2x.
python -I gifs_atirador.py <tiras_grade> <pasta_saida>"""
import os, sys
from PIL import Image

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
grade, saida = sys.argv[1:3]
os.makedirs(saida, exist_ok=True)
SPEC = {"idle": (4, 6), "andar": (4, 8), "aviso": (4, 4), "ataque": (3, 6), "dano": (2, 8), "morte": (6, 6)}
BG = (42, 44, 54, 255)
crop = (40, 70, 216, 240)
esc = 2
w, h = (crop[2] - crop[0]) * esc, (crop[3] - crop[1]) * esc
for a, (n, fps) in SPEC.items():
    tiras = [Image.open(os.path.join(ROOT, "assets", "art", "characters", f"char_atirador_{a}_se_256.png")).convert("RGBA"),
             Image.open(os.path.join(grade, f"char_atirador_{a}_se_256.png")).convert("RGBA"),
             Image.open(os.path.join(grade, f"char_atirador_{a}_ne_256.png")).convert("RGBA")]
    quadros = []
    for k in range(n):
        im = Image.new("RGBA", (w * 3, h), BG)
        for j, t in enumerate(tiras):
            q = t.crop((k * 256, 0, k * 256 + 256, 256)).crop(crop).resize((w, h), Image.NEAREST)
            im.alpha_composite(q, (j * w, 0))
        quadros.append(im.convert("RGB"))
    quadros[0].save(os.path.join(saida, f"{a}_hoje_x_novo.gif"), save_all=True, append_images=quadros[1:],
                    duration=int(1000 / fps), loop=0, optimize=True)
print("GIFS_OK")
