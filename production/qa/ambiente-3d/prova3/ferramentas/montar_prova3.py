#!/usr/bin/env python3
"""montar_prova3.py - monta os lado a lado da Prova 3, roda Porta 1 (arte_qc --tela) e Porta 3 (porta3_ruido),
e resume as medidas de desempenho, memoria de video e tamanho de .ctex."""
import glob
import json
import os
import shutil
import subprocess
import sys
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
FOTOS_SRC = r"E:\TIMERUSH-rascunhos-ambiente\fotos"
COPIA = r"E:\TIMERUSH-rascunhos-ambiente\projeto-copia"
HOJE = r"E:\TIMERUSH-rascunhos-ambiente\projeto-hoje"
PROVA3 = os.path.join(ROOT, "production", "qa", "ambiente-3d", "prova3")
FOTOS_OUT = os.path.join(PROVA3, "fotos")
QC_OUT = os.path.join(PROVA3, "qc")
os.makedirs(FOTOS_OUT, exist_ok=True)
os.makedirs(QC_OUT, exist_ok=True)


def lado_a_lado(a, b, out, ta, tb):
    A = Image.open(a).convert("RGB")
    B = Image.open(b).convert("RGB")
    W = A.width + B.width + 8
    H = A.height + 28
    im = Image.new("RGB", (W, H), (11, 12, 22))
    im.paste(A, (0, 28))
    im.paste(B, (A.width + 8, 28))
    d = ImageDraw.Draw(im)
    d.text((10, 8), ta, fill=(244, 234, 213))
    d.text((A.width + 18, 8), tb, fill=(244, 234, 213))
    im.save(out, optimize=True)


