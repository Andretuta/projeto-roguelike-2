#!/usr/bin/env python3
"""normais_da_pintura.py - mapa de normal para uma peca 2D pintada de HOJE, sem mexer na cor.

[2] Artista Tecnico, 01/12/2026 (prova 2 do ambiente 3D, pedido do chefe 6ffde6c2).
A altura sai da propria pintura:
- juntas fundas: pixel bem mais escuro que a vizinhanca afunda;
- pedra saliente: a luz media de cada bloco (passa-faixa largo) vira relevo baixo;
- grao: passa-faixa fino da luz (pouco);
- metal quente (latao, ouro) sobe um degrau, e a aresta dele pega luz;
- forma: cilindro por linha (pilar), domo pela silhueta (peso, corda) ou so a borda arredondada (portao).
Normal no padrao do Godot e do heroi: RGB = n*0,5+0,5, verde para cima (OpenGL).
Tiles (chao, parede): todos os filtros dao a volta na borda (FFT), entao a emenda nao aparece.
Saida em meia resolucao (orcamento do DT), com o nome da cor e "_n" antes do tamanho.

  python -I normais_da_pintura.py --cor <png de hoje> --tipo tile|parede|pilar|domo|portao --saida <png>
         [--meia] [--previa <png>] [--relatorio <json>]
"""
import argparse
import json
import math

import numpy as np
from PIL import Image

PARAM = {
    # forca: px de altura por unidade; junta: profundidade; bloco: relevo do bloco; grao: detalhe fino
    "tile": {"junta": 2.2, "bloco": 0.10, "grao": 0.05, "metal": 0.0, "forma": 0.0, "k": 1.0},
    "parede": {"junta": 2.6, "bloco": 0.12, "grao": 0.06, "metal": 3.0, "forma": 0.0, "k": 1.0},
    "pilar": {"junta": 2.0, "bloco": 0.10, "grao": 0.05, "metal": 3.0, "forma": 1.0, "k": 1.0},
    "domo": {"junta": 2.0, "bloco": 0.10, "grao": 0.06, "metal": 3.0, "forma": 1.0, "k": 1.0},
    "portao": {"junta": 1.0, "bloco": 0.05, "grao": 0.025, "metal": 1.2, "forma": 0.5, "k": 1.0},
}


def srgb_to_lab(rgb):
    c = rgb / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ M.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return 116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])


