#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""compara_render_jogo.py - compara o atlas do heroi com casaco consertado contra o atlas oficial.

Gera:
  1. 7 folhas lado a lado por animacao (folha_comp_<anim>.png):
     4 linhas = Oficial (se), Casaco consertado (se), Oficial (ne), Casaco consertado (ne);
  2. GIFs lado a lado a 1x (velocidade real do jogo) e 4x lento:
     - gifs/corrida_oficial_x_casaco{,_lento4x}.gif
     - gifs/combo_oficial_x_casaco{,_lento4x}.gif
     - gifs/esquiva_oficial_x_casaco{,_lento4x}.gif
     - gifs/morte_oficial_x_casaco{,_lento4x}.gif
  3. Medicoes completas em medidas_render_jogo.json:
     - pe de tras nos golpes (3D do info_e2.json + 2D da imagem do atlas);
     - emenda com o idle (3D punho/ponta + diferenca 2D de pixels);
     - tamanho do boneco no quadro de 256 px (largura, altura, margens, estouro de borda);
     - mecha ciano (pixels num raio de 34 px da cabeca em todos os 176 quadros);
     - mudancas por quadro (pixels alterados, visibilidade das botas perto do chao)
       contra o OFICIAL (etapa 4) e tambem contra a ETAPA 5 (isolando so o efeito do casaco).
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

FUNDO = (22, 32, 58, 255)
TINTA = (244, 234, 213, 255)
CIANO = (63, 224, 232, 255)
AMARELO = (255, 224, 120, 255)
VERMELHO = (255, 110, 110, 255)
AX, AY = 45.2548, 22.6274

ANIMS = [
    ("idle", 12),
    ("corrida", 10),
    ("ataque1", 12),
    ("ataque2", 12),
    ("ataque3", 16),
    ("esquiva", 6),
    ("morte", 20),
]

GOLPE_SPEC = {
    "ataque1": ([3, 4, 5], 0.07, 0.08, 0.15),
    "ataque2": ([3, 4, 5], 0.07, 0.08, 0.15),
    "ataque3": ([4, 4, 8], 0.14, 0.10, 0.31),
}
ATE_RECOLHE = {"ataque1": 8, "ataque2": 8, "ataque3": 11}


def carrega_atlas_quadros(atlas_json_path: str):
    """Reconstroi todos os quadros 256x256 RGBA a partir de um atlas trimmed_atlas_v1."""
    meta = json.load(open(atlas_json_path, encoding="utf-8"))
    png_path = atlas_json_path[:-5] + ".png"
    arr = np.asarray(Image.open(png_path).convert("RGBA"))
    out = {}
    for an, dirs in meta["animations"].items():
        out[an] = {}
        for d, recs in dirs.items():
            frames = []
            for rec in recs:
                x, y, w, h, ox, oy = (int(rec[k]) for k in ("x", "y", "w", "h", "ox", "oy"))
                canvas = np.zeros((256, 256, 4), dtype=np.uint8)
                canvas[oy:oy + h, ox:ox + w] = arr[y:y + h, x:x + w]
                frames.append(canvas)
            out[an][d] = frames
    return meta, out


def tempos_golpe(fases, wind, act, rec):
    out = []
    for n, dur, t0 in ((fases[0], wind, 0.0), (fases[1], act, wind), (fases[2], rec, wind + act)):
        out += [t0 + dur * i / n for i in range(n)]
    return out


def quadro_no_instante(spec, t):
    ts = tempos_golpe(*spec)
    k = 0
    for i, ti in enumerate(ts):
        if t + 1e-9 >= ti:
            k = i
    return k


def avanco_px(spec, d, t):
    _, w, ac, _ = spec
    u = 0.4 * min(t / (w + ac), 1.0)
    gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
    return (gx - gy) * AX, (gx + gy) * AY


