#!/usr/bin/env python3
"""fotos_e2.py - junta as fotos do jogo (golpe_e2_jogo.gd) numa prancha: linhas se/ne, colunas idle,
ataque1 (acerto), ataque2 (acerto), ataque3 (acerto), esquiva (meio).
  python -I fotos_e2.py --pasta <fotos-modo-driver> --saida <png> --modo perto|jogo
"""
import argparse
import json
import os

from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("--pasta", required=True)
ap.add_argument("--saida", required=True)
ap.add_argument("--modo", default="perto")
a = ap.parse_args()
meta = json.load(open(os.path.join(a.pasta, "golpe_e2.json"), encoding="utf-8"))
cw, ch, z = (400, 330, 1) if a.modo == "perto" else (260, 220, 2)
cols = ["idle", "ataque1", "ataque2", "ataque3", "esquiva"]
fa = Image.new("RGB", (len(cols) * (cw * z + 6), 2 * (ch * z + 6)), (10, 12, 20))
for r, d in enumerate(("se", "ne")):
    for c, an in enumerate(cols):
        rec = [x for x in meta["lados"][d] if x["animacao"] == an and x["foto"]][0]
        im = Image.open(os.path.join(a.pasta, rec["foto"])).convert("RGB")
        sx = im.width / 1920.0
        cx, cy = rec["pivo_tela_px"][0] * sx, rec["pivo_tela_px"][1] * sx
        pe = 80 if a.modo == "perto" else 50
        t = im.crop((int(cx - cw / 2), int(cy - ch + pe), int(cx + cw / 2), int(cy + pe))).resize((cw * z, ch * z), Image.NEAREST)
        dr = ImageDraw.Draw(t)
        dr.text((8, 8), f"{an} q{rec['quadro']}{' (acerto)' if an.startswith('ataque') else ''}  {'frente se' if d == 'se' else 'costas ne'}  {meta['driver']}",
                fill=(255, 240, 200))
        fa.paste(t, (c * (cw * z + 6), r * (ch * z + 6)))
fa.save(a.saida, optimize=True)
print("FOTOS_E2_OK", a.saida)
