# uso: python -I folha_v6.py <atlas_antes.png> <atlas_depois.png> <saida.png> [escala=1] [anims=idle,andar]
# folha de conferencia direto dos atlas: por animacao, linhas antes(se) / depois(se) / antes(ne) / depois(ne), quadros alinhados pelo pivo (ox,oy), fundo escuro
import sys, json, os
from PIL import Image, ImageDraw
pa, pd, saida = sys.argv[1:4]
kv = dict(a.split("=", 1) for a in sys.argv[4:]); esc = int(kv.get("escala", "1")); anims = kv.get("anims", "idle,andar").split(",")
ia, id_ = Image.open(pa).convert("RGBA"), Image.open(pd).convert("RGBA")
ja, jd = json.load(open(os.path.splitext(pa)[0] + ".json")), json.load(open(os.path.splitext(pd)[0] + ".json"))
CW, CH, X0, Y0 = 130, 170, 63, 70     # recorte 130x170 do quadro 256 (pivo em 128,~232)
BG = (42, 44, 54, 255)
linhas = []
for an in anims:
    for d in ("se", "ne"):
        for rot, im, j in (("antes", ia, ja), ("depois", id_, jd)):
            linhas.append((f"{an} {d} {rot}", [(im, f) for f in j["animations"][an][d]]))
maxn = max(len(l[1]) for l in linhas)
W, H = CW * esc, CH * esc
sheet = Image.new("RGBA", (W * maxn, H * len(linhas)), BG); dr = ImageDraw.Draw(sheet)
for r, (rot, fr) in enumerate(linhas):
    for k, (im, f) in enumerate(fr):
        q = Image.new("RGBA", (256, 256), (0, 0, 0, 0)); q.alpha_composite(im.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])), (f["ox"], f["oy"]))
        q = q.crop((X0, Y0, X0 + CW, Y0 + CH)).resize((W, H), Image.NEAREST); sheet.alpha_composite(q, (k * W, r * H))
        dr.line([(k * W, r * H + (232 - Y0) * esc), (k * W + W, r * H + (232 - Y0) * esc)], fill=(90, 160, 90, 255), width=1)
    dr.text((4, r * H + 3), rot, fill=(255, 255, 255, 255))
sheet.convert("RGB").save(saida); print(saida, sheet.size)
