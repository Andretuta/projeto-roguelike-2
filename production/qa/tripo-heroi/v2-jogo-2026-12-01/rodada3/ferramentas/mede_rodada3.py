# -*- coding: utf-8 -*-
"""mede_rodada3.py - medições completas da Rodada 3 do heroi v2 contra o atlas oficial (e rodada 2):
  1. Ciano em TODOS os 88 quadros ne (por quadro, min, max, media, % do cabelo, lista abaixo de 28 px) + frente se;
  2. Pixels de tinta dentro do miolo do cabelo branco de costas (idle ne q0, q6 e geral: R2 vs R3);
  3. Luz L* (CIELAB) do cabelo branco e do casaco no atlas (v2 R3 x oficial), em idle se/ne e media geral;
  4. VRAM e tamanho do atlas final (v2 R3 x oficial).

Uso: python -I mede_rodada3.py <atlas_ofic.json> <atlas_r2.json> <atlas_r3.json> <cabecas_r3.json> <info_v1.json> <out.json>
"""
import json
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

p_of, p_r2, p_r3, p_cab, p_i1, p_out = sys.argv[1:7]

ANIMS = [("idle", 12), ("corrida", 10), ("ataque1", 12), ("ataque2", 12), ("ataque3", 16), ("esquiva", 6), ("morte", 20)]


