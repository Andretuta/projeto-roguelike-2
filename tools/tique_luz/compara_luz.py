"""Compara duas rodadas da sonda tique_luz_fotos (antes x depois): recortes 3x lado a lado e medidas.

Uso: python -I compara_luz.py <pasta_antes> <pasta_depois> <pasta_saida>
Medidas por Tique (pixels da figura = onde a máscara magenta aparece):
  - luma máxima e p99 da figura sem o vermelho; px acima de #B9B2A0 (luma 601);
  - casco (latão): px acima de #A8803A e p99 da luma;
  - vermelho (R>=140, R-G>=70, R-B>=70, o critério da rodada 2 do Programador de Inimigos);
  - L* médio da figura menos o L* do piso (o mesmo lugar no _vazio);
  - borda: L* médio do anel de 1 a 2 px fora da figura menos o do piso.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

BOX = (-48, -64, 48, 14)  # x0, y0, x1, y1 em torno do pé
ZOOM = 3


def luma(rgb):
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


def lstar(rgb):
    c = rgb / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    y = 0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2]
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)


L_CAP = luma(np.array([0xB9, 0xB2, 0xA0], float))
L_BRASS = luma(np.array([0xA8, 0x80, 0x3A], float))


def load(folder, name):
    return np.asarray(Image.open(os.path.join(folder, name + ".png")).convert("RGB")).astype(float)


def grow(mask, px):
    out = mask.copy()
    for dy in range(-px, px + 1):
        for dx in range(-px, px + 1):
            out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def measure(img, mask, empty):
    fig = img[mask]
    red = (fig[:, 0] >= 140) & (fig[:, 0] - fig[:, 1] >= 70) & (fig[:, 0] - fig[:, 2] >= 70)
    reddish = (fig[:, 0] - fig[:, 1] >= 40) & (fig[:, 0] - fig[:, 2] >= 40)
    rest = fig[~reddish]
    lr = luma(rest) if len(rest) else np.zeros(1)
    brass = rest[(rest[:, 0] > rest[:, 2] + 30) & (rest[:, 1] > rest[:, 2] + 12)]
    lb = luma(brass) if len(brass) else np.zeros(1)
    ring = grow(mask, 2) & ~mask
    return {
        "px": int(mask.sum()),
        "luma_max": round(float(lr.max()), 1), "luma_p99": round(float(np.percentile(lr, 99)), 1),
        "acima_B9B2A0": int((lr > L_CAP).sum()),
        "casco_px": int(len(brass)), "casco_p99": round(float(np.percentile(lb, 99)), 1),
        "casco_acima_A8803A": int((lb > L_BRASS).sum()),
        "casco_media_rgb": [round(float(v)) for v in (brass.mean(0) if len(brass) else [0, 0, 0])],
        "vermelho": int(red.sum()),
        "L_figura_menos_piso": round(float(lstar(fig).mean() - lstar(empty[mask]).mean()), 1),
        "L_borda_menos_piso": round(float(lstar(img[ring]).mean() - lstar(empty[ring]).mean()), 1),
        "borda_luma_max": round(float(luma(img[ring]).max()), 1),
    }


def main():
    before, after, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    info = json.load(open(os.path.join(after, "info.json"), encoding="utf-8"))
    empty = {k: load(k, "_vazio") for k in (before, after)}
    report = {}
    for state, enemies in info["estados"].items():
        imgs = {k: load(k, state) for k in (before, after)}
        masks = {}
        for k in (before, after):
            m = load(k, "mascara_" + state)
            masks[k] = (m[..., 0] > 200) & (m[..., 1] < 70) & (m[..., 2] > 200)
        tiles = {"se": [], "ne": []}
        rows = []
        for e in enemies:
            fx, fy = int(round(e["pe"][0])), int(round(e["pe"][1]))
            x0, y0, x1, y1 = fx + BOX[0], fy + BOX[1], fx + BOX[2], fy + BOX[3]
            pair = []
            row = {"lado": e["lado"], "chao": e["chao"]}
            for label, k in (("antes", before), ("depois", after)):
                crop = imgs[k][y0:y1, x0:x1]
                local = np.zeros(imgs[k].shape[:2], bool)
                local[y0:y1, x0:x1] = masks[k][y0:y1, x0:x1]
                row[label] = measure(imgs[k], local, empty[k])
                pair.append(crop)
            rows.append(row)
            sep = np.full((pair[0].shape[0], 2, 3), 255.0)
            tiles[e["lado"]].append(np.concatenate([pair[0], sep, pair[1]], 1))
        report[state] = rows
        lines = []
        for side in ("se", "ne"):
            gap = np.full((tiles[side][0].shape[0], 8, 3), 40.0)
            parts = []
            for t in tiles[side]:
                parts += [t, gap]
            lines.append(np.concatenate(parts[:-1], 1))
        hgap = np.full((6, lines[0].shape[1], 3), 40.0)
        sheet = np.concatenate([lines[0], hgap, lines[1]], 0).astype(np.uint8)
        im = Image.fromarray(sheet)
        im = im.resize((im.width * ZOOM, im.height * ZOOM), Image.NEAREST)
        im.save(os.path.join(out, "%s_antes_depois_3x.png" % state))
    with open(os.path.join(out, "medidas.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1, ensure_ascii=False)
    # Resumo: soma/máximo por estado.
    for state, rows in report.items():
        def agg(label, key, fn):
            return fn([r[label][key] for r in rows])
        print("%-20s" % state, " | ".join(
            "%s: B9B2A0+ %d casco+ %d casco_p99 %.0f red %d dLfig %.1f dLborda %.1f" % (
                label, agg(label, "acima_B9B2A0", sum), agg(label, "casco_acima_A8803A", sum),
                agg(label, "casco_p99", max), agg(label, "vermelho", sum),
                agg(label, "L_figura_menos_piso", lambda v: sum(v) / len(v)),
                agg(label, "L_borda_menos_piso", lambda v: sum(v) / len(v)))
            for label in ("antes", "depois")))


if __name__ == "__main__":
    main()
