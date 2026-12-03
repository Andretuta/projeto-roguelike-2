"""Compara duas rodadas da sonda atirador_luz_fotos (antes x depois): recortes 3x lado a lado e as metas do Diretor de Arte.

Uso: python -I compara_luz_atirador.py <pasta_antes> <pasta_depois> <pasta_saida>
Pixels do Atirador = magenta na foto "mascara_<estado>"; do herói = verde. Medidas por Atirador:
  - ferro (o que não é latão, âmbar, vermelho nem tinta): p99 e máximo da luma 601, px acima de #6B7285 (114,0);
  - tudo menos vermelho/âmbar: px acima de #B9B2A0 (178,0);
  - latão: % da figura (R > B+25, G > B+10) e px "ouro" (R >= 180, G >= 140, B < 100);
  - azul vivo: B - R > 40 e R < 60;
  - vermelho (R>=140, R-G>=70, R-B>=70) e âmbar (R>=150, G>=80, R-B>=90, R-G>=30); tom âmbar (R-B>=70, R-G>=25, R>=100);
  - L* médio da figura e do anel de 2 px fora dela, menos o piso (o mesmo lugar no _vazio);
  - herói: L* mediano do herói contra o do Atirador mais claro;
  - tiro: o virote (o que mudou contra o _vazio, fora do Atirador, na altura da besta) contra o ferro do corpo.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

BOX = (-64, -168, 64, 16)
BOX_SHOT = (-120, -168, 120, 16)
ZOOM = 3


def luma(rgb):
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


def lstar(rgb):
    c = rgb / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    y = 0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2]
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)


L_CAP = float(luma(np.array([0xB9, 0xB2, 0xA0], float)))
L_IRON = float(luma(np.array([0x6B, 0x72, 0x85], float)))


def load(folder, name):
    return np.asarray(Image.open(os.path.join(folder, name + ".png")).convert("RGB")).astype(float)


def grow(mask, px):
    out = mask.copy()
    for dy in range(-px, px + 1):
        for dx in range(-px, px + 1):
            out |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return out


def classes(fig):
    r, g, b = fig[:, 0], fig[:, 1], fig[:, 2]
    red = (r >= 140) & (r - g >= 70) & (r - b >= 70)
    amber = (r >= 150) & (g >= 80) & (r - b >= 90) & (r - g >= 30) & ~red
    warm = (r - g >= 40) & (r - b >= 40)
    brass = (r > b + 25) & (g > b + 10) & ~red & ~amber
    ink = luma(fig) < 30
    iron = ~red & ~amber & ~brass & ~ink & ~warm
    return red, amber, warm, brass, iron


def measure(img, mask, empty, foot, shot):
    fig = img[mask]
    red, amber, warm, brass, iron = classes(fig)
    rest = fig[~(red | amber | warm)]
    # O tom âmbar da arte sem limite de claro: laranja (R - B >= 70, R - G >= 25) com R >= 100.
    tone = (fig[:, 0] - fig[:, 2] >= 70) & (fig[:, 0] - fig[:, 1] >= 25) & (fig[:, 0] >= 100)
    li = luma(fig[iron]) if iron.any() else np.zeros(1)
    lr = luma(rest) if len(rest) else np.zeros(1)
    ring = grow(mask, 2) & ~mask
    out = {
        "px": int(mask.sum()),
        "ferro_p99": round(float(np.percentile(li, 99)), 1), "ferro_max": round(float(li.max()), 1),
        "ferro_acima_6B7285": int((li > L_IRON).sum()), "ferro_media_rgb": [round(float(v)) for v in fig[iron].mean(0)] if iron.any() else [],
        "acima_B9B2A0": int((lr > L_CAP).sum()),
        "latao_pct": round(100.0 * float(brass.sum()) / max(len(fig), 1), 1),
        "ouro_px": int(((fig[:, 0] >= 180) & (fig[:, 1] >= 140) & (fig[:, 2] < 100)).sum()),
        "azul_vivo": int(((fig[:, 2] - fig[:, 0] > 40) & (fig[:, 0] < 60)).sum()),
        "vermelho": int(red.sum()), "ambar": int(amber.sum()),
        "ambar_tom": int(tone.sum()), "ambar_tom_media_rgb": [round(float(v)) for v in fig[tone].mean(0)] if tone.any() else [],
        "L_figura": round(float(np.median(lstar(fig))), 1),
        "L_figura_menos_piso": round(float(lstar(fig).mean() - lstar(empty[mask]).mean()), 1),
        "L_borda_menos_piso": round(float(lstar(img[ring]).mean() - lstar(empty[ring]).mean()), 1),
    }
    if shot:
        fx, fy = foot
        h, w = mask.shape
        yy, xx = np.mgrid[0:h, 0:w]
        band = (yy > fy - 120) & (yy < fy - 50) & (np.abs(xx - fx) < 120)
        diff = np.abs(img - empty).sum(-1) > 40
        bolt = diff & band & ~grow(mask, 4)
        if bolt.sum() > 0:
            out["virote_px"] = int(bolt.sum())
            out["virote_L"] = round(float(np.median(lstar(img[bolt]))), 1)
            out["virote_media_rgb"] = [round(float(v)) for v in img[bolt].mean(0)]
        out["ferro_L"] = round(float(np.median(lstar(fig[iron]))), 1) if iron.any() else None
    return out


def main():
    before, after, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    info = json.load(open(os.path.join(after, "info.json"), encoding="utf-8"))
    empty = {k: load(k, "_vazio") for k in (before, after)}
    report = {}
    for state, enemies in info["estados"].items():
        shot = state.startswith("tiro")
        box = BOX_SHOT if shot else BOX
        imgs = {k: load(k, state) for k in (before, after)}
        masks, heroes = {}, {}
        for k in (before, after):
            m = load(k, "mascara_" + state)
            masks[k] = (m[..., 0] > 200) & (m[..., 1] < 70) & (m[..., 2] > 200)
            heroes[k] = (m[..., 0] < 70) & (m[..., 1] > 200) & (m[..., 2] < 70)
        tiles = {"se": [], "ne": []}
        rows = []
        for e in enemies:
            fx, fy = int(round(e["pe"][0])), int(round(e["pe"][1]))
            x0, y0, x1, y1 = max(fx + box[0], 0), max(fy + box[1], 0), fx + box[2], fy + box[3]
            pair = []
            row = {"lado": e["lado"], "chao": e["chao"]}
            for label, k in (("antes", before), ("depois", after)):
                local = np.zeros(imgs[k].shape[:2], bool)
                local[y0:y1, x0:x1] = masks[k][y0:y1, x0:x1]
                row[label] = measure(imgs[k], local, empty[k], (fx, fy), shot)
                pair.append(imgs[k][y0:y1, x0:x1])
            rows.append(row)
            sep = np.full((pair[0].shape[0], 2, 3), 255.0)
            tiles[e["lado"]].append(np.concatenate([pair[0], sep, pair[1]], 1))
        hero = {}
        for label, k in (("antes", before), ("depois", after)):
            hero[label] = round(float(np.median(lstar(imgs[k][heroes[k]]))), 1) if heroes[k].any() else None
        report[state] = {"atiradores": rows, "heroi_L_mediano": hero}
        lines = []
        for side in ("se", "ne"):
            hmax = max(t.shape[0] for t in tiles[side])
            gap = np.full((hmax, 8, 3), 40.0)
            parts = []
            for t in tiles[side]:
                if t.shape[0] < hmax:
                    t = np.concatenate([np.full((hmax - t.shape[0], t.shape[1], 3), 40.0), t], 0)
                parts += [t, gap]
            lines.append(np.concatenate(parts[:-1], 1))
        width = max(l.shape[1] for l in lines)
        lines = [np.concatenate([l, np.full((l.shape[0], width - l.shape[1], 3), 40.0)], 1) for l in lines]
        sheet = np.concatenate([lines[0], np.full((6, width, 3), 40.0), lines[1]], 0).astype(np.uint8)
        im = Image.fromarray(sheet)
        im.resize((im.width * ZOOM, im.height * ZOOM), Image.NEAREST).save(
            os.path.join(out, "%s_antes_depois_3x.png" % state))
    with open(os.path.join(out, "medidas.json"), "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1, ensure_ascii=False)
    for state, data in report.items():
        rows = data["atiradores"]
        for label in ("antes", "depois"):
            v = lambda key: [r[label][key] for r in rows]
            ne_rim = [r[label]["L_borda_menos_piso"] for r in rows if r["lado"] == "ne"]
            extra = ""
            if state.startswith("tiro"):
                extra = " virote_L %s ferro_L %s" % ([r[label].get("virote_L") for r in rows], [r[label].get("ferro_L") for r in rows])
            print("%-22s %-6s ferro_max %5.1f ferro+ %4d B9B2A0+ %3d latao%% %4.1f ouro %3d azul %3d red %4d ambar %4d tom %4d "
                  "Lmax_atir %4.1f heroi %s borda_ne %s%s" % (
                      state, label, max(v("ferro_max")), sum(v("ferro_acima_6B7285")), sum(v("acima_B9B2A0")),
                      max(v("latao_pct")), sum(v("ouro_px")), sum(v("azul_vivo")), sum(v("vermelho")), sum(v("ambar")), sum(v("ambar_tom")),
                      max(v("L_figura")), data["heroi_L_mediano"][label], ne_rim, extra))


if __name__ == "__main__":
    main()
