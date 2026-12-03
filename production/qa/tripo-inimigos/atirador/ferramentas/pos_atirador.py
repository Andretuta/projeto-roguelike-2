# pos_atirador.py - cópia do pos_r3.py do herói v2 (acabamento 4x -> 256 px, contorno 2 px, relevo meia resolução, atlas recortado) com nomes e pivô (128,226) do Atirador. Sem mudança de algoritmo.
#!/usr/bin/env python3
"""pos_e3.py - cópia do pos_r5.py (rodada 6, etapa 3) com --protege-ciano: a tinta de dentro (anel de 1 px e
linhas internas) não cobre a mecha ciano, que fica na borda da silhueta e sumia no acabamento.

pos_r5.py - acabamento suave a 4x (SDF + Lanczos), tiras em grade <= 4096 px,
relevo em meia resolucao (1/2x) e empacotamento em atlas recortado (fluido_memoria.md).

Gera duas saidas organizadas em `rodada5/`:
  1. `tiras_grade/`: tiras em grade uniforme 256x256 (max 16 cols = 4096 px, ex: morte 20q = 10x2 = 2560x512),
     mais mapas de relevo `_n_256.png` (cheio) e `_n_meia_128.png` (1/2 resolucao);
  2. `atlas_recortado/`: cada animacao/direcao (e tambem um atlas unico consolidado do heroi) empacotada
     em caixas recortadas alinhadas a coordenadas pares (com 2 px de margem transparente por quadro)
     + mapa de relevo `_n_` na EXATA metade da resolucao (mesma UV normalizada no actor_sprite.gdshader!)
     + manifesto JSON com retangulos e deslocamentos `ox, oy` para o ActorSprite.
"""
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
                    forca_interna: float = 0.88, nitidez_1x: float = 0.65, so_escurece: bool = False,
                    curva_xy: float = 1.30, protege_ciano: float = 0.0,
                    cabeca_px=None, raio_cabeca_px: float = 34.0):
    """Retorna (rgba_256 uint8, normal_256 uint8 RGB, normal_128 uint8 RGB)."""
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
    # mecha ciano (só o ciano saturado e claro; o fio da espada também entra, o que não atrapalha)
    ciano_prot = 0.0
    if protege_ciano > 0.0 and cabeca_px is not None:
        # só perto da cabeça (a mecha); o fio ciano da espada continua com a tinta de sempre
        esc = toon.shape[1] / 256.0
        yy, xx = np.mgrid[0:toon.shape[0], 0:toon.shape[1]]
        perto = ((xx - cabeca_px[0] * esc) ** 2 + (yy - cabeca_px[1] * esc) ** 2) <= (raio_cabeca_px * esc) ** 2
        ciano_prot = protege_ciano * ndimage.maximum_filter(cyan_mask, size=3) * perto
    lin = srgb_lin(rgb) * ganho_luz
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

    # Remove pontinhos isolados minúsculos (ruído de malha decimada no casaco/cabelo) mantendo dobras contínuas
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

    # Rodada 3: tinta só no contorno externo do cabelo (remove fragmentos pretos de dentro do cabelo branco/ciano,
    # preservando rosto/olhos, contorno externo e linhas internas do restante do corpo).
    cabelo_prot = 0.0
    if cabeca_px is not None:
        esc = toon.shape[1] / 256.0
        yy_c, xx_c = np.mgrid[0:toon.shape[0], 0:toon.shape[1]]
        perto_c = ((xx_c - cabeca_px[0] * esc) ** 2 + (yy_c - cabeca_px[1] * esc) ** 2) <= (raio_cabeca_px * esc) ** 2
        # Cabelo = branco/azul-acinzentado frio (B >= R - 0.03, L* >= 42) ou ciano, nunca pele (R - B > 0.08) nem olhos
        eh_cab = perto_c & inside & (
            (cyan_mask > 0.20)
            | ((rgb[..., 2] >= rgb[..., 0] - 0.03) & (L_cur >= 42.0))
        )
        eh_pele = (rgb[..., 0] - rgb[..., 2]) > 0.08
        # Fecha pequenos furos de sombra entre mechas dentro do cabelo sem invadir pele/rosto
        eh_cab = ndimage.binary_dilation(eh_cab, iterations=4) & perto_c & inside & (~eh_pele)
        # Mantem protecao so longe da pele (preserva sobrancelhas/olhos e contorno do queixo)
        pele_dil = ndimage.binary_dilation(eh_pele & perto_c, iterations=5)
        eh_cab = eh_cab & (~pele_dil)
        cabelo_prot = ndimage.gaussian_filter(eh_cab.astype(np.float32), 1.0)

    linha_int = np.maximum(np.maximum(linha_z, linha_n), linha_m)
    linha_int = ndimage.maximum_filter(linha_int, size=3)
    linha_int = ndimage.gaussian_filter(linha_int, sigma=0.70) * inside.astype(np.float32)
    linha_int = np.clip(linha_int * forca_interna, 0.0, 0.90) * (1.0 - ciano_prot) * (1.0 - cabelo_prot)
    rgb = rgb * (1.0 - linha_int[..., None]) + TINTA * linha_int[..., None]

    # 3. Contorno externo suave por SDF em 4x (exato 2,0 px a 1x)
    d_out = ndimage.distance_transform_edt(~inside).astype(np.float32)
    d_in = ndimage.distance_transform_edt(inside).astype(np.float32)

    alpha_final = 1.0 - smoothstep(borda_fora_4x - 0.8, borda_fora_4x + 0.8, d_out)
    ink_in = 1.0 - smoothstep(borda_dentro_4x - 0.8, borda_dentro_4x + 0.8, d_in)
    ink_ring = np.where(inside, ink_in * (1.0 - ciano_prot), 1.0)

    rgb_comp = np.where(inside[..., None], rgb, TINTA)
    rgb_comp = rgb_comp * (1.0 - ink_ring[..., None]) + TINTA * ink_ring[..., None]

    # 4. Mapa de normais 4x: dilata normal mais proxima + fundo reto (128,128,255)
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

    if nitidez_1x > 0.0:
        miolo = ndimage.binary_erosion(al_r >= 0.98, iterations=1)
        blur = np.stack([ndimage.gaussian_filter(rgb_r[..., i], 0.85) for i in range(3)], -1)
        sharp = np.clip(rgb_r + nitidez_1x * (rgb_r - blur), 0.0, 1.0)
        if so_escurece:   # v6: a nitidez so aprofunda o escuro (nao cria realce acima do que ja estava: a luz maxima nao sobe)
            sharp = np.minimum(sharp, rgb_r)
        rgb_r = np.where(miolo[..., None], sharp, rgb_r)

    L_r = lstar(rgb_r)
    near_black = (al_r > 0.05) & (L_r < 14.0)
    if near_black.any():
        wb = smoothstep(14.0, 8.0, L_r)[..., None] * (al_r > 0.05)[..., None]
        rgb_r = rgb_r * (1.0 - wb) + TINTA * wb
    al_r = np.where(al_r < 0.015, 0.0, al_r)
    # Margem transparente de 2 px (arte_qc.py)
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

    return rgba_u8, _norm_em(256), _norm_em(128)


