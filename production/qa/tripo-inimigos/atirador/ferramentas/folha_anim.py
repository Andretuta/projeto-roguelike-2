import sys, os
from PIL import Image, ImageDraw
pasta = sys.argv[1]
anims = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 3, "dano": 2, "morte": 6}
sel = sys.argv[2:] or list(anims)
W, H = 360, 420
s = 0.62
w, h = int(W * s), int(H * s)
cols = max(anims[a] for a in sel)
for vista in ("lado", "tq"):
    im = Image.new("RGB", (w * cols, h * len(sel)), (50, 50, 58))
    d = ImageDraw.Draw(im)
    for i, a in enumerate(sel):
        for k in range(anims[a]):
            p = os.path.join(pasta, f"{a}_{k}_{vista}.png")
            if os.path.exists(p):
                im.paste(Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS), (k * w, i * h))
                d.text((k * w + 4, i * h + 4), f"{a} {k}", fill=(255, 255, 0))
    im.save(os.path.join(pasta, f"folha_{vista}.png"))
print("ok")
