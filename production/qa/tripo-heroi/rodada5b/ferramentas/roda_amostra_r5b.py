#!/usr/bin/env python3
"""roda_amostra_r5b.py - testa rapidamente os 24 quadros-chave de TODAS as correcoes da 5b."""
import os
import subprocess
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5")
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b")
SAIDA_R = os.path.join(R5B, "amostra4x")
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"

cmd = [
    BLENDER, "-b", "--factory-startup",
    "--python", os.path.join(R5B, "ferramentas", "render_r5b.py"),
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
    if line.startswith("R5B_"):
        print(line)
if p.returncode != 0:
    print("ERR:", p.stderr[-1500:])
    sys.exit(p.returncode)

sys.path.insert(0, os.path.join(R5, "ferramentas"))
import pos_r5  # noqa: E402

ITEMS = [
    ("idle", "se", 0), ("idle", "ne", 0),
    ("corrida", "se", 0), ("corrida", "se", 5),
    ("ataque1", "se", 2), ("ataque1", "se", 3), ("ataque1", "ne", 2), ("ataque1", "ne", 3),
    ("ataque2", "se", 2), ("ataque2", "se", 3), ("ataque2", "ne", 2), ("ataque2", "ne", 3),
    ("ataque3", "se", 5), ("ataque3", "se", 8), ("ataque3", "se", 10), ("ataque3", "se", 13),
    ("esquiva", "se", 2), ("esquiva", "ne", 2),
    ("morte", "se", 6), ("morte", "se", 12), ("morte", "se", 19), ("morte", "ne", 12), ("morte", "ne", 19),
]
cols = 6
rows = (len(ITEMS) + cols - 1) // cols
sh = Image.new("RGBA", (cols * 256, rows * 256), (24, 34, 62, 255))
dr = ImageDraw.Draw(sh)
for i, (anim, d, k) in enumerate(ITEMS):
    pref = os.path.join(SAIDA_R, f"{anim}_{d}_{k:02d}")
    rgba, _, _ = pos_r5.processa_quadro(pref)
    r, c = divmod(i, cols)
    sh.alpha_composite(Image.fromarray(rgba, "RGBA"), (c * 256, r * 256))
    dr.line([(c * 256, r * 256 + 224), ((c + 1) * 256, r * 256 + 224)], fill=(80, 120, 170, 180), width=1)
    # Conta pixels ciano na cabeca/figura (exclui espada verificando apenas topo ou conta total)
    vis = rgba[..., 3] > 200
    ys, xs = np.where(vis)
    rgb = rgba[..., :3].astype(int)
    cyan = vis & ((np.minimum(rgb[..., 1], rgb[..., 2]) - rgb[..., 0]) > 45) & (rgb[..., 2] > 140)
    # Verifica ponta mais baixa da figura em idle (botas vs ponta da espada)
    extra = f" cy={int(cyan.sum())} ymax={int(ys.max())}" if len(ys) else ""
    dr.text((c * 256 + 6, r * 256 + 6), f"{anim}_{d}_k{k}{extra}", fill=(255, 240, 180, 255))
    if anim in ("idle", "morte", "corrida"):
        print(f"CHECK {anim:7s}_{d}_k{k:02d}: cyan_px={int(cyan.sum()):4d} ymax={int(ys.max())}")

out_p = os.path.join(R5B, "amostra_r5b_checagem.png")
sh.convert("RGB").save(out_p)
print("AMOSTRA_5B_OK", out_p)