def srgb_lin(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lstar_u8(rgb_u8):
    rgb = rgb_u8.astype(np.float32) / 255.0
    y = 0.2126 * srgb_lin(rgb[..., 0]) + 0.7152 * srgb_lin(rgb[..., 1]) + 0.0722 * srgb_lin(rgb[..., 2])
    return np.where(y > 0.008856, 116.0 * np.cbrt(y) - 16.0, 903.3 * y)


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


meta_of, fr_of = carrega_atlas(p_of)
meta_r2, fr_r2 = carrega_atlas(p_r2)
meta_r3, fr_r3 = carrega_atlas(p_r3)
cab_r3 = json.load(open(p_cab, encoding="utf-8"))
i1 = json.load(open(p_i1, encoding="utf-8"))
cab_of = {f"{an}_{it['_dir']}_{it['k']:02d}": it["cabeca_px"] for an, _ in ANIMS for it in i1["e2"]["diag"][an]}

yy, xx = np.mgrid[0:256, 0:256]


def mede_ciano_quadro(fr, hx, hy):
    perto = ((xx - hx) ** 2 + (yy - hy) ** 2) <= 34 ** 2
    f16 = fr.astype(np.int16)
    rr, gg, bb, al = f16[..., 0], f16[..., 1], f16[..., 2], f16[..., 3] > 200
    cy = perto & al & (bb >= 145) & (gg >= 135) & ((np.minimum(gg, bb) - rr) >= 45)
    # cabelo branco (frio/neutro claro na cabeca, fora pele/ciano)
    wh = perto & al & (~cy) & (rr > 145) & (gg > 145) & (bb > 155) & ((rr - bb) < 28) & ((bb - rr) < 42)
    n_cy = int(cy.sum())
    n_wh = int(wh.sum())
    pct = round(100.0 * n_cy / max(1, n_cy + n_wh), 1)
    return n_cy, n_wh, pct


# 1) Tabela completa de ciano em TODOS os 88 quadros ne e 88 se (R3)
ciano_r3 = {"se": {}, "ne": {}}
abaixo_28_ne = []
for d in ("se", "ne"):
    for an, nq in ANIMS:
        por_q = []
        for k in range(nq):
            hx, hy = cab_r3[f"{an}_{d}_{k:02d}"]
            n_cy, n_wh, pct = mede_ciano_quadro(fr_r3[an][d][k], hx, hy)
            por_q.append({"k": k, "ciano_px": n_cy, "branco_px": n_wh, "pct_ciano": pct})
            if d == "ne" and n_cy < 28:
                abaixo_28_ne.append({"anim": an, "k": k, "ciano_px": n_cy})
        cs = [x["ciano_px"] for x in por_q]
        ps = [x["pct_ciano"] for x in por_q]
        ciano_r3[d][an] = {
            "min_px": min(cs),
            "min_q": min(por_q, key=lambda x: x["ciano_px"])["k"],
            "max_px": max(cs),
            "media_px": round(sum(cs) / len(cs), 1),
            "media_pct": round(sum(ps) / len(ps), 1),
            "por_quadro": por_q,
        }

# 2) Tinta interna no cabelo branco de costas (idle ne q0 e q6: R2 vs R3)
def conta_tinta_interna_cabelo(fr, hx, hy):
    al = fr[..., 3] > 200
    # longe do contorno externo (erosao de 3 px)
    miolo = ndimage.binary_erosion(al, iterations=3)
    L = lstar_u8(fr[..., :3])
    # pixels de tinta (L* < 22) cercados por cabelo branco/claro (vizinhos 5x5 tem mediana L* > 70 e frio B>=R-15)
    f16 = fr.astype(np.int16)
    cab_claro = al & (L > 65.0) & ((f16[..., 2] - f16[..., 0]) >= -12)
    viz_cab = ndimage.uniform_filter(cab_claro.astype(np.float32), size=5) > 0.35
    perto = ((xx - hx) ** 2 + (yy - hy) ** 2) <= 30 ** 2
    tinta_dentro = perto & miolo & (L < 24.0) & viz_cab
    return int(tinta_dentro.sum())

tinta_cabelo_ne = {}
for k in (0, 6):
    hx, hy = cab_r3[f"idle_ne_{k:02d}"]
    tinta_cabelo_ne[f"idle_ne_q{k}"] = {
        "r2_px": conta_tinta_interna_cabelo(fr_r2["idle"]["ne"][k], hx, hy),
        "r3_px": conta_tinta_interna_cabelo(fr_r3["idle"]["ne"][k], hx, hy),
    }

# 3) Luz L* (CIELAB) do cabelo branco e do casaco no atlas (oficial x v2 R3)
def mede_L_cabelo_e_casaco(frames, cab_map):
    out = {"idle_se": {}, "idle_ne": {}, "geral_se": {}, "geral_ne": {}}

    def stats(Ls, rgbs):
        if len(Ls) == 0:
            return None
        qs = np.percentile(Ls, [15, 50, 85])
        mr = rgbs.mean(axis=0)
        return {
            "n_px": int(len(Ls)),
            "L_mean": round(float(Ls.mean()), 2),
            "L_p15": round(float(qs[0]), 2),
            "L_p50": round(float(qs[1]), 2),
            "L_p85": round(float(qs[2]), 2),
            "rgb_mean": [round(float(v), 1) for v in mr],
        }

    def extrai(fr, hx, hy, eh_idle=False):
        L = lstar_u8(fr[..., :3])
        f16 = fr.astype(np.int16)
        r, g, b, al = f16[..., 0], f16[..., 1], f16[..., 2], f16[..., 3] > 200
        perto = ((xx - hx) ** 2 + (yy - hy) ** 2) <= 34 ** 2
        cy = perto & al & (b >= 145) & (g >= 135) & ((np.minimum(g, b) - r) >= 45)
        # cabelo branco (claro frio/neutro na cabeca, fora pele e ciano)
        # inclui tom creme-branco do cabelo oficial (R - B ate 35, L* >= 62, acima do queixo)
        pele = (r > 150) & ((r - g) > 20) & ((g - b) > 15) & (b < 155)
        cab = perto & al & (~cy) & (~pele) & (L >= 62.0) & ((r - b) < 38) & ((b - r) < 42)
        # casaco: abaixo da cabeca (y > hy + 16), fora ciano/espada (B - R < 15), fora pele/bota/calca (L* >= 58, R-B < 75)
        zona_casaco = (yy > hy + 16) & (yy < 205) if not eh_idle else ((yy >= 130) & (yy < 195) & (xx >= 85) & (xx < 170))
        cas = zona_casaco & al & (~pele) & (L >= 58.0) & (r > 140) & (g > 130) & (b > 110) & ((r - b) < 75) & ((b - r) < 15)
        return L[cab], fr[cab, :3], L[cas], fr[cas, :3]

    for d in ("se", "ne"):
        hx, hy = cab_map[f"idle_{d}_00"]
        lc, rc, lco, rco = extrai(frames["idle"][d][0], hx, hy, eh_idle=True)
        out[f"idle_{d}"] = {"cabelo_branco": stats(lc, rc), "casaco": stats(lco, rco)}

        all_lc, all_rc, all_lco, all_rco = [], [], [], []
        for an, nq in ANIMS:
            if an == "morte":
                continue
            for k in range(nq):
                hx, hy = cab_map[f"{an}_{d}_{k:02d}"]
                lc, rc, lco, rco = extrai(frames[an][d][k], hx, hy, eh_idle=False)
                if len(lc): all_lc.append(lc); all_rc.append(rc)
                if len(lco): all_lco.append(lco); all_rco.append(rco)
        out[f"geral_{d}"] = {
            "cabelo_branco": stats(np.concatenate(all_lc), np.concatenate(all_rc)),
            "casaco": stats(np.concatenate(all_lco), np.concatenate(all_rco)),
        }
    return out


def vram_info(p_json, meta):
    w, h = meta["size"]
    nw, nh = w // 2, h // 2
    v_tot = w * h * 4 + nw * nh * 4
    return {
        "size": [w, h],
        "normal_size": [nw, nh],
        "vram_sem_mip_mb": round(v_tot / 1048576.0, 2),
        "vram_com_mip_mb": round((v_tot * 4.0 / 3.0) / 1048576.0, 2),
        "png_cor_kb": round(os.path.getsize(p_json[:-5] + ".png") / 1024.0, 1),
        "png_n_kb": round(os.path.getsize(p_json[:-5] + "_n.png") / 1024.0, 1),
    }


luz_of = mede_L_cabelo_e_casaco(fr_of, cab_of)
luz_r3 = mede_L_cabelo_e_casaco(fr_r3, cab_r3)

res = {
    "ciano_r3": ciano_r3,
    "ciano_ne_abaixo_28": abaixo_28_ne,
    "ciano_ne_min_global": min(ciano_r3["ne"][an]["min_px"] for an, _ in ANIMS),
    "tinta_interna_cabelo_ne": tinta_cabelo_ne,
    "luz_L_oficial": luz_of,
    "luz_L_v2_r3": luz_r3,
    "vram_oficial": vram_info(p_of, meta_of),
    "vram_v2_r2": vram_info(p_r2, meta_r2),
    "vram_v2_r3": vram_info(p_r3, meta_r3),
}
with open(p_out, "w", encoding="utf-8") as fh:
    json.dump(res, fh, ensure_ascii=False, indent=2)

print("=== CIANO NE (88 QUADROS) - RODADA 3 ===")
for an, _ in ANIMS:
    r = ciano_r3["ne"][an]
    print(f"  {an:8s} ne: min={r['min_px']:3d}px (q{r['min_q']:02d})  max={r['max_px']:3d}px  med={r['media_px']:5.1f}px  pct_med={r['media_pct']:4.1f}%")
print("ABAIXO_28_NE:", abaixo_28_ne)
print(f"FRENTE idle se q0: {ciano_r3['se']['idle']['por_quadro'][0]}")
print(f"COSTAS idle ne q0: {ciano_r3['ne']['idle']['por_quadro'][0]}")
print("TINTA INTERNA CABELO NE (R2 vs R3):", tinta_cabelo_ne)
print("=== LUZ L* CABELO E CASACO (OFICIAL vs V2 R3) ===")
for k in ("idle_se", "idle_ne", "geral_se", "geral_ne"):
    print(f"  {k} CABELO: OF L={luz_of[k]['cabelo_branco']['L_mean']} (p50={luz_of[k]['cabelo_branco']['L_p50']}, rgb={luz_of[k]['cabelo_branco']['rgb_mean']}) | "
          f"R3 L={luz_r3[k]['cabelo_branco']['L_mean']} (p50={luz_r3[k]['cabelo_branco']['L_p50']}, rgb={luz_r3[k]['cabelo_branco']['rgb_mean']})")
    print(f"  {k} CASACO: OF L={luz_of[k]['casaco']['L_mean']} (p50={luz_of[k]['casaco']['L_p50']}, rgb={luz_of[k]['casaco']['rgb_mean']}) | "
          f"R3 L={luz_r3[k]['casaco']['L_mean']} (p50={luz_r3[k]['casaco']['L_p50']}, rgb={luz_r3[k]['casaco']['rgb_mean']})")
print("VRAM OFICIAL:", res["vram_oficial"])
print("VRAM V2_R3  :", res["vram_v2_r3"])
print("MEDE_R3_OK", p_out)
