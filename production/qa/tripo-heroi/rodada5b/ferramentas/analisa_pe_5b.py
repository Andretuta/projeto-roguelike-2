#!/usr/bin/env python3
"""analisa_pe_5b.py - mede a posicao real DAS BOTAS (excluindo a lamina ciano/prata da espada!)
em pixels no mundo e na tela em cada quadro da corrida em linha reta (q0..q9) e do ataque1 (q0..q7)."""
import json
import math
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
R5B = os.path.join(ROOT, "production", "qa", "tripo-heroi", "rodada5b")
ATLAS_PNG = os.path.join(ROOT, "assets", "art", "characters", "char_heroi_atlas_unico.png")
ATLAS_JSON = os.path.join(ROOT, "assets", "art", "characters", "char_heroi_atlas_unico.json")
RAW_JSON = os.path.join(R5B, "mede_pe_raw.json")

raw = json.load(open(RAW_JSON, encoding="utf-8"))
meta = json.load(open(ATLAS_JSON, encoding="utf-8"))
atlas_arr = np.asarray(Image.open(ATLAS_PNG).convert("RGBA"))

reg_map = {}
for an, dirs in meta["animations"].items():
    for d, lst in dirs.items():
        for k, rec in enumerate(lst):
            reg_map[(rec["x"], rec["y"], rec["w"], rec["h"])] = (an, d, k, rec)


def mede_botas_no_recorte(reg, offset, flip_h):
    """Detecta EXCLUSIVAMENTE pixels de couro marrom das botas (exclui lamina/ponta ciano da espada!)."""
    x, y, w, h = [int(round(v)) for v in reg]
    ox, oy = offset
    crop = atlas_arr[y:y + h, x:x + w]
    if flip_h:
        crop = crop[:, ::-1]
    r = crop[:, :, 0].astype(np.int16)
    g = crop[:, :, 1].astype(np.int16)
    b = crop[:, :, 2].astype(np.int16)
    a = crop[:, :, 3] > 200
    # Botas marrons: R > B + 14, R entre 55 e 175, G < R, e na metade inferior (y_rel_pivo > -45)
    yy = np.arange(h)[:, None] + oy
    boot = a & (yy >= -46) & (r >= 55) & (r <= 175) & ((r - b) >= 14) & (r > g)
    if boot.sum() < 15:
        # Fallback: regiao central abaixo de -36 px, sem pixels ciano/prata
        boot = a & (yy >= -36) & ((b - r) < 10)
    ys, xs = np.where(boot)
    if len(ys) == 0:
        return None
    y_bot = int(ys.max())
    # Sola mais baixa (4 px finais da bota mais baixa)
    sola = boot & (np.arange(h)[:, None] >= y_bot - 4)
    _, sxs = np.where(sola)
    sola_x = float(sxs.mean())
    # Separa as duas botas por agrupamento em X (lacuna >= 2 px)
    col_has = boot.any(axis=0)
    runs = []
    in_r, st = False, 0
    for ix, val in enumerate(col_has):
        if val and not in_r:
            st = ix; in_r = True
        elif not val and in_r:
            runs.append((st, ix - 1)); in_r = False
    if in_r:
        runs.append((st, len(col_has) - 1))
    # Funde runs separados por 1 px
    merged = []
    for r0, r1 in runs:
        if merged and r0 - merged[-1][1] <= 2:
            merged[-1] = (merged[-1][0], r1)
        else:
            merged.append((r0, r1))
    botas = []
    for r0, r1 in merged:
        if (r1 - r0 + 1) < 5:
            continue
        sub = boot[:, r0:r1 + 1]
        ry, rx = np.where(sub)
        if len(ry) < 12:
            continue
        botas.append({
            "x_loc": round(float(r0 + rx.mean()), 1),
            "y_loc": int(ry.max()),
            "larg_px": int(r1 - r0 + 1),
        })
    return {
        "y_bot_loc": y_bot,
        "sola_x_loc": round(sola_x, 1),
        "botas": botas,
    }


