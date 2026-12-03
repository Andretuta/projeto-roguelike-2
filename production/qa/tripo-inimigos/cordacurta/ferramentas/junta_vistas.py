# -*- coding: utf-8 -*-
"""junta_vistas.py - python -I junta_vistas.py <pasta> <prefixo> <saida.png> : monta frenteY, costasY, ladoXp e topo em 2x2."""
import sys
from PIL import Image
pasta, pref, saida = sys.argv[1:4]
o = Image.new("RGB", (1400, 1400))
for i, n in enumerate(["frenteY", "costasY", "ladoXp", "topo"]):
    o.paste(Image.open(f"{pasta}/{pref}_{n}.png").convert("RGB"), ((i % 2) * 700, (i // 2) * 700))
o.save(saida)
print(saida)
