# -*- coding: utf-8 -*-
"""Limita o brilho de pecas do nivel 1 ao marfim do heroi, por codigo, sem o jogo (pedido do Diretor de Arte, 30/11/2026).

Dono: [2] Programador Lider. Roda da raiz do projeto, sem janela:
    python -I tools/niveis_brilho.py --limite 200,195,180 --antigo PASTA ARQ.png [ARQ2.png ...]
    python -I tools/niveis_brilho.py --mede ARQ.png [ARQ2.png ...]        (so mede, nao grava)

Regra do estudio (design/hud-letras.md, secao 2): o marfim do heroi (F4EAD5 = 244,234,213) e o ponto mais claro da
tela. A chama da lanterna fria do N1 media 255,253,209. Esta ferramenta tira o excesso da arte: para cada pixel, acha
n = o maior de R/LR, G/LG, B/LB (o quanto ele passa do limite) e, se n passar de --joelho (padrao 0,85), comprime
n para ficar abaixo de 1, com curva linear entre o joelho e o maior n da imagem; a cor do pixel e multiplicada por
(n novo / n), entao o tom (a proporcao entre R, G e B) nao muda. Pixel abaixo do joelho nao muda; a transparencia
(alfa) tambem nao.

O --limite e da ARTE, nao da tela: em cima da peca o jogo soma o brilho da lanterna (RoomScenery, "glow_alpha" da
lanterna no scenery_kits.json), e a conta da tela inteira e arte + brilho <= 244,234,213 depois do ajuste de cor
final (contraste 1,05 e saturacao 1,08). A conferencia e a medida na foto da sala: ver production/FERRAMENTAS.md.

Antes de gravar, guarda a versao de hoje do arquivo em --antigo (nada e apagado). Se la ja houver um arquivo com o
mesmo nome, ele e o ponto de partida e e ele que e lido: rodar de novo com os mesmos numeros da o mesmo resultado
(nao comprime duas vezes). Para um passo novo sobre o que esta no jogo, use uma pasta --antigo nova.
"""
import argparse
import os
import shutil
import sys

import numpy as np
from PIL import Image


def le(caminho):
    """Devolve (rgb float 0..255, alfa uint8) de um PNG."""
    imagem = Image.open(caminho).convert("RGBA")
    dados = np.array(imagem)
    return dados[..., :3].astype(np.float64), dados[..., 3]


def excesso(rgb, limite):
    """n por pixel: o maior de R/LR, G/LG, B/LB (acima de 1 = passa do limite)."""
    return (rgb / np.array(limite, dtype=np.float64)).max(-1)


def limita(rgb, alfa, limite, joelho):
    """Comprime o excesso, mantendo o tom. So olha pixels com alfa > 0."""
    n = excesso(rgb, limite)
    n_max = n[alfa > 0].max() if (alfa > 0).any() else 0.0
    if n_max <= joelho:
        return rgb.copy()
    novo = np.where(n > joelho, joelho + (n - joelho) * (1.0 - joelho) / (n_max - joelho), n)
    fator = np.where(n > 1e-6, novo / np.maximum(n, 1e-6), 1.0)
    return rgb * fator[..., None]


def mede(caminho, limite):
    rgb, alfa = le(caminho)
    visivel = alfa > 0
    maximo = rgb[visivel].max(0)
    n = excesso(rgb, limite)
    print("%s: maximo por canal (R,G,B) = %d,%d,%d; pixels acima do limite %s: %d" % (
        os.path.basename(caminho), maximo[0], maximo[1], maximo[2], ",".join(str(v) for v in limite),
        int(((n > 1.0) & visivel).sum())))


def grava(caminho, limite, joelho, antigo):
    if not antigo:
        sys.exit("niveis_brilho: --antigo PASTA e obrigatorio para gravar (nada e apagado)")
    os.makedirs(antigo, exist_ok=True)
    copia = os.path.join(antigo, os.path.basename(caminho))
    if not os.path.exists(copia):
        shutil.copyfile(caminho, copia)
    rgb, alfa = le(copia)
    novo = np.clip(np.rint(limita(rgb, alfa, limite, joelho)), 0, 255).astype(np.uint8)
    saida = np.dstack([novo, alfa])
    Image.fromarray(saida).save(caminho)
    mexidos = int((np.abs(novo.astype(int) - rgb.astype(int)).max(-1) > 0).sum())
    print("%s: %d pixels mudaram; antes e depois:" % (os.path.basename(caminho), mexidos))
    mede(copia, limite)
    mede(caminho, limite)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("arquivos", nargs="+")
    ap.add_argument("--limite", default="244,234,213", help="R,G,B do teto da arte (padrao: o marfim do heroi, 244,234,213)")
    ap.add_argument("--joelho", type=float, default=0.85, help="a partir de que fracao do limite o pixel comeca a ser comprimido (padrao 0,85)")
    ap.add_argument("--antigo", help="pasta onde fica a versao de antes (obrigatoria para gravar)")
    ap.add_argument("--mede", action="store_true", help="so mede, sem gravar")
    opcoes = ap.parse_args()
    limite = [int(v) for v in opcoes.limite.split(",")]
    if len(limite) != 3 or not all(1 <= v <= 255 for v in limite):
        sys.exit("niveis_brilho: --limite quer tres numeros de 1 a 255, por exemplo 200,195,180")
    for arquivo in opcoes.arquivos:
        if opcoes.mede:
            mede(arquivo, limite)
        else:
            grava(arquivo, limite, opcoes.joelho, opcoes.antigo)


if __name__ == "__main__":
    main()
