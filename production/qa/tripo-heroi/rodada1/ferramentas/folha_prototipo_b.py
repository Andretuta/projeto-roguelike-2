"""folha_prototipo_b.py <pasta-do-driver> <saida.png>
Recortes 3x (vizinho mais proximo) da foto b-01: lado a lado com o heroi atual,
atras/na frente do pilar, perto da lanterna com e sem a luz dela; mais o atlas ao vivo reduzido."""
import sys, json, os
from PIL import Image, ImageDraw
pasta, saida = sys.argv[1], sys.argv[2]
r = json.load(open(os.path.join(pasta, "b.json")))
foto = Image.open(os.path.join(pasta, "b-01.png")).convert("RGB")
luz = Image.open(os.path.join(pasta, "c-lanterna.png")).convert("RGB")
sem = Image.open(os.path.join(pasta, "c-lanterna-sem-luz-no-3d.png")).convert("RGB")
lb, lh = r["lanterna_tela_boneco"], r["lanterna_tela_heroi"]
lx, ly = (lb[0] + lh[0]) / 2, max(lb[1], lh[1]) + 24
bon = r["tela_bonecos"]
def corte(cx, cy, w, h, z=3, img=None):
    x0, y0 = int(cx - w / 2), int(cy - h)
    return (img or foto).crop((x0, y0, x0 + w, y0 + h)).resize((w * z, h * z), Image.NEAREST)
hx, hy = r["tela_heroi"]
partes = [("heroi atual (esq.) e 3D ao vivo (dir.)", corte((hx + bon[0][0]) / 2, hy + 24, 150, 170)),
          ("3D atras e 3D na frente do mesmo pilar", corte(r["tela_pilar"][0], r["tela_pilar"][1] + 50, 150, 230)),
          ("lanterna: 3D (esq.) e heroi atual (dir.)", corte(lx, ly, 160, 170, img=luz)),
          ("o mesmo, sem a lanterna no 3D", corte(lx, ly, 160, 170, img=sem))]
W = sum(p.width for _, p in partes) + 20 * (len(partes) + 1)
H = max(p.height for _, p in partes) + 50
folha = Image.new("RGB", (W, H), (20, 22, 30))
d = ImageDraw.Draw(folha)
x = 20
for nome, p in partes:
    folha.paste(p, (x, 40))
    d.text((x, 14), nome, fill=(235, 230, 215))
    x += p.width + 20
folha.save(saida)
print("ok", saida, folha.size)
