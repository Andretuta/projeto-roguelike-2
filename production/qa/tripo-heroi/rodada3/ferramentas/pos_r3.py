#!/usr/bin/env python3
"""pos_r3.py - acabamento suave a 4x (SDF + linhas de profundidade/dobra + Lanczos AA).

Substitui o alfa binario (0/255) e o contorno de escadinha 1x da rodada 2 por:
  1. Contorno de tinta #0B0C16 calculado por distancia euclidiana (SDF) em 1024x1024
     (1,0 px fora + 1,0 px dentro = 2,0 px exatos a 1x, com anti-aliasing suave
     tanto na borda externa quanto na transicao interna, zero aureola clara);
  2. Linhas internas limpas (profundidade entre partes sobrepostas + vincos fortes
     das normais suavizadas), tambem a 4x (~0,85 px a 1x), sem sujeira de Solidify;
  3. Calibracao de brilho (piso L* >= 26 fora da tinta, preto puro -> #0B0C16);
  4. Reducao em float32 com alfa pre-multiplicado + Image.LANCZOS, preservando
     anti-aliasing suave (como o heroi 2D), gerando tanto 256x256 (1x) quanto
     512x512 (2x HD) + mapas de normais `_n_`.
"""
import argparse
import os
import numpy as np
from PIL import Image
from scipy import ndimage

TINTA = np.array([11.0, 12.0, 22.0], np.float32) / 255.0
PX = 0.01
PROF_FAIXA = 8.0


def srgb_lin(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin_srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1.0 / 2.4) - 0.055)


def lstar(rgb):
    y = 0.2126 * srgb_lin(rgb[..., 0]) + 0.7152 * srgb_lin(rgb[..., 1]) + 0.0722 * srgb_lin(rgb[..., 2])
    return np.where(y > 0.008856, 116.0 * np.cbrt(y) - 16.0, 903.3 * y)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def resize_float(arr: np.ndarray, size: tuple[int, int]) -> np.ndarray:
    im = Image.fromarray(arr.astype(np.float32), mode="F").resize(size, Image.LANCZOS)
    return np.asarray(im, dtype=np.float32)


