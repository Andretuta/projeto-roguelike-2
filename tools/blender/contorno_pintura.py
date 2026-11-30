#!/usr/bin/env python3
"""contorno_pintura.py - contorno de uma peça pintada, em polígonos, para o Blender.

Do [2] Artista Técnico (30/11/2026), 2ª tentativa das engrenagens: a forma 3D
sai da própria pintura (o alfa da peça do kit), então a pintura de hoje cai
exata na face, com os mesmos dentes, raios e furos.

Marching squares no alfa ampliado 4x (bicúbico), limiar 0,5; os segmentos viram
laços fechados (contorno de fora e buracos) e são simplificados (Douglas-Peucker,
0,15 px). Saída: JSON {"size": [w, h], "loops": [[[x, y], ...], ...]} em px da
imagem original (y para baixo). Só numpy e Pillow.

Uso: python tools/blender/contorno_pintura.py <peca.png> <saida.json>
"""

from __future__ import annotations

import json
import sys

import numpy as np
from PIL import Image

UP = 4
EPS = 0.15


def marching(alpha: np.ndarray, level: float = 0.5) -> list[list[tuple[float, float]]]:
    a = np.pad(alpha, 1)  # borda vazia: todo laço fecha
    h, w = a.shape
    seg_at: dict[tuple, list] = {}
    segments = []

    def edge_point(key):
        kind, i, j = key
        if kind == "h":  # entre (i, j) e (i, j+1)
            v0, v1 = a[i, j], a[i, j + 1]
            t = (level - v0) / (v1 - v0)
            return (j + t, i)
        v0, v1 = a[i, j], a[i + 1, j]  # entre (i, j) e (i+1, j)
        t = (level - v0) / (v1 - v0)
        return (j, i + t)

    inside = a > level
    for i in range(h - 1):
        for j in range(w - 1):
            tl, tr, br, bl = inside[i, j], inside[i, j + 1], inside[i + 1, j + 1], inside[i + 1, j]
            case = (tl << 3) | (tr << 2) | (br << 1) | bl
            if case in (0, 15):
                continue
            top, right, bottom, left = ("h", i, j), ("v", i, j + 1), ("h", i + 1, j), ("v", i, j)
            table = {
                1: [(left, bottom)], 2: [(bottom, right)], 3: [(left, right)], 4: [(top, right)],
                6: [(top, bottom)], 7: [(left, top)], 8: [(left, top)], 9: [(top, bottom)],
                11: [(top, right)], 12: [(left, right)], 13: [(bottom, right)], 14: [(left, bottom)],
            }
            if case in (5, 10):
                center = (a[i, j] + a[i, j + 1] + a[i + 1, j + 1] + a[i + 1, j]) * 0.25 > level
                if case == 5:
                    pairs = [(left, top), (bottom, right)] if not center else [(left, bottom), (top, right)]
                else:
                    pairs = [(top, right), (left, bottom)] if not center else [(left, top), (bottom, right)]
            else:
                pairs = table[case]
            for p, q in pairs:
                idx = len(segments)
                segments.append((p, q))
                seg_at.setdefault(p, []).append(idx)
                seg_at.setdefault(q, []).append(idx)
    used = [False] * len(segments)
    loops = []
    for start in range(len(segments)):
        if used[start]:
            continue
        used[start] = True
        first, cur = segments[start]
        chain = [first, cur]
        while cur != first:
            nxt = None
            for idx in seg_at.get(cur, []):
                if not used[idx]:
                    nxt = idx
                    break
            if nxt is None:
                break
            used[nxt] = True
            p, q = segments[nxt]
            cur = q if p == cur else p
            chain.append(cur)
        pts = [edge_point(k) for k in chain[:-1]]
        # Volta para o sistema da imagem original (tirando a borda de 1).
        pts = [((x - 1) / UP, (y - 1) / UP) for x, y in pts]
        if len(pts) >= 6:
            loops.append(pts)
    return loops


def simplify(points: list, eps: float) -> list:
    pts = np.asarray(points)

    def rdp(lo: int, hi: int, keep: list) -> None:
        if hi <= lo + 1:
            return
        a, b = pts[lo], pts[hi]
        ab = b - a
        n = np.linalg.norm(ab)
        seg = pts[lo + 1:hi]
        if n < 1e-9:
            d = np.linalg.norm(seg - a, axis=1)
        else:
            d = np.abs(ab[0] * (seg[:, 1] - a[1]) - ab[1] * (seg[:, 0] - a[0])) / n
        k = int(np.argmax(d))
        if d[k] > eps:
            mid = lo + 1 + k
            keep.append(mid)
            rdp(lo, mid, keep)
            rdp(mid, hi, keep)

    # Laço fechado: parte em dois no ponto mais longe do primeiro.
    far = int(np.argmax(np.linalg.norm(pts - pts[0], axis=1)))
    keep = [0, far]
    rdp(0, far, keep)
    closed = np.vstack([pts, pts[:1]])
    pts = closed
    rdp(far, len(closed) - 1, keep)
    keep = sorted(set(k for k in keep if k < len(points)))
    return [tuple(map(float, closed[k])) for k in keep]


def main() -> None:
    src, out = sys.argv[1], sys.argv[2]
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    alpha = im.getchannel("A").resize((w * UP, h * UP), Image.BICUBIC)
    a = np.asarray(alpha).astype(np.float32) / 255.0
    loops = [simplify(lp, EPS) for lp in marching(a)]
    loops = [lp for lp in loops if len(lp) >= 3]
    with open(out, "w", encoding="utf-8") as f:
        json.dump({"size": [w, h], "loops": loops}, f)
    print(f"{src}: {len(loops)} laços, {sum(len(l) for l in loops)} pontos -> {out}")


if __name__ == "__main__":
    main()
