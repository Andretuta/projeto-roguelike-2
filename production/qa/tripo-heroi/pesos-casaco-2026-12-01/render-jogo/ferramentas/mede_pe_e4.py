#!/usr/bin/env python3
"""mede_pe_e4.py - posição das botas NO MUNDO DO JOGO em cada quadro dos 3 golpes, oficial de hoje x etapa 4 (Mixamo).
Mesmo método do mede_pe_r6.py (couro marrom perto do chão, 2 maiores blocos, meio da linha mais baixa),
mas o avanço do herói vem da conta do hero.gd (impulso de 0,4 U linear no preparo + ativo), que na
etapa 1b bateu com o gravado no jogo (18,1 x 9,05 px).

  python -I mede_pe_e4.py --novo <atlas json novo> --saida <json>
"""
import argparse
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
OFICIAL = os.path.join(ROOT, "assets", "art", "characters", "char_heroi_atlas_unico")
AX, AY = 45.2548, 22.6274
GOLPE = {"ataque1": ([2, 2, 4], 0.07, 0.08, 0.15), "ataque2": ([2, 2, 4], 0.07, 0.08, 0.15),
         "ataque3": ([4, 3, 7], 0.14, 0.10, 0.31)}
# etapa 4: 12 / 12 / 16 quadros, mesmos tempos
GOLPE_E4 = {"ataque1": ([3, 4, 5], 0.07, 0.08, 0.15), "ataque2": ([3, 4, 5], 0.07, 0.08, 0.15),
            "ataque3": ([4, 4, 8], 0.14, 0.10, 0.31)}


def tempos(fases, wind, act, rec):
    out = []
    for n, dur, t0 in ((fases[0], wind, 0.0), (fases[1], act, wind), (fases[2], rec, wind + act)):
        out += [t0 + dur * i / n for i in range(n)]
    return out


def botas(arr, rec):
    x, y, w, h, ox, oy = (int(rec[k]) for k in ("x", "y", "w", "h", "ox", "oy"))
    crop = arr[y:y + h, x:x + w].astype(np.int16)
    r, g, b, a = crop[:, :, 0], crop[:, :, 1], crop[:, :, 2], crop[:, :, 3] > 200
    yy = (np.arange(h)[:, None] + oy) - 224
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
        out.append({"x": float(base.mean() + ox - 128), "y": float(ymax + oy - 224), "px": int(tam[i])})
    return sorted(out, key=lambda d: d["x"])


def mede(png, js, golpe):
    arr = np.asarray(Image.open(png).convert("RGBA"))
    meta = json.load(open(js, encoding="utf-8"))
    res = {}
    for an, spec in golpe.items():
        ts = tempos(*spec)
        lunge_t = spec[1] + spec[2]
        res[an] = {}
        for lado in ("se", "ne"):
            linhas = []
            for k, t in enumerate(ts):
                u = 0.4 * min(t / lunge_t, 1.0)
                gx, gy = (u, 0.0) if lado == "se" else (0.0, -u)
                mundo = ((gx - gy) * AX, (gx + gy) * AY)
                bs = botas(arr, meta["animations"][an][lado][k])
                linhas.append({"quadro": k, "avanco_px": [round(mundo[0], 2), round(mundo[1], 2)],
                               "botas_mundo_px": [[round(b_["x"] + mundo[0], 1), round(b_["y"] + mundo[1], 1)] for b_ in bs]})
            res[an][lado] = linhas
    return res


def resumo(linhas, ate):
    """Deriva da bota de trás (a mais à esquerda na tela) nos quadros 0..ate, em px de mundo."""
    xs = [l_["botas_mundo_px"][0][0] for l_ in linhas[:ate + 1] if len(l_["botas_mundo_px"]) >= 1]
    ys = [l_["botas_mundo_px"][0][1] for l_ in linhas[:ate + 1] if len(l_["botas_mundo_px"]) >= 1]
    if not xs:
        return None
    return {"x_faixa": round(max(xs) - min(xs), 1), "y_faixa": round(max(ys) - min(ys), 1), "quadros": len(xs)}


ap = argparse.ArgumentParser()
ap.add_argument("--novo", required=True)
ap.add_argument("--saida", required=True)
a = ap.parse_args()
out = {"oficial": mede(OFICIAL + ".png", OFICIAL + ".json", GOLPE), "e4": mede(a.novo[:-5] + ".png", a.novo, GOLPE_E4)}
# pé de apoio preso enquanto o de trás não recolhe (recolhe começa em q6/q9/q11 hoje e q9/q9/q12 na etapa 4)
ATES = {"oficial": {"ataque1": 5, "ataque2": 5, "ataque3": 10}, "e4": {"ataque1": 8, "ataque2": 8, "ataque3": 11}}
out["resumo_pe_de_tras"] = {v: {an: {l_: resumo(out[v][an][l_], ATES[v][an]) for l_ in ("se", "ne")} for an in GOLPE} for v in ("oficial", "e4")}
json.dump(out, open(a.saida, "w", encoding="utf-8"), indent=1)
txt = []
for v in ("oficial", "e4"):
    ATE = ATES[v]
    for an in GOLPE:
        for lado in ("se", "ne"):
            txt.append(f"{v} {an} {lado}  pé de trás (q0..q{ATE[an]}): {out['resumo_pe_de_tras'][v][an][lado]}")
            for l_ in out[v][an][lado]:
                txt.append("  q%d avanço=%s botas=%s" % (l_["quadro"], l_["avanco_px"], l_["botas_mundo_px"]))
open(a.saida[:-5] + ".txt", "w", encoding="utf-8").write("\n".join(txt) + "\n")
print("\n".join(t for t in txt if "pé de trás" in t))
