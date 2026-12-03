# folha_tique.py <tiras_grade> <saida.png> [escala=3] [anims=idle,andar,...] : se em cima, ne embaixo; recorte 96x96 do quadro 128 (x 16..112, y 20..116)
import sys, os
from PIL import Image
pasta, saida = sys.argv[1], sys.argv[2]
kv = dict(a.split("=", 1) for a in sys.argv[3:])
E = int(kv.get("escala", "3"))
SP = {"idle": 4, "andar": 4, "aviso": 3, "ataque": 3, "dano": 2, "morte": 5}
an = kv.get("anims", ",".join(SP)).split(",")
W = H = 96
cols = max(SP[a] for a in an)
im = Image.new("RGBA", (cols * W * E, len(an) * 2 * H * E), (46, 48, 62, 255))
for r, a in enumerate(an):
    for j, d in enumerate(("se", "ne")):
        for k in range(SP[a]):
            f = Image.open(os.path.join(pasta, f"{a}_{d}_{k:02d}_128.png")).convert("RGBA").crop((16, 20, 112, 116))
            f = f.resize((W * E, H * E), Image.NEAREST)
            im.alpha_composite(f, (k * W * E, (r * 2 + j) * H * E))
im.convert("RGB").save(saida)
print("OK", im.size)