def salva_gif(frames_rgba, durs_ms, path, lento=False):
    fr = [f.convert("RGB").quantize(colors=256, method=Image.Quantize.MEDIANCUT) for f in frames_rgba]
    fr[0].save(
        path, save_all=True, append_images=fr[1:],
        duration=[d * (4 if lento else 1) for d in durs_ms],
        loop=0, optimize=True,
    )


def mede_botas_quadro(fr_rgba: np.ndarray):
    crop = fr_rgba.astype(np.int16)
    r, g, b, a = crop[:, :, 0], crop[:, :, 1], crop[:, :, 2], crop[:, :, 3] > 200
    yy = np.arange(256)[:, None] - 224
    m = a & (yy >= -40) & (r >= 50) & (r <= 185) & ((r - b) >= 14) & (r > g) & (g >= 25)
    lab, n = ndimage.label(m)
    tam = ndimage.sum(m, lab, range(1, n + 1)) if n else []
    ordem = sorted(range(n), key=lambda i: -tam[i])[:2]
    out = []
    for i in ordem:
        if tam[i] < 25:
            continue
        ys, xs = np.where(lab == i + 1)
        ymax = ys.max()
        base = xs[ys >= ymax - 1]
        out.append({"x": float(base.mean() - 128), "y": float(ymax - 224), "px": int(tam[i])})
    return sorted(out, key=lambda d: d["x"]), int(m.sum())


def mede_pe_2d(frames_dict):
    res = {}
    for an, spec in GOLPE_SPEC.items():
        ts = tempos_golpe(*spec)
        lunge_t = spec[1] + spec[2]
        res[an] = {}
        for d in ("se", "ne"):
            linhas = []
            for k, t in enumerate(ts):
                u = 0.4 * min(t / lunge_t, 1.0)
                gx, gy = (u, 0.0) if d == "se" else (0.0, -u)
                mx, my = (gx - gy) * AX, (gx + gy) * AY
                bs, px_bota = mede_botas_quadro(frames_dict[an][d][k])
                linhas.append({
                    "k": k, "px_bota": px_bota,
                    "botas_mundo_px": [[round(b_["x"] + mx, 1), round(b_["y"] + my, 1)] for b_ in bs],
                })
            ate = ATE_RECOLHE[an]
            xs = [l["botas_mundo_px"][0][0] for l in linhas[:ate + 1] if l["botas_mundo_px"]]
            ys = [l["botas_mundo_px"][0][1] for l in linhas[:ate + 1] if l["botas_mundo_px"]]
            res[an][d] = {
                "pe_tras_x_faixa": round(max(xs) - min(xs), 1) if xs else None,
                "pe_tras_y_faixa": round(max(ys) - min(ys), 1) if ys else None,
                "quadros_lidos": len(xs),
                "min_px_bota": min(l["px_bota"] for l in linhas),
            }
    return res


def mede_pe_3d_e_emenda(info_e2_path: str):
    info = json.load(open(info_e2_path, encoding="utf-8"))
    diag = info["e2"]["diag"]
    out = {"pe_tras_3d": {}, "emenda_idle_3d": {}, "erro_ik_max": {}}
    idle_ref = {}
    for item in diag["idle"]:
        if item["k"] == 0:
            idle_ref[item["_dir"]] = item
    for an in ("ataque1", "ataque2", "ataque3"):
        out["pe_tras_3d"][an] = {}
        out["emenda_idle_3d"][an] = {}
        out["erro_ik_max"][an] = {}
        for d in ("se", "ne"):
            ls = sorted([x for x in diag[an] if x["_dir"] == d], key=lambda x: x["k"])
            ate = ATE_RECOLHE[an]
            xs = [x["bola_tras_jogo_px"][0] for x in ls[:ate + 1]]
            ys = [x["bola_tras_jogo_px"][1] for x in ls[:ate + 1]]
            out["pe_tras_3d"][an][d] = {
                "x_faixa_px": round(max(xs) - min(xs), 2),
                "y_faixa_px": round(max(ys) - min(ys), 2),
            }
            ik_max = max(max(x["erro_ik"].values()) for x in ls if x.get("erro_ik"))
            out["erro_ik_max"][an][d] = round(ik_max, 4)
            iref = idle_ref[d]
            def dist2(a, b):
                return round(float(np.hypot(a[0] - b[0], a[1] - b[1])), 2)
            out["emenda_idle_3d"][an][d] = {
                "q0_punho_px": dist2(ls[0]["punho_px"], iref["punho_px"]),
                "q0_ponta_px": dist2(ls[0]["ponta_px"], iref["ponta_px"]),
                "qfim_punho_px": dist2(ls[-1]["punho_px"], iref["punho_px"]),
                "qfim_ponta_px": dist2(ls[-1]["ponta_px"], iref["ponta_px"]),
            }
    return out, info


