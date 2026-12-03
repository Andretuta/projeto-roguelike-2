#!/usr/bin/env python3
"""folhas_r6.py - provas da etapa 1 da rodada 6 (ataque1):
  1. gifs/ataque1_5b_x_6.gif: 5b contra 6, frente e costas, no tempo do jogo (0,07/0,08/0,15 s),
     com o impulso do golpe aplicado (o quadro anda o lunge como no jogo: o pé de apoio tem de ficar parado);
  2. folha_ataque1_r6.png: todos os quadros, 5b em cima e 6 embaixo, linha do chão e régua do pé;
  3. fotos_acerto_r6.png: as fotos do jogo no 1º quadro ativo (o acerto), 5b x 6, frente e costas, recorte 2x.

  python -I folhas_r6.py --driver opengl3
"""
import argparse
import json
import os

from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R6 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada6-golpes")
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b")
ap = argparse.ArgumentParser()
ap.add_argument("--driver", default="opengl3")
ap.add_argument("--modo", default="perto", choices=("perto", "jogo"))
ap.add_argument("--grade6", default=r"E:\TIMERUSH-rascunhos-at\r6\pos\tiras_grade")
a = ap.parse_args()

MS = [35, 35, 40, 40, 38, 37, 38, 37]  # phases [2,2,4] em 0,07 / 0,08 / 0,15 s
LBL = ["PREP 1/2", "PREP 2/2", "ATIVO 1/2 (acerto)", "ATIVO 2/2", "REC 1/4", "REC 2/4", "REC 3/4", "REC 4/4"]
AX, AY = 45.2548, 22.6274
LUNGE_U, LUNGE_T = 0.4, 0.15
T = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]


def quadros(caminho, n=8):
    im = Image.open(caminho).convert("RGBA")
    return [im.crop((k * 256, 0, (k + 1) * 256, 256)) for k in range(n)]


def avanco_px(lado, t):
    u = LUNGE_U * min(t / LUNGE_T, 1.0)
    gx, gy = (u, 0.0) if lado == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


Q = {
    ("5b", d): quadros(os.path.join(R5B, "tiras_grade", f"char_heroi_ataque1_{d}_256.png")) for d in ("se", "ne")
}
Q.update({("6", d): quadros(os.path.join(a.grade6, f"char_heroi_ataque1_{d}_256.png")) for d in ("se", "ne")})
os.makedirs(os.path.join(R6, "gifs"), exist_ok=True)

# ---------- 1. GIF lado a lado, com o impulso ----------
CW, CH, TOP = 300, 270, 40
frames, durs = [], []
for k in range(8):
    bg = Image.new("RGBA", (CW * 4, CH + TOP + 22), (22, 32, 58, 255))
    dr = ImageDraw.Draw(bg)
    dr.rectangle([(0, 0), (CW * 4, TOP - 4)], fill=(14, 20, 38, 255))
    dr.text((10, 12), f"ataque1  q{k}  {LBL[k]}   (tempo do jogo; o quadro anda o impulso de 0,4 U como no jogo)",
            fill=(244, 234, 213, 255))
    for i, (v, d) in enumerate((("5b", "se"), ("6", "se"), ("5b", "ne"), ("6", "ne"))):
        x0 = i * CW
        ax_, ay_ = avanco_px(d, T[k])
        px, py = x0 + 60 - 128 + ax_, TOP + 236 - 224 + ay_
        if d == "ne":
            py += 18
        gy = TOP + 236 + (18 if d == "ne" else 0)
        dr.line([(x0 + 8, gy), (x0 + CW - 8, gy)], fill=(70, 96, 145, 200), width=1)
        bg.alpha_composite(Q[(v, d)][k], (int(round(px + 30)), int(round(py))))
        dr.text((x0 + 10, CH + TOP), f"{'5b (antes)' if v == '5b' else 'R6 (UAL2 transferido)'}  {'frente se' if d == 'se' else 'costas ne'}",
                fill=(160, 185, 220, 255) if v == "5b" else (63, 224, 232, 255))
        if i == 1:
            dr.line([(2 * CW - 1, TOP), (2 * CW - 1, CH + TOP + 22)], fill=(90, 110, 150, 255), width=2)
    if "ATIVO" in LBL[k]:
        dr.rectangle([(1, TOP - 2), (CW * 4 - 2, CH + TOP + 20)], outline=(63, 224, 232, 255), width=2)
    frames.append(bg.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT))
    durs.append(MS[k] + (500 if k == 7 else 0))