def processa_quadro(prefixo: str, piso_l: float = 26.0, ganho_luz: float = 1.06,
                    borda_fora_4x: float = 4.2, borda_dentro_4x: float = 3.8,
                    forca_interna: float = 0.88, nitidez_1x: float = 0.65):
    toon = np.asarray(Image.open(prefixo + "_toon.png").convert("RGBA"), np.float32) / 255.0
    nor = np.asarray(Image.open(prefixo + "_nor.png").convert("RGBA"), np.float32) / 255.0
    prof = np.asarray(Image.open(prefixo + "_prof.png").convert("RGBA"), np.float32) / 255.0

    h, w = toon.shape[:2]
    rgb = toon[..., :3].copy()
    alpha = toon[..., 3].copy()

    # 1. Ajuste leve de brilho/contraste na figura para igualar a claridade do 2D
    lin = srgb_lin(rgb) * ganho_luz
    rgb = lin_srgb(np.clip(lin, 0.0, 1.0))

    # Piso de luminosidade fora da tinta (calca/bota nao vira preto/tinta)
    inside = alpha >= 0.5
    L = lstar(rgb)
    # Preserva detalhes escuros dos olhos/sobrancelhas (pequenas manchas dentro do rosto)
    baixo = inside & (L < piso_l) & (L >= 10.0)
    if baixo.any():
        lin = srgb_lin(rgb)
        y = np.maximum(0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2], 1e-4)
        yt = ((piso_l + 16.0) / 116.0) ** 3
        k = np.where(baixo, yt / y, 1.0)[..., None]
        rgb = lin_srgb(np.clip(lin * k, 0.0, 1.0))
    # O que for quase preto vira a tinta azulada #0B0C16 (zero preto puro)
    preto = inside & (L < 14.0)
    if preto.any():
        w_p = smoothstep(14.0, 7.0, L)[..., None] * inside[..., None]
        rgb = rgb * (1.0 - w_p) + TINTA * w_p

    # 2. Linhas internas limpas em 4x (profundidade + vincos fortes das normais + juntas de cor)
    z = prof[..., 0] + prof[..., 1] / 255.0
    lim_z = 7.5 * PX / PROF_FAIXA
    dz_max = np.zeros((h, w), np.float32)
    for dy, dx in ((0, 2), (2, 0), (0, -2), (-2, 0), (2, 2), (-2, 2), (2, -2), (-2, -2)):
        z_sh = np.roll(np.roll(z, dy, 0), dx, 1)
        m_sh = np.roll(np.roll(inside, dy, 0), dx, 1)
        salto = np.where(inside & m_sh, np.abs(z - z_sh), 0.0)
        dz_max = np.maximum(dz_max, salto)
    linha_z = smoothstep(lim_z, lim_z * 1.75, dz_max)

    # Vincos fortes nas normais (suavizadas antes para eliminar ruido de triangulos)
    nvec = nor[..., :3] * 2.0 - 1.0
    w_n = inside.astype(np.float32)
    ws = np.maximum(ndimage.gaussian_filter(w_n, 1.4), 1e-4)
    ns = np.stack([ndimage.gaussian_filter(nvec[..., i] * w_n, 1.4) / ws for i in range(3)], -1)
    ns /= np.maximum(np.linalg.norm(ns, axis=-1, keepdims=True), 1e-6)
    d_n = np.zeros((h, w), np.float32)
    for dy, dx in ((0, 2), (2, 0), (0, -2), (-2, 0)):
        n_sh = np.roll(np.roll(ns, dy, 0), dx, 1)
        m_sh = np.roll(np.roll(inside, dy, 0), dx, 1)
        ang = np.where(inside & m_sh, 1.0 - np.clip((ns * n_sh).sum(-1), -1.0, 1.0), 0.0)
        d_n = np.maximum(d_n, ang)
    linha_n = smoothstep(0.32, 0.65, d_n) * 0.78

    # Juntas nitidas entre materiais diferentes (ex.: casaco claro sobre calca escura, cinto, mangas)
    L_cur = lstar(rgb)
    Ls = ndimage.gaussian_filter(L_cur * w_n, 1.0) / np.maximum(ndimage.gaussian_filter(w_n, 1.0), 1e-4)
    gx = ndimage.sobel(Ls, axis=1) / 8.0
    gy = ndimage.sobel(Ls, axis=0) / 8.0
    gmag = np.hypot(gx, gy) * inside.astype(np.float32)
    # Limita a saltos fortes de material (> 16 L* em 1 passo) e preserva bordas internas limpas
    linha_m = smoothstep(14.0, 28.0, gmag) * 0.60

    linha_int = np.maximum(np.maximum(linha_z, linha_n), linha_m)
    linha_int = ndimage.maximum_filter(linha_int, size=3)
    linha_int = ndimage.gaussian_filter(linha_int, sigma=0.70) * inside.astype(np.float32)
    linha_int = np.clip(linha_int * forca_interna, 0.0, 0.92)

    # Aplica linhas internas com tinta #0B0C16
    rgb = rgb * (1.0 - linha_int[..., None]) + TINTA * linha_int[..., None]

    # 3. Contorno externo suave por SDF em 4x (exato 2 px a 1x, zero escadinha!)
    d_out = ndimage.distance_transform_edt(~inside).astype(np.float32)
    d_in = ndimage.distance_transform_edt(inside).astype(np.float32)

    alpha_final = 1.0 - smoothstep(borda_fora_4x - 0.8, borda_fora_4x + 0.8, d_out)
    ink_in = 1.0 - smoothstep(borda_dentro_4x - 0.8, borda_dentro_4x + 0.8, d_in)
    ink_ring = np.where(inside, ink_in, 1.0)

    rgb_comp = np.where(inside[..., None], rgb, TINTA)
    rgb_comp = rgb_comp * (1.0 - ink_ring[..., None]) + TINTA * ink_ring[..., None]

    # 4. Mapa de normais 4x: dilata a normal mais proxima da figura para cobrir o contorno
    idx = ndimage.distance_transform_edt(~inside, return_distances=False, return_indices=True)
    nor_fill = nor[idx[0], idx[1], :3]
    sol_4x = alpha_final >= 0.5
    nor_4x = np.where(sol_4x[..., None], nor_fill, np.array([128 / 255, 128 / 255, 1.0], np.float32))

    # 5. Reducao limpa com alfa pre-multiplicado + Lanczos float32
    def reduz(tam: int, nitidez: float):
        pm = rgb_comp * alpha_final[..., None]
        pm_r = np.stack([resize_float(pm[..., i], (tam, tam)) for i in range(3)], -1)
        al_r = np.clip(resize_float(alpha_final, (tam, tam)), 0.0, 1.0)
        rgb_r = np.where(al_r[..., None] > 0.02, pm_r / np.maximum(al_r[..., None], 0.02), TINTA)
        rgb_r = np.clip(rgb_r, 0.0, 1.0)

        # Mascara de nitidez suave APENAS no miolo solido (preserva AA da borda externa!)
        if nitidez > 0.0:
            miolo = ndimage.binary_erosion(al_r >= 0.98, iterations=1)
            blur = np.stack([ndimage.gaussian_filter(rgb_r[..., i], 0.85) for i in range(3)], -1)
            sharp = np.clip(rgb_r + nitidez * (rgb_r - blur), 0.0, 1.0)
            rgb_r = np.where(miolo[..., None], sharp, rgb_r)

        L_r = lstar(rgb_r)
        near_black = (al_r > 0.05) & (L_r < 14.0)
        if near_black.any():
            wb = smoothstep(14.0, 8.0, L_r)[..., None] * (al_r > 0.05)[..., None]
            rgb_r = rgb_r * (1.0 - wb) + TINTA * wb
        al_r = np.where(al_r < 0.015, 0.0, al_r)
        rgba_u8 = np.zeros((tam, tam, 4), np.uint8)
        rgba_u8[..., :3] = np.round(rgb_r * 255.0).astype(np.uint8)
        rgba_u8[..., 3] = np.round(al_r * 255.0).astype(np.uint8)

        n_r = np.stack([resize_float(nor_4x[..., i], (tam, tam)) for i in range(3)], -1)
        nv = n_r * 2.0 - 1.0
        nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
        n_ok = np.clip(nv * 0.5 + 0.5, 0.0, 1.0)
        sol_r = al_r >= 0.05
        n_out = np.where(sol_r[..., None], n_ok, np.array([128 / 255, 128 / 255, 1.0], np.float32))
        n_u8 = np.round(n_out * 255.0).astype(np.uint8)
        return rgba_u8, n_u8

    return reduz(256, nitidez_1x), reduz(512, nitidez_1x * 0.45)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--render", required=True)
    ap.add_argument("--saida256", required=True)
    ap.add_argument("--saida512", required=True)
    ap.add_argument("--anim", required=True)
    ap.add_argument("--nome-jogo", required=True)
    ap.add_argument("--dirs", default="se,ne")
    ap.add_argument("--quadros", type=int, default=8)
    ap.add_argument("--ganho-luz", type=float, default=1.06)
    ap.add_argument("--borda-fora", type=float, default=4.2)
    ap.add_argument("--borda-dentro", type=float, default=3.8)
    ap.add_argument("--forca-interna", type=float, default=0.88)
    ap.add_argument("--nitidez", type=float, default=0.65)
    args = ap.parse_args()

    os.makedirs(args.saida256, exist_ok=True)
    os.makedirs(args.saida512, exist_ok=True)

    for d in args.dirs.split(","):
        q256, n256, q512, n512 = [], [], [], []
        for k in range(args.quadros):
            pref = os.path.join(args.render, "%s_%s_%02d" % (args.anim, d, k))
            (c2, nr2), (c5, nr5) = processa_quadro(
                pref,
                ganho_luz=args.ganho_luz,
                borda_fora_4x=args.borda_fora,
                borda_dentro_4x=args.borda_dentro,
                forca_interna=args.forca_interna,
                nitidez_1x=args.nitidez,
            )
            q256.append(c2); n256.append(nr2)
            q512.append(c5); n512.append(nr5)

        p256 = os.path.join(args.saida256, "char_heroi_%s_%s_256.png" % (args.nome_jogo, d))
        pn256 = os.path.join(args.saida256, "char_heroi_%s_%s_n_256.png" % (args.nome_jogo, d))
        Image.fromarray(np.concatenate(q256, axis=1), "RGBA").save(p256)
        Image.fromarray(np.concatenate(n256, axis=1), "RGB").save(pn256)

        p512 = os.path.join(args.saida512, "char_heroi_%s_%s_512.png" % (args.nome_jogo, d))
        pn512 = os.path.join(args.saida512, "char_heroi_%s_%s_n_512.png" % (args.nome_jogo, d))
        Image.fromarray(np.concatenate(q512, axis=1), "RGBA").save(p512)
        Image.fromarray(np.concatenate(n512, axis=1), "RGB").save(pn512)
        print("POS_R3_OK", args.nome_jogo, d, len(q256))


if __name__ == "__main__":
    main()