def mede_caixa_e_mecha(frames_dict, cabecas):
    yy, xx = np.mgrid[0:256, 0:256]
    caixas = {}
    mecha = {}
    estouros_borda = []
    abaixo_28 = []
    for an, nq in ANIMS:
        caixas[an] = {}
        mecha[an] = {}
        for d in ("se", "ne"):
            ws, hs, x0s, x1s, y0s, y1s = [], [], [], [], [], []
            mc = []
            for k in range(nq):
                fr = frames_dict[an][d][k]
                vis = fr[..., 3] > 8
                ys_, xs_ = np.where(vis)
                x0, x1 = int(xs_.min()), int(xs_.max())
                y0, y1 = int(ys_.min()), int(ys_.max())
                w, h = x1 - x0 + 1, y1 - y0 + 1
                ws.append(w); hs.append(h)
                x0s.append(x0); x1s.append(x1); y0s.append(y0); y1s.append(y1)
                if x0 <= 2 or x1 >= 253 or y0 <= 2 or y1 >= 253:
                    estouros_borda.append({"anim": an, "dir": d, "k": k, "bbox": [x0, y0, x1, y1], "w": w, "h": h})
                # mecha ciano (mesmo criterio de checa_mecha_e3.py)
                f16 = fr.astype(np.int16)
                r, g, b, al = f16[..., 0], f16[..., 1], f16[..., 2], f16[..., 3] > 200
                cy = al & (b >= 145) & (g >= 135) & ((np.minimum(g, b) - r) >= 45)
                hx, hy = cabecas[f"{an}_{d}_{k:02d}"]
                cnt = int((cy & ((xx - hx) ** 2 + (yy - hy) ** 2 <= 34 ** 2)).sum())
                mc.append(cnt)
                if cnt < 28 and an != "morte":
                    abaixo_28.append(f"{an} {d} q{k}: {cnt} px")
            caixas[an][d] = {
                "w_min": min(ws), "w_max": max(ws),
                "h_min": min(hs), "h_max": max(hs),
                "x_min": min(x0s), "x_max": max(x1s),
                "y_min": min(y0s), "y_max": max(y1s),
            }
            mecha[an][d] = {"min": min(mc), "max": max(mc), "por_quadro": mc}
    return caixas, mecha, estouros_borda, abaixo_28


def mede_diff_quadros(base_frames, novo_frames):
    out = {}
    for an, nq in ANIMS:
        out[an] = {}
        for d in ("se", "ne"):
            per_k = []
            for k in range(nq):
                a = base_frames[an][d][k].astype(np.int16)
                b = novo_frames[an][d][k].astype(np.int16)
                vis = (a[..., 3] > 20) | (b[..., 3] > 20)
                diff = np.abs(a - b).max(axis=-1) > 12
                n_diff = int((vis & diff).sum())
                n_vis = max(1, int(vis.sum()))
                _, bota_a = mede_botas_quadro(base_frames[an][d][k])
                _, bota_b = mede_botas_quadro(novo_frames[an][d][k])
                per_k.append({
                    "k": k,
                    "px_diff": n_diff,
                    "pct_diff": round(100.0 * n_diff / n_vis, 2),
                    "bota_px_antes": bota_a,
                    "bota_px_depois": bota_b,
                    "bota_delta_px": bota_b - bota_a,
                })
            out[an][d] = per_k
    return out


