#!/usr/bin/env python3
"""arco_e3.py - rodada 6, etapa 3, item 0 ([2] Artista Técnico): prova "arco visível" do ataque1.
  1. rastro assado: nos quadros ativos (q3-q6) do ataque1 de 12 quadros, a lâmina dos 2 quadros anteriores
     entra por baixo do quadro atual, a 35% e 15%, puxada 40% para o marfim do corte do jogo (f4ead5) e
     deslocada pelo impulso do herói entre os quadros (o rastro fica parado no mundo, como a lâmina estava);
  2. gifs/ataque1_8_x_12_x_12rastro{,_lento4x}.gif: 8 quadros (etapa 2) x 12 x 12 com rastro, frente e costas,
     no tempo do jogo (0,07 / 0,08 / 0,15 s) e no tamanho do jogo (quadro de 256 px a 1:1);
  3. folha_e3_ataque1.png: os 12 quadros (com e sem rastro) e os 8 da etapa 2, se e ne.

  python -I arco_e3.py --e2 <tiras_grade etapa2> --e3 <tiras_grade etapa3> --esp <render4x do a1 12> \
      --saida <etapa3> --tiras-rastro <pasta de saída das tiras com rastro>
"""
import argparse
import os

import numpy as np
from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("--e2", required=True)
ap.add_argument("--e3", required=True)
ap.add_argument("--esp", required=True)
ap.add_argument("--saida", required=True)
ap.add_argument("--tiras-rastro", required=True)
ap.add_argument("--alfas", default="0.35,0.15")
ap.add_argument("--marfim", type=float, default=0.4)
a = ap.parse_args()
AX, AY = 45.2548, 22.6274
FUNDO, TINTA, CIANO = (22, 32, 58, 255), (244, 234, 213, 255), (63, 224, 232, 255)
MARFIM = np.array([244, 234, 213], np.float32)
ALFAS = [float(x) for x in a.alfas.split(",")]
T12 = [0, 0.07 / 3, 0.14 / 3, 0.07, 0.09, 0.11, 0.13, 0.15, 0.18, 0.21, 0.24, 0.27]
T8 = [0.0, 0.035, 0.07, 0.11, 0.15, 0.1875, 0.225, 0.2625]
ATIVOS12 = range(3, 7)
ATIVOS8 = range(2, 4)


def ms(ts, tot=0.30):
    return [int(round(((ts[i + 1] if i + 1 < len(ts) else tot) - ts[i]) * 1000)) for i in range(len(ts))]


