"""Funções para acabar as folhas brutas de corrida do herói (5x2 quadros, fundo cinza liso).

Chefe, 02/12/2026. Usa as ferramentas do projeto (tools/acabar_tira_2d.py e companhia) para a
tinta, o contorno e o controle de qualidade; o que é novo aqui é o recorte do fundo cinza, a medida
de cada quadro (fivela, cabeça, solas) e o registro quadro a quadro.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

PROJ = Path("C:/Users/andre/OpenBot/Shared/projeto-roguelike-2")
sys.path.insert(0, str(PROJ / "tools"))
import acabar_tira_2d as act  # noqa: E402
import arte_conserta  # noqa: E402
import arte_qc  # noqa: E402

BRUTOS = PROJ / "assets/art/concept/brutos-ilustrador"
QUADRO = 256
PIVO = (128, 224)
SOLA_Y = 227  # a sola das tiras de hoje fica em y 227 (pivô em 224)


def recorta_fundo(rgb):
    """Máscara da figura (True) numa folha RGB de fundo cinza liso, sem o halo claro da borda."""
    a = rgb.astype(np.int16)
    borda = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3), a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)])
    bg = np.median(borda, axis=0)
    dif = np.abs(a - bg).max(axis=2)
    espalha = a.max(axis=2) - a.min(axis=2)
    cand = (dif <= 9) & (espalha <= 6)
    rot, n = ndimage.label(cand)
    toca = np.unique(np.concatenate([rot[0], rot[-1], rot[:, 0], rot[:, -1]]))
    fundo = np.isin(rot, toca[toca > 0])
    areas = ndimage.sum(cand, rot, index=np.arange(1, n + 1))
    buracos = np.isin(rot, 1 + np.flatnonzero(areas >= 60)) & ~fundo
    fundo |= buracos
    # Halo: pixels claros e neutros colados no fundo (anti-serrilhado e brilho de adesivo).
    claro = (a.min(axis=2) >= 150) & (espalha <= 16)
    # Frestas: peça clara e neutra fechada dentro da figura que tem o cinza do fundo no miolo
    # (o vão entre a perna e a bota, cercado de halo branco). Brilho de olho não tem esse cinza.
    rot2, n2 = ndimage.label(claro & ~fundo, structure=np.ones((3, 3)))
    if n2:
        idx = np.arange(1, n2 + 1)
        area2 = ndimage.sum(claro, rot2, index=idx)
        cinza = ndimage.sum((dif <= 6) & (espalha <= 5), rot2, index=idx)
        fresta = idx[(area2 >= 6) & (cinza >= 0.12 * area2) & (cinza >= 3)]
        fundo |= np.isin(rot2, fresta)
    for _ in range(8):
        viz = ndimage.binary_dilation(fundo, structure=np.ones((3, 3), bool))
        novo = viz & claro & ~fundo
        if not novo.any():
            break
        fundo |= novo
    figura = ~fundo
    rot, n = ndimage.label(figura, structure=np.ones((3, 3)))
    areas = np.bincount(rot.ravel())
    figura &= areas[rot] >= 40
    return figura, bg


def celulas(figura, linhas=2, colunas=5):
    """As caixas dos quadros, em ordem de leitura. Cada peça solta vai para a célula do centro dela."""
    alto, largo = figura.shape
    rot, n = ndimage.label(figura, structure=np.ones((3, 3)))
    caixas = [[None] * colunas for _ in range(linhas)]
    mascaras = [[np.zeros_like(figura) for _ in range(colunas)] for _ in range(linhas)]
    for i, fatia in enumerate(ndimage.find_objects(rot), 1):
        peca = rot[fatia] == i
        if peca.sum() < 40:
            continue
        cy = (fatia[0].start + fatia[0].stop) / 2
        cx = (fatia[1].start + fatia[1].stop) / 2
        li = min(linhas - 1, int(cy / (alto / linhas)))
        co = min(colunas - 1, int(cx / (largo / colunas)))
        mascaras[li][co][fatia] |= peca
    saida = []
    for li in range(linhas):
        for co in range(colunas):
            m = mascaras[li][co]
            ys, xs = np.where(m)
            saida.append({"mascara": m, "caixa": (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1), "linha": li})
    return saida


def ouro(rgb):
    r, g, b = (rgb[..., i].astype(np.int16) for i in range(3))
    return (r >= 185) & (g >= 120) & (g <= 225) & (b <= 125) & (r - b >= 85)


def bota(rgb):
    """Couro marrom das botas e luvas (sem a tinta preta)."""
    r, g, b = (rgb[..., i].astype(np.int16) for i in range(3))
    return (r >= 60) & (r <= 190) & (r - b >= 28) & (r - g >= 10) & (g - b >= 4) & (b <= 120)


def mede(rgb, quadro):
    """Medidas de um quadro, em px da folha bruta."""
    m = quadro["mascara"]
    x0, y0, x1, y1 = quadro["caixa"]
    sub = m[y0:y1, x0:x1]
    cor = rgb[y0:y1, x0:x1]
    med = {"caixa": quadro["caixa"], "linha": quadro["linha"], "topo": y0, "base": y1 - 1}
    # Fivela: a maior peça dourada.
    g = ouro(cor) & sub
    rot, n = ndimage.label(g, structure=np.ones((3, 3)))
    if n:
        areas = ndimage.sum(g, rot, index=np.arange(1, n + 1))
        k = 1 + int(np.argmax(areas))
        cy, cx = ndimage.center_of_mass(rot == k)
        med["fivela"] = (x0 + cx, y0 + cy)
        med["fivela_area"] = int(areas[k - 1])
    # Cabeça: centro da figura nos 26% de cima da altura (cabelo e rosto).
    alto = y1 - y0
    faixa = sub[: int(alto * 0.26)]
    ys, xs = np.where(faixa)
    med["cabeca_x"] = x0 + float(xs.mean())
    med["cabeca_larg"] = int(xs.max() - xs.min() + 1)
    # Tronco: centro da figura entre 30% e 55% da altura.
    faixa = sub[int(alto * 0.30): int(alto * 0.55)]
    ys, xs = np.where(faixa)
    med["tronco_x"] = x0 + float(xs.mean())
    # Solas: as peças de bota, pelo ponto mais baixo de cada uma.
    bt = ndimage.binary_closing(bota(cor) & sub, structure=np.ones((5, 5), bool))
    bt &= np.arange(alto)[:, None] > alto * 0.55
    rot, n = ndimage.label(bt, structure=np.ones((3, 3)))
    botas = []
    for k in range(1, n + 1):
        peca = rot == k
        if peca.sum() < 250:
            continue
        ys, xs = np.where(peca)
        fundo_y = int(ys.max())
        sola = xs[ys >= fundo_y - 4]
        botas.append({
            "x0": x0 + int(xs.min()), "x1": x0 + int(xs.max()), "y0": y0 + int(ys.min()), "sola_y": y0 + fundo_y,
            "sola_x": x0 + float(sola.mean()), "area": int(peca.sum()),
            "cx": x0 + float(xs.mean()), "cy": y0 + float(ys.mean()),
        })
    botas.sort(key=lambda b: -b["sola_y"])
    med["botas"] = botas
    return med


def carrega(nome):
    rgb = np.array(Image.open(BRUTOS / f"char_heroi_corrida_{nome}.png").convert("RGB"))
    figura, bg = recorta_fundo(rgb)
    quadros = celulas(figura)
    for q in quadros:
        q.update(mede(rgb, q))
    return rgb, figura, quadros