def extrai_quadros(phase_alvo, anim_alvo):
    rows = []
    last_reg = None
    for s in raw["samples"]:
        if s["phase"] != phase_alvo:
            continue
        reg_t = tuple(int(round(v)) for v in s["region"])
        if reg_t == (0, 0, 0, 0):
            continue
        an, d, k, _ = reg_map.get(reg_t, ("?", "?", -1, {}))
        if an != anim_alvo:
            continue
        if reg_t == last_reg:
            continue
        last_reg = reg_t
        ft = mede_botas_no_recorte(reg_t, s["offset"], s["flip_h"])
        if not ft:
            continue
        ox, oy = s["offset"]
        wx, wy = s["world_pivot_px"]
        sx, sy = s["screen_pivot_px"]
        scx, scy = s["cam_scale"]
        sola_wx = wx + ox + ft["sola_x_loc"]
        sola_wy = wy + oy + ft["y_bot_loc"]
        sola_sx = sx + (ox + ft["sola_x_loc"]) * scx
        sola_sy = sy + (oy + ft["y_bot_loc"]) * scy
        dy_pivo = round(oy + ft["y_bot_loc"], 1)  # 0 = exatamente na linha do pivo y=224 (+2 px de contorno)
        botas_w = [
            {
                "wx": round(wx + ox + b["x_loc"], 1),
                "wy": round(wy + oy + b["y_loc"], 1),
                "sx": round(sx + (ox + b["x_loc"]) * scx, 1),
                "sy": round(sy + (oy + b["y_loc"]) * scy, 1),
                "loc_x_rel_pivo": round(ox + b["x_loc"], 1),
                "dy_pivo": round(oy + b["y_loc"], 1),
            }
            for b in ft["botas"]
        ]
        rows.append({
            "t": s["t"],
            "anim": an,
            "dir": d,
            "q": k,
            "world_pivot_px": [wx, wy],
            "screen_pivot_px": [sx, sy],
            "sola_world_px": [round(sola_wx, 1), round(sola_wy, 1)],
            "sola_screen_px": [round(sola_sx, 1), round(sola_sy, 1)],
            "sola_loc_x_rel_pivo": round(ox + ft["sola_x_loc"], 1),
            "dy_pivo_px": dy_pivo,
            "botas": botas_w,
        })
    return rows


run_rows = extrai_quadros("corrida", "corrida")
a1_rows = extrai_quadros("ataque1", "ataque1")


def analisa_corrida(rows):
    if len(rows) < 2:
        return {}
    dt_tot = rows[-1]["t"] - rows[0]["t"]
    dx_w = rows[-1]["world_pivot_px"][0] - rows[0]["world_pivot_px"][0]
    dy_w = rows[-1]["world_pivot_px"][1] - rows[0]["world_pivot_px"][1]
    dist_w = math.hypot(dx_w, dy_w)
    vel_w = dist_w / max(dt_tot, 1e-6)
    passo_heroi_por_quadro = vel_w / 15.0  # 15 qps
    # Distancia entre as duas botas no pico da passada (stride visual no sprite)
    aberturas = []
    for r in rows:
        if len(r["botas"]) >= 2:
            xs = [b["loc_x_rel_pivo"] for b in r["botas"]]
            aberturas.append(round(max(xs) - min(xs), 1))
    # Escorregamento do pe apoiado (menor deslocamento no mundo entre qualquer bota de q(i-1) e q(i))
    slips = []
    for i in range(1, len(rows)):
        b0 = rows[i - 1]["botas"] or [{"wx": rows[i - 1]["sola_world_px"][0], "wy": rows[i - 1]["sola_world_px"][1]}]
        b1 = rows[i]["botas"] or [{"wx": rows[i]["sola_world_px"][0], "wy": rows[i]["sola_world_px"][1]}]
        dmin = min(math.hypot(p["wx"] - q_["wx"], p["wy"] - q_["wy"]) for p in b0 for q_ in b1)
        # Se a bota recua em X local (fase de apoio real) vs avanca no mundo
        slips.append({"de_q": rows[i - 1]["q"], "para_q": rows[i]["q"], "desloc_bota_apoio_mundo_px": round(dmin, 2)})
    dys = [r["dy_pivo_px"] for r in rows]
    # Comprimento de passada visual por ciclo (2 passos * abertura max de botas) vs deslocamento real por ciclo (10/15 s)
    ciclo_heroi_px = round(vel_w * (10.0 / 15.0), 1)
    abertura_max = max(aberturas) if aberturas else 0.0
    return {
        "quadros_medidos": len(rows),
        "duracao_s": round(dt_tot, 3),
        "velocidade_mundo_px_s": round(vel_w, 1),
        "deslocamento_heroi_por_quadro_px": round(passo_heroi_por_quadro, 2),
        "deslocamento_heroi_por_ciclo_10q_px": ciclo_heroi_px,
        "abertura_max_botas_sprite_px": abertura_max,
        "passada_visual_estimada_2_passos_px": round(abertura_max * 2.0, 1),
        "razao_velocidade_vs_passada_visual": round(ciclo_heroi_px / max(abertura_max * 2.0, 1.0), 2),
        "pe_apoio_desloc_medio_mundo_px_por_quadro": round(sum(s["desloc_bota_apoio_mundo_px"] for s in slips) / len(slips), 2),
        "pe_apoio_desloc_min_max_mundo_px": [min(s["desloc_bota_apoio_mundo_px"] for s in slips), max(s["desloc_bota_apoio_mundo_px"] for s in slips)],
        "altura_sola_rel_pivo_min_max_px": [min(dys), max(dys)],
        "transicoes": slips,
    }


