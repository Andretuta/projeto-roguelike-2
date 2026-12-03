# guia_cinza.py - folha-guia de POSE do heroi 3D em cinza liso (sem textura), para o 2D desenhar por cima.
# uso: python -I guia_cinza.py <pasta_render4x> <saida> <anim> <dirs> <n_quadros>
# Le os passes nor (normais no espaco da camera) e toon (so o alfa) do render_g5i.py (4x, 1024 px) e gera:
#   <saida>/quadros/<anim>_<vista>_NN.png  = 256x256 RGBA, cinza liso lambert, SEM marcas (pivo em [128,224], igual ao render do jogo)
#   <saida>/folha_<anim>.png               = folha com marcas: cruz do pivo, linha do chao (y=224), anel vermelho no pe de apoio
# Pe de apoio = ponto mais baixo da silhueta (faixa de 5 px do fundo); heuristica pela imagem, nao pelo osso.
import sys, os, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R, S, ANIM, DIRS, N = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].split(","), int(sys.argv[5])
os.makedirs(S + "/quadros", exist_ok=True)
LUZ = np.array([-0.45, 0.60, 0.66]); LUZ /= np.linalg.norm(LUZ)
PIV = (128, 224)

def cinza(nor_path, toon_path):
    n = np.asarray(Image.open(nor_path).convert("RGBA")).astype(np.float32)
    a = np.asarray(Image.open(toon_path).convert("RGBA"))[..., 3].astype(np.float32) / 255.0
    nv = n[..., :3] / 255.0 * 2 - 1
    nv /= np.maximum(np.linalg.norm(nv, axis=2, keepdims=True), 1e-4)
    d = np.clip((nv * LUZ).sum(2), 0, 1)
    g = 62 + 160 * (0.25 + 0.75 * d)           # cinza 62..222
    g = np.clip(g, 0, 255)
    rgb = np.stack([g, g, g], 2)
    big = np.dstack([rgb, a * 255]).astype(np.uint8)
    im = Image.fromarray(big, "RGBA")
    # contorno cinza escuro de 1 px (a 256) para a silhueta ler bem sobre fundo claro
    al = im.split()[3]
    grow = al.filter(ImageFilter.MaxFilter(5))
    borda = Image.new("RGBA", im.size, (38, 38, 42, 255)); borda.putalpha(grow)
    borda.alpha_composite(im)
    return borda.resize((256, 256), Image.LANCZOS)

def pe_apoio(im):
    al = im.split()[3].point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MinFilter(7))   # abre: tira a lamina (fina) e fica a bota
    a = np.asarray(al) > 128
    ys, xs = np.nonzero(a)
    if len(ys) == 0: return None
    y0 = ys.max(); m = ys >= y0 - 4
    return (int(round(xs[m].mean())), int(y0) + 3)

fonte = ImageFont.load_default()
CEL = 256
folha = Image.new("RGB", (CEL * N, (CEL + 14) * len(DIRS)), (232, 232, 228))
dr = ImageDraw.Draw(folha)
rel = []
for r, d in enumerate(DIRS):
    for k in range(N):
        base = f"{R}/{ANIM}_{d}_{k:02d}"
        im = cinza(base + "_nor.png", base + "_toon.png")
        im.save(f"{S}/quadros/{ANIM}_{d}_{k:02d}.png")
        x0, y0 = k * CEL, r * (CEL + 14)
        cel = Image.new("RGBA", (CEL, CEL), (232, 232, 228, 255)); cel.alpha_composite(im)
        c = ImageDraw.Draw(cel)
        c.line([(0, PIV[1]), (CEL, PIV[1])], fill=(120, 160, 220, 255), width=1)       # linha do chao
        c.line([(PIV[0] - 6, PIV[1]), (PIV[0] + 6, PIV[1])], fill=(0, 90, 255, 255), width=1)   # cruz do pivo
        c.line([(PIV[0], PIV[1] - 6), (PIV[0], PIV[1] + 6)], fill=(0, 90, 255, 255), width=1)
        p = pe_apoio(im)
        if p:
            c.ellipse([p[0] - 7, p[1] - 4, p[0] + 7, p[1] + 4], outline=(230, 30, 30, 255), width=2)
            rel.append((d, k, p))
        c.text((4, 2), f"{d} q{k}", fill=(30, 30, 30, 255), font=fonte)
        folha.paste(cel.convert("RGB"), (x0, y0 + 14))
    dr.text((4, r * (CEL + 14) + 1), f"vista {d}  |  azul = pivo [128,224] e chao  |  vermelho = pe de apoio (ponto mais baixo sem a lamina)", fill=(20, 20, 20), font=fonte)
folha.save(f"{S}/folha_{ANIM}.png")
with open(f"{S}/pe_apoio_{ANIM}.txt", "w") as f:
    for d, k, p in rel: f.write(f"{d} q{k} apoio_px={p[0]},{p[1]}\n")
print("GUIA_OK", len(rel), "quadros")
