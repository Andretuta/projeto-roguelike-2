#!/usr/bin/env python3
"""leque_e4.py - rodada 6, etapa 4 ([2] Artista Técnico, 01/12/2026): UM leque preenchido por quadro ativo.
Nos quadros ativos de cada golpe (ataque1/2: q3-q6; ataque3: q4-q7), a área varrida pela lâmina entre o quadro
anterior e o atual vira um leque cheio, POR BAIXO do herói. Sem cópias da lâmina (o rastro de fantasmas foi recusado).
  - forma: a lâmina do quadro anterior gira até a do atual em 12 passos (ângulo e comprimento interpolados em
    volta do punho); o leque começa a 35% da lâmina (perto do punho fica vazio);
  - cor: marfim do corte do jogo (f4ead5), alfa 0,55 na ponta caindo a 0 no começo do leque, borda de fora ciano
    (3fe0e8) a 0,7;
  - o quadro anterior é deslocado pelo impulso do herói entre os dois instantes (o leque fica parado no mundo).
Lê punho_px/ponta_px do diag do render (info_e2.json); desenha a 4x e reduz para 256.

  python -I leque_e4.py --tiras <tiras_grade> --info <info_e2.json> --saida <pasta das tiras com leque>
"""
import argparse
import json
import math
import os

from PIL import Image, ImageDraw, ImageFilter

ap = argparse.ArgumentParser()
ap.add_argument("--tiras", required=True)
ap.add_argument("--info", required=True)
ap.add_argument("--saida", required=True)
ap.add_argument("--alfa", type=float, default=0.55)
ap.add_argument("--inicio", type=float, default=0.35)
a = ap.parse_args()
os.makedirs(a.saida, exist_ok=True)
AX, AY = 45.2548, 22.6274
SS = 4
GOLPE = {"ataque1": ([3, 4, 5], 0.07, 0.08, 0.15), "ataque2": ([3, 4, 5], 0.07, 0.08, 0.15),
         "ataque3": ([4, 4, 8], 0.14, 0.10, 0.31)}
D = json.load(open(a.info, encoding="utf-8"))["e2"]["diag"]


def tempos(fases, wind, act, rec):
    out = []
    for n, dur, t0 in ((fases[0], wind, 0.0), (fases[1], act, wind), (fases[2], rec, wind + act)):
        out += [t0 + dur * i / n for i in range(n)]
    return out


def avanco(spec, d, t):
    _, w, ac, _ = spec
    u = 0.4 * min(t / (w + ac), 1.0)
    gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


def leque(p0, t0, p1, t1):
    """Imagem RGBA 256 com o leque entre a lâmina p0 (punho, ponta) e p1."""
    big = Image.new("RGBA", (256 * SS, 256 * SS), (0, 0, 0, 0))
    a0 = math.atan2(t0[1] - p0[1], t0[0] - p0[0])
    a1 = math.atan2(t1[1] - p1[1], t1[0] - p1[0])
    da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
    l0, l1 = math.dist(p0, t0), math.dist(p1, t1)
    n = 12
    camadas = 16
    for c in range(camadas):  # de dentro (transparente) para fora (forte)
        f_in = a.inicio + (1 - a.inicio) * c / camadas
        f_out = a.inicio + (1 - a.inicio) * (c + 1) / camadas
        alfa = a.alfa * ((c + 1) / camadas) ** 1.5
        pts_in, pts_out = [], []
        for i in range(n + 1):
            s = i / n
            pp = (p0[0] + (p1[0] - p0[0]) * s, p0[1] + (p1[1] - p0[1]) * s)
            an = a0 + da * s
            ln = l0 + (l1 - l0) * s
            pts_in.append(((pp[0] + math.cos(an) * ln * f_in) * SS, (pp[1] + math.sin(an) * ln * f_in) * SS))
            pts_out.append(((pp[0] + math.cos(an) * ln * f_out) * SS, (pp[1] + math.sin(an) * ln * f_out) * SS))
        cam = Image.new("RGBA", big.size, (0, 0, 0, 0))
        ImageDraw.Draw(cam).polygon(pts_out + pts_in[::-1], fill=(244, 234, 213, int(255 * alfa)))
        big.alpha_composite(cam)
    # borda de fora ciano
    pts = []
    for i in range(n + 1):
        s = i / n
        pp = (p0[0] + (p1[0] - p0[0]) * s, p0[1] + (p1[1] - p0[1]) * s)
        an = a0 + da * s
        ln = l0 + (l1 - l0) * s
        pts.append(((pp[0] + math.cos(an) * ln) * SS, (pp[1] + math.sin(an) * ln) * SS))
    ImageDraw.Draw(big).line(pts, fill=(63, 224, 232, int(255 * 0.7)), width=2 * SS)
    big = big.filter(ImageFilter.GaussianBlur(SS * 0.6))
    return big.resize((256, 256), Image.LANCZOS)


for an, spec in GOLPE.items():
    ts = tempos(*spec)
    f_ = spec[0]
    ativos = range(f_[0], f_[0] + f_[1])
    for d in ("se", "ne"):
        L = {x["k"]: x for x in D[an] if x["_dir"] == d}
        tira = Image.open(os.path.join(a.tiras, f"char_heroi_{an}_{d}_256.png")).convert("RGBA")
        cols = tira.width // 256
        out = tira.copy()
        for k in ativos:
            ax0, ay0 = avanco(spec, d, ts[k - 1])
            ax1, ay1 = avanco(spec, d, ts[k])
            dx, dy = ax0 - ax1, ay0 - ay1
            p0 = (L[k - 1]["punho_px"][0] + dx, L[k - 1]["punho_px"][1] + dy)
            t0 = (L[k - 1]["ponta_px"][0] + dx, L[k - 1]["ponta_px"][1] + dy)
            lq = leque(p0, t0, tuple(L[k]["punho_px"]), tuple(L[k]["ponta_px"]))
            x0, y0 = (k % cols) * 256, (k // cols) * 256
            q = tira.crop((x0, y0, x0 + 256, y0 + 256))
            lq.alpha_composite(q)
            out.paste(lq, (x0, y0))
        out.save(os.path.join(a.saida, f"char_heroi_{an}_{d}_256.png"))
        print("LEQUE_E4_OK", an, d, list(ativos))
