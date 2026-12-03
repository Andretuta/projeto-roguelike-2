#!/usr/bin/env python3
"""roda_inspecao.py - executa inspeciona_r5.py no Blender sem janela e monta pranchas."""
import json
import math
import os
import subprocess
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5")
SAIDA = os.path.join(R5, "inspecao")
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"

cmd = [
    BLENDER, "-b", "--factory-startup",
    "--python", os.path.join(R5, "ferramentas", "inspeciona_r5.py"),
    "--",
    "ferr=" + os.path.join(ROOT, "tools", "blender"),
    "concept=" + os.path.join(ROOT, "assets", "art", "concept", "tripo-heroi"),
    "saida=" + SAIDA,
]
si = subprocess.STARTUPINFO()
si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
si.wShowWindow = 0
p = subprocess.run(cmd, capture_output=True, text=True, startupinfo=si,
                   creationflags=subprocess.CREATE_NO_WINDOW, timeout=300)
print(p.stdout[-3500:])
if p.returncode != 0:
    print("STDERR:", p.stderr[-1500:])
    sys.exit(p.returncode)

info = json.load(open(os.path.join(SAIDA, "inspecao_r5.json"), encoding="utf-8"))
for d in ("se", "ne"):
    im = np.asarray(Image.open(os.path.join(SAIDA, f"albedo_descanso_{d}.png")).convert("RGBA"))
    vis = im[..., 3] > 200
    ys, xs = np.where(vis)
    y_top = ys.min()
    y_cut = y_top + int(0.18 * (ys.max() - y_top))
    cab = vis & (np.arange(im.shape[0])[:, None] <= y_cut)
    px = im[cab, :3]
    nc = (px[:, 2].astype(int) - px[:, 0].astype(int)) < 35
    p2 = px[nc] if nc.any() else px
    print(f"ALBEDO_CABELO_{d}: n={len(p2)} mean={p2.mean(0).round(1).tolist()} "
          f"p50={np.percentile(p2, 50, axis=0).round(1).tolist()} "
          f"p90={np.percentile(p2, 90, axis=0).round(1).tolist()}")

for m in info["malhas"]:
    print("MALHA:", m["nome"], "verts=", m["n_verts"], "z=", m["z_range"])
    for faixa, fd in m["faixas"].items():
        print("  ", faixa, fd["n_verts"], fd["top_ossos"][:6])

for tag, cd in info["clips"].items():
    am = cd["amostras"]
    cols = 8
    rows = math.ceil(len(am) / cols)
    sh = Image.new("RGBA", (cols * 192, rows * 192), (24, 34, 62, 255))
    dr = ImageDraw.Draw(sh)
    for a in am:
        fr = Image.open(os.path.join(SAIDA, f"frames_{tag}", f"{a['idx']:02d}.png")).convert("RGBA")
        r, c = divmod(a["idx"], cols)
        sh.alpha_composite(fr, (c * 192, r * 192))
        lbl = f"f={a['frame']:.0f} ({a['sec']:.2f}s)"
        dr.text((c * 192 + 4, r * 192 + 4), lbl, fill=(255, 240, 180, 255))
    sh.convert("RGB").save(os.path.join(SAIDA, f"mapa_{tag}.png"))
    print("SHEET_OK", tag, "frames", cd["f0"], cd["f1"], "fps", cd["fps"], "dur", cd["dur_s"])