def borrar(a, s, volta):
    """Gaussiana de desvio s px; volta=True da a volta na borda (tile), senao com margem de zeros."""
    if s <= 0:
        return a
    if not volta:
        p = int(3 * s) + 2
        b = np.pad(a, p)
        return borrar(b, s, True)[p:-p, p:-p]
    h, w = a.shape
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    g = np.exp(-2 * (math.pi ** 2) * (s ** 2) * (fx ** 2 + fy ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


def grad(h, volta):
    if volta:
        gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
        gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    else:
        gy, gx = np.gradient(h)
    return gx, gy


def altura(rgba, tipo):
    P = PARAM[tipo]
    volta = tipo in ("tile", "parede")
    a = rgba[..., 3] / 255.0
    L, A, B = srgb_to_lab(rgba[..., :3])
    C = np.hypot(A, B)
    hue = np.degrees(np.arctan2(B, A)) % 360
    # fora da peca a luz vale a media da peca (nao cria degrau falso na silhueta)
    if not volta:
        m = a > 0.5
        L = np.where(m, L, L[m].mean() if m.any() else 0)
    Lb3 = borrar(L, 3.0, volta)
    Lb10 = borrar(L, 10.0, volta)
    Lb24 = borrar(L, 24.0, volta)
    # juntas: bem mais escuro que a vizinhanca (borda dura, depois amaciada 1 px)
    junta = np.clip((Lb10 - L - 3.0) / 7.0, 0, 1)
    junta = borrar(junta, 1.0, volta)
    bloco = Lb3 - Lb24
    grao = L - Lb3
    metal = ((hue > 35) & (hue < 100) & (C > 16)).astype(float)
    metal = borrar(metal, 1.2, volta)
    h = -P["junta"] * junta + P["bloco"] * bloco + P["grao"] * grao + P["metal"] * metal
    return h, a


def normal_forma(a, tipo, volta):
    """Normal da forma (sem detalhe): cilindro por linha (pilar), domo (objeto), borda arredondada (portao)."""
    hgt, wid = a.shape
    n = np.zeros((hgt, wid, 3))
    n[..., 2] = 1.0
    if tipo == "pilar":
        m = a > 0.5
        for y in range(hgt):
            xs = np.nonzero(m[y])[0]
            if len(xs) < 3:
                continue
            x0, x1 = xs[0], xs[-1]
            c = (x0 + x1) / 2
            r = max((x1 - x0) / 2, 1)
            t = np.clip((np.arange(wid) - c) / (r + 0.5), -0.97, 0.97)
            n[y, :, 0] = t
            n[y, :, 2] = np.sqrt(1 - t ** 2)
        return n
    if tipo in ("domo", "portao"):
        R = {"domo": 14.0, "portao": 4.0}[tipo]
        h = borrar(a, R, False) * a * R * (1.6 if tipo == "domo" else 0.5)
        gx, gy = grad(h, False)
        n = np.dstack([-gx, gy, np.ones_like(h)])
        return n / np.linalg.norm(n, axis=-1, keepdims=True)
    return n


def montar_normal(rgba, tipo):
    volta = tipo in ("tile", "parede")
    h, a = altura(rgba, tipo)
    gx, gy = grad(h, volta)
    base = normal_forma(a, tipo, volta)
    # perturba a normal da forma pelo gradiente da altura (verde para cima: n.y = +dh/dy da imagem)
    n = base + np.dstack([-gx, gy, np.zeros_like(gx)]) * PARAM[tipo]["k"]
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    if tipo == "tile":
        # limite do DA no chao (design/ambiente-3d.md): nenhum pixel com z < 0,82 (aqui 0,84, com folga)
        zmin = 0.84
        xy = np.linalg.norm(n[..., :2], axis=-1, keepdims=True)
        lim = math.sqrt(1 - zmin ** 2)
        k = np.minimum(1.0, lim / np.maximum(xy, 1e-9))
        n[..., :2] *= k
        n[..., 2:] = np.sqrt(np.clip(1 - (n[..., :2] ** 2).sum(-1, keepdims=True), 0, 1))
    return n, a


def reduzir(n, a, volta):
    h, w = a.shape
    h2, w2 = h // 2, w // 2
    v = (n * a[..., None])[: h2 * 2, : w2 * 2].reshape(h2, 2, w2, 2, 3).mean((1, 3))
    aa = a[: h2 * 2, : w2 * 2].reshape(h2, 2, w2, 2).mean((1, 3))
    ln = np.linalg.norm(v, axis=-1, keepdims=True)
    v = np.where(ln > 1e-4, v / np.maximum(ln, 1e-6), np.array([0, 0, 1.0]))
    v[aa < 0.02] = (0, 0, 1.0)
    return v, aa


def para_png(n, a, alfa):
    rgb = np.clip((n * 0.5 + 0.5) * 255 + 0.5, 0, 255).astype(np.uint8)
    if alfa:
        return Image.fromarray(np.dstack([rgb, np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)]), "RGBA")
    return Image.fromarray(rgb, "RGB")


def previa(rgba, n_full, tipo):
    """Cor x (ambiente + luz de um ponto em cima a esquerda) chapada e com relevo, lado a lado."""
    h, w = rgba.shape[:2]
    cor = rgba[..., :3] / 255.0
    ys, xs = np.mgrid[0:h, 0:w]
    lp = np.array([w * 0.25, h * 0.25, max(w, h) * 0.45])
    Lv = np.dstack([lp[0] - xs, -(lp[1] - ys), np.full((h, w), lp[2])])  # y para cima
    Lv /= np.linalg.norm(Lv, axis=-1, keepdims=True)
    plano = np.clip(Lv[..., 2], 0, 1)
    rel = np.clip((n_full * Lv).sum(-1), 0, 1)
    out = []
    for f in (plano, rel):
        k = 0.55 + 0.75 * f
        out.append(np.clip(cor * k[..., None], 0, 1))
    img = np.concatenate([out[0], np.ones((h, 8, 3)) * 0.15, out[1]], 1)
    al = np.concatenate([rgba[..., 3], np.full((h, 8), 255), rgba[..., 3]], 1) / 255.0
    bg = np.array([0.16, 0.17, 0.24])
    img = img * al[..., None] + bg * (1 - al[..., None])
    return Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGB")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cor", required=True)
    ap.add_argument("--tipo", required=True, choices=list(PARAM))
    ap.add_argument("--saida", required=True)
    ap.add_argument("--meia", action="store_true")
    ap.add_argument("--previa")
    ap.add_argument("--relatorio")
    o = ap.parse_args()
    rgba = np.asarray(Image.open(o.cor).convert("RGBA")).astype(np.float64)
    volta = o.tipo in ("tile", "parede")
    n, a = montar_normal(rgba, o.tipo)
    if volta:
        a = np.ones_like(a)
    nf = n
    if o.meia:
        n, a = reduzir(n, a, volta)
    img = para_png(n, a, not volta)
    img.save(o.saida, optimize=True)
    m = a > 0.5
    rel = {"cor": o.cor, "tipo": o.tipo, "saida": o.saida, "tam_cor": [rgba.shape[1], rgba.shape[0]],
           "tam_normal": [img.width, img.height], "normal_z_medio": round(float(n[..., 2][m].mean()), 3),
           "normal_z_min_p1": round(float(np.percentile(n[..., 2][m], 1)), 3),
           "normal_z_min": round(float(n[..., 2][m].min()), 3),
           "normal_g_medio": round(float(n[..., 1][m].mean()), 3)}
    if volta:
        q = np.asarray(img).astype(float)
        rel["emenda_lr"] = round(float(np.abs(q[:, 0] - q[:, -1]).mean()), 2)
        rel["vizinhas_lr"] = round(float(np.abs(q[:, 1:] - q[:, :-1]).mean()), 2)
        rel["emenda_tb"] = round(float(np.abs(q[0] - q[-1]).mean()), 2)
        rel["vizinhas_tb"] = round(float(np.abs(q[1:] - q[:-1]).mean()), 2)
    if o.previa:
        previa(rgba, nf, o.tipo).save(o.previa)
    print(json.dumps(rel, ensure_ascii=False))
    if o.relatorio:
        json.dump(rel, open(o.relatorio, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
