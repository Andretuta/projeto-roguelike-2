# -*- coding: utf-8 -*-
"""teto_cor_toon.py - teto de luz dos render4x do Atirador (pedido do Diretor de Arte, 01/12/2026):
 - latao (pixel quente) no maximo #A8803A (L* ~58): brilho de latao dourado e proibido em inimigo;
 - qualquer outro pixel no maximo #B9B2A0 (L* ~73).
Compressao suave em CIELAB (joelho), sem mexer em alfa nem em matiz: o que passa do joelho e espremido ate o teto.
python -I teto_cor_toon.py <pasta_render4x> [teto_latao=58] [teto_geral=72] [padrao=*_toon.png]  (sobrescreve *_toon.png; o original vai para <pasta>/antes_do_teto/)"""
import glob, os, shutil, sys, json
import numpy as np
from PIL import Image

pasta = sys.argv[1]
TL = float(sys.argv[2]) if len(sys.argv) > 2 else 58.0
TG = float(sys.argv[3]) if len(sys.argv) > 3 else 72.0
PADRAO = sys.argv[4] if len(sys.argv) > 4 else "*_toon.png"
M = np.array([[0.4124564, 0.3575761, 0.1804375], [0.2126729, 0.7151522, 0.0721750], [0.0193339, 0.1191920, 0.9503041]])
W = np.array([0.95047, 1.0, 1.08883])
MI = np.linalg.inv(M)


def tolab(rgb):
    lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    xyz = lin @ M.T / W
    f = np.where(xyz > 216 / 24389, np.cbrt(xyz), (24389 / 27 * xyz + 16) / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def fromlab(lab):
    fy = (lab[..., 0] + 16) / 116
    f = np.stack([fy + lab[..., 1] / 500, fy, fy - lab[..., 2] / 200], -1)
    xyz = np.where(f ** 3 > 216 / 24389, f ** 3, (116 * f - 16) / (24389 / 27)) * W
    lin = np.clip(xyz @ MI.T, 0, 1)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)


def comprime(L, teto, joelho, alto):
    return np.where(L > joelho, joelho + (L - joelho) * (teto - joelho) / max(alto - joelho, 1e-6), L)


bk = os.path.join(pasta, "antes_do_teto")
os.makedirs(bk, exist_ok=True)
stat = {"arquivos": 0, "pixels_acima_geral_antes": 0, "pixels_acima_latao_antes": 0, "pixels": 0}
for fp in sorted(glob.glob(os.path.join(pasta, PADRAO))):
    if "_n_" in os.path.basename(fp) or os.path.basename(fp).endswith("_n.png") or "_n_meia" in fp:
        continue
    dst = os.path.join(bk, os.path.basename(fp))
    if not os.path.exists(dst):
        shutil.copy2(fp, dst)
    im = np.asarray(Image.open(dst).convert("RGBA")).astype(np.float64)
    a = im[..., 3] > 8
    rgb = im[..., :3] / 255.0
    lab = tolab(rgb)
    L = lab[..., 0]
    quente = (rgb[..., 0] > rgb[..., 2] + 0.07) & (lab[..., 1] > 3) & (lab[..., 2] > 14)
    alto_q = max(float(L[a & quente].max()) if (a & quente).any() else TL, TL + 1)
    alto_g = max(float(L[a & ~quente].max()) if (a & ~quente).any() else TG, TG + 1)
    Ln = np.where(quente, comprime(L, TL, TL - 8.0, alto_q), comprime(L, TG, TG - 10.0, alto_g))
    k = np.where(L > 1e-6, Ln / np.maximum(L, 1e-6), 1.0)
    lab2 = lab.copy()
    lab2[..., 0] = Ln
    lab2[..., 1] *= np.where(Ln < L, k, 1.0)
    lab2[..., 2] *= np.where(Ln < L, k, 1.0)
    out = (np.clip(fromlab(lab2), 0, 1) * 255 + 0.5).astype(np.uint8)
    out = np.concatenate([out, im[..., 3:].astype(np.uint8)], -1)
    out[~a] = im[~a].astype(np.uint8)
    Image.fromarray(out, "RGBA").save(fp)
    stat["arquivos"] += 1
    stat["pixels"] += int(a.sum())
    stat["pixels_acima_geral_antes"] += int((a & ~quente & (L > TG)).sum())
    stat["pixels_acima_latao_antes"] += int((a & quente & (L > TL)).sum())
print("TETO_TOON_OK", json.dumps(stat))
