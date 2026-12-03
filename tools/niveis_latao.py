# -*- coding: utf-8 -*-
"""Escurece o latao de pecas do nivel 1, por codigo, sem o jogo (pedido do Diretor de Arte, 30/11/2026).

Dono: [2] Programador Lider. Roda da raiz do projeto, sem janela:
    python -I tools/niveis_latao.py --antigo PASTA ARQ.png [ARQ2.png ...]
    python -I tools/niveis_latao.py --dessatura 0.75 --antigo PASTA ARQ.png [ARQ2.png ...]
    python -I tools/niveis_latao.py --mede ARQ.png [ARQ2.png ...]        (so mede, nao grava)

O que faz: acha os pixels de latao (matiz de 10 a 60 graus, saturacao e luz acima do piso de pedra, com borda
macia para o contorno nao ficar serrilhado) e mistura cada um com a cor --cor (padrao 6B4A1E, o BRASS_DARK da paleta)
na proporcao --mistura (padrao 0,5: meio a meio). Pedra, ferro, vidro e transparencia (alfa) ficam como estao.

--dessatura F (pedido do Diretor de Arte, 30/11/2026): em cada pixel de latao (o mesmo peso macio), tira cor na
direcao do cinza de mesma luz: rgb' = lum + (rgb - lum) * F, com lum = 0,2126 R + 0,7152 G + 0,0722 B. F = 0,75
deixa 75% da cor. Com --dessatura a mistura com a cor so entra se voce der --mistura; sem ele, o padrao da mistura
continua 0,5. Os dois passos juntos (mistura e depois dessatura) tambem funcionam numa chamada so.

Antes de gravar, guarda a versao de hoje do arquivo em --antigo (nada e apagado). Se la ja houver um arquivo com o
mesmo nome, ele e o ponto de partida e e ele que e lido: rodar de novo com os mesmos numeros da o mesmo resultado
(nao escurece nem dessatura duas vezes). Para um passo novo sobre o que esta no jogo, use uma pasta --antigo nova.
Grava no proprio arquivo, que e a copia que o kit "n1" usa (assets/art/environment/n1/); as fontes aprovadas em
production/qa/arte-qc/niveis/n1/ nao sao tocadas.
"""
import argparse
import os
import shutil
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import arte_qc  # noqa: E402


def passo(x, a, b):
    """smoothstep: 0 abaixo de a, 1 acima de b, curva macia no meio."""
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def hsv(rgb):
    """Matiz (graus), saturacao e valor de uma imagem float 0..1 (h, l, 3)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    mn = rgb.min(-1)
    d = mx - mn
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0.0)
    h = np.zeros_like(mx)
    ok = d > 1e-6
    rr = ok & (mx == r)
    gg = ok & (mx == g) & ~rr
    bb = ok & ~rr & ~gg
    h[rr] = (60.0 * ((g - b)[rr] / d[rr])) % 360.0
    h[gg] = 60.0 * ((b - r)[gg] / d[gg]) + 120.0
    h[bb] = 60.0 * ((r - g)[bb] / d[bb]) + 240.0
    return h % 360.0, s, mx


def peso_latao(rgb, alfa):
    """Quanto cada pixel e latao, de 0 a 1."""
    h, s, v = hsv(rgb)
    peso = passo(h, 5.0, 15.0) * (1.0 - passo(h, 55.0, 65.0)) * passo(s, 0.22, 0.38) * passo(v, 0.12, 0.22)
    return peso * (alfa > 0.02)


def le(caminho):
    im = np.asarray(Image.open(caminho).convert("RGBA")).astype(np.float32) / 255.0
    return im[..., :3], im[..., 3]


def croma_lab(rgb):
    lab = arte_qc.lab((np.clip(rgb, 0, 1) * 255.0 + 0.5).astype(np.uint8))
    return np.sqrt(lab[..., 1] ** 2 + lab[..., 2] ** 2)


def mede(caminho):
    """Numeros do latao da peca: quanto e, cor media, saturacao e croma."""
    rgb, alfa = le(caminho)
    peso = peso_latao(rgb, alfa)
    forte = peso > 0.5
    if not forte.any():
        return {"pixels_latao": 0}
    media = rgb[forte].mean(0)
    _, s, v = hsv(media.reshape(1, 1, 3))
    return {
        "pixels_latao": int(forte.sum()),
        "pct_dos_opacos": round(100.0 * float(forte.sum()) / max(int((alfa > 0.5).sum()), 1), 1),
        "rgb_medio": [int(round(c * 255)) for c in media],
        "saturacao_hsv": round(float(s[0, 0]), 3),
        "valor_hsv": round(float(v[0, 0]), 3),
        "croma_lab": round(float(croma_lab(media.reshape(1, 1, 3))[0, 0]), 1),
    }


def luz(rgb):
    """Luz de cada pixel (pesos de Rec. 709), de 0 a 1."""
    return rgb[..., 0] * 0.2126 + rgb[..., 1] * 0.7152 + rgb[..., 2] * 0.0722


def escurece(caminho, cor, mistura, antigo, dessatura=1.0):
    guardado = os.path.join(antigo, os.path.basename(caminho))
    if not os.path.exists(guardado):
        os.makedirs(antigo, exist_ok=True)
        shutil.copyfile(caminho, guardado)
    original = np.asarray(Image.open(guardado).convert("RGBA")).astype(np.float32) / 255.0
    rgb, alfa = original[..., :3], original[..., 3]
    soft = peso_latao(rgb, alfa)[..., None]
    novo = rgb * (1.0 - soft * mistura) + np.asarray(cor, np.float32) * (soft * mistura)
    if dessatura != 1.0:
        cinza = luz(novo)[..., None]
        menos_cor = cinza + (novo - cinza) * dessatura
        novo = novo * (1.0 - soft) + menos_cor * soft
    saida = np.concatenate([novo, alfa[..., None]], axis=-1)
    Image.fromarray((np.clip(saida, 0, 1) * 255.0 + 0.5).astype(np.uint8), "RGBA").save(caminho)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("arquivos", nargs="+")
    ap.add_argument("--cor", default="6B4A1E", help="cor da mistura em hex (padrao 6B4A1E)")
    ap.add_argument("--mistura", type=float, default=None, help="0 a 1; 0,5 = meio a meio (padrao 0,5; com --dessatura, 0)")
    ap.add_argument("--dessatura", type=float, default=1.0, help="fator de cor que fica no latao: 0,75 = tira 25%% da cor (padrao 1 = nao mexe)")
    ap.add_argument("--antigo", help="pasta onde fica a versao de antes (obrigatoria para gravar)")
    ap.add_argument("--mede", action="store_true", help="so mede o latao, sem gravar")
    args = ap.parse_args()
    cor = [int(args.cor[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    mistura = args.mistura if args.mistura is not None else (0.0 if args.dessatura != 1.0 else 0.5)
    for caminho in args.arquivos:
        nome = os.path.basename(caminho)
        if args.mede:
            print(nome, mede(caminho))
            continue
        if not args.antigo:
            ap.error("para gravar, diga --antigo PASTA")
        antes = mede(caminho)
        escurece(caminho, cor, mistura, args.antigo, args.dessatura)
        depois = mede(caminho)
        print(nome)
        print("  antes :", antes)
        print("  depois:", depois)


if __name__ == "__main__":
    main()