def quadros(path, n):
    im = Image.open(path).convert("RGBA")
    cols = im.width // 256
    return [im.crop(((k % cols) * 256, (k // cols) * 256, (k % cols + 1) * 256, (k // cols + 1) * 256)) for k in range(n)]


def avanco(d, t):
    u = 0.4 * min(t / 0.15, 1.0)
    gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


def lamina_256(d, k):
    """Passada só da espada a 4x -> 256 com alfa pré-multiplicado (sem franja escura)."""
    im = np.asarray(Image.open(os.path.join(a.esp, f"ataque1_{d}_{k:02d}_esp.png")).convert("RGBA"), np.float32) / 255.0
    pm = im.copy()
    pm[..., :3] *= pm[..., 3:4]
    out = np.stack([np.asarray(Image.fromarray(pm[..., c], "F").resize((256, 256), Image.LANCZOS)) for c in range(4)], -1)
    out = np.clip(out, 0.0, 1.0)
    al = out[..., 3:4]
    rgb = np.where(al > 1e-4, out[..., :3] / np.maximum(al, 1e-4), 0.0)
    return np.clip(rgb, 0, 1) * 255.0, al[..., 0]


def com_rastro(qs, d):
    out = []
    for k, q in enumerate(qs):
        if k not in ATIVOS12:
            out.append(q)
            continue
        base = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        for j, alfa in reversed(list(enumerate(ALFAS, start=1))):  # o mais velho por baixo
            rgb, al = lamina_256(d, k - j)
            rgb = rgb * (1.0 - a.marfim) + MARFIM * a.marfim
            g = Image.fromarray(np.dstack([rgb, al[..., None] * 255.0 * alfa]).astype(np.uint8), "RGBA")
            ax0, ay0 = avanco(d, T12[k - j])
            ax1, ay1 = avanco(d, T12[k])
            dx, dy = int(round(ax0 - ax1)), int(round(ay0 - ay1))
            base.alpha_composite(g, (dx, dy)) if dx >= 0 and dy >= 0 else base.alpha_composite(
                g.crop((max(-dx, 0), max(-dy, 0), 256, 256)), (max(dx, 0), max(dy, 0)))
        base.alpha_composite(q)
        out.append(base)
    return out


Q = {}
for d in ("se", "ne"):
    Q[("e2", d)] = quadros(os.path.join(a.e2, f"char_heroi_ataque1_{d}_256.png"), 8)
    Q[("e3", d)] = quadros(os.path.join(a.e3, f"char_heroi_ataque1_{d}_256.png"), 12)
    Q[("e3r", d)] = com_rastro(Q[("e3", d)], d)
    os.makedirs(a.tiras_rastro, exist_ok=True)
    t = Image.new("RGBA", (256 * 12, 256), (0, 0, 0, 0))
    for k, im in enumerate(Q[("e3r", d)]):
        t.alpha_composite(im, (256 * k, 0))
    t.save(os.path.join(a.tiras_rastro, f"char_heroi_ataque1_{d}_256.png"))

# ---------- GIF: as três versões tocando ao mesmo tempo, no tempo do jogo ----------
# linha do tempo comum: todos os instantes em que alguma versão troca de quadro
marcas = sorted(set([round(x, 5) for x in T8 + T12] + [0.30]))
COLS = [("e2", "etapa 2: 8 quadros [2,2,4]", T8, ATIVOS8), ("e3", "etapa 3: 12 quadros [3,4,5]", T12, ATIVOS12),
        ("e3r", "12 quadros + rastro assado", T12, ATIVOS12)]
CW, CH, TOP, LH = 300, 270, 40, 22
frames, durs = [], []
for i, t0 in enumerate(marcas[:-1]):
    bg = Image.new("RGBA", (CW * 3, TOP + 2 * (CH + LH)), FUNDO)
    dr = ImageDraw.Draw(bg)
    fase = "preparo" if t0 < 0.07 else ("ATIVO" if t0 < 0.15 else "recuperação")
    dr.text((10, 8), f"ataque1  t={t0 * 1000:.0f} ms  ({fase})   tempo do jogo 0,07/0,08/0,15 s", fill=CIANO if fase == "ATIVO" else TINTA)
    for r, d in enumerate(("se", "ne")):
        y_l = TOP + r * (CH + LH)
        for c, (chave, rot, ts, ativos) in enumerate(COLS):
            k = max(j for j, tt in enumerate(ts) if tt <= t0 + 1e-6)
            ax_, ay_ = avanco(d, t0)
            off = 18 if d == "ne" else 0
            x0 = c * CW
            gy = y_l + 236 + off
            dr.line([(x0 + 8, gy), (x0 + CW - 8, gy)], fill=(70, 96, 145, 200))
            bg.alpha_composite(Q[(chave, d)][k], (int(round(x0 + 150 - 128 - 20 + ax_)), int(round(y_l + 12 + ay_ + off))))
            dr.text((x0 + 8, y_l + CH), f"{rot}  q{k}{' ATIVO' if k in ativos else ''}  {'frente' if d == 'se' else 'costas'}",
                    fill=CIANO if k in ativos else TINTA)
            if c:
                dr.line([(x0, y_l), (x0, y_l + CH + LH)], fill=(90, 110, 150, 255))
    frames.append(bg)
    durs.append(int(round((marcas[i + 1] - t0) * 1000)))
durs[-1] += 500
G = os.path.join(a.saida, "gifs")
os.makedirs(G, exist_ok=True)


def salva(path, k=1):
    fr = [f.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT) for f in frames]
    # o GIF arredonda para 10 ms: guarda o erro e devolve no quadro seguinte
    out, err = [], 0.0
    for dd in durs:
        v = dd * k + err
        q = max(20, int(round(v / 10.0)) * 10)
        err = v - q
        out.append(q)
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=out, loop=0, optimize=True)


salva(os.path.join(G, "ataque1_8_x_12_x_12rastro.gif"))
salva(os.path.join(G, "ataque1_8_x_12_x_12rastro_lento4x.gif"), 4)

# ---------- folha ----------
cell = 160
linhas = [(f"{v} {d}", v, d) for d in ("se", "ne") for v in ("e2", "e3", "e3r")]
W, H = 130 + 12 * cell, 30 + len(linhas) * cell
fo = Image.new("RGBA", (W, H), FUNDO)
dr = ImageDraw.Draw(fo)
dr.text((10, 8), "ataque1: etapa 2 (8 quadros) x etapa 3 (12 quadros, fases [3,4,5]) x etapa 3 com rastro; linha = chão; ATIVO em ciano",
        fill=TINTA)
nomes = {"e2": "etapa 2 (8)", "e3": "etapa 3 (12)", "e3r": "12 + rastro"}
for r, (_, v, d) in enumerate(linhas):
    y0 = 30 + r * cell
    dr.text((6, y0 + cell // 2 - 12), nomes[v], fill=TINTA)
    dr.text((6, y0 + cell // 2 + 2), "frente se" if d == "se" else "costas ne", fill=TINTA)
    ativos = ATIVOS8 if v == "e2" else ATIVOS12
    for k, im in enumerate(Q[(v, d)]):
        x0 = 130 + k * cell
        dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 255))
        gy = y0 + int(round(224 * cell / 256))
        dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160))
        fo.alpha_composite(im.resize((cell, cell), Image.LANCZOS), (x0, y0))
        dr.text((x0 + 3, y0 + 3), f"q{k}" + (" ATIVO" if k in ativos else ""), fill=CIANO if k in ativos else TINTA)
fo.convert("RGB").save(os.path.join(a.saida, "folha_e3_ataque1.png"), optimize=True)
print("ARCO_E3_OK", len(frames), "quadros de GIF; durações ms:", durs)
