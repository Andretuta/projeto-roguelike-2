"""g5_foto_8_direcoes.py - foto das 8 direcoes do mouse no 1o quadro de cada golpe do heroi, com a MESMA regra do jogo
(src/gameplay/actor_sprite.gd _select + _show_atlas): a direcao do mouse na tela vira 'look'; |look.x|>0.12 -> espelha
(flip_h = look.x<0); look.y<-0.12 -> lado 'ne' (costas), senao 'se'. Parado em cima/baixo (|look.x|<=0.12) o lado
horizontal fica o do golpe anterior (aqui: o ultimo da lista, mouse vindo da direita).
python -I g5_foto_8_direcoes.py <atlas.png> <atlas.json> <saida.png> [quadro=0]"""
import json, math, sys
from PIL import Image, ImageDraw
png, js, out = sys.argv[1:4]
K = int(sys.argv[4]) if len(sys.argv) > 4 else 0
atlas = Image.open(png).convert("RGBA"); A = json.load(open(js))["animations"]
BG = (42, 44, 54, 255)
DIRS = [("L (leste)", (1, 0)), ("SE", (.7071, .7071)), ("S", (0, 1)), ("SO", (-.7071, .7071)),
        ("O", (-1, 0)), ("NO", (-.7071, -.7071)), ("N", (0, -1)), ("NE", (.7071, -.7071))]
ANIMS = ["ataque1", "ataque2", "ataque3"]
faces_left = False
def quadro(anim, k, look):
    global faces_left
    if abs(look[0]) > 0.12: faces_left = look[0] < 0
    side = "ne" if look[1] < -0.12 else "se"
    f = A[anim][side][min(k, len(A[anim][side]) - 1)]
    t = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    t.alpha_composite(atlas.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])), (f["ox"], f["oy"]))
    if faces_left: t = t.transpose(Image.FLIP_LEFT_RIGHT)
    return t, side, faces_left
CR = (28, 60, 228, 232); W, H = CR[2]-CR[0], CR[3]-CR[1]
sheet = Image.new("RGBA", (W * 8, (H + 18) * len(ANIMS)), BG)
d = ImageDraw.Draw(sheet)
res = []
for r, an in enumerate(ANIMS):
    faces_left = False
    for c, (nome, v) in enumerate(DIRS):
        t, side, fl = quadro(an, K, v)
        tile = Image.new("RGBA", (256, 256), BG); tile.alpha_composite(t)
        dd = ImageDraw.Draw(tile)
        x0, y0 = 128, 224  # pivo (pe)
        x1, y1 = x0 + v[0] * 70, y0 + v[1] * 70
        dd.line((x0, y0, x1, y1), fill=(255, 80, 80, 255), width=2)
        a = math.atan2(v[1], v[0])
        for s in (2.6, -2.6):
            dd.line((x1, y1, x1 + math.cos(a + s) * 9, y1 + math.sin(a + s) * 9), fill=(255, 80, 80, 255), width=2)
        sheet.paste(tile.crop(CR), (c * W, r * (H + 18) + 18))
        d.text((c * W + 4, r * (H + 18) + 3), f"{an} q{K} mouse {nome}: {side}{' espelho' if fl else ''}", fill=(230, 230, 230, 255))
        res.append({"anim": an, "mouse": nome, "lado": side, "espelho": fl})
sheet.convert("RGB").save(out)
json.dump(res, open(out.replace(".png", ".json"), "w"), indent=1, ensure_ascii=False)
print("ok", out)
