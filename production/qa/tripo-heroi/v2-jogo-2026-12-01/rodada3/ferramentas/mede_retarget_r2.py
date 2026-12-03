# -*- coding: utf-8 -*-
"""mede_retarget_r2.py - mede item por item da rodada 2 do heroi v2 contra o heroi oficial:
  - Item 1: ponta da espada e mao (R e L) quadro a quadro em todas as 7 animacoes (se e ne),
            desvio absoluto e relativo ao ombro (fora largura/altura do corpo), desvio angular 3D da lamina,
            e arco do golpe 1 (alvo ~177 deg);
  - Item 3: % de ciano no cabelo visto de frente e pixels de ciano de costas (em todas as animacoes);
  - Item 4: media RGB e quantis (p15/p50/p85) do casaco marfim oficial vs v2 R2;
  - Item 6: engrenagem dourada do cinto (pixels e cor media);
  - Item 7: VRAM exata do atlas final (RGBA + _n meia resolucao, com e sem mipmaps).

Uso: python -I mede_retarget_r2.py <diag_v1_info.json> <v2_r2_info.json> <atlas_ofic.json> <atlas_v2.json> <cabecas_v2.json> <out.json>
"""
import json
import math
import os
import sys
import numpy as np
from PIL import Image

p_i1, p_i2, p_of, p_nv, p_cab, p_out = sys.argv[1:7]

i1 = json.load(open(p_i1, encoding="utf-8"))
i2 = json.load(open(p_i2, encoding="utf-8"))
cab = json.load(open(p_cab, encoding="utf-8"))

ANIMS = [("idle", 12), ("corrida", 10), ("ataque1", 12), ("ataque2", 12), ("ataque3", 16), ("esquiva", 6), ("morte", 20)]


def carrega_atlas(p_json):
    meta = json.load(open(p_json, encoding="utf-8"))
    arr = np.asarray(Image.open(p_json[:-5] + ".png").convert("RGBA"))
    out = {}
    for an, ds in meta["animations"].items():
        out[an] = {}
        for d, rs in ds.items():
            fs = []
            for r in rs:
                c = np.zeros((256, 256, 4), np.uint8)
                c[r["oy"]:r["oy"] + r["h"], r["ox"]:r["ox"] + r["w"]] = arr[r["y"]:r["y"] + r["h"], r["x"]:r["x"] + r["w"]]
                fs.append(c)
            out[an][d] = fs
    return meta, out


def dist(p, q):
    return math.hypot(p[0] - q[0], p[1] - q[1])


def ang_3d(u, v):
    dot = max(-1.0, min(1.0, sum(a * b for a, b in zip(u, v))))
    return math.degrees(math.acos(dot))


