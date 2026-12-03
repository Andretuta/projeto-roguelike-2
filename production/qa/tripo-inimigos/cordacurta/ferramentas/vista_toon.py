# -*- coding: utf-8 -*-
"""vista_toon.py - python -I vista_toon.py <pasta_render> <saida.png> <tam> <arq1> <arq2> ... : junta _toon.png (4x) sobre fundo cinza."""
import sys, os
from PIL import Image
pasta, saida, tam = sys.argv[1], sys.argv[2], int(sys.argv[3]); nomes = sys.argv[4:]
o = Image.new("RGB", (tam * len(nomes), tam), (70, 74, 90))
for i, n in enumerate(nomes):
    im = Image.open(os.path.join(pasta, n + "_toon.png")).convert("RGBA").resize((tam, tam), Image.LANCZOS)
    bg = Image.new("RGBA", im.size, (70, 74, 90, 255)); bg.alpha_composite(im); o.paste(bg.convert("RGB"), (i * tam, 0))
o.save(saida); print(saida)
