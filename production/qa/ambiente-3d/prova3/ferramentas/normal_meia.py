#!/usr/bin/env python3
"""normal_meia.py - metade da resolucao de um mapa de normal (media dos vetores, renormalizada).

  python -I normal_meia.py <entrada.png> <saida.png> [fator=2]

Mapa de normal em RGB (R=+x, G=cima, B=para fora). O motor le o normal pelo uv da cor, entao meia resolucao serve
(prova 2 do ambiente 3D, orcamento do DT: normal em meia resolucao)."""
import sys

import numpy as np
from PIL import Image


def meia(entrada, saida, f=2):
    a = np.asarray(Image.open(entrada).convert("RGB")).astype(np.float64) / 255.0 * 2 - 1
    h, w = a.shape[:2]
    h2, w2 = h // f, w // f
    a = a[:h2 * f, :w2 * f].reshape(h2, f, w2, f, 3).mean(axis=(1, 3))
    n = np.linalg.norm(a, axis=-1, keepdims=True)
    a = a / np.maximum(n, 1e-6)
    rgb = np.clip((a * 0.5 + 0.5) * 255 + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(rgb, "RGB").save(saida, optimize=True)


if __name__ == "__main__":
    meia(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 2)
