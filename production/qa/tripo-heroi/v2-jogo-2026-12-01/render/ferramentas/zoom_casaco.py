"""zoom_casaco.py - folha de zoom 2x (recorte do corpo) oficial x casaco consertado, quadros escolhidos.
uso: python -I zoom_casaco.py <oficial.json> <novo.json> <saida.png> anim:dir:k,anim:dir:k,..."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
import compara_render_jogo as C
_, fo = C.carrega_atlas_quadros(sys.argv[1]); _, fn = C.carrega_atlas_quadros(sys.argv[2])
itens = [s.split(":") for s in sys.argv[4].split(",")]
Z = 2; W0, H0, X0, Y0 = 170, 150, 43, 75   # recorte
cw, ch = W0 * Z, H0 * Z
img = Image.new("RGBA", (len(itens) * cw, 2 * ch + 22), C.FUNDO); dr = ImageDraw.Draw(img)
for i, (an, d, k) in enumerate(itens):
    k = int(k)
    dr.text((i * cw + 4, 4), f"{an} {d} q{k}", fill=C.TINTA)
    for r, src in enumerate((fo, fn)):
        fr = Image.fromarray(src[an][d][k], "RGBA").crop((X0, Y0, X0 + W0, Y0 + H0)).resize((cw, ch), Image.NEAREST)
        img.alpha_composite(fr, (i * cw, 22 + r * ch))
    dr.text((i * cw + 4, 22 + ch - 14), "oficial (cima) / casaco (baixo)", fill=C.CIANO)
img.convert("RGB").save(sys.argv[3]); print("ok", img.size)
