# -*- coding: utf-8 -*-
"""junta_previa.py - python -I junta_previa.py <pasta> <saida.png> <az> anim1 anim2 ... : uma linha por animacao."""
import sys, os
from PIL import Image
pasta, saida, az = sys.argv[1:4]; anims = sys.argv[4:]
W, H = 360, 440
ls = []
for an in anims:
    fs = sorted(f for f in os.listdir(pasta) if f.startswith(an + "_") and f.endswith(f"_az{az}.png"))
    ls.append([Image.open(os.path.join(pasta, f)).convert("RGB") for f in fs])
mx = max(len(l) for l in ls)
o = Image.new("RGB", (W * mx, H * len(ls)), (40, 40, 50))
for r, l in enumerate(ls):
    for c, im in enumerate(l): o.paste(im, (c * W, r * H))
o.save(saida); print(saida, o.size)
