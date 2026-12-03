# -*- coding: utf-8 -*-
"""guia_cinza_tique.py <pasta_render> <saida> <spec> [dir=se]
Folha-guia de POSE do Tique 3D em cinza liso de 2 tons (sem textura, sem cor), para o 2D desenhar por cima.
Le os passes nor (normais na camera) e toon (so o alfa) do render_tique.py (q=512, ss=2 -> 1024 px) e gera:
  <saida>/quadros/<anim>_<dir>_NN.png   512x512 RGBA, cinza 2 tons + contorno escuro fino, SEM marcas (pivo [256,368], corpo 232 px de largura = jogo x4)
  <saida>/folha_<anim>_<dir>.png        folha 3x2 (1536x1024), linha azul = chao (y=368), cruz azul = pivo, rotulo do quadro
spec = idle:4,andar:6,aviso:4,ataque:6,dano:2,morte:6"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R, S, SPEC = sys.argv[1], sys.argv[2], sys.argv[3]
kv = dict(a.split("=", 1) for a in sys.argv[4:])
D = kv.get("dir", "se")
os.makedirs(S + "/quadros", exist_ok=True)
LUZ = np.array([-0.45, 0.60, 0.66]); LUZ /= np.linalg.norm(LUZ)
PIV = (256, 368)
CLARO, ESCURO, TINTA = (176, 176, 172), (96, 96, 100), (34, 34, 40)

def cinza(nor, toon):
    n = np.asarray(Image.open(nor).convert("RGBA")).astype(np.float32)
    a = np.asarray(Image.open(toon).convert("RGBA"))[..., 3].astype(np.float32) / 255.0
    nv = n[..., :3] / 255.0 * 2 - 1
    nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-4)
    d = np.clip((nv * LUZ).sum(2), 0, 1)
    luz = (d >= 0.50)
    rgb = np.where(luz[..., None], np.array(CLARO, np.float32), np.array(ESCURO, np.float32))
    im = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA")
    al = im.split()[3]
    borda = Image.new("RGBA", im.size, TINTA + (255,)); borda.putalpha(al.filter(ImageFilter.MaxFilter(7)))   # ~1,5 px a 512
    borda.alpha_composite(im)
    return borda.resize((512, 512), Image.LANCZOS)

fonte = ImageFont.load_default()
for item in SPEC.split(","):
    anim, n = item.split(":"); n = int(n)
    folha = Image.new("RGB", (1536, 1024), (232, 232, 228))
    rel = []
    for k in range(n):
        base = f"{R}/{anim}_{D}_{k:02d}"
        im = cinza(base + "_nor.png", base + "_toon.png")
        im.save(f"{S}/quadros/{anim}_{D}_{k:02d}.png")
        cel = Image.new("RGBA", (512, 512), (232, 232, 228, 255)); cel.alpha_composite(im)
        c = ImageDraw.Draw(cel)
        c.line([(0, PIV[1]), (512, PIV[1])], fill=(120, 160, 220, 255), width=1)
        c.line([(PIV[0] - 8, PIV[1]), (PIV[0] + 8, PIV[1])], fill=(0, 90, 255, 255), width=1)
        c.line([(PIV[0], PIV[1] - 8), (PIV[0], PIV[1] + 8)], fill=(0, 90, 255, 255), width=1)
        c.text((6, 4), f"{anim} {D} q{k}", fill=(30, 30, 30, 255), font=fonte)
        folha.paste(cel.convert("RGB"), ((k % 3) * 512, (k // 3) * 512))
        al = np.asarray(im)[..., 3] > 20
        ys, xs = np.nonzero(al)
        rel.append((k, int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())))
    folha.save(f"{S}/folha_{anim}_{D}.png")
    with open(f"{S}/limites_{anim}_{D}.txt", "w") as f:
        for k, x0, x1, y0, y1 in rel: f.write(f"q{k} x={x0}..{x1} y={y0}..{y1}\n")
    print("GUIA_OK", anim, n, "quadros; margem minima de borda:", min(min(r[1], 511 - r[2], r[3], 511 - r[4]) for r in rel))
