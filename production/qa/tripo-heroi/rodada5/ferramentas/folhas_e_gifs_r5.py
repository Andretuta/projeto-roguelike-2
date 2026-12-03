#!/usr/bin/env python3
"""folhas_e_gifs_r5.py - gera 1 folha detalhada por movimento (todos os quadros se e ne),
1 GIF animado por movimento no tempo real do combate, e 1 folha geral da Rodada 5."""
import json
import math
import os
import sys
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5")
GRADE = os.path.join(R5, "tiras_grade")
FOLHAS_DIR = os.path.join(R5, "folhas")
GIFS_DIR = os.path.join(R5, "gifs")
os.makedirs(FOLHAS_DIR, exist_ok=True)
os.makedirs(GIFS_DIR, exist_ok=True)

# (anim, nq, dur_s, loop, desc, phase_durations_ms_per_frame, phase_labels)
def _phase_ms(phases, spans_s):
    ms = []
    labels = []
    names = ["PREP", "ATIVO", "REC"]
    for p, sp, nm in zip(phases, spans_s, names):
        each = max(20, int(round(sp * 1000.0 / p)))
        ms += [each] * p
        labels += [f"{nm} {i+1}/{p}" for i in range(p)]
    return ms, labels

A1_MS, A1_LBL = _phase_ms([2, 2, 4], [0.07, 0.08, 0.15])
A2_MS, A2_LBL = _phase_ms([2, 2, 4], [0.07, 0.08, 0.15])
A3_MS, A3_LBL = _phase_ms([4, 3, 7], [0.14, 0.10, 0.31])

ANIMS = [
    ("idle",    12, 1.000, True,  "Tripo idle · 12q @ 12 qps (1,00 s)", [83] * 12, [f"q{k}" for k in range(12)]),
    ("corrida", 10, 0.667, True,  "Tripo run · 10q @ 15 qps (0,667 s, 2 passos)", [67] * 10, [f"q{k}" for k in range(10)]),
    ("ataque1",  8, 0.300, False, "Forehand 8q · phases [2,2,4] (0,30 s = 26,7 qps)", A1_MS, A1_LBL),
    ("ataque2",  8, 0.300, False, "Backhand 8q · phases [2,2,4] (0,30 s = 26,7 qps)", A2_MS, A2_LBL),
    ("ataque3", 14, 0.550, False, "Tripo chop · 14q phases [4,3,7] (0,55 s = 25,5 qps; serve Badalada)", A3_MS, A3_LBL),
    ("esquiva",  6, 0.220, False, "Dash rasante 6q (0,22 s = 27,3 qps; dive rejeitado)", [37] * 6, [f"q{k}" for k in range(6)]),
    ("morte",   20, 0.800, False, "Tripo fall · 20q (0,80 s = 25,0 qps; grade 10x2)", [40] * 20, [f"q{k}" for k in range(20)]),
]


def extrai_quadros(anim, d, nq):
    p = os.path.join(GRADE, f"char_heroi_{anim}_{d}_256.png")
    im = Image.open(p).convert("RGBA")
    cols = im.width // 256
    frames = []
    for k in range(nq):
        r, c = divmod(k, cols)
        frames.append(im.crop((c * 256, r * 256, (c + 1) * 256, (r + 1) * 256)))
    return frames


