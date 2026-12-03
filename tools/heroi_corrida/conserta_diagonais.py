"""Consertos pedidos pelo Diretor de Arte no visto das corridas diagonais (02/12/2026), feitos pelo chefe.
Uso: python -I -X utf8 conserta_diagonais.py <pasta de saída>
Lê as tiras do jogo (assets/art/characters/char_heroi_corrida_{se,ne}_256.png) e grava as consertadas na pasta.

1. se, os 10 quadros: a fivela do cinto tinha virado relógio (mostrador claro com ponteiro). O miolo do aro
   dourado passa a ser tinta (furo da engrenagem), sem ponteiro, como no quadro 0 do perfil.
2. ne, quadros 0 e 5: a barra do casaco terminava num corte reto, com vão vazio entre as pernas (sobra de
   quando as pernas foram abertas). Entra o fundilho da calça entre as duas coxas, com o arco da virilha.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fazer_tira as ft

cl = ft.cl
Q = cl.QUADRO
ARTE = cl.PROJ / "assets/art/characters"
TINTA = tuple(int(v) for v in ft.arte_qc.TINTA)


DOURADO_SOMBRA = (196, 128, 10)
DOURADO = (245, 190, 20)  # o amarelo claro do aro nas folhas do herói; a tinta do jogo ajusta à paleta depois


def fivela_sem_ponteiro(quadro):
    """O miolo fechado do aro dourado perto do cinto vira tinta. Devolve quantos px mudou."""
    rgb, alfa = quadro[..., :3].astype(np.int16), quadro[..., 3] == 255
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    # dourado claro e escuro do aro (o cl.ouro só pega o claro e deixa o aro aberto)
    ouro = alfa & (r >= 150) & (g >= 95) & (b <= 110) & (r - b >= 80)
    # só a região da fivela: no eixo do corpo, na altura do cinto
    caixa = np.zeros_like(ouro)
    caixa[138:168, cl.PIVO[0] - 16:cl.PIVO[0] + 17] = True
    base = ouro & caixa
    # o aro pode vir quebrado pelo ponteiro: junta com 1 px de folga e fica a maior peça
    rot, n = ndimage.label(ndimage.binary_dilation(base, structure=np.ones((3, 3), bool)), structure=np.ones((3, 3)))
    if not n:
        return 0
    areas = ndimage.sum(base, rot, index=np.arange(1, n + 1))
    aro = base & (rot == 1 + int(np.argmax(areas)))
    ys, xs = np.where(aro)
    # o lado menor da caixa é o diâmetro (o maior pode levar um rebite do cinto grudado)
    larg, alt = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
    raio = min(larg, alt) / 2.0
    cy = (ys.min() + ys.max()) / 2.0
    # no x, o centro é o da faixa de linhas mais larga (o disco), não o da peça toda
    cx = float(np.median(xs[np.abs(ys - cy) <= 1]))
    # quando o aro fecha, o centro é o ponto mais fundo do disco cheio (não se engana com rebite grudado)
    disco = ndimage.binary_fill_holes(ndimage.binary_closing(aro, structure=np.ones((3, 3), bool)))
    fundo = ndimage.distance_transform_edt(disco)
    if fundo.max() >= 2.5:
        topo = np.argwhere(fundo >= fundo.max() - 0.01)
        cy, cx = topo[:, 0].mean(), topo[:, 1].mean()
        raio = float(fundo.max()) - 0.5
    raio = float(np.clip(raio, 3.0, 3.6))
    yy, xx = np.mgrid[0:Q, 0:Q]
    dist = np.hypot(xx - cx, yy - cy)
    # engrenagem pequena: aro dourado de ~2 px e furo de tinta no meio, sem mostrador nem ponteiro
    dourado = DOURADO
    dentro = dist <= raio + 0.2
    furo = dist <= max(1.2, raio - 2.2)
    antes = quadro[dentro, :3].copy()
    quadro[dentro & ~furo, :3] = dourado
    # sombra sólida na metade de baixo-direita do aro (luz de cima-esquerda, como no resto do boneco)
    quadro[dentro & ~furo & ((xx - cx) + (yy - cy) > 1.5), :3] = DOURADO_SOMBRA
    quadro[furo, :3] = TINTA
    return int((antes != quadro[dentro, :3]).any(axis=1).sum()), round(raio, 1), round(cx - cl.PIVO[0], 1), round(cy, 1)


# Fundilho da calça no quadro 0 (= 5) da ne, em px do quadro: do pé da barra do casaco até o arco da virilha.
FUNDILHO_NE = [(121, 181), (146, 181), (149, 197), (142, 198), (134, 189), (125, 199), (119, 199), (119, 190)]


def fundilho(quadro, poligono):
    """Pinta o polígono com o azul da calça, só onde hoje é vazio ou contorno, e refaz o contorno."""
    mascara = Image.new("L", (Q, Q), 0)
    ImageDraw.Draw(mascara).polygon(poligono, fill=255)
    m = np.array(mascara) > 0
    rgb = quadro[..., :3].astype(np.int16)
    opaco = quadro[..., 3] == 255
    # azul da calça: a cor mais comum entre os pixels azul-escuros que não são tinta, na faixa das pernas
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    calca = opaco & (b > r + 8) & (b > 50) & (b < 120) & (r < 90)
    calca[:175] = False
    cores, conta = np.unique(quadro[calca][:, :3], axis=0, return_counts=True)
    azul = cores[int(np.argmax(conta))]
    escuro = (rgb.sum(axis=2) < 110)
    alvo = m & (~opaco | escuro)
    quadro[alvo, :3] = azul
    quadro[alvo, 3] = 255
    return ft.tinta_e_contorno(quadro), int(alvo.sum())


def main():
    pasta = Path(sys.argv[1])
    pasta.mkdir(parents=True, exist_ok=True)
    se = np.array(Image.open(ARTE / "char_heroi_corrida_se_256.png").convert("RGBA"))
    for i in range(10):
        n = fivela_sem_ponteiro(se[:, i * Q:(i + 1) * Q])
        print("se q%d: fivela (px mudados, raio, x, y)" % i, n)
    Image.fromarray(se).save(pasta / "char_heroi_corrida_se_256.png")
    ne = np.array(Image.open(ARTE / "char_heroi_corrida_ne_256.png").convert("RGBA"))
    for i in (0, 5):
        novo, n = fundilho(ne[:, i * Q:(i + 1) * Q].copy(), FUNDILHO_NE)
        ne[:, i * Q:(i + 1) * Q] = novo
        print("ne q%d: fundilho %d px" % (i, n))
    Image.fromarray(ne).save(pasta / "char_heroi_corrida_ne_256.png")


if __name__ == "__main__":
    main()
