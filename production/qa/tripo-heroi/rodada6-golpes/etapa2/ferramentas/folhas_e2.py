#!/usr/bin/env python3
"""folhas_e2.py - provas da etapa 2 da rodada 6 ([2] Artista Técnico):
  1. gifs/<anim>_5b_x_e2.gif: antes (5b oficial) x depois (etapa 2), frente em cima e costas embaixo, no
     tempo do jogo; nos golpes o quadro anda o impulso de 0,4 U como no jogo (o pé de trás tem de ficar parado);
  2. gifs/combo_a1_a2_a3.gif (+ _lento4x): ataque1 -> ataque2 -> ataque3 encadeados, com o impulso somado;
  3. gifs/esquiva_5b_x_atual_x_kaykit.gif: as duas esquivas lado a lado (e a 5b);
  4. gifs/golpeado_hit_a_previa.gif + tira: Hit_A em 6 quadros (fora do atlas);
  5. folha_e2_<se|ne>.png: todos os quadros do atlas novo.

  python -I folhas_e2.py --novo <tiras_grade novas> --extra <tiras_grade extras> --saida <etapa2>
"""
import argparse
import os

from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b", "tiras_grade")
ap = argparse.ArgumentParser()
ap.add_argument("--novo", required=True)
ap.add_argument("--extra", required=True)
ap.add_argument("--saida", required=True)
a = ap.parse_args()
G = os.path.join(a.saida, "gifs")
os.makedirs(G, exist_ok=True)
AX, AY = 45.2548, 22.6274
FUNDO, TINTA, CIANO = (22, 32, 58, 255), (244, 234, 213, 255), (63, 224, 232, 255)
N = {"idle": 12, "corrida": 10, "ataque1": 8, "ataque2": 8, "ataque3": 14, "esquiva": 6, "morte": 20,
     "esquivak": 6, "golpeado": 6}