def gera_folhas_por_animacao(ofic_frames, novo_frames, saida_dir):
    geradas = []
    for an, nq in ANIMS:
        cell = 192 if nq <= 12 else 144
        left_w = 185
        top_h = 34
        W = left_w + nq * cell
        H = top_h + 4 * cell
        img = Image.new("RGBA", (W, H), FUNDO)
        dr = ImageDraw.Draw(img)
        dr.text(
            (10, 10),
            f"{an.upper()} ({nq} quadros) | OFICIAL hoje (etapa 5) x CASACO CONSERTADO (mesmos parametros + 6 ossos Coat_*)",
            fill=TINTA,
        )
        ativos = set()
        if an in GOLPE_SPEC:
            f_ = GOLPE_SPEC[an][0]
            ativos = set(range(f_[0], f_[0] + f_[1]))
        rows = [
            ("Oficial (frente se)", ofic_frames[an]["se"], TINTA),
            ("Casaco (frente se)",  novo_frames[an]["se"], CIANO),
            ("Oficial (costas ne)", ofic_frames[an]["ne"], TINTA),
            ("Casaco (costas ne)",  novo_frames[an]["ne"], CIANO),
        ]
        for r, (rot, flist, cor_rot) in enumerate(rows):
            y0 = top_h + r * cell
            dr.rectangle([(0, y0), (left_w - 1, y0 + cell - 1)], fill=(16, 24, 44, 255), outline=(45, 62, 100, 255))
            dr.text((8, y0 + cell // 2 - 6), rot, fill=cor_rot)
            gy = y0 + int(round(224 * cell / 256))
            for k in range(nq):
                x0 = left_w + k * cell
                dr.rectangle([(x0, y0), (x0 + cell - 1, y0 + cell - 1)], outline=(42, 58, 96, 255))
                dr.line([(x0, gy), (x0 + cell, gy)], fill=(70, 96, 145, 160))
                im_k = Image.fromarray(flist[k], "RGBA").resize((cell, cell), Image.LANCZOS)
                img.alpha_composite(im_k, (x0, y0))
                is_at = k in ativos
                dr.text((x0 + 4, y0 + 3), f"q{k}" + (" ATIVO" if is_at else ""), fill=CIANO if is_at else TINTA)
            if r == 1:
                dr.line([(0, y0 + cell - 1), (W, y0 + cell - 1)], fill=(120, 145, 195, 255), width=2)
        p = os.path.join(saida_dir, f"folha_comp_{an}.png")
        img.convert("RGB").save(p, optimize=True)
        geradas.append(p)
    return geradas


def gera_gifs(ofic_frames, novo_frames, gif_dir):
    os.makedirs(gif_dir, exist_ok=True)
    gerados = []

    # 1) Combo dos 3 golpes (ataque1 -> ataque2 -> ataque3) com impulso real 0,4 U
    passo = 0.02
    golpes = ["ataque1", "ataque2", "ataque3"]
    CW, CH, TOP = 380, 300, 36
    frames, durs = [], []
    for ia, an in enumerate(golpes):
        tot = sum(GOLPE_SPEC[an][1:])
        n_steps = int(round(tot / passo))
        for i in range(n_steps):
            t = i * passo
            k = quadro_no_instante(GOLPE_SPEC[an], t)
            f_ = GOLPE_SPEC[an][0]
            ativo = f_[0] <= k < f_[0] + f_[1]
            bg = Image.new("RGBA", (CW * 2, TOP + 2 * CH), FUNDO)
            dr = ImageDraw.Draw(bg)
            dr.text(
                (10, 10),
                f"COMBO (1:1, impulso 0,4 U) | {an} q{k} t={int(round(t*1000))}ms" + (" ATIVO" if ativo else ""),
                fill=CIANO if ativo else TINTA,
            )
            for r, d in enumerate(("se", "ne")):
                ax_, ay_ = avanco_px(GOLPE_SPEC[an], d, t)
                base_x = ia * 18.1
                base_y = ia * (9.05 if d == "se" else -9.05)
                for c, (rot, src) in enumerate((("Oficial hoje (etapa 5)", ofic_frames), ("Casaco consertado", novo_frames))):
                    x0, y0 = c * CW, TOP + r * CH
                    chao = y0 + 250 + (20 if d == "ne" else -10)
                    px = x0 + 100 - 128 + base_x + ax_
                    py = chao - 224 + base_y + ay_
                    dr.line([(x0 + 8, chao), (x0 + CW - 8, chao)], fill=(70, 96, 145, 200))
                    bg.alpha_composite(Image.fromarray(src[an][d][k], "RGBA"), (int(round(px)), int(round(py))))
                    dr.text((x0 + 10, y0 + 4), f"{rot} | {'frente se' if d == 'se' else 'costas ne'}", fill=TINTA if c == 0 else CIANO)
                    if c:
                        dr.line([(x0, y0), (x0, y0 + CH)], fill=(90, 110, 150, 255))
            frames.append(bg)
            durs.append(int(passo * 1000))
    durs[-1] += 600
    for suf, lento in (("", False), ("_lento4x", True)):
        p = os.path.join(gif_dir, f"combo_oficial_x_casaco{suf}.gif")
        salva_gif(frames, durs, p, lento=lento)
        gerados.append(p)

    # 2) Corrida (20 fps = 50 ms), Esquiva (40 ms, 6q = 0,24 s ~ 0,22 s), Morte (40 ms, 20q = 0,8 s)
    for an, ms_1x, pausa_fim in (("corrida", 50, 0), ("esquiva", 40, 400), ("morte", 40, 800)):
        nq = len(novo_frames[an]["se"])
        CW2, CH2, TOP2 = 280, 276, 34
        fs, ds = [], []
        for k in range(nq):
            bg = Image.new("RGBA", (CW2 * 2, TOP2 + 2 * CH2), FUNDO)
            dr = ImageDraw.Draw(bg)
            dr.text((10, 9), f"{an.upper()} | q{k}/{nq-1} ({ms_1x} ms/q a 1x)", fill=TINTA)
            for r, d in enumerate(("se", "ne")):
                for c, (rot, src) in enumerate((("Oficial hoje", ofic_frames), ("Casaco consertado", novo_frames))):
                    x0, y0 = c * CW2, TOP2 + r * CH2
                    ox = x0 + (CW2 - 256) // 2
                    oy = y0 + 18
                    dr.line([(x0 + 8, oy + 224), (x0 + CW2 - 8, oy + 224)], fill=(70, 96, 145, 200))
                    bg.alpha_composite(Image.fromarray(src[an][d][k], "RGBA"), (ox, oy))
                    dr.text((x0 + 10, y0 + 3), f"{rot} | {'frente se' if d == 'se' else 'costas ne'}", fill=TINTA if c == 0 else CIANO)
                    if c:
                        dr.line([(x0, y0), (x0, y0 + CH2)], fill=(90, 110, 150, 255))
            fs.append(bg)
            ds.append(ms_1x)
        if pausa_fim:
            ds[-1] += pausa_fim
        for suf, lento in (("", False), ("_lento4x", True)):
            p = os.path.join(gif_dir, f"{an}_oficial_x_casaco{suf}.gif")
            salva_gif(fs, ds, p, lento=lento)
            gerados.append(p)
    return gerados


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--oficial", required=True)
    ap.add_argument("--etapa5", default="")
    ap.add_argument("--novo", required=True)
    ap.add_argument("--info-e2", required=True)
    ap.add_argument("--cabecas", required=True)
    ap.add_argument("--saida", required=True)
    a = ap.parse_args()
    os.makedirs(a.saida, exist_ok=True)

    meta_of, fr_of = carrega_atlas_quadros(a.oficial)
    meta_nv, fr_nv = carrega_atlas_quadros(a.novo)
    fr_e5 = carrega_atlas_quadros(a.etapa5)[1] if a.etapa5 and os.path.exists(a.etapa5) else None
    cabecas = json.load(open(a.cabecas, encoding="utf-8"))

    folhas = gera_folhas_por_animacao(fr_of, fr_nv, a.saida)
    gifs = gera_gifs(fr_of, fr_nv, os.path.join(a.saida, "gifs"))

    pe3d_emenda, _ = mede_pe_3d_e_emenda(a.info_e2)
    pe2d_of = mede_pe_2d(fr_of)
    pe2d_nv = mede_pe_2d(fr_nv)

    caixas_of, mecha_of, est_of, ab_of = mede_caixa_e_mecha(fr_of, cabecas)
    caixas_nv, mecha_nv, est_nv, ab_nv = mede_caixa_e_mecha(fr_nv, cabecas)

    # Emenda 2D (q0 e qfim de cada golpe vs idle q0)
    emenda_2d = {}
    for label, fd in (("oficial", fr_of), ("casaco_consertado", fr_nv)):
        emenda_2d[label] = {}
        for an in ("ataque1", "ataque2", "ataque3"):
            emenda_2d[label][an] = {}
            for d in ("se", "ne"):
                ref = fd["idle"][d][0].astype(np.int16)
                q0 = fd[an][d][0].astype(np.int16)
                qf = fd[an][d][-1].astype(np.int16)
                def px_diff(a_, b_):
                    vis = (a_[..., 3] > 20) | (b_[..., 3] > 20)
                    return int((vis & (np.abs(a_ - b_).max(axis=-1) > 12)).sum())
                emenda_2d[label][an][d] = {"q0_vs_idle_px": px_diff(q0, ref), "qfim_vs_idle_px": px_diff(qf, ref)}

    diff_vs_oficial = mede_diff_quadros(fr_of, fr_nv)
    diff_vs_etapa5 = mede_diff_quadros(fr_e5, fr_nv) if fr_e5 is not None else None

    rel = {
        "atlas_oficial_size": meta_of["size"],
        "atlas_novo_size": meta_nv["size"],
        "pe_3d_e_emenda": pe3d_emenda,
        "pe_2d_oficial": pe2d_of,
        "pe_2d_novo": pe2d_nv,
        "emenda_2d_vs_idle": emenda_2d,
        "caixas_oficial": caixas_of,
        "caixas_novo": caixas_nv,
        "estouros_borda_256_oficial": est_of,
        "estouros_borda_256_novo": est_nv,
        "mecha_oficial_min": {an: {d: mecha_of[an][d]["min"] for d in ("se", "ne")} for an, _ in ANIMS},
        "mecha_novo_min": {an: {d: mecha_nv[an][d]["min"] for d in ("se", "ne")} for an, _ in ANIMS},
        "mecha_abaixo_28_fora_morte_oficial": ab_of,
        "mecha_abaixo_28_fora_morte_novo": ab_nv,
        "diff_vs_oficial": diff_vs_oficial,
        "diff_vs_etapa5": diff_vs_etapa5,
        "folhas": [os.path.basename(p) for p in folhas],
        "gifs": [os.path.basename(p) for p in gifs],
    }
    out_json = os.path.join(a.saida, "medidas_render_jogo.json")
    json.dump(rel, open(out_json, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print("COMPARA_OK", out_json)
    print("ESTOUROS_BORDA_NOVO:", est_nv)
    print("MECHA_ABAIXO_28_NOVO:", ab_nv)
    print("MECHA_MIN_OFICIAL:", rel["mecha_oficial_min"])
    print("MECHA_MIN_NOVO:", rel["mecha_novo_min"])
    print("PE_3D:", json.dumps(pe3d_emenda["pe_tras_3d"]))
    print("EMENDA_3D:", json.dumps(pe3d_emenda["emenda_idle_3d"]))


if __name__ == "__main__":
    main()

