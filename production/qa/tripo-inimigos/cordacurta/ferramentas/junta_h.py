# -*- coding: utf-8 -*-
"""junta_h.py - python -I junta_h.py <saida.png> <img1> <img2> ... : imagens lado a lado (mesma altura)."""
import sys
from PIL import Image
ims = [Image.open(p).convert("RGB") for p in sys.argv[2:]]
h = max(i.height for i in ims); w = sum(i.width for i in ims)
o = Image.new("RGB", (w, h), (40, 40, 50)); x = 0
for i in ims: o.paste(i, (x, 0)); x += i.width
o.save(sys.argv[1]); print(sys.argv[1], o.size)
