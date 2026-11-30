#!/usr/bin/env python3
"""normais_1x.py - reduz um mapa de normais renderizado a 4x para o tamanho da pintura.

Do [2] Artista Tecnico (30/11/2026). Entrada: PNG RGBA do Blender (normal OpenGL,
fundo transparente). Cada bloco de 4x4 vira 1 px: media das normais pesada pelo
alfa, o resto do bloco vale a normal reta (128, 128, 255), e o vetor e
renormalizado. Saida: PNG RGB no formato dos mapas do kit. So numpy e Pillow.

Uso: python tools/blender/normais_1x.py <entrada_4x.png> <saida.png> [fator=4]
"""

from __future__ import annotations

import sys

import numpy as np
from PIL import Image


def reduce(src: str, out: str, factor: int = 4) -> None:
    im = np.asarray(Image.open(src).convert("RGBA")).astype(np.float32) / 255.0
    h, w = im.shape[0] // factor, im.shape[1] // factor
    im = im[:h * factor, :w * factor].reshape(h, factor, w, factor, 4)
    alpha = im[..., 3:4]
    n = im[..., :3] * 2.0 - 1.0
    flat = np.array([0.0, 0.0, 1.0], dtype=np.float32)
    n = (n * alpha + flat * (1.0 - alpha)).mean(axis=(1, 3))
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    rgb = np.clip(np.round((n * 0.5 + 0.5) * 255.0), 0, 255).astype(np.uint8)
    Image.fromarray(rgb, "RGB").save(out)
    print(f"{src} -> {out} ({w}x{h})")


if __name__ == "__main__":
    reduce(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 4)
