# -*- coding: utf-8 -*-
"""prova_v2.py - folhas lado a lado HEROI DE HOJE x HEROI V2, em 1x (tamanho do jogo, recorte 160x176 do quadro de 256) e
ampliado (3x, quadros escolhidos), frente (se) e costas (ne). Uso: python -I prova_v2.py <atlas_hoje.json> <atlas_v2.json> <saida_dir>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
import compara_v2 as C

_, fo = C.carrega_atlas_quadros(sys.argv[1]); _, fn = C.carrega_atlas_quadros(sys.argv[2]); out = sys.argv[3]
os.makedirs(out, exist_ok=True)
CROP = (48, 52, 208, 232)  # 160 x 180, ancora (128,224) dentro
cw, ch = CROP[2] - CROP[0], CROP[3] - CROP[1]
NOMES = {"idle": "parado", "corrida": "corrida", "ataque1": "golpe 1", "ataque2": "golpe 2", "ataque3": "golpe 3 / especial", "esquiva": "esquiva", "morte": "queda"}
ZOOM = {"idle": [0, 6], "corrida": [2, 7], "ataque1": [3, 6, 10], "ataque2": [3, 6, 10], "ataque3": [5, 8, 12], "esquiva": [2, 5], "morte": [0, 5, 12]}


def celula(arr, z):
    im = Image.fromarray(arr, "RGBA").crop(CROP)
    return im.resize((cw * z, ch * z), Image.NEAREST if z == 1 else Image.LANCZOS)


# 1x: uma folha por animacao, 4 linhas (hoje se, v2 se, hoje ne, v2 ne), quebra em 2 grupos se > 12 quadros
for an, nq in C.ANIMS:
    cols = nq if nq <= 12 else (nq + 1) // 2
    blocos = 1 if nq <= 12 else 2
    LW, TOP = 78, 22
    W = LW + cols * cw; Hh = TOP + blocos * 4 * ch
    img = Image.new("RGBA", (W, Hh), C.FUNDO); dr = ImageDraw.Draw(img)
    dr.text((6, 6), f"{NOMES[an].upper()} ({nq} quadros) | 1x (tamanho do jogo) | HOJE x V2", fill=C.TINTA)
    for b in range(blocos):
        for r, (rot, src, d, cor) in enumerate((("hoje frente", fo, "se", C.TINTA), ("V2 frente", fn, "se", C.CIANO), ("hoje costas", fo, "ne", C.TINTA), ("V2 costas", fn, "ne", C.CIANO))):
            y0 = TOP + (b * 4 + r) * ch
            dr.rectangle([(0, y0), (LW - 1, y0 + ch - 1)], fill=(16, 24, 44, 255), outline=(45, 62, 100, 255))
            dr.text((6, y0 + ch // 2 - 6), rot, fill=cor)
            for c in range(cols):
                k = b * cols + c
                if k >= nq: break
                x0 = LW + c * cw
                dr.rectangle([(x0, y0), (x0 + cw - 1, y0 + ch - 1)], outline=(42, 58, 96, 255))
                img.alpha_composite(celula(src[an][d][k], 1), (x0, y0))
                dr.text((x0 + 3, y0 + 2), f"q{k}", fill=cor)
            if r == 1:
                dr.line([(0, y0 + ch - 1), (W, y0 + ch - 1)], fill=(120, 145, 195, 255), width=2)
    img.convert("RGB").save(os.path.join(out, f"folha_1x_{an}.png"), optimize=True)

# ampliado 3x: quadros escolhidos, frente e costas, hoje em cima e v2 embaixo
for an, nq in C.ANIMS:
    ks = ZOOM[an]
    Z = 3
    n = len(ks) * 2  # (se, ne) por quadro
    W = n * cw * Z; Hh = 20 + 2 * ch * Z
    img = Image.new("RGBA", (W, Hh), C.FUNDO); dr = ImageDraw.Draw(img)
    c = 0
    for k in ks:
        for d in ("se", "ne"):
            x0 = c * cw * Z
            dr.text((x0 + 4, 4), f"{NOMES[an]} q{k} {'frente' if d == 'se' else 'costas'}  (cima: hoje, baixo: v2)", fill=C.TINTA)
            for r, src in enumerate((fo, fn)):
                img.alpha_composite(celula(src[an][d][k], Z), (x0, 20 + r * ch * Z))
            c += 1
    img.convert("RGB").save(os.path.join(out, f"folha_3x_{an}.png"), optimize=True)
print("PROVA_OK")
