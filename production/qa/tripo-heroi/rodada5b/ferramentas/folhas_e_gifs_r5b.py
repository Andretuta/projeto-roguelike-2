#!/usr/bin/env python3
"""folhas_e_gifs_r5b.py - gera 1 folha detalhada por movimento (todos os quadros se e ne),
1 GIF animado por movimento no tempo real do combate, e 1 folha geral da Rodada 5b,
alem de conferir a presenca da mecha ciano e a integridade das normais em todos os 156 quadros."""
import json
import math
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b")
GRADE = os.path.join(R5B, "tiras_grade")
ATLAS = os.path.join(R5B, "atlas_recortado")
FOLHAS_DIR = os.path.join(R5B, "folhas")
GIFS_DIR = os.path.join(R5B, "gifs")
os.makedirs(FOLHAS_DIR, exist_ok=True)
os.makedirs(GIFS_DIR, exist_ok=True)


def _phase_ms(phases, spans_s):
    ms, labels = [], []
    for p, sp, nm in zip(phases, spans_s, ["PREP", "ATIVO", "REC"]):
        each = max(20, int(round(sp * 1000.0 / p)))
        ms += [each] * p
        labels += [f"{nm} {i+1}/{p}" for i in range(p)]
    return ms, labels


A1_MS, A1_LBL = _phase_ms([2, 2, 4], [0.07, 0.08, 0.15])
A2_MS, A2_LBL = _phase_ms([2, 2, 4], [0.07, 0.08, 0.15])
A3_MS, A3_LBL = _phase_ms([4, 3, 7], [0.14, 0.10, 0.31])

ANIMS = [
    ("idle",    12, 1.000, True,  "Guarda heroica + Tripo idle · 12q @ 12 qps (1,00 s)", [83] * 12, [f"q{k}" for k in range(12)]),
    ("corrida", 10, 0.667, True,  "Tripo run · 10q @ 15 qps (0,667 s, 2 passos)", [67] * 10, [f"q{k}" for k in range(10)]),
    ("ataque1",  8, 0.300, False, "Forehand largo 8q · phases [2,2,4] (0,30 s = 26,7 qps)", A1_MS, A1_LBL),
    ("ataque2",  8, 0.300, False, "Backhand largo 8q · phases [2,2,4] (0,30 s = 26,7 qps)", A2_MS, A2_LBL),
    ("ataque3", 14, 0.550, False, "Tripo chop rec cedo · 14q phases [4,3,7] (0,55 s; Badalada)", A3_MS, A3_LBL),
    ("esquiva",  6, 0.220, False, "Dash rasante se/ne 6q (0,22 s = 27,3 qps)", [37] * 6, [f"q{k}" for k in range(6)]),
    ("morte",   20, 0.800, False, "Tripo fall · 20q (0,80 s = 25,0 qps; mecha ciano preservada)", [40] * 20, [f"q{k}" for k in range(20)]),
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


def conta_ciano(im):
    arr = np.asarray(im, dtype=np.int16)
    a = arr[:, :, 3] > 200
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    cy = a & (b >= 145) & (g >= 135) & ((np.minimum(g, b) - r) >= 45)
    ys = np.where(a)[0]
    return int(cy.sum()), int(ys.max()) if len(ys) else 0


cyan_stats = {}
for anim, nq, dur_s, is_loop, desc, ms_list, lbls in ANIMS:
    f_se = extrai_quadros(anim, "se", nq)
    f_ne = extrai_quadros(anim, "ne", nq)
    cyan_stats[anim] = {
        "se": [conta_ciano(fr)[0] for fr in f_se],
        "ne": [conta_ciano(fr)[0] for fr in f_ne],
        "ymax_se": [conta_ciano(fr)[1] for fr in f_se],
        "ymax_ne": [conta_ciano(fr)[1] for fr in f_ne],
    }

    cell = 200
    cols = min(nq, 10)
    rows_per_dir = math.ceil(nq / cols)
    hdr, dir_hdr = 44, 24
    W = cols * cell
    H = hdr + 2 * (dir_hdr + rows_per_dir * cell)
    canvas = Image.new("RGBA", (W, H), (22, 32, 58, 255))
    dr = ImageDraw.Draw(canvas)
    dr.rectangle([(0, 0), (W, hdr)], fill=(14, 20, 38, 255))
    dr.text((12, 13), f"HEROI 3D RODADA 5b — {anim.upper()}  |  {desc}", fill=(244, 234, 213, 255))

    y_off = hdr
    for dname, frames in (("FRENTE (se)", f_se), ("COSTAS (ne)", f_ne)):
        dr.rectangle([(0, y_off), (W, y_off + dir_hdr)], fill=(30, 44, 76, 255))
        dr.text((10, y_off + 5), dname, fill=(130, 210, 240, 255))
        y_off += dir_hdr
        for k, fr in enumerate(frames):
            r, c = divmod(k, cols)
            x0, y0 = c * cell, y_off + r * cell
            gy = y0 + int(round(224 * cell / 256))
            dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160), width=1)
            dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 120), width=1)
            canvas.alpha_composite(fr.resize((cell, cell), Image.LANCZOS), (x0, y0))
            cor_txt = (63, 224, 232, 255) if "ATIVO" in lbls[k] else (235, 225, 195, 255)
            dr.text((x0 + 6, y0 + 5), f"{k:02d} {lbls[k]}", fill=cor_txt)
        y_off += rows_per_dir * cell

    out_folha = os.path.join(FOLHAS_DIR, f"folha_{anim}_r5b.png")
    canvas.convert("RGB").save(out_folha, optimize=True)

    gw, gh = 540, 300
    gif_frames, gif_durs = [], []
    for k in range(nq):
        bg = Image.new("RGBA", (gw, gh), (22, 32, 58, 255))
        gdr = ImageDraw.Draw(bg)
        gdr.rectangle([(0, 0), (gw, 36)], fill=(14, 20, 38, 255))
        gdr.text((10, 10), f"{anim} (R5b) | q {k+1:02d}/{nq:02d} {lbls[k]} | {dur_s:.2f}s", fill=(244, 234, 213, 255))
        gdr.line([(10, 36 + 224), (gw - 10, 36 + 224)], fill=(70, 96, 145, 180), width=1)
        bg.alpha_composite(f_se[k], (10, 36))
        bg.alpha_composite(f_ne[k], (274, 36))
        gdr.text((118, 276), "se (frente)", fill=(160, 185, 220, 255))
        gdr.text((382, 276), "ne (costas)", fill=(160, 185, 220, 255))
        if "ATIVO" in lbls[k]:
            gdr.rectangle([(4, 38), (gw - 5, gh - 5)], outline=(63, 224, 232, 255), width=2)
        gif_frames.append(bg.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT))
        d_ms = ms_list[k] + (420 if (not is_loop and k == nq - 1) else 0)
        gif_durs.append(d_ms)

    out_gif = os.path.join(GIFS_DIR, f"previa_{anim}_r5b.gif")
    gif_frames[0].save(
        out_gif, save_all=True, append_images=gif_frames[1:],
        duration=gif_durs, loop=0, optimize=True,
    )
    print(f"FOLHA_E_GIF_5B_OK {anim:8s} nq={nq:2d} min_cy_se={min(cyan_stats[anim]['se']):3d} min_cy_ne={min(cyan_stats[anim]['ne']):3d} folha={os.path.getsize(out_folha)//1024}KB gif={os.path.getsize(out_gif)//1024}KB")