def quadros(pasta, anim, d):
    im = Image.open(os.path.join(pasta, f"char_heroi_{anim}_{d}_256.png")).convert("RGBA")
    cols = im.width // 256
    return [im.crop(((k % cols) * 256, (k // cols) * 256, (k % cols + 1) * 256, (k // cols + 1) * 256)) for k in range(N[anim])]


def tempos_golpe(fases, wind, act, rec):
    out = []
    for n, dur, t0 in ((fases[0], wind, 0.0), (fases[1], act, wind), (fases[2], rec, wind + act)):
        out += [t0 + dur * i / n for i in range(n)]
    tot = wind + act + rec
    ms = [int(round(((out[i + 1] if i + 1 < len(out) else tot) - out[i]) * 1000)) for i in range(len(out))]
    return out, ms


GOLPE = {"ataque1": ([2, 2, 4], 0.07, 0.08, 0.15), "ataque2": ([2, 2, 4], 0.07, 0.08, 0.15),
         "ataque3": ([4, 3, 7], 0.14, 0.10, 0.31)}


def tempo_anim(anim):
    if anim in GOLPE:
        return tempos_golpe(*GOLPE[anim])
    if anim == "idle":
        return [k / 12.0 for k in range(12)], [83] * 12
    if anim == "corrida":
        return [k / 20.0 for k in range(10)], [50] * 10
    if anim in ("esquiva", "esquivak"):
        return [0.22 * k / 6 for k in range(6)], [37, 37, 36, 37, 37, 36]
    if anim == "morte":
        return [0.8 * k / 20 for k in range(20)], [40] * 20
    return [0.3 * k / 6 for k in range(6)], [50] * 6


def avanco_px(anim, d, t):
    if anim not in GOLPE:
        return 0.0, 0.0
    _, w, ac, _ = GOLPE[anim]
    u = 0.4 * min(t / (w + ac), 1.0)
    gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


def salva_gif(frames, durs, path, lento=False):
    fr = [f.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT) for f in frames]
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=[d * (4 if lento else 1) for d in durs],
               loop=0, optimize=True)


def gif_colunas(anim_por_col, rotulos, path, titulo, extra_ms_fim=500):
    """Colunas = versões; linhas = se, ne. anim_por_col: [(pasta, anim)]."""
    CW, CH, TOP, LH = 300, 270, 36, 20
    n = N[anim_por_col[0][1]]
    ts, ms = tempo_anim(anim_por_col[0][1])
    qs = {(i, d): quadros(p, an, d) for i, (p, an) in enumerate(anim_por_col) for d in ("se", "ne")}
    frames, durs = [], []
    for k in range(n):
        bg = Image.new("RGBA", (CW * len(anim_por_col), TOP + 2 * (CH + LH)), FUNDO)
        dr = ImageDraw.Draw(bg)
        dr.text((10, 10), f"{titulo}  q{k + 1}/{n}", fill=TINTA)
        for r, d in enumerate(("se", "ne")):
            y_l = TOP + r * (CH + LH)
            for i, (p, an) in enumerate(anim_por_col):
                x0 = i * CW
                ax_, ay_ = avanco_px(an, d, ts[k])
                off = 18 if d == "ne" else 0
                px, py = x0 + 150 - 128 + ax_ - (20 if an in GOLPE else 0), y_l + 236 - 224 + ay_ + off
                gy = y_l + 236 + off
                dr.line([(x0 + 8, gy), (x0 + CW - 8, gy)], fill=(70, 96, 145, 200), width=1)
                bg.alpha_composite(qs[(i, d)][k], (int(round(px)), int(round(py))))
                dr.text((x0 + 10, y_l + CH), f"{rotulos[i]}  {'frente se' if d == 'se' else 'costas ne'}", fill=CIANO if i else TINTA)
                if i:
                    dr.line([(x0, y_l), (x0, y_l + CH + LH)], fill=(90, 110, 150, 255), width=1)
        frames.append(bg)
        durs.append(ms[k] + (extra_ms_fim if k == n - 1 else 0))
    salva_gif(frames, durs, path)
    return path


saidas = []
for anim in ("idle", "corrida", "ataque1", "ataque2", "ataque3", "esquiva", "morte"):
    saidas.append(gif_colunas([(R5B, anim), (a.novo, anim)], ["5b (oficial hoje)", "etapa 2"],
                              os.path.join(G, f"{anim}_5b_x_e2.gif"), f"{anim}: antes x depois (tempo do jogo)"))
saidas.append(gif_colunas([(R5B, "esquiva"), (a.novo, "esquiva"), (a.extra, "esquivak")],
                          ["5b (oficial hoje)", "atual + espada no punho", "KayKit Dodge_Forward"],
                          os.path.join(G, "esquiva_5b_x_atual_x_kaykit.gif"), "esquiva 0,22 s"))
saidas.append(gif_colunas([(a.extra, "golpeado")], ["Hit_A (prévia)"], os.path.join(G, "golpeado_hit_a_previa.gif"),
                          "golpeado (Hit_A, 6 quadros, fora do atlas)"))

# ---------- combo encadeado ----------
CW, CH, TOP = 420, 300, 36
frames, durs = [], []
q = {(an, d): quadros(a.novo, an, d) for an in GOLPE for d in ("se", "ne")}
q5 = {(an, d): quadros(R5B, an, d) for an in GOLPE for d in ("se", "ne")}
avanco_acum = 0.0
for ia, an in enumerate(("ataque1", "ataque2", "ataque3")):
    ts, ms = tempos_golpe(*GOLPE[an])
    for k in range(len(ts)):
        bg = Image.new("RGBA", (CW * 2, TOP + 2 * CH), FUNDO)
        dr = ImageDraw.Draw(bg)
        dr.text((10, 10), f"combo  {an} q{k}   (o herói anda 0,4 U por golpe; o de trás fica preso)", fill=TINTA)
        for r, d in enumerate(("se", "ne")):
            for c, (qq, rot) in enumerate(((q5, "5b (oficial hoje)"), (q, "etapa 2"))):
                ax_, ay_ = avanco_px(an, d, ts[k])
                base_x = ia * (18.1 if d == "se" else 18.1)
                base_y = ia * (9.05 if d == "se" else -9.05)
                x0, y0 = c * CW, TOP + r * CH
                px = x0 + 110 - 128 + base_x + ax_
                py = y0 + 250 - 224 + base_y + ay_ + (20 if d == "ne" else -10)
                dr.line([(x0 + 8, y0 + 250 + (20 if d == "ne" else -10)), (x0 + CW - 8, y0 + 250 + (20 if d == "ne" else -10))],
                        fill=(70, 96, 145, 200))
                bg.alpha_composite(qq[(an, d)][k], (int(round(px)), int(round(py))))
                dr.text((x0 + 10, y0 + 4), f"{rot}  {'frente se' if d == 'se' else 'costas ne'}", fill=CIANO if c else TINTA)
                if c:
                    dr.line([(x0, y0), (x0, y0 + CH)], fill=(90, 110, 150, 255))
        frames.append(bg)
        durs.append(ms[k])
    durs[-1] += 60  # a janela do combo: o próximo pedido entra logo
durs[-1] += 600
salva_gif(frames, durs, os.path.join(G, "combo_a1_a2_a3.gif"))
salva_gif(frames, durs, os.path.join(G, "combo_a1_a2_a3_lento4x.gif"), lento=True)
saidas += [os.path.join(G, "combo_a1_a2_a3.gif"), os.path.join(G, "combo_a1_a2_a3_lento4x.gif")]

# ---------- folhas de quadros ----------
cell = 150
for d in ("se", "ne"):
    lin = [("idle", a.novo), ("corrida", a.novo), ("ataque1", a.novo), ("ataque2", a.novo), ("ataque3", a.novo),
           ("esquiva", a.novo), ("esquivak", a.extra), ("golpeado", a.extra), ("morte", a.novo)]
    W, H = 110 + 20 * cell, 30 + len(lin) * cell
    fo = Image.new("RGBA", (W, H), FUNDO)
    dr = ImageDraw.Draw(fo)
    dr.text((10, 8), f"etapa 2, {'frente se' if d == 'se' else 'costas ne'}: todos os quadros (esquivak e golpeado são prévias, fora do atlas)",
            fill=TINTA)
    for r, (an, pasta) in enumerate(lin):
        y0 = 30 + r * cell
        dr.text((6, y0 + cell // 2 - 6), an, fill=CIANO if an in ("esquivak", "golpeado") else TINTA)
        ativos = set()
        if an in GOLPE:
            f_ = GOLPE[an][0]
            ativos = set(range(f_[0], f_[0] + f_[1]))
        for k, im in enumerate(quadros(pasta, an, d)):
            x0 = 110 + k * cell
            dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 255))
            gy = y0 + int(round(224 * cell / 256))
            dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160))
            fo.alpha_composite(im.resize((cell, cell), Image.LANCZOS), (x0, y0))
            dr.text((x0 + 3, y0 + 3), f"q{k}" + (" ATIVO" if k in ativos else ""), fill=CIANO if k in ativos else TINTA)
    p = os.path.join(a.saida, f"folha_e2_{d}.png")
    fo.convert("RGB").save(p, optimize=True)
    saidas.append(p)
# tira do golpeado
for d in ("se", "ne"):
    fr = quadros(a.extra, "golpeado", d)
    t = Image.new("RGBA", (256 * 6, 256), (0, 0, 0, 0))
    for k, im in enumerate(fr):
        t.alpha_composite(im, (256 * k, 0))
    p = os.path.join(a.saida, "previas", f"char_heroi_golpeado_{d}_256.png")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    t.save(p)
    saidas.append(p)
print("FOLHAS_E2_OK")
for s in saidas:
    print(" ", s)
