#!/usr/bin/env python3
"""checa_mecha_e3.py - pixels ciano num raio de 34 px da cabeça (mesmo critério do checa_mecha_e2), em
todos os quadros das tiras, para comparar dois acabamentos (antes x depois).
  python -I checa_mecha_e3.py --antes <tiras_grade> --depois <tiras_grade> --cabecas <json> --anims a:n,... --saida <json>"""
import argparse, json, os
import numpy as np
from PIL import Image
ap = argparse.ArgumentParser()
for x in ("--antes", "--depois", "--cabecas", "--anims", "--saida"):
    ap.add_argument(x, required=True)
ap.add_argument("--minimo", type=int, default=28)
a = ap.parse_args()
cab = json.load(open(a.cabecas, encoding="utf-8"))
yy, xx = np.mgrid[0:256, 0:256]


def conta(pasta, an, d, n):
    im = np.asarray(Image.open(os.path.join(pasta, f"char_heroi_{an}_{d}_256.png")).convert("RGBA"), dtype=np.int16)
    cols = im.shape[1] // 256
    out = []
    for k in range(n):
        fr = im[(k // cols) * 256:(k // cols + 1) * 256, (k % cols) * 256:(k % cols + 1) * 256]
        r, g, b, al = fr[..., 0], fr[..., 1], fr[..., 2], fr[..., 3] > 200
        cy = al & (b >= 145) & (g >= 135) & ((np.minimum(g, b) - r) >= 45)
        hx, hy = cab[f"{an}_{d}_{k:02d}"]
        out.append(int((cy & ((xx - hx) ** 2 + (yy - hy) ** 2 <= 34 ** 2)).sum()))
    return out


res = {"antes": {}, "depois": {}, "abaixo_do_minimo_depois": [], "minimo_pedido": a.minimo}
for sp in a.anims.split(","):
    an, n = sp.split(":")
    for d in ("se", "ne"):
        res["antes"][f"{an}_{d}"] = conta(a.antes, an, d, int(n))
        res["depois"][f"{an}_{d}"] = v = conta(a.depois, an, d, int(n))
        res["abaixo_do_minimo_depois"] += [f"{an} {d} q{k}: {c} px" for k, c in enumerate(v) if c < a.minimo]
json.dump(res, open(a.saida, "w", encoding="utf-8"), indent=1)
for k in res["depois"]:
    print(k, "antes", res["antes"][k], "\n", " " * len(k), "depois", res["depois"][k])
print("ABAIXO:", res["abaixo_do_minimo_depois"])