def run_cmd(args):
    p = subprocess.run(args, cwd=ROOT, capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def ctex_sizes(proj, rels):
    out = {}
    imp_dir = os.path.join(proj, ".godot", "imported")
    for r in rels:
        base = os.path.basename(r)
        matches = glob.glob(os.path.join(imp_dir, base + "-*.ctex"))
        out[r] = sum(os.path.getsize(m) for m in matches)
    return out


def main():
    grupos = [
        ("casa", "opengl3", "r5_casa_opengl3_hoje", "r5_casa_opengl3_3d",
         ["a_portao", "b_corda_pilar", "c_chao_aberto", "d_peso_pilar"]),
        ("casa", "opengl3_angle", "r5_casa_opengl3_angle_hoje", "r5_casa_opengl3_angle_3d",
         ["a_portao", "b_corda_pilar", "c_chao_aberto", "d_peso_pilar"]),
        ("arena", "opengl3", "r5_arena_opengl3_hoje", "r5_arena_opengl3_3d",
         ["e_arena_chegada", "f_arena_centro", "g_arena_borda"]),
        ("arena", "opengl3_angle", "r5_arena_opengl3_angle_hoje", "r5_arena_opengl3_angle_3d",
         ["e_arena_chegada", "f_arena_centro", "g_arena_borda"]),
    ]

    p1_res = {}
    p3_res = {}
    perf_res = {}

    for modo, drv, d_hoje, d_3d, cenas in grupos:
        p_hoje = os.path.join(FOTOS_SRC, d_hoje)
        p_3d = os.path.join(FOTOS_SRC, d_3d)
        # copia jsons de desempenho para qc/
        for tag, d in (("hoje", p_hoje), ("3d", p_3d)):
            jf = os.path.join(d, "sala3d_jogo.json")
            if os.path.exists(jf):
                shutil.copy2(jf, os.path.join(QC_OUT, f"sala3d_{modo}_{drv}_{tag}.json"))
                perf_res[f"{modo}_{drv}_{tag}"] = json.load(open(jf, encoding="utf-8"))

        # monta lado a lado
        for cena in cenas:
            for suf in ("1_normal", "2_perto"):
                fa = os.path.join(p_hoje, f"{cena}_{suf}.png")
                fb = os.path.join(p_3d, f"{cena}_{suf}.png")
                if not (os.path.exists(fa) and os.path.exists(fb)):
                    continue
                out = os.path.join(FOTOS_OUT, f"lado_a_lado_{modo}_{drv}_{cena}_{suf}.png")
                ta = f"HOJE (2D sem relevo) | {modo} | {drv} | {cena} {suf}"
                tb = f"PROVA 3 (3D + relevo ligado) | {modo} | {drv} | {cena} {suf}"
                lado_a_lado(fa, fb, out, ta, tb)

        # Porta 1 (arte_qc --tela --nivel 1 --andar 1) nas fotos normais e de perto (3D e hoje)
        fotos_3d = sorted(glob.glob(os.path.join(p_3d, "*.png")))
        fotos_hoje = sorted(glob.glob(os.path.join(p_hoje, "*.png")))
        for tag, lista in (("3d", fotos_3d), ("hoje", fotos_hoje)):
            if not lista:
                continue
            rc, txt = run_cmd([sys.executable, "-I", "tools/arte_qc.py", "--tela", "--nivel", "1", "--andar", "1"] + lista)
            key = f"{modo}_{drv}_{tag}"
            p1_res[key] = {"rc": rc, "saida": txt}
            with open(os.path.join(QC_OUT, f"porta1_{key}.txt"), "w", encoding="utf-8") as f:
                f.write(txt)

        # Porta 3 (porta3_ruido.py)
        for suf, extra in (("1_normal", []), ("2_perto", ["--perto"])):
            cmd = [sys.executable, "-I", "tools/porta3_ruido.py"] + extra
            n_pairs = 0
            for cena in cenas:
                fa = os.path.join(p_hoje, f"{cena}_{suf}.png")
                fb = os.path.join(p_3d, f"{cena}_{suf}.png")
                if os.path.exists(fa) and os.path.exists(fb):
                    cmd += ["--base", fa, fb]
                    n_pairs += 1
            if n_pairs:
                rc, txt = run_cmd(cmd)
                key = f"{modo}_{drv}_{suf}"
                p3_res[key] = {"rc": rc, "saida": txt}
                with open(os.path.join(QC_OUT, f"porta3_{key}.txt"), "w", encoding="utf-8") as f:
                    f.write(txt)

    # Medida de .ctex das pecas da prova 3 (cor + normal) vs hoje
    pecas_cor = [
        "n1/env_torre01_piso_laje_tile_1024.png",
        "n1/env_torre01_piso_b_tile_1024.png",
        "n1/env_torre01_piso_c_tile_1024.png",
        "n1/env_pilar_torre01_192x448.png",
        "env_n1_peso_grande_224x239.png",
        "env_n1_mostrador_iv_2048.png",
    ]
    pecas_n = [
        "n1/env_torre01_piso_laje_tile_n_1024.png",
        "n1/env_torre01_piso_b_tile_n_1024.png",
        "n1/env_torre01_piso_c_tile_n_1024.png",
        "n1/env_pilar_torre01_n_192x448.png",
        "env_n1_peso_grande_n_224x239.png",
        "env_n1_mostrador_iv_n_2048.png",
    ]
    ctex = {
        "hoje_cor": ctex_sizes(HOJE, pecas_cor[:5]),
        "3d_cor": ctex_sizes(COPIA, pecas_cor),
        "3d_normal": ctex_sizes(COPIA, pecas_n),
    }

    resumo = {"porta1": {k: v["rc"] for k, v in p1_res.items()},
              "porta3": {k: v["rc"] for k, v in p3_res.items()},
              "ctex_bytes": ctex}
    with open(os.path.join(QC_OUT, "resumo_prova3.json"), "w", encoding="utf-8") as f:
        json.dump(resumo, f, ensure_ascii=False, indent=2)

    print("=== PORTA 1 (arte_qc --tela --nivel 1 --andar 1) ===")
    for k, v in p1_res.items():
        ver = [l for l in v["saida"].splitlines() if "arquivos," in l or "REPROVADO" in l or "passam" in l]
        print(f"  {k}: rc={v['rc']} | " + " / ".join(ver[-2:]))
    print("=== PORTA 3 (porta3_ruido.py) ===")
    for k, v in p3_res.items():
        print(f"--- {k} (rc={v['rc']}) ---")
        print(v["saida"].strip())
    print("=== CTEX (KB) ===")
    for g, d in ctex.items():
        tot = sum(d.values()) / 1024.0
        print(f"  {g}: total={tot:.1f} KB | " + ", ".join(f"{os.path.basename(k)}={v/1024:.1f}KB" for k, v in d.items()))


if __name__ == "__main__":
    main()