def recorta_quadro(rgba: np.ndarray, nor_full: np.ndarray, margem: int = 2):
    """Recorta o quadro na caixa justa + margem transparente, alinhada em coordenadas/tamanhos pares
    para que o mapa de normais em 1/2 resolucao tenha alinhamento pixel-perfeito (mesma UV)."""
    vis = rgba[..., 3] > 8
    h, w = rgba.shape[:2]
    if not vis.any():
        return rgba[:4, :4], nor_full[:2, :2], (0, 0, 4, 4)
    ys, xs = np.where(vis)
    x0 = max(0, int(xs.min()) - margem)
    y0 = max(0, int(ys.min()) - margem)
    x1 = min(w, int(xs.max()) + 1 + margem)
    y1 = min(h, int(ys.max()) + 1 + margem)
    # Alinha para pares (garante divisao exata por 2 na normal meia resolucao!)
    x0 = x0 & ~1
    y0 = y0 & ~1
    x1 = min(w, (x1 + 1) & ~1)
    y1 = min(h, (y1 + 1) & ~1)
    crop_c = rgba[y0:y1, x0:x1].copy()
    # Garante margem de 2 px limpa na caixa recortada (sem vazar alpha na borda)
    # Reduz o recorte de normal exatamente para metade (LANCZOS + renormaliza vetores!)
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


