#!/usr/bin/env python3
"""porta4.py - porta 4 de design/ambiente-3d.md (peca tecnica): emenda do tile (diferenca media entre bordas
opostas, em 0..255, comparada com a diferenca media entre colunas vizinhas de dentro), mapa de normal (z medio,
verde para cima), tamanho igual ao do arquivo substituido e preto puro.
  python -I porta4.py --pecas <pasta> --hoje <pasta assets/art/environment> --saida <json>"""
import argparse, glob, json, os
import numpy as np
from PIL import Image
ap = argparse.ArgumentParser(); ap.add_argument("--pecas"); ap.add_argument("--hoje"); ap.add_argument("--saida"); a = ap.parse_args()
res = []
for f in sorted(glob.glob(os.path.join(a.pecas, "env_*.png"))):
    nome = os.path.basename(f)
    if "_n_" in nome:
        continue
    im = np.asarray(Image.open(f).convert("RGBA")).astype(np.float64)
    r = {"peca": nome, "tam": [im.shape[1], im.shape[0]]}
    hoje = [p for p in (os.path.join(a.hoje, "n1", nome), os.path.join(a.hoje, nome)) if os.path.exists(p)]
    if hoje:
        h = Image.open(hoje[0]); r["tam_hoje"] = list(h.size); r["tam_igual"] = list(h.size) == r["tam"]
    op = im[..., 3] > 200
    r["preto_puro_pct"] = round(float(((im[..., :3].max(-1) < 8) & op).sum() / max(op.sum(), 1) * 100), 3)
    if "tile" in nome:
        rgb = im[..., :3]
        r["emenda_lr"] = round(float(np.abs(rgb[:, 0] - rgb[:, -1]).mean()), 2)
        r["vizinhas_lr"] = round(float(np.abs(rgb[:, 1:] - rgb[:, :-1]).mean()), 2)
        if "piso" in nome:
            r["emenda_tb"] = round(float(np.abs(rgb[0] - rgb[-1]).mean()), 2)
            r["vizinhas_tb"] = round(float(np.abs(rgb[1:] - rgb[:-1]).mean()), 2)
    nf = f.replace("_tile_", "_tile_n_") if "_tile_" in nome else None
    if nf is None:
        base, tam = nome[:-4].rsplit("_", 1)
        nf = os.path.join(a.pecas, f"{base}_n_{tam}.png")
    if os.path.exists(nf):
        n = np.asarray(Image.open(nf).convert("RGB")).astype(np.float64) / 255 * 2 - 1
        m = op if op.shape == n.shape[:2] else np.ones(n.shape[:2], bool)
        r["normal"] = os.path.basename(nf)
        r["normal_z_medio"] = round(float(n[..., 2][m].mean()), 3)
        r["normal_comprimento"] = round(float(np.linalg.norm(n[m], axis=-1).mean()), 3)
        # verde para cima: nas pecas em pe, a parte de cima das formas (tampos) tem g > 0
        r["normal_g_medio"] = round(float(n[..., 1][m].mean()), 3)
    res.append(r)
    print(json.dumps(r, ensure_ascii=False))
json.dump(res, open(a.saida, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
