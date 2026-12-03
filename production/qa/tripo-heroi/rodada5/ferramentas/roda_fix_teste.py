#!/usr/bin/env python3
import json
import math
import os
import subprocess
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5")
SAIDA = os.path.join(R5, "inspecao_fix")
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"

cmd = [
    BLENDER, "-b", "--factory-startup",
    "--python", os.path.join(R5, "ferramentas", "teste_fix_e_trechos.py"),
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
for line in p.stdout.splitlines():
    if any(line.startswith(k) for k in ("FIXED_", "FATIA_OK", "TESTE_FIX_OK")):
        print(line)
if p.returncode != 0:
    print("ERR:", p.stderr[-1500:])
    sys.exit(p.returncode)

# Mede cabelo se vs ne apos fix!
for d in ("se", "ne"):
    im = np.asarray(Image.open(os.path.join(SAIDA, f"fix_descanso_{d}.png")).convert("RGBA"))
    vis = im[..., 3] > 200
    ys, _ = np.where(vis)
    y_cut = ys.min() + int(0.18 * (ys.max() - ys.min()))
    cab = vis & (np.arange(im.shape[0])[:, None] <= y_cut)
    px = im[cab, :3]
    nc = (px[:, 2].astype(int) - px[:, 0].astype(int)) < 35
    p2 = px[nc] if nc.any() else px
    print(f"FIX_CABELO_{d}: n={len(p2)} mean={p2.mean(0).round(1).tolist()} p50={np.percentile(p2, 50, axis=0).round(1).tolist()}")

meta = json.load(open(os.path.join(SAIDA, "fatias.json"), encoding="utf-8"))
for nome, frames in meta.items():
    cols = 8
    rows = math.ceil(len(frames) / cols)
    sh = Image.new("RGBA", (cols * 224, rows * 224), (24, 34, 62, 255))
    dr = ImageDraw.Draw(sh)
    for k, f in enumerate(frames):
        fr = Image.open(os.path.join(SAIDA, nome, f"{k:02d}.png")).convert("RGBA")
        r, c = divmod(k, cols)
        sh.alpha_composite(fr, (c * 224, r * 224))
        dr.text((c * 224 + 4, r * 224 + 4), f"k={k} f={f}", fill=(255, 240, 180, 255))
    sh.convert("RGB").save(os.path.join(SAIDA, f"prancha_{nome}.png"))
    print("PRANCHA_OK", nome)
