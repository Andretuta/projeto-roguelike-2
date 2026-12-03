# -*- coding: utf-8 -*-
"""pos_vigia.py (derivado do pos_cordacurta_v6) - copia do pos_atirador.py / pos_r3.py do heroi v2 (acabamento 4x -> 256 px,
contorno 2 px #0B0C16, relevo meia resolucao, atlas recortado trimmed_atlas_v1) para o Corda-Curta (pivo 128, 238)."""
import argparse
import io
import json
import math
import os
import numpy as np
from PIL import Image
from scipy import ndimage

TINTA = np.array([11.0, 12.0, 22.0], np.float32) / 255.0
PX = 0.01
PROF_FAIXA = 8.0
TAM = 512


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


COBRE_R, COBRE_G, COBRE_B = 0.0, 0.0, 0.0   # Vigia: sem grade de cobre


def processa_quadro(prefixo: str, piso_l: float = 26.0, ganho_luz: float = 1.05,
                    borda_fora_4x: float = 3.6, borda_dentro_4x: float = 2.4,
                    forca_interna: float = 0.85, nitidez_1x: float = 1.85,
                    curva_xy: float = 1.30):
    """Retorna (rgba_256 uint8, normal_256 uint8 RGB, normal_128 uint8 RGB)."""
    toon = np.asarray(Image.open(prefixo + "_toon.png").convert("RGBA"), np.float32) / 255.0
    nor = np.asarray(Image.open(prefixo + "_nor.png").convert("RGBA"), np.float32) / 255.0
    prof = np.asarray(Image.open(prefixo + "_prof.png").convert("RGBA"), np.float32) / 255.0

    h, w = toon.shape[:2]
    rgb = toon[..., :3].copy()
    alpha = toon[..., 3].copy()

    # Preserva vermelho de aviso #E5383B sem deslocar cor
    verm_mask = smoothstep(0.65, 0.80, rgb[..., 0]) * smoothstep(0.40, 0.28, rgb[..., 1]) * smoothstep(0.40, 0.28, rgb[..., 2])
    verm_mask = np.maximum(verm_mask, smoothstep(0.42, 0.52, rgb[..., 0]) * smoothstep(0.26, 0.18, rgb[..., 1]) * smoothstep(0.26, 0.18, rgb[..., 2]))  # sombra #8E1F22

    # rodada 2: cobre menos laranja (iguala matiz/saturacao do desenho de hoje) e ferro sem o ganho quente
    _mx = rgb.max(-1)
    _d = _mx - rgb.min(-1) + 1e-6
    _s = _d / (_mx + 1e-6)
    _hue = 60.0 * (rgb[..., 1] - rgb[..., 2]) / _d
    m_cu = ((rgb[..., 0] >= rgb[..., 1]) & (rgb[..., 1] >= rgb[..., 2])).astype(np.float32) \
        * smoothstep(0.42, 0.52, _s) * smoothstep(1.0, 4.0, _hue) * smoothstep(33.0, 29.0, _hue)
    rgb = np.stack([rgb[..., 0] * (1.0 - COBRE_R * m_cu), rgb[..., 1] * (1.0 + COBRE_G * m_cu),
                    np.minimum(1.0, rgb[..., 2] * (1.0 + COBRE_B * m_cu))], -1)
    m_fe = smoothstep(0.34, 0.22, _s) * (_mx > 0.04)
    lin = srgb_lin(rgb) * ganho_luz
    warm_gain = np.array([1.00, 1.00, 1.00], np.float32)[None, None, :]   # Vigia: sem ganho quente
    warm_gain = 1.0 + (warm_gain - 1.0) * (1.0 - m_fe[..., None])
    lin_warm = lin * (warm_gain * (1.0 - verm_mask[..., None]) + verm_mask[..., None])
    rgb_new = lin_srgb(np.clip(lin_warm, 0.0, 1.0))
    rgb = rgb_new * (1.0 - verm_mask[..., None]) + rgb * verm_mask[..., None]

    # Piso de luminosidade fora da tinta
    inside = alpha >= 0.5
    L = lstar(rgb)
    baixo = inside & (L < piso_l) & (L >= 0.0)
    if baixo.any():
        lin = srgb_lin(rgb)
        y = np.maximum(0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2], 1e-4)
        yt = ((piso_l + 16.0) / 116.0) ** 3
        k = np.where(baixo, np.minimum(yt / y, 8.0), 1.0)[..., None]
        rgb = lin_srgb(np.clip(lin * k + np.where(baixo, 0.010, 0.0)[..., None] * np.array([1.0, 0.7, 0.5], np.float32), 0.0, 1.0))
    L = lstar(rgb)
    preto = inside & (L < 14.0)
    if preto.any():
        w_p = smoothstep(14.0, 7.0, L)[..., None] * inside[..., None]
        rgb = rgb * (1.0 - w_p) + TINTA * w_p

    # Linhas internas em 4x (profundidade + vincos + juntas de material)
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

    ln_bin = linha_n > 0.15
    if ln_bin.any():
        lab_n, n_comp = ndimage.label(ln_bin)
        if n_comp > 0:
            tams = ndimage.sum(ln_bin, lab_n, range(1, n_comp + 1))
            peq = np.zeros(n_comp + 1, dtype=bool)
            for idx_c, tv in enumerate(tams, 1):
                if tv < 45:
                    peq[idx_c] = True
            linha_n = np.where(peq[lab_n], 0.0, linha_n)

    L_cur = lstar(rgb)
    Ls = ndimage.gaussian_filter(L_cur * w_n, 1.0) / np.maximum(ndimage.gaussian_filter(w_n, 1.0), 1e-4)
    gx = ndimage.sobel(Ls, axis=1) / 8.0
    gy = ndimage.sobel(Ls, axis=0) / 8.0
    gmag = np.hypot(gx, gy) * inside.astype(np.float32)
    linha_m = smoothstep(14.0, 28.0, gmag) * 0.58

    linha_int = np.maximum(np.maximum(linha_z, linha_n), linha_m)
    linha_int = ndimage.maximum_filter(linha_int, size=3)
    linha_int = ndimage.gaussian_filter(linha_int, sigma=0.70) * inside.astype(np.float32)
    linha_int = np.clip(linha_int * forca_interna, 0.0, 0.90) * (1.0 - 0.75 * verm_mask)
    rgb = rgb * (1.0 - linha_int[..., None]) + TINTA * linha_int[..., None]

    # Contorno externo suave por SDF em 4x (exato 2,0 px a 1x)
    d_out = ndimage.distance_transform_edt(~inside).astype(np.float32)
    d_in = ndimage.distance_transform_edt(inside).astype(np.float32)

    alpha_final = 1.0 - smoothstep(borda_fora_4x - 0.8, borda_fora_4x + 0.8, d_out)
    ink_in = 1.0 - smoothstep(borda_dentro_4x - 0.8, borda_dentro_4x + 0.8, d_in)
    ink_ring = np.where(inside, ink_in * (1.0 - 0.35 * verm_mask), 1.0)

    rgb_comp = np.where(inside[..., None], rgb, TINTA)
    rgb_comp = rgb_comp * (1.0 - ink_ring[..., None]) + TINTA * ink_ring[..., None]

    # Mapa de normais 4x
    idx = ndimage.distance_transform_edt(~inside, return_distances=False, return_indices=True)
    nor_fill = nor[idx[0], idx[1], :3]
    sol_4x = alpha_final >= 0.5
    nor_4x = np.where(sol_4x[..., None], nor_fill, np.array([128 / 255, 128 / 255, 1.0], np.float32))

    # Reducao float32 pre-multiplicada em LANCZOS para 256x256
    tam = TAM
    pm = rgb_comp * alpha_final[..., None]
    pm_r = np.stack([resize_float(pm[..., i], (tam, tam)) for i in range(3)], -1)
    al_r = np.clip(resize_float(alpha_final, (tam, tam)), 0.0, 1.0)
    rgb_r = np.where(al_r[..., None] > 0.02, pm_r / np.maximum(al_r[..., None], 0.02), TINTA)
    rgb_r = np.clip(rgb_r, 0.0, 1.0)

    if nitidez_1x > 0.0:
        miolo = ndimage.binary_erosion(al_r >= 0.98, iterations=1)
        blur = np.stack([ndimage.gaussian_filter(rgb_r[..., i], 0.80) for i in range(3)], -1)
        # v6: nitidez so na luminancia (por canal gerava fio azul-esverdeado em ferro ao lado de cobre)
        _d = nitidez_1x * (rgb_r - blur)
        _dl = (0.2126 * _d[..., 0] + 0.7152 * _d[..., 1] + 0.0722 * _d[..., 2])[..., None]
        sharp = np.clip(rgb_r + _dl, 0.0, 1.0)
        rgb_r = np.where(miolo[..., None], sharp, rgb_r)
        # Mantem o teto de luminosidade (L* <= 72.5) apos o unsharp mask, preservando vermelho de aviso
        L_sh = lstar(rgb_r)
        verm_r = (rgb_r[..., 0] > 0.68) & (rgb_r[..., 1] < 0.38) & (rgb_r[..., 2] < 0.38)
        alto_sh = (al_r > 0.05) & (~verm_r) & (L_sh > 72.5)
        if alto_sh.any():
            lin_s = srgb_lin(rgb_r)
            y_cur = np.maximum(0.2126 * lin_s[..., 0] + 0.7152 * lin_s[..., 1] + 0.0722 * lin_s[..., 2], 1e-4)
            y_cap = ((72.5 + 16.0) / 116.0) ** 3
            kc = np.where(alto_sh, y_cap / y_cur, 1.0)[..., None]
            rgb_r = lin_srgb(np.clip(lin_s * kc, 0.0, 1.0))

    L_r = lstar(rgb_r)
    near_black = (al_r > 0.05) & (L_r < 14.0)
    if near_black.any():
        wb = smoothstep(14.0, 8.0, L_r)[..., None] * (al_r > 0.05)[..., None]
        rgb_r = rgb_r * (1.0 - wb) + TINTA * wb
    # teto final de luminosidade em TODOS os pixels (borda e miolo), poupando so o vermelho de aviso
    L_f = lstar(rgb_r)
    verm_f = (rgb_r[..., 0] > 0.60) & (rgb_r[..., 1] < 0.45) & (rgb_r[..., 2] < 0.45) & (rgb_r[..., 0] - rgb_r[..., 1] > 0.25)
    alto_f = (al_r > 0.05) & (~verm_f) & (L_f > 72.4)
    if alto_f.any():
        lin_f = srgb_lin(rgb_r)
        y_f = np.maximum(0.2126 * lin_f[..., 0] + 0.7152 * lin_f[..., 1] + 0.0722 * lin_f[..., 2], 1e-4)
        k_f = np.where(alto_f, (((72.4 + 16.0) / 116.0) ** 3) / y_f, 1.0)[..., None]
        rgb_r = lin_srgb(np.clip(lin_f * k_f, 0.0, 1.0))
    # regra anti-azul vivo: nenhum pixel com B-R > 40 e R < 60 (B limitado a R+39 ao final, em 8 bits)
    _r8 = np.round(rgb_r[..., 0] * 255.0)
    _b8 = np.round(rgb_r[..., 2] * 255.0)
    _az = (_b8 - _r8 > 38) & (_r8 < 62) & (al_r > 0.02)
    if _az.any():
        rgb_r[..., 2] = np.where(_az, (_r8 + 37.0) / 255.0, rgb_r[..., 2])
    # latao oliva: nada mais claro que #B8862F (L*); vermelho de aviso e mostrador marfim ficam de fora
    _cap_w = float(lstar(np.array([[0xB8 / 255.0, 0x86 / 255.0, 0x2F / 255.0]], np.float32))[0]) + 0.2
    _warm = (rgb_r[..., 0] > rgb_r[..., 1]) & (rgb_r[..., 1] > rgb_r[..., 2]) & (rgb_r[..., 0] - rgb_r[..., 2] > 0.17) & (al_r > 0.05) & (~verm_f)
    _alto_w = _warm & (lstar(rgb_r) > _cap_w)
    if _alto_w.any():
        _lw = srgb_lin(rgb_r)
        _yw = np.maximum(0.2126 * _lw[..., 0] + 0.7152 * _lw[..., 1] + 0.0722 * _lw[..., 2], 1e-4)
        _kw = np.where(_alto_w, (((_cap_w + 16.0) / 116.0) ** 3) / _yw, 1.0)[..., None]
        rgb_r = lin_srgb(np.clip(_lw * _kw, 0.0, 1.0))
    al_r = np.where(al_r < 0.015, 0.0, al_r)
    al_r[:2, :] = 0.0
    al_r[-2:, :] = 0.0
    al_r[:, :2] = 0.0
    al_r[:, -2:] = 0.0

    rgba_u8 = np.zeros((tam, tam, 4), np.uint8)
    rgba_u8[..., :3] = np.round(rgb_r * 255.0).astype(np.uint8)
    rgba_u8[..., 3] = np.round(al_r * 255.0).astype(np.uint8)

    def _norm_em(sz):
        nr = np.stack([resize_float(nor_4x[..., i], (sz, sz)) for i in range(3)], -1)
        nv = nr * 2.0 - 1.0
        nv[..., 0] *= curva_xy
        nv[..., 1] *= curva_xy
        nv[..., 2] = np.maximum(nv[..., 2], 0.18)
        nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
        nok = np.clip(nv * 0.5 + 0.5, 0.0, 1.0)
        al_sz = al_r if sz == tam else resize_float(al_r, (sz, sz))
        sol = al_sz >= 0.04
        nout = np.where(sol[..., None], nok, np.array([128 / 255, 128 / 255, 1.0], np.float32))
        return np.round(nout * 255.0).astype(np.uint8)

    return rgba_u8, _norm_em(TAM), _norm_em(TAM // 2)


def recorta_quadro(rgba: np.ndarray, nor_full: np.ndarray, margem: int = 2):
    vis = rgba[..., 3] > 8
    h, w = rgba.shape[:2]
    if not vis.any():
        return rgba[:4, :4], nor_full[:2, :2], (0, 0, 4, 4)
    ys, xs = np.where(vis)
    x0 = max(0, int(xs.min()) - margem)
    y0 = max(0, int(ys.min()) - margem)
    x1 = min(w, int(xs.max()) + 1 + margem)
    y1 = min(h, int(ys.max()) + 1 + margem)
    x0 = x0 & ~1
    y0 = y0 & ~1
    x1 = min(w, (x1 + 1) & ~1)
    y1 = min(h, (y1 + 1) & ~1)
    crop_c = rgba[y0:y1, x0:x1].copy()
    cw, ch = x1 - x0, y1 - y0
    nf = nor_full[y0:y1, x0:x1].astype(np.float32) / 255.0
    nh, nw = ch // 2, cw // 2
    n_half = np.stack([resize_float(nf[..., i], (nw, nh)) for i in range(3)], -1)
    nv = n_half * 2.0 - 1.0
    nv[..., 2] = np.maximum(nv[..., 2], 0.18)
    nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
    al_h = resize_float(crop_c[..., 3].astype(np.float32) / 255.0, (nw, nh))
    nout = np.where((al_h >= 0.04)[..., None], np.clip(nv * 0.5 + 0.5, 0.0, 1.0),
                    np.array([128 / 255, 128 / 255, 1.0], np.float32))
    crop_n_half = np.round(nout * 255.0).astype(np.uint8)
    return crop_c, crop_n_half, (x0, y0, cw, ch)


def recorta_quadro(rgba: np.ndarray, nor_full: np.ndarray, margem: int = 2):
    vis = rgba[..., 3] > 8
    h, w = rgba.shape[:2]
    if not vis.any():
        return rgba[:4, :4], nor_full[:2, :2], (0, 0, 4, 4)
    ys, xs = np.where(vis)
    x0 = max(0, int(xs.min()) - margem)
    y0 = max(0, int(ys.min()) - margem)
    x1 = min(w, int(xs.max()) + 1 + margem)
    y1 = min(h, int(ys.max()) + 1 + margem)
    x0 = x0 & ~1
    y0 = y0 & ~1
    x1 = min(w, (x1 + 1) & ~1)
    y1 = min(h, (y1 + 1) & ~1)
    crop_c = rgba[y0:y1, x0:x1].copy()
    cw, ch = x1 - x0, y1 - y0
    nf = nor_full[y0:y1, x0:x1].astype(np.float32) / 255.0
    nh, nw = ch // 2, cw // 2
    n_half = np.stack([resize_float(nf[..., i], (nw, nh)) for i in range(3)], -1)
    nv = n_half * 2.0 - 1.0
    nv[..., 2] = np.maximum(nv[..., 2], 0.18)
    nv /= np.maximum(np.linalg.norm(nv, axis=-1, keepdims=True), 1e-6)
    al_h = resize_float(crop_c[..., 3].astype(np.float32) / 255.0, (nw, nh))
    nout = np.where((al_h >= 0.04)[..., None], np.clip(nv * 0.5 + 0.5, 0.0, 1.0),
                    np.array([128 / 255, 128 / 255, 1.0], np.float32))
    crop_n_half = np.round(nout * 255.0).astype(np.uint8)
    return crop_c, crop_n_half, (x0, y0, cw, ch)


def empacota_prateleira(itens, max_w=4096, max_h=3072, pad=2):
    """Prateleiras ordenadas por altura; escolhe a largura que da a menor area. Retorna atlas, relevo meia-res, rects, eficiencia."""
    ordem = sorted(range(len(itens)), key=lambda i: (-itens[i][3][3], -itens[i][3][2]))
    soma = sum(it[3][2] * it[3][3] for it in itens)
    melhor = None
    for cand_w in range(768, max_w + 1, 64):
        x, y, row_h = pad, pad, 0
        pos = {}
        ok = True
        for idx in ordem:
            cw, ch = itens[idx][3][2], itens[idx][3][3]
            if cw + 2 * pad > cand_w:
                ok = False
                break
            if x + cw + pad > cand_w:
                y = ((y + row_h + pad + 1) // 2) * 2
                x = pad
                row_h = 0
            pos[idx] = (x, y)
            x = ((x + cw + pad + 1) // 2) * 2
            row_h = max(row_h, ch)
        if not ok:
            continue
        tot_h = ((y + row_h + pad + 1) // 2) * 2
        used_w = max(pos[i][0] + itens[i][3][2] + pad for i in pos)
        used_w = ((used_w + 3) // 4) * 4
        tot_h = ((tot_h + 3) // 4) * 4
        if tot_h > max_h:
            continue
        area = used_w * tot_h
        if melhor is None or area < melhor[0]:
            melhor = (area, used_w, tot_h, pos)
    if melhor is None:
        raise SystemExit("nao coube em %dx%d" % (max_w, max_h))
    _, W, H, pos = melhor
    atlas_c = np.zeros((H, W, 4), np.uint8)
    atlas_n = np.full((H // 2, W // 2, 3), np.array([128, 128, 255], np.uint8), np.uint8)
    rects = {}
    for idx, (chave, cc, cn, (ox, oy, cw, ch)) in enumerate(itens):
        px, py = pos[idx]
        atlas_c[py:py + ch, px:px + cw] = cc
        atlas_n[py // 2:(py + ch) // 2, px // 2:(px + cw) // 2] = cn
        rects[chave] = {"x": px, "y": py, "w": cw, "h": ch, "ox": ox, "oy": oy}
    return atlas_c, atlas_n, rects, soma / float(W * H)


def salva_grade(quadros, path, mode):
    nq = len(quadros)
    th, tw = quadros[0].shape[:2]
    cols, rows = min(nq, 8), math.ceil(nq / 8)
    ch = quadros[0].shape[2]
    if mode == "RGBA":
        canvas = np.zeros((rows * th, cols * tw, ch), np.uint8)
    else:
        canvas = np.full((rows * th, cols * tw, ch), np.array([128, 128, 255], np.uint8), np.uint8)
    for k, qimg in enumerate(quadros):
        r, c = divmod(k, cols)
        canvas[r * th:(r + 1) * th, c * tw:(c + 1) * tw] = qimg
    Image.fromarray(canvas, mode).save(path, optimize=True)
    return cols, rows, cols * tw, rows * th


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--render", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--dirs", default="se,ne")
    ap.add_argument("--anims", required=True, help="nome:n,nome:n (so as animacoes renderizadas)")
    ap.add_argument("--curva-xy", type=float, default=1.30)
    ap.add_argument("--nitidez", type=float, default=3.2)
    ap.add_argument("--piso-l", type=float, default=26.0)
    ap.add_argument("--ganho-luz", type=float, default=1.05)
    ap.add_argument("--forca-interna", type=float, default=0.85)
    ap.add_argument("--so-quadros", default="", help="ex.: idle_se_00,idle_se_01 (para teste de peso)")
    ap.add_argument("--sem-grade", action="store_true")
    args = ap.parse_args()
    grade_dir = os.path.join(args.saida, "tiras_grade")
    atlas_dir = os.path.join(args.saida, "atlas")
    os.makedirs(grade_dir, exist_ok=True)
    os.makedirs(atlas_dir, exist_ok=True)
    dirs = args.dirs.split(",")
    so = set(x for x in args.so_quadros.split(",") if x)
    itens = []
    n_de = {}
    for spec in args.anims.split(","):
        anim, nq_s = spec.split(":")
        nq = int(nq_s)
        n_de[anim] = nq
        for d in dirs:
            qs_c = []
            for k in range(nq):
                nome = f"{anim}_{d}_{k:02d}"
                if so and nome not in so:
                    continue
                c2, n512, n256 = processa_quadro(os.path.join(args.render, nome), piso_l=args.piso_l, ganho_luz=args.ganho_luz,
                                                 forca_interna=args.forca_interna, curva_xy=args.curva_xy, nitidez_1x=args.nitidez)
                qs_c.append(c2)
                cc, cn_half, box = recorta_quadro(c2, n512, margem=2)
                itens.append((nome, cc, cn_half, box))
                Image.fromarray(c2, "RGBA").save(os.path.join(grade_dir, f"{nome}_512.png"), optimize=True) if args.sem_grade is False else None
            print(f"POS_VG_OK {anim:10s} {d} nq={len(qs_c)}", flush=True)
    uc, un, urects, efic = empacota_prateleira(itens)
    pu_c = os.path.join(atlas_dir, "char_vigia_atlas_unico.png")
    pu_n = os.path.join(atlas_dir, "char_vigia_atlas_unico_n.png")
    pu_j = os.path.join(atlas_dir, "char_vigia_atlas_unico.json")
    Image.fromarray(uc, "RGBA").save(pu_c, optimize=True)
    Image.fromarray(un, "RGB").save(pu_n, optimize=True)
    uh, uw = uc.shape[:2]
    anims_dict = {}
    for anim, nq in n_de.items():
        anims_dict[anim] = {}
        for d in dirs:
            lst = [urects[f"{anim}_{d}_{k:02d}"] for k in range(nq) if f"{anim}_{d}_{k:02d}" in urects]
            if lst:
                anims_dict[anim][d] = lst
    # genericos 'aviso'/'ataque' = copia do golpe A (so entradas JSON, sem pixels novos)
    for gen, src in (("aviso", "aviso_a"), ("ataque", "ataque_a")):
        if src in anims_dict:
            anims_dict[gen] = anims_dict[src]
    with open(pu_j, "w", encoding="utf-8") as fh:
        json.dump({"schema": "trimmed_atlas_v1", "art": "vigia", "frame_px": 512, "pivot_px": [256, 468],
                   "size": [uw, uh], "normal_scale": 0.5, "animations": anims_dict}, fh, indent=1)
    usz_c, usz_n = os.path.getsize(pu_c), os.path.getsize(pu_n)
    soma_px = sum(it[3][2] * it[3][3] for it in itens)
    rel = {
        "quadros": len(itens), "atlas_w": uw, "atlas_h": uh, "eficiencia_empacotamento": round(efic, 3),
        "px_recortados_por_quadro_medio": round(soma_px / max(1, len(itens))),
        "png_cor_mb": round(usz_c / 1048576, 2), "png_relevo_mb": round(usz_n / 1048576, 2),
        "disco_mb": round((usz_c + usz_n) / 1048576, 2),
        "vram_mb_sem_mipmaps": round((uw * uh * 4 + (uw // 2) * (uh // 2) * 4) / 1048576, 2),
        "vram_mb_so_quadros_cheios": round((soma_px * 4 + soma_px // 4 * 4) / 1048576, 2),
    }
    with open(os.path.join(args.saida, "peso_vigia.json"), "w", encoding="utf-8") as fh:
        json.dump(rel, fh, ensure_ascii=False, indent=1)
    print("PESO_VG_OK:", json.dumps(rel, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
