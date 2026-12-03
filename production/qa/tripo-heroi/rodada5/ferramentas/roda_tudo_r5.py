#!/usr/bin/env python3
"""roda_tudo_r5.py - pipeline completo da Rodada 5 (render 4x 156q -> pos_r5 -> atlas recortado -> folhas + GIFs)."""
import os
import subprocess
import sys
import time

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5 = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5")
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
RENDER_DIR = os.path.join(R5, "render4x")

t0 = time.time()
cmd = [
    BLENDER, "-b", "--factory-startup",
    "--python", os.path.join(R5, "ferramentas", "render_r5.py"),
    "--",
    "ferr=" + os.path.join(ROOT, "tools", "blender"),
    "concept=" + os.path.join(ROOT, "assets", "art", "concept", "tripo-heroi"),
    "saida=" + RENDER_DIR,
    "amostra=0",
]
si = subprocess.STARTUPINFO()
si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
si.wShowWindow = 0
print("STEP 1/3: Blender render 4x (156 quadros x 3 passadas)...", flush=True)
p = subprocess.run(cmd, capture_output=True, text=True, startupinfo=si,
                   creationflags=subprocess.CREATE_NO_WINDOW, timeout=1200)
for line in p.stdout.splitlines():
    if line.startswith("R5_"):
        print(line, flush=True)
if p.returncode != 0:
    print("BLENDER ERR:", p.stderr[-2000:], flush=True)
    sys.exit(p.returncode)
print(f"STEP 1 DONE em {time.time() - t0:.1f}s", flush=True)

t1 = time.time()
print("STEP 2/3: pos_r5.py (SDF 4x + Lanczos + tiras em grade + atlas recortado + relevo meia res)...", flush=True)
p2 = subprocess.run(
    [sys.executable, "-I", os.path.join(R5, "ferramentas", "pos_r5.py"),
     "--render", RENDER_DIR, "--saida", R5],
    capture_output=True, text=True, timeout=600,
)
print(p2.stdout, flush=True)
if p2.returncode != 0:
    print("POS ERR:", p2.stderr[-2000:], flush=True)
    sys.exit(p2.returncode)
print(f"STEP 2 DONE em {time.time() - t1:.1f}s", flush=True)

t2 = time.time()
print("STEP 3/3: folhas_e_gifs_r5.py...", flush=True)
p3 = subprocess.run(
    [sys.executable, "-I", os.path.join(R5, "ferramentas", "folhas_e_gifs_r5.py")],
    capture_output=True, text=True, timeout=300,
)
print(p3.stdout, flush=True)
if p3.returncode != 0:
    print("FOLHAS ERR:", p3.stderr[-2000:], flush=True)
    sys.exit(p3.returncode)
print(f"ALL R5 PIPELINE DONE em {time.time() - t0:.1f}s", flush=True)
