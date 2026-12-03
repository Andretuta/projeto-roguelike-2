#!/usr/bin/env python3
"""mede_pe_r6.py - posição das duas botas NO MUNDO DO JOGO em cada quadro do ataque1 (se e ne),
5b contra 6. Junta: o recorte do atlas (onde a bota está dentro do quadro de 256 px, pivô 128,224)
+ a posição do herói no chão gravada no jogo de verdade (golpe_r6.json, com o impulso do golpe),
convertida para px com a mesma conta do Iso (45,2548 / 22,6274 px por U).
Bota = pixels de couro marrom (exclui espada e casaco); cada bota = um dos 2 maiores blocos
ligados perto do chão; ponto de apoio = meio da linha mais baixa do bloco.

  python -I mede_pe_r6.py --saida <json> --r6 <atlas json r6> --fotos-r6 <golpe_r6.json> --fotos-5b <golpe_r6.json>
"""
import argparse
import json
import os

import numpy as np
from PIL import Image

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
OFICIAL = os.path.join(ROOT, "assets", "art", "characters", "char_heroi_atlas_unico")
AX, AY = 45.2548, 22.6274


def blocos(mask):
    """Componentes ligados (4-vizinhos) sem scipy."""
    h, w = mask.shape
    lab = np.zeros((h, w), dtype=np.int32)
    n = 0
    tam = []
    for y in range(h):
        for x in range(w):
            if mask[y, x] and lab[y, x] == 0:
                n += 1
                pilha = [(y, x)]
                lab[y, x] = n
                c = 0
                while pilha:
                    cy, cx = pilha.pop()
                    c += 1
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        yy, xx = cy + dy, cx + dx
                        if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and lab[yy, xx] == 0:
                            lab[yy, xx] = n
                            pilha.append((yy, xx))
                tam.append(c)
    return lab, tam


def botas(arr, rec):
    x, y, w, h, ox, oy = (int(rec[k]) for k in ("x", "y", "w", "h", "ox", "oy"))
    crop = arr[y:y + h, x:x + w].astype(np.int16)
    r, g, b, a = crop[:, :, 0], crop[:, :, 1], crop[:, :, 2], crop[:, :, 3] > 200
    yy = (np.arange(h)[:, None] + oy) - 224  # relativo ao pivô (pé no chão = 0)
    m = a & (yy >= -40) & (r >= 50) & (r <= 185) & ((r - b) >= 14) & (r > g) & (g >= 25)
    lab, tam = blocos(m)
    ordem = sorted(range(len(tam)), key=lambda i: -tam[i])[:2]
    out = []
    for i in ordem:
        if tam[i] < 25:
            continue
        ys, xs = np.where(lab == i + 1)
        ymax = ys.max()
        base = xs[ys >= ymax - 1]
        out.append({"x": float(base.mean() + ox - 128), "y": float(ymax + oy - 224), "px": int(tam[i])})
    return sorted(out, key=lambda d: d["x"])


def mede(atlas_png, atlas_json, fotos_json):
    arr = np.asarray(Image.open(atlas_png).convert("RGBA"))
    meta = json.load(open(atlas_json, encoding="utf-8"))
    fotos = json.load(open(fotos_json, encoding="utf-8"))
    res = {}
    for lado in ("se", "ne"):
        g0 = None
        linhas = []
        for f in fotos["lados"][lado]:
            k = f["quadro"]
            gx, gy = f["ground_u"]
            if g0 is None:
                g0 = (gx, gy)
            dx, dy = gx - g0[0], gy - g0[1]
            mundo = ((dx - dy) * AX, (dx + dy) * AY)
            bs = botas(arr, meta["animations"]["ataque1"][lado][k])
            linhas.append({"quadro": k, "avanco_px": [round(mundo[0], 2), round(mundo[1], 2)],
                           "botas_mundo_px": [[round(b_["x"] + mundo[0], 1), round(b_["y"] + mundo[1], 1)] for b_ in bs]})
        res[lado] = linhas
    return res


ap = argparse.ArgumentParser()
ap.add_argument("--saida", required=True)
ap.add_argument("--r6", required=True)
ap.add_argument("--fotos-r6", required=True)
ap.add_argument("--fotos-5b", required=True)
a = ap.parse_args()
base6 = a.r6[:-5]
out = {
    "r5b": mede(OFICIAL + ".png", OFICIAL + ".json", a.fotos_5b),
    "r6": mede(base6 + ".png", a.r6, a.fotos_r6),
}
json.dump(out, open(a.saida, "w", encoding="utf-8"), indent=1)
for v in ("r5b", "r6"):
    for lado in ("se", "ne"):
        print(v, lado)
        for l_ in out[v][lado]:
            print("  q%d avanço=%s botas=%s" % (l_["quadro"], l_["avanco_px"], l_["botas_mundo_px"]))