# 1) Retarget: ponta, mao R, mao L, ombro, angulo da lamina em todos os quadros
ret = {}
for an, nq in ANIMS:
    ret[an] = {}
    for d in ("se", "ne"):
        d1 = sorted([x for x in i1["e2"]["diag"][an] if x["_dir"] == d], key=lambda x: x["k"])
        d2 = sorted([x for x in i2["e2"]["diag"][an] if x["_dir"] == d], key=lambda x: x["k"])
        per_k = []
        for a, b in zip(d1, d2):
            dt_abs = dist(a["ponta_px"], b["ponta_px"])
            dp_abs = dist(a["punho_px"], b["punho_px"])
            dmr_abs = dist(a["mao_r_px"], b["mao_r_px"])
            dml_abs = dist(a["mao_l_px"], b["mao_l_px"])
            do = dist(a["ombro_px"], b["ombro_px"])
            dt_rel = dist([a["ponta_px"][0] - a["ombro_px"][0], a["ponta_px"][1] - a["ombro_px"][1]],
                          [b["ponta_px"][0] - b["ombro_px"][0], b["ponta_px"][1] - b["ombro_px"][1]])
            dmr_rel = dist([a["mao_r_px"][0] - a["ombro_px"][0], a["mao_r_px"][1] - a["ombro_px"][1]],
                           [b["mao_r_px"][0] - b["ombro_px"][0], b["mao_r_px"][1] - b["ombro_px"][1]])
            dp_rel = dist([a["punho_px"][0] - a["ombro_px"][0], a["punho_px"][1] - a["ombro_px"][1]],
                          [b["punho_px"][0] - b["ombro_px"][0], b["punho_px"][1] - b["ombro_px"][1]])
            ang = ang_3d(a["lamina_dir_mundo"], b["lamina_dir_mundo"])
            per_k.append({
                "k": a["k"],
                "ponta_abs_px": round(dt_abs, 2),
                "mao_r_abs_px": round(dmr_abs, 2),
                "mao_l_abs_px": round(dml_abs, 2),
                "punho_abs_px": round(dp_abs, 2),
                "ombro_diff_px": round(do, 2),
                "ponta_rel_ombro_px": round(dt_rel, 2),
                "mao_r_rel_ombro_px": round(dmr_rel, 2),
                "punho_rel_ombro_px": round(dp_rel, 2),
                "lamina_ang_deg": round(ang, 2),
            })
        ret[an][d] = {
            "max_ponta_rel_px": max(x["ponta_rel_ombro_px"] for x in per_k),
            "max_ponta_rel_q": max(per_k, key=lambda x: x["ponta_rel_ombro_px"])["k"],
            "max_mao_r_rel_px": max(x["mao_r_rel_ombro_px"] for x in per_k),
            "max_mao_r_rel_q": max(per_k, key=lambda x: x["mao_r_rel_ombro_px"])["k"],
            "max_ponta_abs_px": max(x["ponta_abs_px"] for x in per_k),
            "max_mao_r_abs_px": max(x["mao_r_abs_px"] for x in per_k),
            "max_mao_l_abs_px": max(x["mao_l_abs_px"] for x in per_k),
            "max_ombro_diff_px": max(x["ombro_diff_px"] for x in per_k),
            "max_lamina_ang_deg": max(x["lamina_ang_deg"] for x in per_k),
            "por_quadro": per_k,
        }

# Arco do golpe 1
arcos = {}
for lbl, inf in (("oficial", i1), ("v2_r2", i2)):
    arcos[lbl] = {}
    for d in ("se", "ne"):
        ds = sorted([x for x in inf["e2"]["diag"]["ataque1"] if x["_dir"] == d], key=lambda x: x["k"])
        az = [x["lamina_az_el"][0] for x in ds]
        def soma_az(a, b):
            return round(sum(abs((az[j + 1] - az[j] + 180) % 360 - 180) for j in range(a, b)), 2)
        def dir_ang(a, b):
            return round(ang_3d(ds[a]["lamina_dir_mundo"], ds[b]["lamina_dir_mundo"]), 2)
        arcos[lbl][d] = {
            "q2_q6_az_deg": soma_az(2, 6),
            "q2_q6_direto_deg": dir_ang(2, 6),
            "q3_q6_az_deg": soma_az(3, 6),
            "q2_q7_az_deg": soma_az(2, 7),
        }

# 2) Cores do casaco, ciano e engrenagem no atlas final
meta_of, fr_of = carrega_atlas(p_of)
meta_nv, fr_nv = carrega_atlas(p_nv)


def mede_aparencia(frames, cab_map):
    out = {"casaco_idle": {}, "cabelo_idle": {}, "engrenagem_idle_se": {}}
    for d in ("se", "ne"):
        c2 = frames["idle"][d][0]
        sub = c2[130:195, 85:170].astype(np.float32)
        r, g, b, a = sub[..., 0], sub[..., 1], sub[..., 2], sub[..., 3]
        L = 0.299 * r + 0.587 * g + 0.114 * b
        coat = (a > 200) & (L > 135) & (r > 140) & (g > 130) & (b > 110) & ((r - b) < 75) & ((b - r) < 15)
        rgb = sub[coat, :3]
        qs = np.percentile(rgb, [15, 50, 85], axis=0)
        m = rgb.mean(axis=0)
        out["casaco_idle"][d] = {
            "n": int(coat.sum()),
            "mean_rgb": [round(float(v), 1) for v in m],
            "r_minus_b": round(float(m[0] - m[2]), 1),
            "g_minus_b": round(float(m[1] - m[2]), 1),
            "p15": [round(float(v), 1) for v in qs[0]],
            "p50": [round(float(v), 1) for v in qs[1]],
            "p85": [round(float(v), 1) for v in qs[2]],
        }
        hx, hy = cab_map[f"idle_{d}_00"]
        yy, xx = np.mgrid[0:256, 0:256]
        perto = ((xx - hx) ** 2 + (yy - hy) ** 2) <= 34 ** 2
        f16 = c2.astype(np.int16)
        rr, gg, bb, al = f16[..., 0], f16[..., 1], f16[..., 2], f16[..., 3] > 200
        cy = perto & al & (bb >= 145) & (gg >= 135) & ((np.minimum(gg, bb) - rr) >= 45)
        wh = perto & al & (yy < hy + 14) & (~cy) & (rr > 155) & (gg > 155) & (bb > 165) & (np.abs(rr - bb) < 40)
        out["cabelo_idle"][d] = {
            "ciano_px": int(cy.sum()),
            "branco_px": int(wh.sum()),
            "pct_ciano": round(100.0 * float(cy.sum()) / max(1, int(cy.sum() + wh.sum())), 1),
        }
        if d == "se":
            subg = c2[140:175, 110:155].astype(np.float32)
            rg, gg2, bg2, ag = subg[..., 0], subg[..., 1], subg[..., 2], subg[..., 3]
            gold = (ag > 200) & (rg > 140) & (gg2 > 100) & (bg2 < 110) & ((rg - bg2) > 55) & ((gg2 - bg2) > 30)
            out["engrenagem_idle_se"] = {
                "n_px": int(gold.sum()),
                "mean_rgb": [round(float(v), 1) for v in subg[gold, :3].mean(axis=0)] if gold.any() else None,
            }
    return out


