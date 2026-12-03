#!/usr/bin/env python3
"""gif_oferta.py - GIF da tela de oferta (tela_NNNN.png de cartas_jogo.gd --cena=oferta), 1x, 25 q/s de jogo.
  python -I gif_oferta.py --pasta <pasta> --saida <gif>   ([2] Artista Técnico, 01/12/2026)"""
import argparse, json, os
from PIL import Image, ImageDraw
ap = argparse.ArgumentParser(); ap.add_argument("--pasta", required=True); ap.add_argument("--saida", required=True)
a = ap.parse_args()
meta = json.load(open(os.path.join(a.pasta, "cartas_jogo.json"), encoding="utf-8"))
qs = meta["quadros_lista"]
BOX = (140, 60, 1140, 600)
out = []
for k in range(int(qs[-1]["t"] * 25) + 1):
    t = k / 25
    q = min(qs, key=lambda q: abs(q["t"] - t))
    im = Image.open(os.path.join(a.pasta, "tela_%04d.png" % q["n"])).convert("RGB").crop(BOX)
    ImageDraw.Draw(im).text((8, 6), "OFERTA  t=%.2fs  1x  %s" % (t, "escolhida: " + meta.get("escolhida", "") if q["escolhida"] else ""), fill=(244, 234, 213))
    out.append(im)
pal = out[len(out) * 2 // 3].quantize(colors=192, method=Image.Quantize.MEDIANCUT)
out = [o.quantize(palette=pal, dither=Image.Dither.NONE) for o in out]
out[0].save(a.saida, save_all=True, append_images=out[1:], duration=40, loop=0, optimize=True)
print(a.saida, len(out), "quadros", round(os.path.getsize(a.saida) / 1e6, 1), "MB")
