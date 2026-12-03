# uso: python -I folha_antes_depois.py <saida_prefixo> [escala=3]
# folha antes x depois do golpe inteiro (ataque1): colunas q0, q2 (ultimo do preparo), q3 (1o do ativo), q6 (ultimo do ativo); por vista, linha "antes" (atlas oficial: preparo 5 vistas; ativo so se/ne) e "depois" (atlas novo)
import sys, json
from PIL import Image, ImageDraw
R = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
pref = sys.argv[1]; kv = dict(a.split("=", 1) for a in sys.argv[2:]); es = int(kv.get("escala", "3"))
def carrega(png, js):
    return Image.open(png).convert("RGBA"), json.load(open(js))["animations"]
def quadro(im, an, an_nome, d, k):
    if d not in an.get(an_nome, {}): return None
    fr = an[an_nome][d]
    if k >= len(fr): return None
    f = fr[k]; q = Image.new("RGBA", (256, 256), (0, 0, 0, 0)); q.alpha_composite(im.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"])), (f["ox"], f["oy"])); return q
ap, aa = carrega(R + r"\assets\art\characters\char_heroipreparo_atlas_unico.png", R + r"\assets\art\characters\char_heroipreparo_atlas_unico.json")
am, ma = carrega(R + r"\assets\art\characters\char_heroi_atlas_unico.png", R + r"\assets\art\characters\char_heroi_atlas_unico.json")
an_, na = carrega(R + r"\production\qa\tripo-heroi\g5-inteiro\atlas\char_heroipreparo_atlas_unico.png", R + r"\production\qa\tripo-heroi\g5-inteiro\atlas\char_heroipreparo_atlas_unico.json")
LADO = {"s": "se", "se": "se", "e": "se", "ne": "ne", "norte": "ne"}
COLS = [("q0", 0), ("q2 (ult. preparo)", 2), ("q3 (1o ativo)", 3), ("q6 (ult. ativo)", 6)]
CROP = (10, 40, 246, 240); W, H = (CROP[2] - CROP[0]) * es, (CROP[3] - CROP[1]) * es
BG = (30, 32, 44, 255)
def folha(dirs, nome):
    S = Image.new("RGBA", (W * 4, H * 2 * len(dirs)), BG); dr = ImageDraw.Draw(S)
    for r, d in enumerate(dirs):
        for lin, tag in ((0, "antes"), (1, "depois")):
            for c, (rot, k) in enumerate(COLS):
                if lin == 0:
                    q = quadro(ap, aa, "ataque1", d, k) if k <= 2 else quadro(am, ma, "ataque1", LADO[d], k)
                else:
                    q = quadro(an_, na, "ataque1", d, k)
                x, y = c * W, (2 * r + lin) * H
                if q is not None: S.alpha_composite(q.crop(CROP).resize((W, H), Image.NEAREST), (x, y))
                dr.text((x + 6, y + 4), f"{d} {rot} {tag}" + (" (oficial, vista %s)" % LADO[d] if lin == 0 and k > 2 else ""), fill=(255, 255, 255, 255))
    S.convert("RGB").save(nome); print(nome, S.size)
folha(["s", "se", "e"], pref + "_s_se_e.png"); folha(["ne", "norte"], pref + "_ne_norte.png")