def analisa_ataque1(rows):
    if not rows:
        return {}
    dys = [r["dy_pivo_px"] for r in rows]
    dx_w = round(rows[-1]["world_pivot_px"][0] - rows[0]["world_pivot_px"][0], 2)
    dy_w = round(rows[-1]["world_pivot_px"][1] - rows[0]["world_pivot_px"][1], 2)
    # Mede deslocamento do pe de apoio entre quadros do golpe
    trans = []
    for i in range(1, len(rows)):
        b0 = rows[i - 1]["botas"] or [{"wx": rows[i - 1]["sola_world_px"][0], "wy": rows[i - 1]["sola_world_px"][1]}]
        b1 = rows[i]["botas"] or [{"wx": rows[i]["sola_world_px"][0], "wy": rows[i]["sola_world_px"][1]}]
        dmin = min(math.hypot(p["wx"] - q_["wx"], p["wy"] - q_["wy"]) for p in b0 for q_ in b1)
        trans.append({"de_q": rows[i - 1]["q"], "para_q": rows[i]["q"], "desloc_bota_apoio_mundo_px": round(dmin, 2)})
    return {
        "quadros_medidos": len(rows),
        "deslocamento_pivo_mundo_px": [dx_w, dy_w],
        "deslocamento_pivo_total_px": round(math.hypot(dx_w, dy_w), 2),
        "pe_apoio_desloc_medio_mundo_px_por_quadro": round(sum(t["desloc_bota_apoio_mundo_px"] for t in trans) / max(len(trans), 1), 2),
        "pe_apoio_desloc_max_mundo_px": max((t["desloc_bota_apoio_mundo_px"] for t in trans), default=0.0),
        "altura_sola_rel_pivo_min_max_px": [min(dys), max(dys)],
        "transicoes": trans,
    }


out = {
    "driver": raw["driver"],
    "tex_size_carregada": raw["tex_size"],
    "corrida_resumo": analisa_corrida(run_rows),
    "ataque1_resumo": analisa_ataque1(a1_rows),
    "corrida_quadros": run_rows,
    "ataque1_quadros": a1_rows,
}
with open(os.path.join(R5B, "medida_pe_5b.json"), "w", encoding="utf-8") as fh:
    json.dump(out, fh, indent=2, ensure_ascii=False)

print("=== TEXTURA OFICIAL 5B CARREGADA NO JOGO ===", raw["tex_size"], raw["driver"])
print("=== CORRIDA EM LINHA RETA (SE) ===")
print(json.dumps(out["corrida_resumo"], indent=2, ensure_ascii=False))
for r in run_rows:
    print(f"  q={r['q']:02d} t={r['t']:.3f}s pivo_tela=({r['screen_pivot_px'][0]:6.1f},{r['screen_pivot_px'][1]:6.1f}) sola_tela=({r['sola_screen_px'][0]:6.1f},{r['sola_screen_px'][1]:6.1f}) dy_pivo={r['dy_pivo_px']:+5.1f}px botas={[(b['sx'],b['sy']) for b in r['botas']]}")
