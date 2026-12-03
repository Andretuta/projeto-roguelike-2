"""Monta os 3 atlas dos efeitos livres CC0 ([2] Artista Técnico, 02/12/2026), todos com no máximo 512 px de lado.

Uso: python -I tools/vfx_livres/monta_atlas.py            (roda da raiz do projeto)
Entrada (só leitura): assets/art/vfx/livres-candidatos/{kenney-particle-pack,pvfx-foundry}/
Saída (pasta ativa): assets/art/vfx/livres/
  kenney_corte.png  512x512: slash_01..04 a 256 px (o corte em arco);
  kenney_part.png   512x512: 16 partículas a 128 px (fumaça, terra, faísca, clarão, risco...);
  pvfx_atlas.png    até 512x512: quadros do PVFX Foundry aparados e empacotados (pixel art, sem filtro);
  *_atlas.json      onde cada coisa está.
Os PNG do Kenney são cinza sobre preto e sem alfa: aqui viram branco com alfa = brilho, para o jogo tingir por cor
(mistura aditiva ou normal). A luma original é a máscara; nada de cor própria sobra.
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.getcwd()
SRC = os.path.join(ROOT, "assets", "art", "vfx", "livres-candidatos")
OUT = os.path.join(ROOT, "assets", "art", "vfx", "livres")

CORTE = ["slash_01", "slash_02", "slash_03", "slash_04"]
PART = ["smoke_01", "smoke_04", "smoke_07", "dirt_01", "dirt_02", "scorch_01", "spark_01", "spark_02",
        "trace_01", "flare_01", "circle_05", "star_01", "twirl_01", "light_01", "magic_03", "muzzle_01"]
# Só o que o jogo usa (os outros ficam em livres-candidatos/): sword-combo, footstep-puff e skid-dust não cabem em 512.
PVFX = ["melee_quickdraw-slash", "melee_greatsword-sweep", "impacts_metal-clang", "impacts_hit-spark",
        "impacts_death-poof", "movement_dodge-roll-whoosh"]


def soft(name, size):
    im = Image.open(os.path.join(SRC, "kenney-particle-pack", name + ".png")).convert("RGB")
    luma = np.asarray(im.convert("L"))
    alpha = Image.fromarray(luma).resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def grid(names, cell, side):
    atlas = Image.new("RGBA", (side, side), (255, 255, 255, 0))
    cells = {}
    per_row = side // cell
    for i, n in enumerate(names):
        x, y = (i % per_row) * cell, (i // per_row) * cell
        atlas.paste(soft(n, cell), (x, y))
        cells[n] = [x, y, cell, cell]
    return atlas, cells


def pvfx_atlas(side=512, pad=1):
    frames = []
    effects = {}
    for d in PVFX:
        base = os.path.join(SRC, "pvfx-foundry", d)
        man = json.load(open(os.path.join(base, "manifest.json"), encoding="utf-8"))
        sheet = Image.open(os.path.join(base, "sprite-sheet.png")).convert("RGBA")
        name = d.split("_", 1)[1]
        fx = {"pivot": man["pivot"], "source": man["source_size"], "frames": []}
        for f in man["frames"]:
            s = f["sheet"]
            tb = f["trim_bounds"]  # x, y, w, h dentro do quadro de origem
            crop = sheet.crop((s["x"] + tb[0], s["y"] + tb[1], s["x"] + tb[0] + tb[2], s["y"] + tb[1] + tb[3])) if tb[2] > 0 and tb[3] > 0 else None
            fx["frames"].append({"ms": f["duration"]["numerator_ms"], "off": [tb[0], tb[1]], "crop": crop})
            if crop is not None:
                frames.append((crop.height, crop.width, name, len(fx["frames"]) - 1, crop))
        effects[name] = fx
    frames.sort(key=lambda t: (-t[0], -t[1]))
    atlas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    x = y = row_h = 0
    for h, w, name, idx, crop in frames:
        if x + w + pad > side:
            x, y, row_h = 0, y + row_h + pad, 0
        if y + h > side:
            raise SystemExit("o atlas do PVFX estourou %d px: tire um efeito" % side)
        atlas.paste(crop, (x, y))
        effects[name]["frames"][idx]["rect"] = [x, y, w, h]
        x += w + pad
        row_h = max(row_h, h)
    used = y + row_h
    for fx in effects.values():
        for f in fx["frames"]:
            f.pop("crop", None)
            f.setdefault("rect", None)
    return atlas.crop((0, 0, side, min(side, used))), effects


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, names, cell in (("kenney_corte", CORTE, 256), ("kenney_part", PART, 128)):
        atlas, cells = grid(names, cell, 512)
        atlas.save(os.path.join(OUT, name + ".png"), optimize=True)
        json.dump({"image": name + ".png", "cells": cells}, open(os.path.join(OUT, name + "_atlas.json"), "w", encoding="utf-8"), indent=1)
        print(name, atlas.size)
    atlas, effects = pvfx_atlas()
    atlas.save(os.path.join(OUT, "pvfx_atlas.png"), optimize=True)
    json.dump({"image": "pvfx_atlas.png", "effects": effects}, open(os.path.join(OUT, "pvfx_atlas.json"), "w", encoding="utf-8"), indent=1)
    print("pvfx_atlas", atlas.size, {k: len(v["frames"]) for k, v in effects.items()})


if __name__ == "__main__":
    main()