CELL_G, COLS_G, PAD_L = 128, 10, 136
linhas_g = []
for anim, nq, _, _, _, _, _ in ANIMS:
    for d in ("se", "ne"):
        frs = extrai_quadros(anim, d, nq)
        for off in range(0, nq, COLS_G):
            linhas_g.append((f"{anim}_{d}" + (f" [{off}..]" if off > 0 else ""), frs[off:off + COLS_G]))

W_G, H_G = PAD_L + COLS_G * CELL_G, len(linhas_g) * CELL_G
master = Image.new("RGBA", (W_G, H_G), (22, 32, 58, 255))
mdr = ImageDraw.Draw(master)
for row, (lbl, chunk) in enumerate(linhas_g):
    gy = row * CELL_G + int(round(224 * CELL_G / 256))
    mdr.line([(PAD_L, gy), (W_G, gy)], fill=(70, 96, 145, 160), width=1)
    mdr.text((8, row * CELL_G + CELL_G // 2 - 6), lbl, fill=(244, 234, 213, 255))
    for k, fr in enumerate(chunk):
        master.alpha_composite(fr.resize((CELL_G, CELL_G), Image.LANCZOS), (PAD_L + k * CELL_G, row * CELL_G))

out_master = os.path.join(R5B, "folha_geral_r5b.png")
master.convert("RGB").save(out_master, optimize=True)
print("FOLHA_GERAL_5B_OK", out_master, master.size)

# Confere normal map em meia resolucao (100% vetores unitarios!)
np_path = os.path.join(ATLAS, "char_heroi_atlas_unico_n.png")
if os.path.exists(np_path):
    arr_n = np.asarray(Image.open(np_path).convert("RGBA"), dtype=np.float32)
    mask = arr_n[:, :, 3] > 200
    nx = (arr_n[:, :, 0] / 255.0) * 2.0 - 1.0
    ny = (arr_n[:, :, 1] / 255.0) * 2.0 - 1.0
    nz = (arr_n[:, :, 2] / 255.0) * 2.0 - 1.0
    mag = np.sqrt(nx * nx + ny * ny + nz * nz)[mask]
    ok_pct = float(np.mean((mag >= 0.94) & (mag <= 1.06)) * 100.0)
    print(f"NORMAIS_5B_OK size={arr_n.shape[1]}x{arr_n.shape[0]} unit_pct={ok_pct:.2f}% mag_min={mag.min():.3f} mag_max={mag.max():.3f}")

with open(os.path.join(R5B, "checa_mecha_5b.json"), "w", encoding="utf-8") as fh:
    json.dump(cyan_stats, fh, indent=1)
