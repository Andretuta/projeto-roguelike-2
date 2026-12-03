#!/usr/bin/env python3
"""roda_amostra_r5.py - renderiza 17 quadros representativos em 4x, passa no pos_r5 e monta prancha de checagem."""
import os
import subprocess
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5")
SAIDA_R = os.path.join(R5, "amostra4x")
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"

cmd = [
    BLENDER, "-b", "--factory-startup",
    "--python", os.path.join(R5, "ferramentas", "render_r5.py"),
    "--",
    "ferr=" + os.path.join(ROOT, "tools", "blender"),
    "concept=" + os.path.join(ROOT, "assets", "art", "concept", "tripo-heroi"),
    "saida=" + SAIDA_R,
    "amostra=1",
]
si = subprocess.STARTUPINFO()
si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
si.wShowWindow = 0
p = subprocess.run(cmd, capture_output=True, text=True, startupinfo=si,
                   creationflags=subprocess.CREATE_NO_WINDOW, timeout=300)
for line in p.stdout.splitlines():
    if any(line.startswith(k) for k in ("R5_",)):
        print(line)
if p.returncode != 0:
    print("ERR:", p.stderr[-1500:])
    sys.exit(p.returncode)

sys.path.insert(0, os.path.join(R5, "ferramentas"))
import pos_r5  # noqa: E402

ITEMS = [
    ("idle", "se", 0), ("idle", "ne", 0),
    ("corrida", "se", 0), ("corrida", "ne", 5),
    ("ataque1", "se", 1), ("ataque1", "se", 2), ("ataque1", "se", 3), ("ataque1", "ne", 2),
    ("ataque2", "se", 1), ("ataque2", "se", 2), ("ataque2", "se", 3), ("ataque2", "ne", 2),
    ("ataque3", "se", 3), ("ataque3", "se", 5), ("ataque3", "se", 13), ("ataque3", "ne", 5),
    ("esquiva", "se", 2), ("esquiva", "ne", 2),
    ("morte", "se", 0), ("morte", "se", 10), ("morte", "se", 19), ("morte", "ne", 10),
]
cols = 6
rows = (len(ITEMS) + cols - 1) // cols
sh = Image.new("RGBA", (cols * 256, rows * 256), (24, 34, 62, 255))
dr = ImageDraw.Draw(sh)
for i, (anim, d, k) in enumerate(ITEMS):
    pref = os.path.join(SAIDA_R, f"{anim}_{d}_{k:02d}")
    rgba, n256, n128 = pos_r5.processa_quadro(pref)
    r, c = divmod(i, cols)
    sh.alpha_composite(Image.fromarray(rgba, "RGBA"), (c * 256, r * 256))
    dr.line([(c * 256, r * 256 + 224), ((c + 1) * 256, r * 256 + 224)], fill=(80, 120, 170, 160), width=1)
    dr.text((c * 256 + 6, r * 256 + 6), f"{anim}_{d}_k{k}", fill=(255, 240, 180, 255))
    if anim == "idle" and k == 0:
        # Mede luminancia do cabelo em se e ne (ponto do Diretor de Arte: L=146 ne vs L=201 se!)
        vis = rgba[..., 3] > 200
        ys, _ = np.where(vis)
        y_cut = ys.min() + int(0.18 * (ys.max() - ys.min()))
        cab = vis & (np.arange(256)[:, None] <= y_cut)
        px = rgba[cab, :3]
        # exclui contorno tinta (L baixo) e ciano
        lum = 0.299 * px[:, 0] + 0.587 * px[:, 1] + 0.114 * px[:, 2]
        nc = (lum > 70) & ((px[:, 2].astype(int) - px[:, 0].astype(int)) < 35)
        p2 = px[nc] if nc.any() else px
        print(f"AMOSTRA_CABELO_IDLE_{d}: n={len(p2)} mean_rgb={p2.mean(0).round(1).tolist()} mean_lum={float((0.299*p2[:,0]+0.587*p2[:,1]+0.114*p2[:,2]).mean()):.1f}")

out_p = os.path.join(R5, "amostra_r5_checagem.png")
sh.convert("RGB").save(out_p)
print("AMOSTRA_SHEET_OK", out_p)
