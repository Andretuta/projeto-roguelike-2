#!/usr/bin/env python3
"""checa_mecha_e2.py - a mecha ciano aparece em todos os quadros? Conta pixels ciano (mesmo critério da 5b)
num raio de 34 px em volta da cabeça (posição da cabeça projetada no render, info_e2.json), para não
contar o fio ciano da espada longe da cabeça. Compara com a 5b no mesmo raio (cabeça achada pelo topo).

  python -I checa_mecha_e2.py --grade <tiras_grade> --extra <tiras_grade extras> --info <info_e2.json> --saida <json>
"""
import argparse
import json
import os

import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("--grade", required=True)
ap.add_argument("--extra", required=True)
ap.add_argument("--info", required=True)
ap.add_argument("--saida", required=True)
a = ap.parse_args()
N = {"idle": 12, "corrida": 10, "ataque1": 8, "ataque2": 8, "ataque3": 14, "esquiva": 6, "morte": 20, "esquivak": 6, "golpeado": 6}
diag = json.load(open(a.info, encoding="utf-8"))["e2"]["diag"]
out, falhas = {}, []
for an, n in N.items():
    pasta = a.extra if an in ("esquivak", "golpeado") else a.grade
    for d in ("se", "ne"):
        im = np.asarray(Image.open(os.path.join(pasta, f"char_heroi_{an}_{d}_256.png")).convert("RGBA"), dtype=np.int16)
        cols = im.shape[1] // 256
        heads = {x["k"]: x["cabeca_px"] for x in diag[an] if x["_dir"] == d}
        cont = []
        for k in range(n):
            fr = im[(k // cols) * 256:(k // cols + 1) * 256, (k % cols) * 256:(k % cols + 1) * 256]
            al = fr[:, :, 3] > 200
            r, g, b = fr[:, :, 0], fr[:, :, 1], fr[:, :, 2]
            cy = al & (b >= 145) & (g >= 135) & ((np.minimum(g, b) - r) >= 45)
            hx, hy = heads[k]
            yy, xx = np.mgrid[0:256, 0:256]
            perto = (xx - hx) ** 2 + (yy - hy) ** 2 <= 34 ** 2
            c = int((cy & perto).sum())
            cont.append(c)
            if c < 8:
                falhas.append(f"{an} {d} q{k}: {c} px")
        out[f"{an}_{d}"] = cont
res = {"px_ciano_perto_da_cabeca": out, "quadros_com_menos_de_8_px": falhas,
       "minimo": min(min(v) for v in out.values())}
json.dump(res, open(a.saida, "w", encoding="utf-8"), indent=1)
print("MECHA_E2 minimo=%d falhas=%d" % (res["minimo"], len(falhas)))
for f in falhas:
    print("  ", f)
