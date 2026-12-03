"""Camada da fase 2 do Vigia: a rachadura no vidro do mostrador, por cima de cada quadro do corpo.
Chefe, 02/12/2026 (no lugar do Acabador de Sprites; pedido do Diretor de Arte às 15:50).
Uso: python -I -X utf8 tools/vigia_fase2_rachadura.py <pasta de saída>

Lê as tiras do Vigia que estão no jogo (assets/art/characters/char_vigia_<animação>_se_512.png) e grava, para
cada uma, a tira char_vigia_cabeca_f2_<animação>_se_512.png: transparente, só com a rachadura (3 linhas finas
de tinta #0B0C16 saindo de um ponto do mostrador, com 1 px mais claro ao lado de cada uma). A rachadura é
posta pelo mostrador de CADA quadro (a maior mancha creme do boneco), então acompanha a cabeça; não muda
silhueta nem pivô. Quadro sem mostrador achado fica sem rachadura (e sai avisado).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
ARTE = ROOT / "assets/art/characters"
ANIMS = ("idle", "andar", "aviso", "ataque", "dano", "morte")
Q = 512
TINTA = (11, 12, 22, 255)
CLARO = (244, 232, 206, 255)
# As 3 linhas, em frações dos semi-eixos do mostrador a partir do centro (x para a direita, y para baixo).
IMPACTO = (0.22, -0.18)
LINHAS = [
    [IMPACTO, (-0.05, -0.42), (-0.30, -0.55), (-0.52, -0.86)],
    [IMPACTO, (0.48, -0.02), (0.62, 0.22), (0.92, 0.36)],
    [IMPACTO, (0.10, 0.20), (-0.02, 0.55), (-0.20, 0.93)],
]


def mostrador(frame):
    """A máscara do mostrador (disco creme com os ponteiros dentro), ou None.
    O bronze da chave e das ombreiras também é creme-acastanhado; o mostrador é a mancha REDONDA: entre as
    manchas creme (ponteiros tapados), vale a maior que enche pelo menos 80% da elipse da própria caixa."""
    c = frame[..., :3].astype(np.int16)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    opaco = frame[..., 3] == 255
    creme = opaco & (r > 150) & (g > 115) & (b > 70) & (r - b > 35) & (r - g < 60)
    junto = ndimage.binary_fill_holes(ndimage.binary_closing(creme, structure=np.ones((5, 5), bool)))
    junto = ndimage.binary_opening(junto, structure=np.ones((5, 5), bool))
    rot, n = ndimage.label(junto)
    melhor, melhor_area = None, 0
    for k, fatia in enumerate(ndimage.find_objects(rot), start=1):
        peca = rot[fatia] == k
        area = int(peca.sum())
        alt, larg = peca.shape
        if not 700 <= area <= 5000 or not 0.45 <= larg / alt <= 2.2:
            continue
        if area < 0.80 * np.pi * (larg / 2.0) * (alt / 2.0):
            continue
        if area > melhor_area:
            melhor_area = area
            melhor = np.zeros(rot.shape, bool)
            melhor[fatia] = peca
    return melhor


def rachadura(frame):
    """Devolve (camada RGBA do quadro, medidas) com a rachadura do quadro."""
    camada = np.zeros((Q, Q, 4), np.uint8)
    disco = mostrador(frame)
    if disco is None:
        return camada, None
    ys, xs = np.where(disco)
    cx, cy = (xs.min() + xs.max()) / 2.0, (ys.min() + ys.max()) / 2.0
    ax, ay = (xs.max() - xs.min() + 1) / 2.0, (ys.max() - ys.min() + 1) / 2.0
    if not 0.45 <= ax / ay <= 2.2:
        return camada, None
    im = Image.new("RGBA", (Q, Q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pontos = [[(cx + fx * ax, cy + fy * ay) for fx, fy in linha] for linha in LINHAS]
    for linha in pontos:  # o px claro primeiro, 1 px à direita
        d.line([(x + 1, y) for x, y in linha], fill=CLARO, width=1)
    for linha in pontos:
        d.line(linha, fill=TINTA, width=1)
    desenho = np.array(im)
    dentro = ndimage.binary_erosion(disco, iterations=1)
    desenho[~dentro] = 0
    return desenho, {"centro": [round(cx, 1), round(cy, 1)], "semi_eixos": [round(ax, 1), round(ay, 1)],
                     "px": int((desenho[..., 3] > 0).sum())}


def main():
    pasta = Path(sys.argv[1])
    pasta.mkdir(parents=True, exist_ok=True)
    relato = {}
    for anim in ANIMS:
        corpo = np.array(Image.open(ARTE / f"char_vigia_{anim}_se_512.png").convert("RGBA"))
        n = corpo.shape[1] // Q
        tira = np.zeros_like(corpo)
        medidas = []
        for i in range(n):
            camada, m = rachadura(corpo[:, i * Q:(i + 1) * Q])
            tira[:, i * Q:(i + 1) * Q] = camada
            medidas.append(m)
        Image.fromarray(tira).save(pasta / f"char_vigia_cabeca_f2_{anim}_se_512.png")
        junto = Image.alpha_composite(Image.fromarray(corpo), Image.fromarray(tira))
        fundo = Image.new("RGBA", junto.size, "#3a4152")
        Image.alpha_composite(fundo, junto).convert("RGB").save(pasta / f"conferencia_{anim}_corpo_mais_rachadura.png")
        relato[anim] = medidas
        print(anim, ["sem mostrador" if m is None else m["px"] for m in medidas])
    (pasta / "medidas.json").write_text(json.dumps(relato, indent=1, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    main()
