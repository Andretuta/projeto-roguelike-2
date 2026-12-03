#!/usr/bin/env python3
"""comparacao_e5.py - rodada 6, etapa 5 ([2] Artista Técnico, 01/12/2026): GIFs lado a lado, etapa 4 x etapa 5,
no tempo do jogo (grade de 20 ms) e 4x lento, tamanho do jogo (1:1), frente em cima e costas embaixo, com o
impulso de 0,4 U por golpe. Todas as versões têm 12/12/16 quadros e as fases [3,4,5]/[3,4,5]/[4,4,8].

  python -I comparacao_e5.py --saida <pasta gifs> --e4 <tiras etapa4> --a5a <tiras 5a> --a5b <tiras 5b> --a3e5 <tiras a3 e5>
"""
import argparse
import os

from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
for x in ("--saida", "--e4", "--a5a", "--a5b", "--a3e5"):
    ap.add_argument(x, required=True)
a = ap.parse_args()
os.makedirs(a.saida, exist_ok=True)
AX, AY = 45.2548, 22.6274
FUNDO, TINTA, CIANO = (22, 32, 58, 255), (244, 234, 213, 255), (63, 224, 232, 255)
G = {"ataque1": ([3, 4, 5], 0.07, 0.08, 0.15), "ataque2": ([3, 4, 5], 0.07, 0.08, 0.15),
     "ataque3": ([4, 4, 8], 0.14, 0.10, 0.31)}
N = {"ataque1": 12, "ataque2": 12, "ataque3": 16}
PASSO = 0.02


def quadros(pasta, anim, d):
    im = Image.open(os.path.join(pasta, f"char_heroi_{anim}_{d}_256.png")).convert("RGBA")
    cols = im.width // 256
    return [im.crop(((k % cols) * 256, (k // cols) * 256, (k % cols + 1) * 256, (k // cols + 1) * 256)) for k in range(N[anim])]


def tempos(fases, wind, act, rec):
    out = []
    for n, dur, t0 in ((fases[0], wind, 0.0), (fases[1], act, wind), (fases[2], rec, wind + act)):
        out += [t0 + dur * i / n for i in range(n)]
    return out


def mostrado(an, t):
    k = 0
    for i, ti in enumerate(tempos(*G[an])):
        if t + 1e-9 >= ti:
            k = i
    return k


def avanco(an, d, t):
    _, w, ac, _ = G[an]
    u = 0.4 * min(t / (w + ac), 1.0)
    gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


def gif(nome, golpes, versoes, titulo):
    """versoes: [(rótulo, {anim: pasta})]."""
    q = [{(an, d): quadros(p[an], an, d) for an in golpes for d in ("se", "ne")} for _, p in versoes]
    CW, CH, TOP = 360, 300, 36
    frames, durs = [], []
    for ia, an in enumerate(golpes):
        tot = sum(G[an][1:])
        for i in range(int(round(tot / PASSO))):
            t = i * PASSO
            k = mostrado(an, t)
            f_ = G[an][0]
            ativo = f_[0] <= k < f_[0] + f_[1]
            bg = Image.new("RGBA", (CW * len(versoes), TOP + 2 * CH), FUNDO)
            dr = ImageDraw.Draw(bg)
            dr.text((10, 10), f"{titulo}   {an} q{k}  t={int(round(t * 1000))} ms" + ("  ATIVO" if ativo else ""), fill=CIANO if ativo else TINTA)
            for r, d in enumerate(("se", "ne")):
                for c, (rot, _) in enumerate(versoes):
                    ax_, ay_ = avanco(an, d, t)
                    x0, y0 = c * CW, TOP + r * CH
                    chao = y0 + 250 + (20 if d == "ne" else -10)
                    px = x0 + 90 - 128 + ia * 18.1 + ax_
                    py = chao - 224 + ia * (9.05 if d == "se" else -9.05) + ay_
                    dr.line([(x0 + 8, chao), (x0 + CW - 8, chao)], fill=(70, 96, 145, 200))
                    bg.alpha_composite(q[c][(an, d)][k], (int(round(px)), int(round(py))))
                    dr.text((x0 + 10, y0 + 4), f"{rot}  {'frente se' if d == 'se' else 'costas ne'}", fill=TINTA if c == 0 else CIANO)
                    if c:
                        dr.line([(x0, y0), (x0, y0 + CH)], fill=(90, 110, 150, 255))
            frames.append(bg)
            durs.append(int(PASSO * 1000))
    durs[-1] += 600
    fr = [f.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT) for f in frames]
    for suf, k in (("", 1), ("_lento4x", 4)):
        p = os.path.join(a.saida, f"{nome}{suf}.gif")
        fr[0].save(p, save_all=True, append_images=fr[1:], duration=[x * k for x in durs], loop=0, optimize=True)
        print("GIF_E5_OK", p, len(fr), "quadros")


E4 = {an: a.e4 for an in G}
gif("ataque1_e4_x_5a_x_5b", ["ataque1"],
    [("etapa 4", E4), ("5a: meio caminho", {"ataque1": a.a5a}), ("5b: menos armada", {"ataque1": a.a5b})],
    "ataque1, preparo")
gif("ataque3_e4_x_e5", ["ataque3"], [("etapa 4", E4), ("etapa 5: corpo 25° para o outro lado (só se)", {"ataque3": a.a3e5})],
    "ataque3")
gif("combo_e4_x_e5", ["ataque1", "ataque2", "ataque3"],
    [("etapa 4", E4), ("etapa 5 (5b + ataque3 novo)", {"ataque1": a.a5b, "ataque2": a.e4, "ataque3": a.a3e5})], "combo")
