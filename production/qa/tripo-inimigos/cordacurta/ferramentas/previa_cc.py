import sys, os, glob
from PIL import Image, ImageDraw
d, out = sys.argv[1], sys.argv[2]
anims = sys.argv[3].split(",")
sz = int(sys.argv[4]) if len(sys.argv) > 4 else 300
CROP = len(sys.argv) > 5 and sys.argv[5] == "crop"
rows = []
for a in anims:
    for lado in ("se", "ne"):
        fs = sorted(glob.glob(os.path.join(d, f"{a}_{lado}_??_toon.png")))
        if fs:
            rows.append((a, lado, fs))
ncol = max(len(r[2]) for r in rows)
SZH = sz if CROP else sz
W = Image.new("RGB", (sz * ncol, SZH * len(rows)), (60, 64, 80))
dr = ImageDraw.Draw(W)
for ri, (a, lado, fs) in enumerate(rows):
    for ci, f in enumerate(fs):
        im = Image.open(f).convert("RGBA")
        bb = im.getbbox()
        im = im.crop((90, 150, 450, 510)) if CROP else im
        im = im.resize((sz, int(sz * im.height / im.width)), Image.LANCZOS)
        W.paste(im, (ci * sz, ri * SZH), im)
    dr.text((4, ri * SZH + 2), f"{a} {lado}", fill=(255, 255, 0))
W.save(out)
print("PREVIA_OK", out, W.size)



