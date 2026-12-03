"""GIF antes x depois da corrida do herói 2D, com o pé de apoio marcado ([2] Artista Técnico, 02/12/2026).

Uso: python -I monta_gif.py <botas_corrida.json> <pasta_antes> <pasta_depois> <saida.gif> <rotulo_antes> <rotulo_depois> [lento]
As pastas são rodadas da sonda tests/playtest/heroi_passada com --gif (g_NNNN.png + passada_<dir>.json).
Marcas em cada recorte: cruz branca = onde a sola pousou no começo do apoio (fica presa no chão);
ponto vermelho = onde a sola está agora. A linha entre os dois é o deslize. Sem marca = quadro no ar.
"lento" grava a meia velocidade.
"""
import glob
import json
import os
import sys

from PIL import Image, ImageDraw

PIVOT = (128.0, 224.0)
SOLE_Y = 227.0
STANCES = {"se": [[0, 1, 2], [4, 5, 6]], "ne": [[0], [1], [2], [4], [5], [6]]}
CROP = (120, 215)  # o recorte da sonda começa em pe_tela - CROP
STEP = 1.0 / 30.0


def load_run(folder, sole):
    run = json.load(open(glob.glob(os.path.join(folder, "passada_*.json"))[0], encoding="utf-8"))
    frames = run["quadros"]
    group_of = {}
    for side, groups in STANCES.items():
        for gi, g in enumerate(groups):
            for q in g:
                group_of[(side, q)] = gi
    anchor, current = None, None
    for i, f in enumerate(frames):
        f["img"] = os.path.join(folder, "g_%04d.png" % i)
        x = sole[f["lado"]].get(f["quadro"]) if f["anim"] == "corrida" else None
        if x is None:
            f["sola"], f["ancora"], current = None, None, None
            continue
        sign = -1.0 if f["espelho"] else 1.0
        world = (f["pe_mundo"][0] + sign * (x - PIVOT[0]) * f["escala"], f["pe_mundo"][1] + (SOLE_Y - PIVOT[1]) * f["escala"])
        g = (f["lado"], group_of[(f["lado"], f["quadro"])])
        if g != current:
            current, anchor = g, world
        f["sola"], f["ancora"] = world, anchor
    return run, frames


def to_crop(f, world):
    cam = (f["pe_mundo"][0] - f["pe_tela"][0], f["pe_mundo"][1] - f["pe_tela"][1])
    ox, oy = int(f["pe_tela"][0]) - CROP[0], int(f["pe_tela"][1]) - CROP[1]
    return world[0] - cam[0] - ox, world[1] - cam[1] - oy


def tile(f, label):
    im = Image.open(f["img"]).convert("RGB")
    if im.size != (240, 260):
        im = im.resize((240, 260))
    d = ImageDraw.Draw(im)
    if f["sola"] is not None:
        ax, ay = to_crop(f, f["ancora"])
        sx, sy = to_crop(f, f["sola"])
        d.line([(ax, ay), (sx, sy)], fill=(255, 220, 0), width=2)
        d.line([(ax - 6, ay), (ax + 6, ay)], fill=(255, 255, 255), width=2)
        d.line([(ax, ay - 6), (ax, ay + 6)], fill=(255, 255, 255), width=2)
        d.ellipse([sx - 3, sy - 3, sx + 3, sy + 3], fill=(255, 40, 40))
    d.rectangle([0, 0, 240, 14], fill=(0, 0, 0))
    d.text((4, 2), label, fill=(255, 255, 255))
    return im


def at(frames, t):
    return min(frames, key=lambda f: abs(f["t"] - t))


def main():
    boots_path, before, after, out, lab_a, lab_b = sys.argv[1:7]
    slow = len(sys.argv) > 7 and sys.argv[7] == "lento"
    boots = json.load(open(boots_path, encoding="utf-8"))
    sole = {side: {row["quadro"]: next((b["sola_x"] for b in row["botas"] if b["no_chao"]), None) for row in rows}
            for side, rows in boots.items()}
    _, fa = load_run(before, sole)
    _, fb = load_run(after, sole)
    t0 = max(next(f["t"] for f in fa if f["anim"] == "corrida"), next(f["t"] for f in fb if f["anim"] == "corrida"))
    t1 = min(fa[-1]["t"], fb[-1]["t"])
    pages = []
    t = t0
    while t <= t1:
        a, b = tile(at(fa, t), lab_a), tile(at(fb, t), lab_b)
        page = Image.new("RGB", (240 * 2 + 6, 260), (40, 40, 40))
        page.paste(a, (0, 0))
        page.paste(b, (246, 0))
        pages.append(page.resize((page.width * 2, page.height * 2), Image.NEAREST))
        t += STEP
    ms = int(round(STEP * 1000 * (2 if slow else 1)))
    pages[0].save(out, save_all=True, append_images=pages[1:], duration=ms, loop=0, optimize=True)
    print("%s: %d quadros, %d ms cada" % (out, len(pages), ms))


if __name__ == "__main__":
    main()
