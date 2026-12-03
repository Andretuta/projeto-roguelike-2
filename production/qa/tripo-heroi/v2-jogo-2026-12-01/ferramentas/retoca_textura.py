# -*- coding: utf-8 -*-
"""retoca_textura.py - retoque da textura 2048 do heroi v2 SEM IA, por regiao 3D (rotulos_textura.py):
  1. cabelo branco; o ciano fica so na mecha da frente (esquerda do heroi, a frente da coroa);
  2. traco preto grosso do cabelo de tras/lados vira fino (tinta #0B0C16) e as massas pretas viram sombra azul-acinzentada;
  3. luvas: o roxo escuro de tras vira o marrom da frente (mesma luminancia relativa).
Uso: python -I retoca_textura.py <tex_in.png> <rotulos.npz> <tex_out.png> [--mecha-x 0.0] [--mecha-y 0.0]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

a = [x for x in sys.argv[1:] if not x.startswith("--")]
opt = {}
for i, x in enumerate(sys.argv[1:]):
    if x.startswith("--"): opt[x[2:]] = float(sys.argv[1:][i + 1])
MX = opt.get("mecha-x", 0.0); MY = opt.get("mecha-y", 0.0)
TINTA = np.array([11, 12, 22], np.float32)

tex = np.asarray(Image.open(a[0]).convert("RGB")).astype(np.float32)
z = np.load(a[1])
g = lambda k: np.flipud(z[k]).astype(np.float32)
reg = np.flipud(z["reg"]); cx, cy, cz = g("cx"), g("cy"), g("cz")
R, G, B = tex[..., 0], tex[..., 1], tex[..., 2]
L = (0.299 * R + 0.587 * G + 0.114 * B) / 255.0


def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)


def blur(m, s):
    return ndimage.gaussian_filter(m.astype(np.float32), s)


skin = (R > 150) & (R > G + 25) & (G > B + 10) & (G > 90) & (B < 150)
skin_perto = ndimage.binary_dilation(skin, iterations=3)
head = reg == 1
caixa_rosto = head & (cx > 0.03) & (cz < 0.885) & (np.abs(cy) < 0.075)
out = tex.copy()

# ---------- 1. ciano so na mecha da frente ----------
cy_soft = ss(35, 70, B - R) * ss(0.22, 0.38, L) * (G > 95)
cy_soft = cy_soft * head
keep = ss(MX - 0.004, MX + 0.016, cx) * ss(MY - 0.004, MY + 0.016, cy)
keep = blur(keep, 1.5) * head
w = np.clip(cy_soft * (1 - keep), 0, 1)
w = np.maximum(w, ndimage.maximum_filter(w, size=3) * cy_soft)  # nao deixa franja ciano na borda
t = np.clip((L - 0.22) / 0.52, 0, 1) ** 0.75
sombra = np.array([108, 122, 152], np.float32); luz = np.array([230, 237, 249], np.float32)
branco = sombra[None, None] * (1 - t[..., None]) + luz[None, None] * t[..., None]
out = out * (1 - w[..., None]) + branco * w[..., None]
n_cian = int((w > 0.5).sum())

# ---------- 2. traco preto do cabelo ----------
L2 = (0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]) / 255.0
escuro = head & (L2 < 0.30) & ~skin_perto & ~caixa_rosto
atras = escuro & ((cx < 0.015) | (np.abs(cy) > 0.06))   # tras e lados
frente = escuro & ~atras
# massa preta grande = abertura do escuro (tira o que e fino)
massa = ndimage.binary_opening(atras, structure=np.ones((3, 3)), iterations=3)
fino = atras & ~massa
# o fino mantem so um nucleo de 1-2 texels
nucleo = ndimage.binary_erosion(fino, iterations=1) | (fino & ~ndimage.binary_erosion(fino, iterations=1) & False)
fino_fino = ndimage.binary_erosion(fino, iterations=1)
# onde estava preto e nao fica tinta nem sombra: puxa a cor clara mais proxima
claro = ~(L2 < 0.30) & head
idx = ndimage.distance_transform_edt(~claro, return_distances=False, return_indices=True)
vizinho = out[idx[0], idx[1]]
sombra_azul = np.array([84, 98, 132], np.float32)
# massas: sombra azul-acinzentada com o relevo da luminancia original
k = np.clip(L2 / 0.30, 0.35, 1.0)[..., None]
cor_massa = sombra_azul * (0.7 + 0.3 * k)
out_antes = out.copy()
out[atras] = vizinho[atras]               # tudo que era traco de tras: fundo claro
out[massa] = cor_massa[massa]             # massas pretas: sombra azul
out[fino_fino] = TINTA                    # fios finos: tinta do jogo
# frente: so troca o preto pela tinta do jogo (sem engrossar nem afinar)
out[frente] = TINTA
# suaviza a borda (so no cabelo)
borda = ndimage.binary_dilation(atras | frente, iterations=1) & ~(atras | frente) & head & ~skin_perto
m_bl = blur(out, 0.0)
n_pret = int(atras.sum())

# ---------- 3. luvas: roxo escuro vira o marrom da frente ----------
Lg = (0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]) / 255.0
mao = (reg == 2)
roxo = mao & (out[..., 2] > out[..., 0] * 1.08) & (Lg < 0.32) & (out[..., 0] < 105)
w_g = np.clip(blur(roxo, 0.8) * 1.2, 0, 1) * mao
marrom = np.array([107, 79, 62], np.float32)
esc = np.clip(Lg / 0.19, 0.45, 1.55)[..., None]
novo_g = marrom[None, None] * esc
out = out * (1 - w_g[..., None]) + novo_g * w_g[..., None]
n_luva = int(roxo.sum())

out = np.clip(out, 0, 255).astype(np.uint8)
Image.fromarray(out, "RGB").save(a[2], optimize=True)
print("RETOCA_OK ciano_trocado", n_cian, "traco_tras", n_pret, "luva_texels", n_luva)
