#!/usr/bin/env python3
"""monta_atlas_previa_r6.py - atlas de PRÉVIA (não oficial): o atlas oficial do herói com o ataque1 trocado
pelo da rodada 6. A imagem nova vai embaixo da oficial; o resto do atlas fica igual. Serve só para o
roteiro de fotos no jogo (golpe_r6_jogo.gd), que o injeta no cache do ActorSprite sem tocar em arquivo oficial.

  python -I monta_atlas_previa_r6.py --novo <pasta atlas_recortado da r6> --saida <pasta> [--anims ataque1]
"""
import argparse
import json
import os

from PIL import Image

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
OFICIAL = os.path.join(ROOT, "assets", "art", "characters", "char_heroi_atlas_unico")

ap = argparse.ArgumentParser()
ap.add_argument("--novo", required=True)
ap.add_argument("--saida", required=True)
ap.add_argument("--anims", default="ataque1")
a = ap.parse_args()
os.makedirs(a.saida, exist_ok=True)
novo = os.path.join(a.novo, "char_heroi_atlas_unico")

jo = json.load(open(OFICIAL + ".json", encoding="utf-8"))
jn = json.load(open(novo + ".json", encoding="utf-8"))
co, no_ = Image.open(OFICIAL + ".png").convert("RGBA"), Image.open(OFICIAL + "_n.png").convert("RGBA")
cn, nn = Image.open(novo + ".png").convert("RGBA"), Image.open(novo + "_n.png").convert("RGBA")
W = max(co.width, cn.width)
W += W % 2
H = co.height + cn.height
H += H % 2
assert co.height % 2 == 0
cor = Image.new("RGBA", (W, H), (0, 0, 0, 0))
nor = Image.new("RGBA", (W // 2, H // 2), (0, 0, 0, 0))
cor.paste(co, (0, 0))
cor.paste(cn, (0, co.height))
nor.paste(no_, (0, 0))
nor.paste(nn, (0, co.height // 2))
out = dict(jo)
out["size"] = [W, H]
out["animations"] = dict(jo["animations"])
for an in a.anims.split(","):
    out["animations"][an] = {
        d: [dict(r, y=r["y"] + co.height) for r in lst] for d, lst in jn["animations"][an].items()
    }
out["previa"] = "NAO OFICIAL: atlas oficial + %s da rodada 6 embaixo (y >= %d)" % (a.anims, co.height)
base = os.path.join(a.saida, "char_heroi_atlas_unico")
cor.save(base + ".png", optimize=True)
nor.save(base + "_n.png", optimize=True)
json.dump(out, open(base + ".json", "w", encoding="utf-8"), indent=1)
print("ATLAS_PREVIA_OK", cor.size, nor.size, a.anims)
