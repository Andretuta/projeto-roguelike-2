# -*- coding: utf-8 -*-
"""gif_vigia.py <pasta_tiras_grade> <pasta_saida> [escala=1] [ms=140]
Um GIF por (aviso_x + ataque_x) e lado (se/ne): aviso q0..qN, ataque q0..qM, ida e pausa no fim. Fundo cinza-azulado do jogo, recorte 400x360."""
import sys, os
from PIL import Image
pasta, saida = sys.argv[1], sys.argv[2]
kv = dict(a.split("=", 1) for a in sys.argv[3:])
esc = float(kv.get("escala", "1")); ms = int(kv.get("ms", "140"))
os.makedirs(saida, exist_ok=True)
CW, CH, X0, Y0 = 440, 400, 36, 98
def quadros(a, d):
    k = 0; r = []
    while os.path.exists(os.path.join(pasta, f"{a}_{d}_{k:02d}_512.png")):
        r.append(os.path.join(pasta, f"{a}_{d}_{k:02d}_512.png")); k += 1
    return r
for g in "abcd":
    for d in ("se", "ne"):
        fs = quadros(f"aviso_{g}", d) + quadros(f"ataque_{g}", d)
        if not fs: continue
        fr = []
        for f in fs:
            im = Image.open(f).convert("RGBA").crop((X0, Y0, X0 + CW, Y0 + CH))
            bg = Image.new("RGBA", im.size, (38, 42, 58, 255)); bg.alpha_composite(im)
            if esc != 1: bg = bg.resize((int(CW * esc), int(CH * esc)), Image.LANCZOS)
            fr.append(bg.convert("RGB"))
        dur = [ms] * len(fr); dur[-1] = ms * 4
        out = os.path.join(saida, f"vigia_{g}_{d}.gif")
        fr[0].save(out, save_all=True, append_images=fr[1:], duration=dur, loop=0, optimize=False)
        print("GIF", out, len(fr))
