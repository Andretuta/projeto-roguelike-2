"""foto_depois.py - 1o quadro do preparo nas 8 direcoes do mouse: ANTES (atlas oficial, regra do jogo) e DEPOIS (quadros G5).
python -I foto_depois.py <atlas.png> <atlas.json> <tiras_g5> <saida.png> [quadro]"""
import json, math, sys
from PIL import Image, ImageDraw
png, js, g5, out = sys.argv[1:5]; K = int(sys.argv[5]) if len(sys.argv) > 5 else 0
atlas = Image.open(png).convert("RGBA"); A = json.load(open(js))["animations"]
BG = (42, 44, 54, 255)
DIRS = [("L", (1, 0), "e", False), ("SE", (.7071, .7071), "se", False), ("S", (0, 1), "s", False), ("SO", (-.7071, .7071), "se", True),
        ("O", (-1, 0), "e", True), ("NO", (-.7071, -.7071), "ne", True), ("N", (0, -1), "norte", False), ("NE", (.7071, -.7071), "ne", False)]
CR = (28, 60, 228, 232); W, H = CR[2] - CR[0], CR[3] - CR[1]
def antes(an, v):
    side = "ne" if v[1] < -0.12 else "se"
    left = v[0] < -0.12
    f = A[an][side][K]; t = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    t.alpha_composite(atlas.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])), (f["ox"], f["oy"]))
    return t.transpose(Image.FLIP_LEFT_RIGHT) if left else t, side
def depois(an, view, flip):
    g = Image.open(f"{g5}/char_heroi_{an}_{view}_256.png").convert("RGBA").crop((K * 256, 0, K * 256 + 256, 256))
    return g.transpose(Image.FLIP_LEFT_RIGHT) if flip else g
ANIMS = ["ataque1", "ataque2", "ataque3"]
sheet = Image.new("RGBA", (W * 8, (H + 16) * len(ANIMS) * 2), BG); d = ImageDraw.Draw(sheet)
for r, an in enumerate(ANIMS):
    for rr, modo in enumerate(("ANTES", "DEPOIS")):
        y = (r * 2 + rr) * (H + 16)
        for c, (nome, v, view, fl) in enumerate(DIRS):
            if modo == "ANTES": t, rotulo = antes(an, v); rotulo = f"{rotulo}{' esp' if fl else ''}"
            else: t = depois(an, view, fl); rotulo = f"{view}{' esp' if fl else ''}"
            tile = Image.new("RGBA", (256, 256), BG); tile.alpha_composite(t)
            dd = ImageDraw.Draw(tile); x0, y0 = 128, 224; x1, y1 = x0 + v[0] * 70, y0 + v[1] * 70
            dd.line((x0, y0, x1, y1), fill=(255, 80, 80, 255), width=2); a = math.atan2(v[1], v[0])
            for s in (2.6, -2.6): dd.line((x1, y1, x1 + math.cos(a + s) * 9, y1 + math.sin(a + s) * 9), fill=(255, 80, 80, 255), width=2)
            sheet.paste(tile.crop(CR), (c * W, y + 16))
            d.text((c * W + 4, y + 2), f"{modo} {an} q{K} mouse {nome}: {rotulo}", fill=(235, 235, 235, 255))
sheet.convert("RGB").save(out); print("ok")
