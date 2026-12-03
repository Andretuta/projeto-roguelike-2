import sys, glob, os
from PIL import Image, ImageDraw
pasta, saida = sys.argv[1], sys.argv[2]
pad = int(sys.argv[3]) if len(sys.argv) > 3 else 1
pref = sys.argv[4].split(",") if len(sys.argv) > 4 else [""]
fs = [f for f in sorted(glob.glob(os.path.join(pasta, "*_toon.png"))) if any(os.path.basename(f).startswith(p) for p in pref)]
if not fs: sys.exit("sem quadros")
ims = [Image.open(f).convert("RGBA") for f in fs]
sc = ims[0].size[0] // 512
cw, ch = 360, 400   # recorte em px de 1x
cols = min(8, len(ims))
rows = (len(ims) + cols - 1) // cols
esc = 0.75
W = Image.new("RGB", (int(cols * cw * esc), int(rows * ch * esc)), (46, 50, 66))
dr = ImageDraw.Draw(W)
for i, (f, im) in enumerate(zip(fs, ims)):
    im1 = im.resize((512, 512), Image.LANCZOS)
    c = im1.crop((256 - cw // 2, 468 - 330, 256 + cw // 2, 468 - 330 + ch))
    c = c.resize((int(cw * esc), int(ch * esc)), Image.LANCZOS)
    x, y = (i % cols) * int(cw * esc), (i // cols) * int(ch * esc)
    W.paste(c, (x, y), c)
    dr.text((x + 3, y + 2), os.path.basename(f).replace("_toon.png", ""), fill=(255, 255, 0))
W.save(saida)
print("PREVIA", W.size)

