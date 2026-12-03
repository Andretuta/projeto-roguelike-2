"""folha_r2.py <raiz-tripo-heroi> <saida.png> - lado a lado da rodada 2 (2x, vizinho)."""
import sys, os
from PIL import Image, ImageDraw
raiz, saida = sys.argv[1], sys.argv[2]
arte = os.path.join(raiz, "..", "..", "..", "assets", "art", "characters")
Q, Z, K = 256, 2, (1, 3)


def quadro(caminho, k=0):
    return Image.open(caminho).convert("RGBA").crop((k * Q, 0, k * Q + Q, Q))


linhas = [
    ("heroi atual (desenhado)", [quadro(os.path.join(arte, "char_heroi_idle_se_256.png"))] +
     [quadro(os.path.join(arte, "char_heroi_corrida_se_256.png"), k) for k in K]),
    ("3D rodada 2, com tinta (4,3 cabecas, guarda, punho, espada)", [quadro(os.path.join(raiz, "rodada2/tiras/char_heroi_idle_se_256.png"))] +
     [quadro(os.path.join(raiz, "rodada2/tiras/char_heroi_corrida_se_256.png"), k) for k in K]),
    ("3D rodada 2, cru (sem tinta, luz em degrade)", [quadro(os.path.join(raiz, "rodada2/cru/heroi3d_cru_idle_se_256.png"))] +
     [quadro(os.path.join(raiz, "rodada2/cru/heroi3d_cru_corrida_se_256.png"), k) for k in K]),
    ("3D rodada 1 (7 cabecas), para comparar", [quadro(os.path.join(raiz, "prova1/heroi3d_parado_se_256.png"))] +
     [quadro(os.path.join(raiz, "rodada1/tiras/char_heroi_corrida_se_256.png"), k) for k in K]),
]
CY0, CY1 = 50, 240  # recorte vertical de cada quadro
ch = (CY1 - CY0) * Z
W = 3 * Q * Z + 40
H = len(linhas) * (ch + 34) + 40
folha = Image.new("RGBA", (W, H), (58, 62, 80, 255))
d = ImageDraw.Draw(folha)
for c, nome in enumerate(("parado", "corrida q%d" % K[0], "corrida q%d" % K[1])):
    d.text((20 + c * Q * Z + 10, 8), nome, fill=(235, 230, 215))
y = 30
for nome, qs in linhas:
    d.text((20, y), nome, fill=(255, 214, 140))
    for c, im in enumerate(qs):
        im = im.crop((0, CY0, Q, CY1)).resize((Q * Z, ch), Image.NEAREST)
        folha.alpha_composite(im, (20 + c * Q * Z, y + 18))
    y += ch + 34
folha.convert("RGB").save(saida)
print("ok", saida, folha.size)
