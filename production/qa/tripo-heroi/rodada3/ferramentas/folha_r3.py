#!/usr/bin/env python3
"""folha_r3.py - comparativo justo (sem Image.NEAREST) entre 2D, R2 (pixelado) e R3 (AA + SDF).

Gera duas folhas:
  1) lado_a_lado_r3_1x.png  (tamanho real 1x da tela 1080p, sem ampliacao artificial)
  2) lado_a_lado_r3_2x.png  (ampliado 2x com LANCZOS, para ver detalhe sem blocos quadrados)
Mostra 4 linhas:
  - Heroi 2D atual (desenhado)
  - 3D Rodada 2 (antes: alfa binario + contorno 1x + sem AA)
  - 3D Rodada 3 - 256px (corrigido: AA no Blender + contorno SDF 4x + Lanczos, compativel hoje)
  - 3D Rodada 3 - 512px HD (2x supersampled, escala 0,5 no jogo)
"""
import os
import sys
from PIL import Image, ImageDraw

raiz = sys.argv[1]  # production/qa/tripo-heroi
arte = os.path.normpath(os.path.join(raiz, "..", "..", "..", "assets", "art", "characters"))
r2 = os.path.join(raiz, "rodada2", "tiras")
r3_256 = os.path.join(raiz, "rodada3", "tiras")
r3_512 = os.path.join(raiz, "rodada3", "tiras_512")

K = (1, 3)


def quadro(caminho, q, k=0):
    return Image.open(caminho).convert("RGBA").crop((k * q, 0, k * q + q, q))


linhas = [
    ("Heroi 2D atual (desenhado, 256px)", 256, [
        quadro(os.path.join(arte, "char_heroi_idle_se_256.png"), 256, 0),
        quadro(os.path.join(arte, "char_heroi_corrida_se_256.png"), 256, K[0]),
        quadro(os.path.join(arte, "char_heroi_corrida_se_256.png"), 256, K[1]),
        quadro(os.path.join(arte, "char_heroi_corrida_ne_256.png"), 256, K[0]),
    ]),
    ("3D Rodada 2 - ANTES (alfa binario + contorno pixelado 1x, 256px)", 256, [
        quadro(os.path.join(r2, "char_heroi_idle_se_256.png"), 256, 0),
        quadro(os.path.join(r2, "char_heroi_corrida_se_256.png"), 256, K[0]),
        quadro(os.path.join(r2, "char_heroi_corrida_se_256.png"), 256, K[1]),
        quadro(os.path.join(raiz, "rodada1", "tiras", "char_heroi_corrida_ne_256.png"), 256, K[0]),
    ]),
    ("3D Rodada 3 - CORRIGIDO 256px (TAA + SDF 4x + Lanczos + brilho 2D)", 256, [
        quadro(os.path.join(r3_256, "char_heroi_idle_se_256.png"), 256, 0),
        quadro(os.path.join(r3_256, "char_heroi_corrida_se_256.png"), 256, K[0]),
        quadro(os.path.join(r3_256, "char_heroi_corrida_se_256.png"), 256, K[1]),
        quadro(os.path.join(r3_256, "char_heroi_corrida_ne_256.png"), 256, K[0]),
    ]),
    ("3D Rodada 3 - HD 512px (2x supersampled, escala 0,5 no jogo)", 512, [
        quadro(os.path.join(r3_512, "char_heroi_idle_se_512.png"), 512, 0),
        quadro(os.path.join(r3_512, "char_heroi_corrida_se_512.png"), 512, K[0]),
        quadro(os.path.join(r3_512, "char_heroi_corrida_se_512.png"), 512, K[1]),
        quadro(os.path.join(r3_512, "char_heroi_corrida_ne_512.png"), 512, K[0]),
    ]),
]

CY0, CY1 = 50, 240  # em unidade de 256


def monta(escala: int, saida: str):
    cw = 256 * escala
    ch = (CY1 - CY0) * escala
    W = 4 * cw + 40
    H = len(linhas) * (ch + 36) + 44
    folha = Image.new("RGBA", (W, H), (36, 42, 66, 255))
    d = ImageDraw.Draw(folha)
    cols = ("parado (se)", "corrida q%d (se)" % K[0], "corrida q%d (se)" % K[1], "corrida q%d (ne)" % K[0])
    for c, nome in enumerate(cols):
        d.text((20 + c * cw + 12, 10), nome, fill=(235, 230, 215))
    y = 34
    for nome, q, qs in linhas:
        d.text((20, y), nome, fill=(255, 214, 140))
        f = q // 256
        for c, im in enumerate(qs):
            cr = im.crop((0, CY0 * f, q, CY1 * f))
            if cr.size != (cw, ch):
                cr = cr.resize((cw, ch), Image.LANCZOS)
            folha.alpha_composite(cr, (20 + c * cw, y + 18))
        y += ch + 36
    folha.convert("RGB").save(saida)
    print("FOLHA_OK", saida, folha.size)


monta(1, os.path.join(raiz, "rodada3", "lado_a_lado_r3_1x.png"))
monta(2, os.path.join(raiz, "rodada3", "lado_a_lado_r3_2x.png"))