# 1. Uma folha dedicada por movimento (todos os quadros se e ne, 200 px por celula!)
for anim, nq, dur_s, is_loop, desc, ms_list, lbls in ANIMS:
    f_se = extrai_quadros(anim, "se", nq)
    f_ne = extrai_quadros(anim, "ne", nq)
    cell = 200
    cols = min(nq, 10)
    rows_per_dir = math.ceil(nq / cols)
    hdr = 44
    dir_hdr = 24
    W = cols * cell
    H = hdr + 2 * (dir_hdr + rows_per_dir * cell)
    canvas = Image.new("RGBA", (W, H), (22, 32, 58, 255))
    dr = ImageDraw.Draw(canvas)
    dr.rectangle([(0, 0), (W, hdr)], fill=(14, 20, 38, 255))
    dr.text((12, 13), f"HEROI 3D RODADA 5 — {anim.upper()}  |  {desc}", fill=(244, 234, 213, 255))

    y_off = hdr
    for dname, frames in (("FRENTE (se)", f_se), ("COSTAS (ne)", f_ne)):
        dr.rectangle([(0, y_off), (W, y_off + dir_hdr)], fill=(30, 44, 76, 255))
        dr.text((10, y_off + 5), dname, fill=(130, 210, 240, 255))
        y_off += dir_hdr
        for k, fr in enumerate(frames):
            r, c = divmod(k, cols)
            x0, y0 = c * cell, y_off + r * cell
            # linha de pivo y=224 escalada
            gy = y0 + int(round(224 * cell / 256))
            dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160), width=1)
            dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 120), width=1)
            canvas.alpha_composite(fr.resize((cell, cell), Image.LANCZOS), (x0, y0))
            cor_txt = (63, 224, 232, 255) if "ATIVO" in lbls[k] else (235, 225, 195, 255)
            dr.text((x0 + 6, y0 + 5), f"{k:02d} {lbls[k]}", fill=cor_txt)
        y_off += rows_per_dir * cell

    out_folha = os.path.join(FOLHAS_DIR, f"folha_{anim}_r5.png")
    canvas.convert("RGB").save(out_folha, optimize=True)

    # 2. GIF animado (se + ne lado a lado no tempo real do combate!)
    gw, gh = 540, 300
    gif_frames = []
    gif_durs = []
    for k in range(nq):
        bg = Image.new("RGBA", (gw, gh), (22, 32, 58, 255))
        gdr = ImageDraw.Draw(bg)
        gdr.rectangle([(0, 0), (gw, 36)], fill=(14, 20, 38, 255))
        gdr.text((10, 10), f"{anim} (R5) | q {k+1:02d}/{nq:02d} {lbls[k]} | {dur_s:.2f}s", fill=(244, 234, 213, 255))
        # piso
        gdr.line([(10, 36 + 224), (gw - 10, 36 + 224)], fill=(70, 96, 145, 180), width=1)
        bg.alpha_composite(f_se[k], (10, 36))
        bg.alpha_composite(f_ne[k], (274, 36))
        gdr.text((118, 276), "se (frente)", fill=(160, 185, 220, 255))
        gdr.text((382, 276), "ne (costas)", fill=(160, 185, 220, 255))
        if "ATIVO" in lbls[k]:
            gdr.rectangle([(4, 38), (gw - 5, gh - 5)], outline=(63, 224, 232, 255), width=2)
        gif_frames.append(bg.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT))
        d_ms = ms_list[k]
        # Em golpes/esquiva/morte, segura o ultimo quadro 400 ms antes de repetir para facilitar leitura!
        if not is_loop and k == nq - 1:
            d_ms += 420
        gif_durs.append(d_ms)

    out_gif = os.path.join(GIFS_DIR, f"previa_{anim}_r5.gif")
    gif_frames[0].save(
        out_gif, save_all=True, append_images=gif_frames[1:],
        duration=gif_durs, loop=0, optimize=True,
    )
    print(f"FOLHA_E_GIF_OK {anim:8s} nq={nq:2d} folha={os.path.getsize(out_folha)//1024}KB gif={os.path.getsize(out_gif)//1024}KB")

# 3. Folha geral compacta (todas as 7 animacoes, se e ne, ate 10 colunas por linha)
CELL_G = 128
COLS_G = 10
PAD_L = 136
linhas_g = []
for anim, nq, _, _, _, _, _ in ANIMS:
    for d in ("se", "ne"):
        frs = extrai_quadros(anim, d, nq)
        for off in range(0, nq, COLS_G):
            linhas_g.append((f"{anim}_{d}" + (f" [{off}..]" if off > 0 else ""), frs[off:off + COLS_G]))

W_G = PAD_L + COLS_G * CELL_G
H_G = len(linhas_g) * CELL_G
master = Image.new("RGBA", (W_G, H_G), (22, 32, 58, 255))
mdr = ImageDraw.Draw(master)
for row, (lbl, chunk) in enumerate(linhas_g):
    gy = row * CELL_G + int(round(224 * CELL_G / 256))
    mdr.line([(PAD_L, gy), (W_G, gy)], fill=(70, 96, 145, 160), width=1)
    mdr.text((8, row * CELL_G + CELL_G // 2 - 6), lbl, fill=(244, 234, 213, 255))
    for k, fr in enumerate(chunk):
        master.alpha_composite(fr.resize((CELL_G, CELL_G), Image.LANCZOS), (PAD_L + k * CELL_G, row * CELL_G))

out_master = os.path.join(R5, "folha_geral_r5.png")
master.convert("RGB").save(out_master, optimize=True)
print("FOLHA_GERAL_OK", out_master, master.size)
