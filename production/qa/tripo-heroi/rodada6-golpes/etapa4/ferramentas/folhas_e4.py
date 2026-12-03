#!/usr/bin/env python3
"""folhas_e4.py - provas da etapa 4 da rodada 6 ([2] Artista Técnico, 01/12/2026):
  1. gifs/combo_hoje_x_e4.gif (+ _lento4x): ataque1 -> ataque2 -> ataque3 encadeados, oficial de hoje x etapa 4
     (golpes do Mixamo), frente em cima e costas embaixo, tamanho do jogo (1:1), com o impulso de 0,4 U por golpe;
  2. gifs/<golpe>_hoje_x_e4.gif: cada golpe sozinho, no tempo do jogo;
  3. folha_e4_<se|ne>.png: todos os quadros do atlas novo (ativos marcados).

  python -I folhas_e4.py --hoje <tiras_grade do oficial> --novo <tiras_grade e4> --saida <etapa4>
"""
import argparse
import os

from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("--hoje", required=True)
ap.add_argument("--novo", required=True)
ap.add_argument("--saida", required=True)
ap.add_argument("--rotulo-novo", default="etapa 4 (Mixamo)")
ap.add_argument("--sufixo", default="")
a = ap.parse_args()
G = os.path.join(a.saida, "gifs")
os.makedirs(G, exist_ok=True)
AX, AY = 45.2548, 22.6274
FUNDO, TINTA, CIANO = (22, 32, 58, 255), (244, 234, 213, 255), (63, 224, 232, 255)
N_HOJE = {"idle": 12, "corrida": 10, "ataque1": 8, "ataque2": 8, "ataque3": 14, "esquiva": 6, "morte": 20}
N_E4 = dict(N_HOJE, ataque1=12, ataque2=12, ataque3=16)
G_HOJE = {"ataque1": ([2, 2, 4], 0.07, 0.08, 0.15), "ataque2": ([2, 2, 4], 0.07, 0.08, 0.15),
          "ataque3": ([4, 3, 7], 0.14, 0.10, 0.31)}
G_E4 = {"ataque1": ([3, 4, 5], 0.07, 0.08, 0.15), "ataque2": ([3, 4, 5], 0.07, 0.08, 0.15),
        "ataque3": ([4, 4, 8], 0.14, 0.10, 0.31)}


