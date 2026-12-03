#!/usr/bin/env python3
"""roda_tudo_r5b.py - pipeline completo da Rodada 5b (156 quadros 4x no Blender sem janela,
pos-processamento para tiras_grade + atlas recortado + normais meia resolucao, folhas, GIFs e QC)."""
import os
import shutil
import subprocess
import sys
import time

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b")
R5_POS = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5", "ferramentas", "pos_r5.py")
BLENDER = r"E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
RENDER_DIR = os.path.join(R5B, "render4x")

t0 = time.time()
si = subprocess.STARTUPINFO()
si.dwFlags |= subprocess.STARTF_USESHOWWINDOW
si.wShowWindow = 0
flags = getattr(subprocess, "CREATE_NO_WINDOW", 0)

print("=== 1/4 BLENDER 4x FULL RENDER (156 quadros) ===", flush=True)
cmd_b = [
    BLENDER, "-b", "--factory-startup",
    "-P", os.path.join(R5B, "ferramentas", "render_r5b.py"), "--",
    f"ferr={os.path.join(ROOT, 'tools', 'blender')}",
    f"concept={os.path.join(ROOT, 'assets', 'art', 'concept', 'tripo-heroi')}",
    f"saida={RENDER_DIR}",
    "ss=4", "taa=16", "filter_size=1.5", "amostra=0",
]
r = subprocess.run(cmd_b, startupinfo=si, creationflags=flags)
if r.returncode != 0:
    sys.exit(r.returncode)
print(f"BLENDER_5B_TEMPO={time.time() - t0:.1f}s", flush=True)

print("=== 2/4 POS-PROCESSAMENTO (tiras_grade + atlas_recortado + normais 1/2x) ===", flush=True)
r2 = subprocess.run([sys.executable, "-I", R5_POS, "--render", RENDER_DIR, "--saida", R5B])
if r2.returncode != 0:
    sys.exit(r2.returncode)

p_r5 = os.path.join(R5B, "peso_r5.json")
p_r5b = os.path.join(R5B, "peso_r5b.json")
if os.path.exists(p_r5):
    shutil.copy2(p_r5, p_r5b)

print("=== 3/4 FOLHAS, GIFS E CHECAGEM MECHA/NORMAIS ===", flush=True)
r3 = subprocess.run([sys.executable, "-I", os.path.join(R5B, "ferramentas", "folhas_e_gifs_r5b.py")])
if r3.returncode != 0:
    sys.exit(r3.returncode)

print("=== 4/4 ARTE_QC NAS 28 TIRAS GRADE + ATLAS ===", flush=True)
grade_dir = os.path.join(R5B, "tiras_grade")
grade_pngs = sorted(os.path.join(grade_dir, fn) for fn in os.listdir(grade_dir) if fn.endswith(".png"))
r4 = subprocess.run([
    sys.executable, "-I", os.path.join(ROOT, "tools", "arte_qc.py"),
    "--saida", os.path.join(R5B, "qc"),
    *grade_pngs,
])
r5 = subprocess.run([
    sys.executable, "-I", os.path.join(ROOT, "tools", "arte_qc.py"),
    os.path.join(R5B, "atlas_recortado", "char_heroi_atlas_unico.png"),
    os.path.join(R5B, "atlas_recortado", "char_heroi_atlas_unico_n.png"),
])
print(f"PIPELINE_5B_TOTAL={time.time() - t0:.1f}s qc_tiras={r4.returncode} qc_atlas={r5.returncode}", flush=True)
if r4.returncode != 0 or r5.returncode != 0:
    sys.exit(1)