def empacota_prateleira(itens, max_w=2048, pad=4):
    """Empacotador deterministico de prateleiras (shelf packing) com alinhamento par (multiplo de 2)
    e limite estrito <= 4096 px. itens = lista de (chave, crop_c, crop_n_half, (ox, oy, cw, ch))."""
    # Ordena por altura decrescente para maximo aproveitamento de area
    ordem = sorted(range(len(itens)), key=lambda i: (-itens[i][3][3], -itens[i][3][2]))
    # Testa larguras candidatas (multiplas de 64) para minimizar area total (VRAM!)
    melhor = None
    for cand_w in (256, 384, 512, 640, 768, 896, 1024, 1280, 1536, 1792, 2048):
        if cand_w > max_w:
            continue
        x, y, row_h = pad, pad, 0
        pos = {}
        ok = True
        for idx in ordem:
            _, _, _, (_, _, cw, ch) = itens[idx]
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
        if tot_h > 4096:
            continue
        # Arredonda largura real usada para multiplo de 4 (alinhamento seguro)
        used_w = max(pos[i][0] + itens[i][3][2] + pad for i in pos)
        used_w = ((used_w + 3) // 4) * 4
        tot_h = ((tot_h + 3) // 4) * 4
        area = used_w * tot_h
        if melhor is None or area < melhor[0]:
            melhor = (area, used_w, tot_h, pos)
    _, W, H, pos = melhor
    atlas_c = np.zeros((H, W, 4), np.uint8)
    atlas_n = np.full((H // 2, W // 2, 3), np.array([128, 128, 255], np.uint8), np.uint8)
    rects = {}
    for idx, (chave, cc, cn, (ox, oy, cw, ch)) in enumerate(itens):
        px, py = pos[idx]
        atlas_c[py:py + ch, px:px + cw] = cc
        atlas_n[py // 2:(py + ch) // 2, px // 2:(px + cw) // 2] = cn
        rects[chave] = {"x": px, "y": py, "w": cw, "h": ch, "ox": ox, "oy": oy}
    return atlas_c, atlas_n, rects


def salva_grade(quadros, path, mode):
    """Salva tira uniforme em grade <= 4096 px (ate 16 colunas de 256 px; ex: 20q -> 10x2 = 2560x512)."""
    nq = len(quadros)
    th, tw = quadros[0].shape[:2]
    max_cols = 4096 // max(tw, 256)  # 16 para 256 px (mesma grade no relevo 128 px!)
    if nq <= max_cols:
        cols, rows = nq, 1
    else:
        rows = math.ceil(nq / max_cols)
        cols = math.ceil(nq / rows)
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


def webp_bytes(img: Image.Image, lossless=True, quality=90):
    b = io.BytesIO()
    img.save(b, "WEBP", lossless=lossless, quality=quality, method=6)
    return len(b.getvalue())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--render", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--dirs", default="se,ne")
    ap.add_argument("--anims", default="idle:12,corrida:10,ataque1:8,ataque2:8,ataque3:14,esquiva:6,morte:20")
    ap.add_argument("--curva-xy", type=float, default=1.30)
    ap.add_argument("--nitidez", type=float, default=0.65)
    ap.add_argument("--protege-ciano", type=float, default=0.0)
    ap.add_argument("--cabecas", default="", help="json {anim_dir_kk: [x, y]} (px do quadro de 256)")
    ap.add_argument("--nitidez-ne", type=float, default=-1.0, help="nitidez so na vista de costas (ne); -1 = igual a --nitidez")
    ap.add_argument("--so-escurece-ne", type=int, default=0, help="1 = na vista ne a nitidez so escurece (sem realce)")
    ap.add_argument("--piso-ne", type=float, default=26.0, help="piso de L so na vista de costas (ne); a frente fica em 26")
    args = ap.parse_args()
    cabecas = json.load(open(args.cabecas, encoding="utf-8")) if args.cabecas else {}

    grade_dir = os.path.join(args.saida, "tiras_grade")
    atlas_dir = os.path.join(args.saida, "atlas_recortado")
    os.makedirs(grade_dir, exist_ok=True)
    os.makedirs(atlas_dir, exist_ok=True)
    dirs = args.dirs.split(",")

    relatorio = {"tiras_grade": {}, "atlas_por_tira": {}, "atlas_unico": {}, "totais": {}}
    todos_itens_atlas = []
    tot_grade_png = tot_grade_webp = tot_grade_vram_cheio = tot_grade_vram_meia = 0
    tot_atlas_tira_png = tot_atlas_tira_webp = tot_atlas_tira_vram = 0

    for spec in args.anims.split(","):
        anim, nq_s = spec.split(":")
        nq = int(nq_s)
        for d in dirs:
            qs_c, qs_n256, qs_n128 = [], [], []
            itens_tira = []
            for k in range(nq):
                pref = os.path.join(args.render, f"{anim}_{d}_{k:02d}")
                c2, n256, n128 = processa_quadro(pref, curva_xy=args.curva_xy, nitidez_1x=(args.nitidez_ne if (d == "ne" and args.nitidez_ne >= 0) else args.nitidez), protege_ciano=args.protege_ciano, so_escurece=(d == "ne" and args.so_escurece_ne == 1),
                                                 cabeca_px=cabecas.get(f"{anim}_{d}_{k:02d}"), piso_l=(args.piso_ne if d == "ne" else 26.0))
                qs_c.append(c2)
                qs_n256.append(n256)
                qs_n128.append(n128)
                cc, cn_half, box = recorta_quadro(c2, n256, margem=2)
                itens_tira.append((k, cc, cn_half, box))
                todos_itens_atlas.append((f"{anim}_{d}_{k:02d}", cc, cn_half, box))

            # 1. Tira em grade uniforme <= 4096 px
            p_c = os.path.join(grade_dir, f"char_atirador_{anim}_{d}_256.png")
            p_n = os.path.join(grade_dir, f"char_atirador_{anim}_{d}_n_256.png")
            p_nm = os.path.join(grade_dir, f"char_atirador_{anim}_{d}_n_meia_128.png")
            cols, rows, gw, gh = salva_grade(qs_c, p_c, "RGBA")
            salva_grade(qs_n256, p_n, "RGB")
            salva_grade(qs_n128, p_nm, "RGB")

            sz_c = os.path.getsize(p_c)
            sz_n = os.path.getsize(p_n)
            sz_nm = os.path.getsize(p_nm)
            wb_c = webp_bytes(Image.open(p_c), True)
            wb_nm = webp_bytes(Image.open(p_nm), True)
            v_c = gw * gh * 4
            v_n_cheio = gw * gh * 4
            v_n_meia = (gw // 2) * (gh // 2) * 4

            tot_grade_png += sz_c + sz_nm
            tot_grade_webp += wb_c + wb_nm
            tot_grade_vram_cheio += v_c + v_n_cheio
            tot_grade_vram_meia += v_c + v_n_meia

            relatorio["tiras_grade"][f"{anim}_{d}"] = {
                "quadros": nq, "cols": cols, "rows": rows, "w": gw, "h": gh,
                "png_cor_kb": round(sz_c / 1024, 1), "png_n256_kb": round(sz_n / 1024, 1),
                "png_n128_kb": round(sz_nm / 1024, 1),
                "webp_cor_kb": round(wb_c / 1024, 1), "webp_n128_kb": round(wb_nm / 1024, 1),
                "vram_cheio_mb": round((v_c + v_n_cheio) / 1048576, 3),
                "vram_meia_mb": round((v_c + v_n_meia) / 1048576, 3),
            }

            # 2. Atlas recortado por animacao/direcao + relevo em meia resolucao
            ac, an, rects = empacota_prateleira(itens_tira, max_w=2048, pad=4)
            pa_c = os.path.join(atlas_dir, f"char_atirador_{anim}_{d}_atlas.png")
            pa_n = os.path.join(atlas_dir, f"char_atirador_{anim}_{d}_n_atlas.png")
            pa_j = os.path.join(atlas_dir, f"char_atirador_{anim}_{d}_atlas.json")
            im_ac = Image.fromarray(ac, "RGBA")
            im_an = Image.fromarray(an, "RGB")
            im_ac.save(pa_c, optimize=True)
            im_an.save(pa_n, optimize=True)
            aw, ah = im_ac.size
            manifest = {
                "schema": "trimmed_atlas_v1",
                "art": "atirador", "anim": anim, "dir": d,
                "frame_px": 256, "pivot_px": [128, 226],
                "size": [aw, ah], "normal_scale": 0.5,
                "frames": [rects[k] for k in range(nq)],
            }
            with open(pa_j, "w", encoding="utf-8") as fh:
                json.dump(manifest, fh, indent=1)

            asz_c = os.path.getsize(pa_c)
            asz_n = os.path.getsize(pa_n)
            awb_c = webp_bytes(im_ac, True)
            awb_n = webp_bytes(im_an, True)
            avram = aw * ah * 4 + (aw // 2) * (ah // 2) * 4
            tot_atlas_tira_png += asz_c + asz_n
            tot_atlas_tira_webp += awb_c + awb_n
            tot_atlas_tira_vram += avram

            relatorio["atlas_por_tira"][f"{anim}_{d}"] = {
                "quadros": nq, "w": aw, "h": ah, "nw": aw // 2, "nh": ah // 2,
                "png_cor_kb": round(asz_c / 1024, 1), "png_n_kb": round(asz_n / 1024, 1),
                "webp_cor_kb": round(awb_c / 1024, 1), "webp_n_kb": round(awb_n / 1024, 1),
                "vram_mb": round(avram / 1048576, 3),
            }
            print(f"POS_R5_OK {anim:8s} {d} nq={nq:2d} grade={gw}x{gh} ({cols}x{rows}) "
                  f"atlas={aw}x{ah} vram_atlas={avram/1048576:.2f}MB", flush=True)

    # 3. Atlas recortado UNICO do heroi (todas as 7 animacoes x 2 direcoes = 156 quadros numa textura!)
    uc, un, urects = empacota_prateleira(todos_itens_atlas, max_w=2048, pad=4)
    pu_c = os.path.join(atlas_dir, "char_atirador_atlas_unico.png")
    pu_n = os.path.join(atlas_dir, "char_atirador_atlas_unico_n.png")
    pu_j = os.path.join(atlas_dir, "char_atirador_atlas_unico.json")
    im_uc = Image.fromarray(uc, "RGBA")
    im_un = Image.fromarray(un, "RGB")
    im_uc.save(pu_c, optimize=True)
    im_un.save(pu_n, optimize=True)
    uw, uh = im_uc.size
    anims_dict = {}
    for spec in args.anims.split(","):
        anim, nq_s = spec.split(":")
        nq = int(nq_s)
        anims_dict[anim] = {}
        for d in dirs:
            anims_dict[anim][d] = [urects[f"{anim}_{d}_{k:02d}"] for k in range(nq)]
    with open(pu_j, "w", encoding="utf-8") as fh:
        json.dump({
            "schema": "trimmed_atlas_v1", "art": "atirador",
            "frame_px": 256, "pivot_px": [128, 226],
            "size": [uw, uh], "normal_scale": 0.5,
            "animations": anims_dict,
        }, fh, indent=1)

    usz_c, usz_n = os.path.getsize(pu_c), os.path.getsize(pu_n)
    uwb_c, uwb_n = webp_bytes(im_uc, True), webp_bytes(im_un, True)
    uwb_c_q90 = webp_bytes(im_uc, False, 90)
    uvram = uw * uh * 4 + (uw // 2) * (uh // 2) * 4

    relatorio["atlas_unico"] = {
        "w": uw, "h": uh, "nw": uw // 2, "nh": uh // 2,
        "png_cor_kb": round(usz_c / 1024, 1), "png_n_kb": round(usz_n / 1024, 1),
        "png_total_mb": round((usz_c + usz_n) / 1048576, 2),
        "webp_sem_perda_mb": round((uwb_c + uwb_n) / 1048576, 2),
        "webp_cor_q90_mais_n_sem_perda_mb": round((uwb_c_q90 + uwb_n) / 1048576, 2),
        "vram_mb": round(uvram / 1048576, 2),
    }
    relatorio["totais"] = {
        "quadros_cor_se_ne": len(todos_itens_atlas),
        "grade_cheio_vram_mb": round(tot_grade_vram_cheio / 1048576, 2),
        "grade_meia_png_mb": round(tot_grade_png / 1048576, 2),
        "grade_meia_webp_mb": round(tot_grade_webp / 1048576, 2),
        "grade_meia_vram_mb": round(tot_grade_vram_meia / 1048576, 2),
        "atlas_por_tira_png_mb": round(tot_atlas_tira_png / 1048576, 2),
        "atlas_por_tira_webp_mb": round(tot_atlas_tira_webp / 1048576, 2),
        "atlas_por_tira_vram_mb": round(tot_atlas_tira_vram / 1048576, 2),
        "atlas_unico_png_mb": round((usz_c + usz_n) / 1048576, 2),
        "atlas_unico_webp_mb": round((uwb_c + uwb_n) / 1048576, 2),
        "atlas_unico_vram_mb": round(uvram / 1048576, 2),
    }
    with open(os.path.join(args.saida, "peso_r5.json"), "w", encoding="utf-8") as fh:
        json.dump(relatorio, fh, ensure_ascii=False, indent=1)
    print("PESO_R5_TOTAIS:", json.dumps(relatorio["totais"], ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
