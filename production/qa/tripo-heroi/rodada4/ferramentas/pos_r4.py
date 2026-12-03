#!/usr/bin/env python3
"""pos_r4.py - acabamento suave a 4x + calibracao de albedo quente e normais 3D.

Diferencas da Rodada 4 sobre a Rodada 3:
  1. Preserva o marfim quente-luminoso do heroi (R > B, igual ao heroi 2D) para
     casar com o shader da sala (`actor_sprite.gdshader`) sem duplo azulado;
  2. Impulsiona suavemente a curvatura XY do mapa de normais 3D (`curva_xy=1.32`,
     piso de Z >= 0.18) para o relevo 3D receber a mesma borda quente e envolvimento
     de lanterna que o shader da Godot espera;
  3. Contorno externo de tinta #0B0C16 por SDF a 4x (exato 2,0 px a 1x com AA suave),
     linhas internas limpas (profundidade + vincos + juntas de material) e reducao
     float32 pre-multiplicada em Image.LANCZOS;
  4. Processa todas as 7 animacoes (idle, corrida, ataque1, ataque2, ataque3, esquiva, morte)
     em se e ne, gerando tiras 256x256 + mapas `_n_256.png`.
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


def processa_quadro(prefixo: str, piso_l: float = 26.0, ganho_luz: float = 1.05,
                    borda_fora_4x: float = 4.2, borda_dentro_4x: float = 3.8,
                    forca_interna: float = 0.88, nitidez_1x: float = 0.65,
                    curva_xy: float = 1.32):
    toon = np.asarray(Image.open(prefixo + "_toon.png").convert("RGBA"), np.float32) / 255.0
    nor = np.asarray(Image.open(prefixo + "_nor.png").convert("RGBA"), np.float32) / 255.0
    prof = np.asarray(Image.open(prefixo + "_prof.png").convert("RGBA"), np.float32) / 255.0

    h, w = toon.shape[:2]
    rgb = toon[..., :3].copy()
    alpha = toon[..., 3].copy()

    # 1. Ajuste leve de brilho preservando o ciano puro (signature da ponta/mecha)
    cyan_mask = smoothstep(0.08, 0.22, np.minimum(rgb[..., 1], rgb[..., 2]) - rgb[..., 0]) * smoothstep(
        0.35, 0.55, np.maximum(rgb[..., 1], rgb[..., 2])
    )
    lin = srgb_lin(rgb) * ganho_luz
    # Calor sutil no marfim (nao toca o ciano!) para casar com o heroi 2D sob o ambient azul da sala
    warm_gain = np.array([1.05, 1.00, 0.93], np.float32)[None, None, :]
    lin_warm = lin * (warm_gain * (1.0 - cyan_mask[..., None]) + cyan_mask[..., None])
    rgb = lin_srgb(np.clip(lin_warm, 0.0, 1.0))

    # Piso de luminosidade fora da tinta
    inside = alpha >= 0.5
    L = lstar(rgb)
    baixo = inside & (L < piso_l) & (L >= 10.0)
    if baixo.any():
        lin = srgb_lin(rgb)
        y = np.maximum(0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2], 1e-4)
        yt = ((piso_l + 16.0) / 116.0) ** 3
        k = np.where(baixo, yt / y, 1.0)[..., None]
        rgb = lin_srgb(np.clip(lin * k, 0.0, 1.0))
    preto = inside & (L < 14.0)
    if preto.any():
        w_p = smoothstep(14.0, 7.0, L)[..., None] * inside[..., None]
        rgb = rgb * (1.0 - w_p) + TINTA * w_p

    # 2. Linhas internas limpas em 4x (profundidade + vincos + juntas de material)
    z = prof[..., 0] + prof[..., 1] / 255.0
    lim_z = 7.5 * PX / PROF_FAIXA
    dz_max = np.zeros((h, w), np.float32)
    for dy, dx in ((0, 2), (2, 0), (0, -2), (-2, 0), (2, 2), (-2, 2), (2, -2), (-2, -2)):
        z_sh = np.roll(np.roll(z, dy, 0), dx, 1)
        m_sh = np.roll(np.roll(inside, dy, 0), dx, 1)
        salto = np.where(inside & m_sh, np.abs(z - z_sh), 0.0)
        dz_max = np.maximum(dz_max, salto)
    linha_z = smoothstep(lim_z, lim_z * 1.75, dz_max)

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

    L_cur = lstar(rgb)
    Ls = ndimage.gaussian_filter(L_cur * w_n, 1.0) / np.maximum(ndimage.gaussian_filter(w_n, 1.0), 1e-4)
    gx = ndimage.sobel(Ls, axis=1) / 8.0
    gy = ndimage.sobel(Ls, axis=0) / 8.0
    gmag = np.hypot(gx, gy) * inside.astype(np.float32)
    linha_m = smoothstep(14.0, 28.0, gmag) * 0.58

    linha_int = np.maximum(np.maximum(linha_z, linha_n), linha_m)
    linha_int = ndimage.maximum_filter(linha_int, size=3)
    linha_int = ndimage.gaussian_filter(linha_int, sigma=0.70) * inside.astype(np.float32)
    linha_int = np.clip(linha_int * forca_interna, 0.0, 0.90)
    rgb = rgb * (1.0 - linha_int[..., None]) + TINTA * linha_int[..., None]

    # 3. Contorno externo suave por SDF em 4x (2,0 px exatos a 1x)
    d_out = ndimage.distance_transform_edt(~inside).astype(np.float32)
    d_in = ndimage.distance_transform_edt(inside).astype(np.float32)

    alpha_final = 1.0 - smoothstep(borda_fora_4x - 0.8, borda_fora_4x + 0.8, d_out)
    ink_in = 1.0 - smoothstep(borda_dentro_4x - 0.8, borda_dentro_4x + 0.8, d_in)
    ink_ring = np.where(inside, ink_in, 1.0)

    rgb_comp = np.where(inside[..., None], rgb, TINTA)
    rgb_comp = rgb_comp * (1.0 - ink_ring[..., None]) + TINTA * ink_ring[..., None]

    # 4. Mapa de normais 4x: dilata a normal mais proxima + calibra curvatura XY
    idx = ndimage.distance_transform_edt(~inside, return_distances=False, return_indices=True)
    nor_fill = nor[idx[0], idx[1], :3]
    sol_4x = alpha_final >= 0.5
    nor_4x = np.where(sol_4x[..., None], nor_fill, np.array([128 / 255, 128 / 255, 1.0], np.float32))

    # 5. Reducao float32 pre-multiplicada em LANCZOS para 256x256
    tam = 256
    pm = rgb_comp * alpha_final[..., None]
    pm_r = np.stack([resize_float(pm[..., i], (tam, tam)) for i in range(3)], -1)
    al_r = np.clip(resize_float(alpha_final, (tam, tam)), 0.0, 1.0)
    rgb_r = np.where(al_r[..., None] > 0.02, pm_r / np.maximum(al_r[..., None], 0.02), TINTA)
    rgb_r = np.clip(rgb_r, 0.0, 1.0)

    # Nitidez apenas no miolo solido (preserva AA limpo na borda externa)
    if nitidez_1x > 0.0:
        miolo = ndimage.binary_erosion(al_r >= 0.98, iterations=1)
        blur = np.stack([ndimage.gaussian_filter(rgb_r[..., i], 0.85) for i in range(3)], -1)
        sharp = np.clip(rgb_r + nitidez_1x * (rgb_r - blur), 0.0, 1.0)
        rgb_r = np.where(miolo[..., None], sharp, rgb_r)

    L_r = lstar(rgb_r)
    near_black = (al_r > 0.05) & (L_r < 14.0)
    if near_black.any():
        wb = smoothstep(14.0, 8.0, L_r)[..., None] * (al_r > 0.05)[..., None]
        rgb_r = rgb_r * (1.0 - wb) + TINTA * wb
    al_r = np.where(al_r < 0.015, 0.0, al_r)
    # Garante margem transparente de 2 px nas bordas do quadro (exigencia do arte_qc.py)
    al_r[:2, :] = 0.0
    al_r[-2:, :] = 0.0
    al_r[:, :2] = 0.0
    al_r[:, -2:] = 0.0

    rgba_u8 = np.zeros((tam, tam, 4), np.uint8)
    rgba_u8[..., :3] = np.round(rgb_r * 255.0).astype(np.uint8)
    rgba_u8[..., 3] = np.round(al_r * 255.0).astype(np.uint8)

    # Normal reduzida + curvatura XY calibrada para casar com o shader da sala
    n_r = np.stack([resize_float(nor_4x[..., i], (tam, tam)) for i in range(3)], -1)
    nv = n_r * 2.0 - 1.0
    nv[..., 0] *= curva_xy
    nv[..., 1] *= curva_xy
    nv[..., 2] = np.maximum(nv[..., 2], 0.18)
    nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
    n_ok = np.clip(nv * 0.5 + 0.5, 0.0, 1.0)
    sol_r = al_r >= 0.05
    n_out = np.where(sol_r[..., None], n_ok, np.array([128 / 255, 128 / 255, 1.0], np.float32))
    n_u8 = np.round(n_out * 255.0).astype(np.uint8)
    return rgba_u8, n_u8


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--render", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--dirs", default="se,ne")
    ap.add_argument("--anims", default="idle:6,corrida:8,ataque1:4,ataque2:4,ataque3:6,esquiva:4,morte:6")
    ap.add_argument("--curva-xy", type=float, default=1.32)
    args = ap.parse_args()

    os.makedirs(args.saida, exist_ok=True)
    dirs = args.dirs.split(",")
    for spec in args.anims.split(","):
        anim, nq_s = spec.split(":")
        nq = int(nq_s)
        for d in dirs:
            qs, ns = [], []
            for k in range(nq):
                pref = os.path.join(args.render, "%s_%s_%02d" % (anim, d, k))
                c2, nr2 = processa_quadro(pref, curva_xy=args.curva_xy)
                qs.append(c2)
                ns.append(nr2)
            p_c = os.path.join(args.saida, "char_heroi_%s_%s_256.png" % (anim, d))
            p_n = os.path.join(args.saida, "char_heroi_%s_%s_n_256.png" % (anim, d))
            Image.fromarray(np.concatenate(qs, axis=1), "RGBA").save(p_c)
            Image.fromarray(np.concatenate(ns, axis=1), "RGB").save(p_n)
            print("POS_R4_OK", anim, d, nq, flush=True)


if __name__ == "__main__":
    main()
