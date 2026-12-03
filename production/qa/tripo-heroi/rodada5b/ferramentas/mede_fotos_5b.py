#!/usr/bin/env python3
"""mede_fotos_5b.py - roda a previa no jogo real (opengl3 e opengl3_angle via run_hidden),
passa arte_qc --tela --nivel 1 e mede RGB exato do casaco na sala (02) e perto da lanterna (06)."""
import json
import os
import subprocess
import sys
import numpy as np
from PIL import Image

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b")
ATLAS = os.path.join(R5B, "atlas_recortado")

for drv, pasta in [
    ("opengl3", "fotos-jogo-r5b-opengl3"),
    ("opengl3_angle", "fotos-jogo-r5b-angle"),
]:
    out_rel = f"res://production/qa/tripo-heroi/rodada5b/{pasta}"
    print(f"=== PREVIA JOGO 5b ({drv}) ===", flush=True)
    cmd = [
        sys.executable, "-I", os.path.join(ROOT, "tools", "run_hidden.py"),
        "--", "--rendering-driver", drv, "--windowed", "--resolution", "1280x720",
        "res://production/qa/tripo-heroi/rodada5b/ferramentas/previa_r5b_jogo.tscn",
        "--", f"--shots={out_rel}", f"--atlas={ATLAS}",
    ]
    r = subprocess.run(cmd, cwd=ROOT)
    if r.returncode != 0:
        print(f"ERRO previa {drv}: exit={r.returncode}", flush=True)
        sys.exit(r.returncode)

print("=== ARTE_QC --tela --nivel 1 (5b) ===", flush=True)
tela_imgs = [
    os.path.join(R5B, "fotos-jogo-r5b-opengl3", "01-sala-lado-a-lado-se.png"),
    os.path.join(R5B, "fotos-jogo-r5b-opengl3", "05-lanterna-lado-a-lado-se.png"),
    os.path.join(R5B, "fotos-jogo-r5b-angle", "01-sala-lado-a-lado-se.png"),
    os.path.join(R5B, "fotos-jogo-r5b-angle", "05-lanterna-lado-a-lado-se.png"),
]
r_qc = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools", "arte_qc.py"), "--tela", "--nivel", "1", *tela_imgs], cwd=ROOT)

print("=== MEDICAO RGB CASACO (02 sala perto & 06 lanterna perto) ===", flush=True)
med = {}
for drv, pasta in [("opengl3", "fotos-jogo-r5b-opengl3"), ("angle", "fotos-jogo-r5b-angle")]:
    for fn in ("02-sala-lado-a-lado-se-perto.png", "06-lanterna-lado-a-lado-se-perto.png"):
        p = os.path.join(R5B, pasta, fn)
        im = np.asarray(Image.open(p).convert("RGB"))
        # Lado a lado em 1280x720 zoom 2x: R5 oficial fica ~x=500..620, R5b nova fica ~x=650..790, y=310..465 (torso/casaco)
        for lado, x0, x1 in [("R5_esq", 495, 625), ("R5b_dir", 645, 795)]:
            roi = im[320:465, x0:x1]
            r, g, b = roi[:, :, 0].astype(int), roi[:, :, 1].astype(int), roi[:, :, 2].astype(int)
            # Casaco iluminado: brilhante (>145), nao-ciano (b-r < 25), nao-amarelo-latão (r-b < 45)
            m = (r >= 145) & (g >= 140) & (b >= 130) & (r <= 250) & ((b - r) < 25) & ((r - b) < 48)
            if m.sum() > 20:
                key = f"{drv}_{fn[:2]}_{lado}"
                med[key] = {
                    "n": int(m.sum()),
                    "mean": [round(float(r[m].mean()), 1), round(float(g[m].mean()), 1), round(float(b[m].mean()), 1)],
                    "p75": [int(np.percentile(r[m], 75)), int(np.percentile(g[m], 75)), int(np.percentile(b[m], 75))],
                    "max": [int(r[m].max()), int(g[m].max()), int(b[m].max())],
                }
                print(f"{key:22s}: n={med[key]['n']:4d} mean={med[key]['mean']} p75={med[key]['p75']} max={med[key]['max']}")

with open(os.path.join(R5B, "medicao_casaco_5b.json"), "w", encoding="utf-8") as fh:
    json.dump(med, fh, indent=2)
sys.exit(r_qc.returncode)