# 3) VRAM do atlas
def vram_info(p_json, meta):
    w, h = meta["size"]
    nw, nh = w // 2, h // 2
    v_cor = w * h * 4
    v_nor = nw * nh * 4
    v_tot = v_cor + v_nor
    p_png = p_json[:-5] + ".png"
    p_n = p_json[:-5] + "_n.png"
    return {
        "size": [w, h],
        "normal_size": [nw, nh],
        "vram_sem_mip_mb": round(v_tot / 1048576.0, 2),
        "vram_com_mip_mb": round((v_tot * 4.0 / 3.0) / 1048576.0, 2),
        "png_cor_kb": round(os.path.getsize(p_png) / 1024.0, 1),
        "png_n_kb": round(os.path.getsize(p_n) / 1024.0, 1),
    }


# Cabecas do oficial para medir cabelo do oficial
cab_of = {f"{an}_{it['_dir']}_{it['k']:02d}": it["cabeca_px"] for an, _ in ANIMS for it in i1["e2"]["diag"][an]}

res = {
    "retarget_desvios": ret,
    "arco_ataque1": arcos,
    "aparencia_oficial": mede_aparencia(fr_of, cab_of),
    "aparencia_v2_r2": mede_aparencia(fr_nv, cab),
    "vram_oficial": vram_info(p_of, meta_of),
    "vram_v2_r2": vram_info(p_nv, meta_nv),
}
with open(p_out, "w", encoding="utf-8") as fh:
    json.dump(res, fh, ensure_ascii=False, indent=2)

print("=== RESUMO MEDIDAS RODADA 2 ===")
for an, _ in ANIMS:
    for d in ("se", "ne"):
        r = ret[an][d]
        print(f"  {an:8s} {d}: rel_ombro(ponta<={r['max_ponta_rel_px']:4.1f}px@q{r['max_ponta_rel_q']:02d}, maoR<={r['max_mao_r_rel_px']:3.1f}px) | abs(ponta<={r['max_ponta_abs_px']:4.1f}, maoR<={r['max_mao_r_abs_px']:4.1f}) | ang<={r['max_lamina_ang_deg']:.2f}deg")
print("ARCO A1:", json.dumps(arcos))
print("CASACO OFICIAL:", json.dumps(res["aparencia_oficial"]["casaco_idle"]))
print("CASACO V2_R2  :", json.dumps(res["aparencia_v2_r2"]["casaco_idle"]))
print("CABELO OFICIAL:", json.dumps(res["aparencia_oficial"]["cabelo_idle"]))
print("CABELO V2_R2  :", json.dumps(res["aparencia_v2_r2"]["cabelo_idle"]))
print("ENGRENAGEM OFICIAL:", res["aparencia_oficial"]["engrenagem_idle_se"], "| V2_R2:", res["aparencia_v2_r2"]["engrenagem_idle_se"])
print("VRAM OFICIAL:", res["vram_oficial"])
print("VRAM V2_R2  :", res["vram_v2_r2"])
print("MEDE_R2_OK", p_out)
