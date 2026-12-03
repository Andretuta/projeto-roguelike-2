# -*- coding: utf-8 -*-
"""retoca_textura_r3.py - retoque da textura 2048 do heroi v2 (rodada 3), SEM IA, por regiao 3D (rotulos.npz):
  Base: retoca_textura_r2.py (marfim do casaco, engrenagem do cinto, luvas marrons e cabelo branco puro mantidos).
  Novidade da rodada 3:
    1. Estende a mecha ciano pelo topo para tras e para o lado direito da cabeca (cx ate -0.086 no topo cz > 0.896,
       cy ate -0.048 so na coroa traseira cx < 0.012), buscando ~20% do cabelo visivel de costas e >= 28 px de ciano
       em TODOS os 88 quadros ne (inclusive ataque3 ne q6-q9 e morte ne q4-q19), SEM pintar a nuca (cz < 0.890 atras
       continua 100% branco) e mantendo 25-30% visto de frente.
    2. Costas do cabelo sem nenhum risco preto na textura (so branco limpo + sombra azul-acinzentada suave).

Uso: python -I retoca_textura_r3.py <tex_orig.png> <rotulos.npz> <tex_out.png>
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

tex_in, rot_npz, tex_out = sys.argv[1], sys.argv[2], sys.argv[3]

tex = np.asarray(Image.open(tex_in).convert("RGB")).astype(np.float32)
z = np.load(rot_npz)
g = lambda k: np.flipud(z[k]).astype(np.float32)
reg = np.flipud(z["reg"])
cx, cy, cz = g("cx"), g("cy"), g("cz")
R, G, B = tex[..., 0], tex[..., 1], tex[..., 2]
L = (0.299 * R + 0.587 * G + 0.114 * B) / 255.0


def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def blur(m, s):
    return ndimage.gaussian_filter(m.astype(np.float32), s)


skin = (R > 150) & (R > G + 25) & (G > B + 10) & (G > 90) & (B < 150)
skin_perto = ndimage.binary_dilation(skin, iterations=3)
head = (reg == 1)
caixa_rosto = head & (cx > 0.03) & (cz < 0.885) & (np.abs(cy) < 0.075)
out = tex.copy()

# ---------- 1. MECHA CIANO: 25-30% FRENTE + ~20% COSTAS (TOPO-TRAS + LADO DIREITO), ZERO NUCA ----------
cy_soft = ss(30, 65, B - R) * ss(0.20, 0.36, L) * (G > 90) * head

# (a) Mecha frontal esquerda (alvo 25-30% vista de frente, fiel a heroi_v2b_frente_gemini.png)
keep_front = ss(-0.022, -0.004, cx) * ss(0.018, 0.034, cy) * ss(0.836, 0.856, cz)
keep_topete = ss(-0.036, -0.014, cx) * ss(-0.008, 0.010, cy) * ss(0.932, 0.948, cz)

# (b) Extensao da rodada 3: faixa limpa pelo topo para tras e para o lado direito da cabeca (-Y),
#     sempre na metade traseira (cx < -0.014) para NAO vazar para o lado branco visto de frente,
#     alta no centro (cz > 0.944 -> nuca central 100% branca) e pegando a ponta do tufo lateral-direito alto
#     (cy < -0.056) para cravar ~20% de costas e >= 28 px em TODOS os 88 quadros ne (inclusive morte ne q14-q19)!
keep_coroa_tras = (
    ss(-0.052, -0.034, cx)
    * (1.0 - ss(-0.020, -0.004, cx))
    * ss(-0.056, -0.036, cy)
    * (1.0 - ss(-0.004, 0.016, cy))
    * ss(0.948, 0.960, cz)
)
# Tufo traseiro-direito alto (-Y, fora da nuca central |cy|<0.052) -> garante >= 28 px em morte ne q14-q19
keep_topo_dir = (
    ss(-0.114, -0.090, cx)
    * (1.0 - ss(-0.008, 0.010, cx))
    * (1.0 - ss(-0.058, -0.042, cy))
    * ss(0.886, 0.904, cz)
)

mecha_zona = blur(
    np.maximum(np.maximum(keep_front, keep_topete), np.maximum(keep_coroa_tras, keep_topo_dir)),
    1.5,
) * head * (~skin_perto) * (~caixa_rosto)

# Onde havia ciano original FORA da mecha (nuca/costas baixas): vira branco-prateado limpo
w_rem = np.clip(cy_soft * (1.0 - mecha_zona), 0.0, 1.0)
w_rem = np.maximum(w_rem, ndimage.maximum_filter(w_rem, size=3) * cy_soft)
t_br = np.clip((L - 0.22) / 0.52, 0.0, 1.0) ** 0.75
sombra_br = np.array([150, 162, 190], np.float32)
luz_br = np.array([234, 240, 250], np.float32)
branco = sombra_br[None, None] * (1.0 - t_br[..., None]) + luz_br[None, None] * t_br[..., None]
out = out * (1.0 - w_rem[..., None]) + branco * w_rem[..., None]

# Pinta/reforca a mecha ciano na zona alvo (sobre cabelo claro, preservando volume)
cabelo_claro = ss(0.24, 0.40, L)
w_paint_cy = np.clip(mecha_zona * cabelo_claro, 0.0, 1.0)
ciano_vivo = np.array([62, 224, 236], np.float32)
ciano_somb = np.array([34, 170, 196], np.float32)
t_cy = np.clip((L - 0.26) / 0.48, 0.0, 1.0)
cor_cy = ciano_somb[None, None] * (1.0 - t_cy[..., None]) + ciano_vivo[None, None] * t_cy[..., None]
out = out * (1.0 - 0.90 * w_paint_cy[..., None]) + cor_cy * (0.90 * w_paint_cy[..., None])
n_cian_rem = int((w_rem > 0.5).sum())
n_cian_keep = int((w_paint_cy > 0.5).sum())

# ---------- 2. COSTAS DO CABELO 100% LIMPAS (ZERO TINTA/RISCO PRETO NA TEXTURA) ----------
L2 = (0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]) / 255.0
escuro = head & (L2 < 0.48) & (~skin_perto) & (~caixa_rosto)
atras = escuro & ((cx < 0.025) | (np.abs(cy) > 0.062))
frente = head & (L2 < 0.28) & (~skin_perto) & (~caixa_rosto) & (~atras)

claro = head & (L2 >= 0.52) & (~skin_perto)
idx = ndimage.distance_transform_edt(~claro, return_distances=False, return_indices=True)
vizinho = out[idx[0], idx[1]]

massa = ndimage.binary_opening(atras & (L2 < 0.30), structure=np.ones((3, 3)), iterations=2)
sombra_nuca = np.array([186, 196, 218], np.float32)  # sombra azul-acinzentada bem suave (sem riscos pretos)

out[atras] = 0.80 * vizinho[atras] + 0.20 * sombra_nuca
k_m = np.clip(L2 / 0.32, 0.45, 1.0)[..., None]
out[massa] = sombra_nuca * (0.88 + 0.12 * k_m[massa])
out[frente] = np.array([72, 82, 108], np.float32)
n_pret = int(atras.sum())

# ---------- 3. CASACO MARFIM (IDENTICO A R2) ----------
R3, G3, B3 = out[..., 0], out[..., 1], out[..., 2]
L3 = (0.299 * R3 + 0.587 * G3 + 0.114 * B3) / 255.0
pele_corpo = (R3 > 145) & ((R3 - G3) > 22) & ((G3 - B3) > 12) & (B3 < 155)
coat_raw = (reg > 1) & (reg != 2) & (~pele_corpo) & (R3 > 145) & (G3 > 135) & (B3 > 105) & ((R3 - B3) < 62) & ((B3 - R3) < 18)
costas_lisas = (reg > 1) & (cx < -0.025) & (cz > 0.57) & (cz < 0.74) & (np.abs(cy) < 0.105)
mancha_costas = costas_lisas & (L3 < 0.35)
if mancha_costas.any():
    idx_c = ndimage.distance_transform_edt(~coat_raw, return_distances=False, return_indices=True)
    out[mancha_costas] = out[idx_c[0], idx_c[1]][mancha_costas]
    coat_raw = coat_raw | mancha_costas

w_coat = np.clip(blur(coat_raw, 1.0), 0.0, 1.0) * (reg > 1) * (reg != 2)
fator_marfim = np.array([0.898, 0.865, 0.928], np.float32)
coat_adj = out * fator_marfim[None, None, :]
out = out * (1.0 - w_coat[..., None]) + coat_adj * w_coat[..., None]
n_coat = int(coat_raw.sum())

# ---------- 4. ENGRENAGEM DOURADA DO CINTO (IDENTICA A R2) ----------
R4, G4, B4 = out[..., 0], out[..., 1], out[..., 2]
L4 = (0.299 * R4 + 0.587 * G4 + 0.114 * B4) / 255.0
zona_fivela = (reg > 1) & (cx > 0.074) & (np.abs(cy) < 0.036) & (cz > 0.494) & (cz < 0.556)
ouro_fivela = zona_fivela & (~coat_raw) & (R4 > 105) & (G4 > 75) & (B4 < 118) & ((R4 - B4) > 35)
w_ouro = np.clip(blur(ouro_fivela, 0.6), 0.0, 1.0) * zona_fivela * (~coat_raw)
ouro_alvo = np.array([232.0, 166.0, 40.0], np.float32)
rel_l = np.clip(L4 / 0.54, 0.65, 1.15)[..., None]
out = out * (1.0 - w_ouro[..., None]) + np.clip(ouro_alvo * rel_l, 0, 255) * w_ouro[..., None]
n_ouro = int(ouro_fivela.sum())

# ---------- 5. LUVAS MARRONS (IDENTICAS A R2) ----------
Lg = (0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]) / 255.0
mao = (reg == 2)
roxo = mao & (out[..., 2] > out[..., 0] * 1.08) & (Lg < 0.32) & (out[..., 0] < 105)
w_g = np.clip(blur(roxo, 0.8) * 1.2, 0.0, 1.0) * mao
marrom = np.array([107, 79, 62], np.float32)
esc = np.clip(Lg / 0.19, 0.45, 1.55)[..., None]
novo_g = marrom[None, None] * esc
out = out * (1.0 - w_g[..., None]) + novo_g * w_g[..., None]
n_luva = int(roxo.sum())

out = np.clip(out, 0, 255).astype(np.uint8)
Image.fromarray(out, "RGB").save(tex_out, optimize=True)
print(
    "RETOCA_R3_OK",
    "ciano_rem=", n_cian_rem,
    "ciano_keep=", n_cian_keep,
    "traco_tras=", n_pret,
    "casaco=", n_coat,
    "ouro_cinto=", n_ouro,
    "luva=", n_luva,
)
