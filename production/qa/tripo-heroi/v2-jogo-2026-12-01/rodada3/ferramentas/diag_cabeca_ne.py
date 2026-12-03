# -*- coding: utf-8 -*-
"""diag_cabeca_ne.py - descobre exatamente quais regioes (cx,cy,cz) do cabelo sao visiveis na camera
em idle se q0, idle ne q0, ataque3 ne q6, morte ne q10, q14, q15, q18!"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw

# Olha diretamente os quadros da R2 para ver se em morte ne q14-q15 a cabeca esta virada para a camera ou escondida,
# e qual lado (esquerdo/direito/topo) aparece!
E2 = r"E:\TIMERUSH-rascunhos-chefe\v2-rodada2"
R2 = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-heroi\v2-jogo-2026-12-01\rodada2"
cab = json.load(open(E2 + r"\cabecas.json", encoding="utf-8"))
meta = json.load(open(R2 + r"\render\atlas\char_heroi_atlas_unico.json", encoding="utf-8"))
arr = np.asarray(Image.open(R2 + r"\render\atlas\char_heroi_atlas_unico.png").convert("RGBA"))

casos = [("idle","se",0), ("idle","ne",0), ("ataque3","ne",6), ("ataque3","ne",7), ("morte","ne",7), ("morte","ne",10), ("morte","ne",14), ("morte","ne",15), ("morte","ne",18)]
S = 192  # recorte 64x64 ampliado 3x centrado em cabeca_px
out = Image.new("RGBA", (len(casos) * S, S + 22), (22, 32, 58, 255))
dr = ImageDraw.Draw(out)
for i, (an, d, k) in enumerate(casos):
    rec = meta["animations"][an][d][k]
    c = np.zeros((256, 256, 4), np.uint8)
    c[rec["oy"]:rec["oy"]+rec["h"], rec["ox"]:rec["ox"]+rec["w"]] = arr[rec["y"]:rec["y"]+rec["h"], rec["x"]:rec["x"]+rec["w"]]
    hx, hy = cab[f"{an}_{d}_{k:02d}"]
    x0, y0 = int(round(hx)) - 32, int(round(hy)) - 32
    crop = np.zeros((64, 64, 4), np.uint8)
    sx0, sy0 = max(0, x0), max(0, y0)
    sx1, sy1 = min(256, x0 + 64), min(256, y0 + 64)
    crop[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0] = c[sy0:sy1, sx0:sx1]
    im = Image.fromarray(crop, "RGBA").resize((S, S), Image.NEAREST)
    out.alpha_composite(im, (i * S, 22))
    dr.text((i * S + 4, 4), f"{an} {d} q{k}", fill=(244, 234, 213, 255))
out.convert("RGB").save(r"E:\TIMERUSH-rascunhos-chefe\v2-rodada3\diag_cabecas_r2_criticas.png")
print("SAVED diag_cabecas_r2_criticas.png")