print("=== ATAQUE1 SAINDO DA CORRIDA (SE) ===")
print(json.dumps(out["ataque1_resumo"], indent=2, ensure_ascii=False))
for r in a1_rows:
    print(f"  q={r['q']:02d} t={r['t']:.3f}s pivo_tela=({r['screen_pivot_px'][0]:6.1f},{r['screen_pivot_px'][1]:6.1f}) sola_tela=({r['sola_screen_px'][0]:6.1f},{r['sola_screen_px'][1]:6.1f}) dy_pivo={r['dy_pivo_px']:+5.1f}px botas={[(b['sx'],b['sy']) for b in r['botas']]}")

# Grafico de prova visual
W, H = 1280, 620
cv = Image.new("RGB", (W, H), (18, 26, 46))
dr = ImageDraw.Draw(cv)
dr.rectangle([(0, 0), (W, 44)], fill=(12, 18, 32))
cr, a1r = out["corrida_resumo"], out["ataque1_resumo"]
dr.text((14, 14), f"MEDIDA DE PE EM LINHA RETA (5b OFICIAL NO JOGO) | atlas={raw['tex_size']} | corrida vel={cr.get('velocidade_mundo_px_s')} px/s ({cr.get('deslocamento_heroi_por_quadro_px')} px/q), bota apoio={cr.get('pe_apoio_desloc_medio_mundo_px_por_quadro')} px/q, dy_pivo={cr.get('altura_sola_rel_pivo_min_max_px')}", fill=(244, 234, 213))


def painel(title, rows, y0, h_box):
    dr.rectangle([(16, y0), (W - 16, y0 + h_box)], fill=(24, 34, 60), outline=(65, 90, 140))
    dr.text((28, y0 + 8), title, fill=(110, 225, 240))
    if not rows:
        return
    y_base = y0 + h_box - 58
    dr.line([(40, y_base), (W - 40, y_base)], fill=(90, 130, 190), width=1)
    dr.text((42, y_base + 4), "linha do chao (pivo y=0)", fill=(130, 165, 210))
    n = len(rows)
    step_x = (W - 140) / max(n - 1, 1)
    prev = None
    for i, r in enumerate(rows):
        cx = int(70 + i * step_x)
        cy = int(y_base + r["dy_pivo_px"] * 5.0)
        if prev:
            dr.line([prev, (cx, cy)], fill=(63, 224, 232), width=2)
        prev = (cx, cy)
        dr.ellipse([(cx - 4, cy - 4), (cx + 4, cy + 4)], fill=(255, 210, 90))
        dr.text((cx - 12, y0 + 32), f"q{r['q']:02d}", fill=(244, 234, 213))
        dr.text((cx - 24, y0 + 50), f"x={r['sola_screen_px'][0]:.0f}", fill=(185, 205, 230))
        dr.text((cx - 24, y0 + 66), f"y={r['sola_screen_px'][1]:.0f}", fill=(185, 205, 230))
        dr.text((cx - 20, y_base + 22), f"{r['dy_pivo_px']:+.1f}px", fill=(100, 235, 175) if abs(r["dy_pivo_px"]) <= 5.0 else (255, 175, 95))


painel(f"CORRIDA em linha reta (se): abertura botas={cr.get('abertura_max_botas_sprite_px')} px | passo heroi/ciclo={cr.get('deslocamento_heroi_por_ciclo_10q_px')} px | bota apoio medio={cr.get('pe_apoio_desloc_medio_mundo_px_por_quadro')} px/q", run_rows[:12], 58, 260)
painel(f"ATAQUE 1 completo saindo da corrida (se): avanco pivo={a1r.get('deslocamento_pivo_total_px')} px | bota apoio medio={a1r.get('pe_apoio_desloc_medio_mundo_px_por_quadro')} px/q | dy_pivo={a1r.get('altura_sola_rel_pivo_min_max_px')} px", a1_rows, 336, 260)
cv.save(os.path.join(R5B, "medida_pe_5b_prova.png"), optimize=True)
print("PROVA_PE_OK", os.path.join(R5B, "medida_pe_5b_prova.png"))