def quadros(pasta, anim, d, n):
    im = Image.open(os.path.join(pasta, f"char_heroi_{anim}_{d}_256.png")).convert("RGBA")
    cols = im.width // 256
    return [im.crop(((k % cols) * 256, (k // cols) * 256, (k % cols + 1) * 256, (k // cols + 1) * 256)) for k in range(n)]


def tempos(fases, wind, act, rec):
    out = []
    for n, dur, t0 in ((fases[0], wind, 0.0), (fases[1], act, wind), (fases[2], rec, wind + act)):
        out += [t0 + dur * i / n for i in range(n)]
    return out


def mostrado(spec, t):
    """Quadro que o play_phases mostra no instante t (cada fase reparte os quadros por igual no seu tempo)."""
    ts = tempos(*spec)
    k = 0
    for i, ti in enumerate(ts):
        if t + 1e-9 >= ti:
            k = i
    return k


def avanco_px(spec, d, t):
    _, w, ac, _ = spec
    u = 0.4 * min(t / (w + ac), 1.0)
    gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


def salva_gif(frames, durs, path, lento=False):
    fr = [f.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT) for f in frames]
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=[d * (4 if lento else 1) for d in durs],
               loop=0, optimize=True)


PASSO = 0.02  # GIF: 20 ms é o menor tempo que os navegadores respeitam (abaixo disso viram 100 ms)


def linha_do_tempo(golpes, specs):
    """Grade fixa de 20 ms; em cada instante cada versão mostra o quadro que o play_phases mostraria."""
    marcas = []
    base = 0.0
    for an in golpes:
        tot = sum(specs[0][an][1:])
        n = int(round(tot / PASSO))
        for i in range(n):
            marcas.append((an, base, i * PASSO))
        base += tot
    return marcas


def gif_comparado(golpes, path_base, titulo, extra_fim=600):
    q = [{(an, d): quadros(a.hoje, an, d, N_HOJE[an]) for an in golpes for d in ("se", "ne")},
         {(an, d): quadros(a.novo, an, d, N_E4[an]) for an in golpes for d in ("se", "ne")}]
    specs = [G_HOJE, G_E4]
    rot = ["oficial hoje (8/8/14 quadros)", f"{a.rotulo_novo} (12/12/16)"]
    CW, CH, TOP = 400, 300, 36
    marcas = linha_do_tempo(golpes, specs)
    frames, durs = [], []
    for i, (an, base, t) in enumerate(marcas):
        ia = golpes.index(an)
        ms = int(round(PASSO * 1000))
        bg = Image.new("RGBA", (CW * 2, TOP + 2 * CH), FUNDO)
        dr = ImageDraw.Draw(bg)
        dr.text((10, 10), f"{titulo}   {an}  t={int(round(t * 1000))} ms   (1:1; o herói anda 0,4 U por golpe)", fill=TINTA)
        for r, d in enumerate(("se", "ne")):
            for c in range(2):
                k = mostrado(specs[c][an], t)
                ax_, ay_ = avanco_px(specs[c][an], d, t)
                base_x = ia * 18.1
                base_y = ia * (9.05 if d == "se" else -9.05)
                x0, y0 = c * CW, TOP + r * CH
                chao = y0 + 250 + (20 if d == "ne" else -10)
                px = x0 + 110 - 128 + base_x + ax_
                py = chao - 224 + base_y + ay_
                dr.line([(x0 + 8, chao), (x0 + CW - 8, chao)], fill=(70, 96, 145, 200))
                bg.alpha_composite(q[c][(an, d)][k], (int(round(px)), int(round(py))))
                f_ = specs[c][an][0]
                ativo = f_[0] <= k < f_[0] + f_[1]
                dr.text((x0 + 10, y0 + 4), f"{rot[c]}  {'frente se' if d == 'se' else 'costas ne'}  q{k}" + ("  ATIVO" if ativo else ""),
                        fill=CIANO if ativo else TINTA)
                if c:
                    dr.line([(x0, y0), (x0, y0 + CH)], fill=(90, 110, 150, 255))
        frames.append(bg)
        durs.append(ms)
    durs[-1] += extra_fim
    salva_gif(frames, durs, path_base + ".gif")
    salva_gif(frames, durs, path_base + "_lento4x.gif", lento=True)
    return [path_base + ".gif", path_base + "_lento4x.gif"]


saidas = []
saidas += gif_comparado(["ataque1", "ataque2", "ataque3"], os.path.join(G, f"combo_hoje_x_e4{a.sufixo}"), "combo")
for an in ("ataque1", "ataque2", "ataque3"):
    saidas += gif_comparado([an], os.path.join(G, f"{an}_hoje_x_e4{a.sufixo}"), an)

cell = 150
for d in ("se", "ne"):
    lin = ["idle", "corrida", "ataque1", "ataque2", "ataque3", "esquiva", "morte"]
    W, H = 110 + 20 * cell, 30 + len(lin) * cell
    fo = Image.new("RGBA", (W, H), FUNDO)
    dr = ImageDraw.Draw(fo)
    dr.text((10, 8), f"etapa 4, {'frente se' if d == 'se' else 'costas ne'}: todos os quadros do atlas novo (golpes do Mixamo; o resto é o oficial de hoje)",
            fill=TINTA)
    for r, an in enumerate(lin):
        y0 = 30 + r * cell
        dr.text((6, y0 + cell // 2 - 6), an, fill=TINTA)
        ativos = set()
        if an in G_E4:
            f_ = G_E4[an][0]
            ativos = set(range(f_[0], f_[0] + f_[1]))
        for k, im in enumerate(quadros(a.novo, an, d, N_E4[an])):
            x0 = 110 + k * cell
            dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 255))
            gy = y0 + int(round(224 * cell / 256))
            dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160))
            fo.alpha_composite(im.resize((cell, cell), Image.LANCZOS), (x0, y0))
            dr.text((x0 + 3, y0 + 3), f"q{k}" + (" ATIVO" if k in ativos else ""), fill=CIANO if k in ativos else TINTA)
    p = os.path.join(a.saida, f"folha_e4_{d}{a.sufixo}.png")
    fo.convert("RGB").save(p, optimize=True)
    saidas.append(p)
print("FOLHAS_E4_OK")
for s in saidas:
    print(" ", s)