gif = os.path.join(R6, "gifs", "ataque1_5b_x_6.gif")
frames[0].save(gif, save_all=True, append_images=frames[1:], duration=durs, loop=0, optimize=True)
# a mesma coisa 4x mais lenta, para ver quadro a quadro
gif_l = os.path.join(R6, "gifs", "ataque1_5b_x_6_lento4x.gif")
frames[0].save(gif_l, save_all=True, append_images=frames[1:], duration=[d * 4 for d in durs], loop=0, optimize=True)

# ---------- 2. folha de quadros ----------
cell = 190
W = 110 + 8 * cell
linhas = [("5b", "se"), ("6", "se"), ("5b", "ne"), ("6", "ne")]
H = 36 + len(linhas) * cell
fo = Image.new("RGBA", (W, H), (22, 32, 58, 255))
dr = ImageDraw.Draw(fo)
dr.text((10, 10), "ataque1: 5b (pose montada a mão) x R6 (Sword_Regular_A do UAL2 transferido para o esqueleto Tripo, "
        "pés por IK, espada filha da mão)", fill=(244, 234, 213, 255))
for r, (v, d) in enumerate(linhas):
    y0 = 36 + r * cell
    dr.text((8, y0 + cell // 2 - 6), f"{v} {d}", fill=(63, 224, 232, 255) if v == "6" else (200, 200, 210, 255))
    for k in range(8):
        x0 = 110 + k * cell
        dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 255))
        gy = y0 + int(round(224 * cell / 256))
        dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160))
        fo.alpha_composite(Q[(v, d)][k].resize((cell, cell), Image.LANCZOS), (x0, y0))
        dr.text((x0 + 4, y0 + 4), f"q{k} {LBL[k].split(' (')[0]}", fill=(63, 224, 232, 255) if "ATIVO" in LBL[k] else (235, 225, 195, 255))
folha = os.path.join(R6, "folha_ataque1_r6.png")
fo.convert("RGB").save(folha, optimize=True)

# ---------- 3. fotos no acerto ----------
cr_w, cr_h, z = (440, 330, 1) if a.modo == "perto" else (300, 230, 2)
tiles = []
for d in ("se", "ne"):
    for v in ("r5b", "r6"):
        pasta = os.path.join(R6, f"fotos-{a.modo}-{v}-{a.driver}")
        meta = json.load(open(os.path.join(pasta, "golpe_r6.json"), encoding="utf-8"))
        rec = [x for x in meta["lados"][d] if x["quadro"] == 2][0]
        im = Image.open(os.path.join(pasta, rec["foto"])).convert("RGB")
        sx = im.width / 1920.0  # a tela base do projeto é 1920x1080; a foto sai em 1280x720
        cx, cy = rec["pivo_tela_px"][0] * sx, rec["pivo_tela_px"][1] * sx
        pe = 80 if a.modo == "perto" else 50
        box = (int(cx - cr_w / 2), int(cy - cr_h + pe), int(cx + cr_w / 2), int(cy + pe))
        t = im.crop(box).resize((cr_w * z, cr_h * z), Image.NEAREST)
        ImageDraw.Draw(t).text((8, 8), f"{'5b' if v == 'r5b' else 'R6'}  {'frente se' if d == 'se' else 'costas ne'}  q2 = acerto  ({a.driver})",
                               fill=(255, 240, 200))
        tiles.append(t)
fa = Image.new("RGB", (cr_w * z * 2 + 6, cr_h * z * 2 + 6), (10, 12, 20))
for i, t in enumerate(tiles):
    fa.paste(t, ((i % 2) * (cr_w * z + 6), (i // 2) * (cr_h * z + 6)))
fotos = os.path.join(R6, f"fotos_acerto_{a.modo}_r6_{a.driver}.png")
fa.save(fotos, optimize=True)
print("FOLHAS_R6_OK", gif, gif_l, folha, fotos)
