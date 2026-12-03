# -*- coding: utf-8 -*-
"""folha_vigia.py <pasta_tiras_grade> <saida.png> <anims separados por virgula> [escala=1] [dirs=se,ne] [cab=<pasta_cabeca_trinca_frames>]
Folha de poses: uma linha por (animacao, lado) com todos os quadros, 512 px finais recortados em 380x360 em volta do corpo."""
import sys, os
from PIL import Image, ImageDraw
pasta, saida, anims = sys.argv[1], sys.argv[2], sys.argv[3].split(",")
kv = dict(a.split("=", 1) for a in sys.argv[4:])
esc = float(kv.get("escala", "1"))
dirs = kv.get("dirs", "se,ne").split(",")
CW, CH, X0, Y0 = 400, 360, 56, 118
linhas = []
for a in anims:
    for d in dirs:
        qs = []
        k = 0
        while os.path.exists(os.path.join(pasta, f"{a}_{d}_{k:02d}_512.png")):
            qs.append(os.path.join(pasta, f"{a}_{d}_{k:02d}_512.png"))
            k += 1
        if qs:
            linhas.append((a, d, qs))
cols = max(len(q) for _, _, q in linhas)
W = int(cols * CW * esc)
H = int(len(linhas) * CH * esc)
img = Image.new("RGB", (W, H), (38, 42, 58))
dr = ImageDraw.Draw(img)
for r, (a, d, qs) in enumerate(linhas):
    for c, f in enumerate(qs):
        im = Image.open(f).convert("RGBA").crop((X0, Y0, X0 + CW, Y0 + CH))
        if esc != 1:
            im = im.resize((int(CW * esc), int(CH * esc)), Image.LANCZOS)
        x, y = int(c * CW * esc), int(r * CH * esc)
        img.paste(im, (x, y), im)
        dr.text((x + 4, y + 3), f"{a} {d} q{c}", fill=(255, 230, 80))
img.save(saida)
print("FOLHA_VG_OK", saida, img.size)
