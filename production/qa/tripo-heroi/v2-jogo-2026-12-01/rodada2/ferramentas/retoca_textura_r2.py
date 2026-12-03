# -*- coding: utf-8 -*-
"""retoca_textura_r2.py - retoque da textura 2048 do heroi v2 (rodada 2), SEM IA, por regiao 3D (rotulos.npz):
  1. Mecha ciano grande do lado esquerdo da franja ate o topo (~25-30% visto de frente, alvo heroi_v2b_frente_gemini.png),
     sem ciano espalhado pela nuca (alvo heroi_v2b_costas_gemini.png: de costas so aparece o topo da mecha da frente);
  2. Costas do cabelo limpas: sem riscos pretos grossos (branco com sombra azul-acinzentada suave e fios finos azul-escuros);
  3. Casaco ajustado do creme amarelado para o marfim do heroi oficial, mantendo os 3 tons de sombreamento;
  4. Engrenagem dourada do cinto realcada para ler nitida a 1x no tamanho do jogo;
  5. Luvas de tras igualadas ao marrom da frente; costas do casaco limpas de pontos pretos soltos.

Uso: python -I retoca_textura_r2.py <tex_orig.png> <rotulos.npz> <tex_out.png>
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

tex_in, rot_npz, tex_out = sys.argv[1], sys.argv[2], sys.argv[3]
TINTA = np.array([11, 12, 22], np.float32)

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

# ---------- 1. MECHA CIANO GRANDE NA FRENTE/TOPO-ESQUERDA (~25-30%), ZERO CIANO NA NUCA ----------
cy_soft = ss(30, 65, B - R) * ss(0.20, 0.36, L) * (G > 90) * head
# Regiao da mecha alvo (heroi_v2b_frente_gemini.png, ~25-30% visto de frente):
#   - lado esquerdo da franja/lateral (cy > 0.014, cx > -0.024, cz > 0.835)
#   - topete no alto do lado esquerdo (cy > -0.008, cx > -0.036, cz > 0.922)
# Nuca (cx < -0.036, ou cx < -0.024 abaixo de cz=0.922) fica 100% branca (heroi_v2b_costas_gemini.png)
keep_front = ss(-0.024, -0.006, cx) * ss(0.014, 0.030, cy) * ss(0.832, 0.852, cz)
keep_topete = ss(-0.038, -0.016, cx) * ss(-0.012, 0.008, cy) * ss(0.920, 0.940, cz)
mecha_zona = blur(np.maximum(keep_front, keep_topete), 1.5) * head * (~skin_perto) * (~caixa_rosto)

# Onde havia ciano original FORA da mecha (nuca/costas): vira branco-prateado limpo
w_rem = np.clip(cy_soft * (1.0 - mecha_zona), 0.0, 1.0)
w_rem = np.maximum(w_rem, ndimage.maximum_filter(w_rem, size=3) * cy_soft)
t_br = np.clip((L - 0.22) / 0.52, 0.0, 1.0) ** 0.75
sombra_br = np.array([150, 162, 190], np.float32)
luz_br = np.array([234, 240, 250], np.float32)
branco = sombra_br[None, None] * (1.0 - t_br[..., None]) + luz_br[None, None] * t_br[..., None]
out = out * (1.0 - w_rem[..., None]) + branco * w_rem[..., None]

# Pinta/reforca a mecha ciano na zona alvo (sobre cabelo claro, preservando volume e fios)
cabelo_claro = ss(0.28, 0.44, L)
w_paint_cy = np.clip(mecha_zona * cabelo_claro, 0.0, 1.0)
ciano_vivo = np.array([62, 224, 236], np.float32)
ciano_somb = np.array([34, 170, 196], np.float32)
t_cy = np.clip((L - 0.28) / 0.48, 0.0, 1.0)
cor_cy = ciano_somb[None, None] * (1.0 - t_cy[..., None]) + ciano_vivo[None, None] * t_cy[..., None]
out = out * (1.0 - 0.88 * w_paint_cy[..., None]) + cor_cy * (0.88 * w_paint_cy[..., None])
n_cian_rem = int((w_rem > 0.5).sum())
n_cian_keep = int((w_paint_cy > 0.5).sum())

# ---------- 2. COSTAS DO CABELO LIMPAS (SEM RISCOS PRETOS GROSSOS) ----------
L2 = (0.299 * out[..., 0] + 0.587 * out[..., 1] + 0.114 * out[..., 2]) / 255.0
escuro = head & (L2 < 0.42) & (~skin_perto) & (~caixa_rosto)
atras = escuro & ((cx < 0.022) | (np.abs(cy) > 0.065))  # tras e laterais do cabelo
frente = head & (L2 < 0.28) & (~skin_perto) & (~caixa_rosto) & (~atras)

# Nas costas/laterais do cabelo: puxa vizinho claro e deixa apenas sombra azul-acinzentada bem suave
# (como heroi_v2b_costas_gemini.png: cabelo branco com sombra suave na nuca e sem riscao preto!)
claro = head & (L2 >= 0.46) & (~skin_perto)
idx = ndimage.distance_transform_edt(~claro, return_distances=False, return_indices=True)
vizinho = out[idx[0], idx[1]]

# Sombras suaves na nuca (vales largos) e fio fino azul-escuro suave (nunca preto #0B0C16!)
massa = ndimage.binary_opening(atras & (L2 < 0.30), structure=np.ones((3, 3)), iterations=2)
fino = (atras & (L2 < 0.24)) & (~massa)
nucleo_fino = ndimage.binary_erosion(fino, iterations=1)

sombra_nuca = np.array([172, 184, 210], np.float32)     # sombra azulada leve do desenho de costas
fio_azul = np.array([116, 130, 162], np.float32)        # fio fino azul-escuro suave (nao dispara riscao no pos_e3)

# Primeiro substitui tudo que era escuro atras pela cor clara vizinha suavizada
out[atras] = 0.72 * vizinho[atras] + 0.28 * sombra_nuca
# Onde havia massa escura (vales das mechas/nuca): sombra azulada suave
k_m = np.clip(L2 / 0.32, 0.35, 1.0)[..., None]
out[massa] = sombra_nuca * (0.85 + 0.15 * k_m[massa])
# Fio fino no nucleo das divisoes de mecha (suave, sem virar risco grosso a 1x)
out[nucleo_fino] = fio_azul
# Na frente: troca preto puro por azul-tinta suave nos fios de cabelo da franja
out[frente] = np.array([58, 66, 92], np.float32)
n_pret = int(atras.sum())

# ---------- 3. CASACO: CREME AMARELADO -> MARFIM DO OFICIAL (MANTENDO 3 TONS) ----------
# Mascara de tecido do casaco (regiao fora cabeca/maos, claro e neutro-quente, excluindo pele/cinto/calca/botas)
R3, G3, B3 = out[..., 0], out[..., 1], out[..., 2]
L3 = (0.299 * R3 + 0.587 * G3 + 0.114 * B3) / 255.0
# Exclui cinto (cz 0.48..0.57 perto da cintura onde e marrom/dourado) e pele dos antebracos (R-G > 24 e G-B > 12)
pele_corpo = (R3 > 145) & ((R3 - G3) > 22) & ((G3 - B3) > 12) & (B3 < 155)
coat_raw = (reg > 1) & (reg != 2) & (~pele_corpo) & (R3 > 145) & (G3 > 135) & (B3 > 105) & ((R3 - B3) < 62) & ((B3 - R3) < 18)
# Limpa tambem eventuais 5 texels pretos soltos no meio das costas lisas do casaco
costas_lisas = (reg > 1) & (cx < -0.025) & (cz > 0.57) & (cz < 0.74) & (np.abs(cy) < 0.105)
mancha_costas = costas_lisas & (L3 < 0.35)
if mancha_costas.any():
    idx_c = ndimage.distance_transform_edt(~coat_raw, return_distances=False, return_indices=True)
    out[mancha_costas] = out[idx_c[0], idx_c[1]][mancha_costas]
    coat_raw = coat_raw | mancha_costas

w_coat = np.clip(blur(coat_raw, 1.0), 0.0, 1.0) * (reg > 1) * (reg != 2)
# Fator por canal calibrado na sonda_tex1 para cravar no marfim do oficial (mean ~ 229, 202, 181; R-B ~ 48, G-B ~ 21)
fator_marfim = np.array([0.898, 0.865, 0.928], np.float32)
coat_adj = out * fator_marfim[None, None, :]
out = out * (1.0 - w_coat[..., None]) + coat_adj * w_coat[..., None]
n_coat = int(coat_raw.sum())

# ---------- 4. ENGRENAGEM DOURADA DO CINTO (MAIS VIVA PARA LER A 1X, SEM VAZAR NO CASACO) ----------
R4, G4, B4 = out[..., 0], out[..., 1], out[..., 2]
L4 = (0.299 * R4 + 0.587 * G4 + 0.114 * B4) / 255.0
zona_fivela = (reg > 1) & (cx > 0.074) & (np.abs(cy) < 0.036) & (cz > 0.494) & (cz < 0.556)
# Exclui explicitamente o casaco claro (B4 < 118 e nao coat_raw)
ouro_fivela = zona_fivela & (~coat_raw) & (R4 > 105) & (G4 > 75) & (B4 < 118) & ((R4 - B4) > 35)
w_ouro = np.clip(blur(ouro_fivela, 0.6), 0.0, 1.0) * zona_fivela * (~coat_raw)
# Alvo: ouro vibrante igual ao oficial [211, 139, 50] no render
ouro_alvo = np.array([232.0, 166.0, 40.0], np.float32)
rel_l = np.clip(L4 / 0.54, 0.65, 1.15)[..., None]
out = out * (1.0 - w_ouro[..., None]) + np.clip(ouro_alvo * rel_l, 0, 255) * w_ouro[..., None]
n_ouro = int(ouro_fivela.sum())

# ---------- 5. LUVAS: ROXO ESCURO DE TRAS -> MARROM DA FRENTE ----------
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
    "RETOCA_R2_OK",
    "ciano_rem=", n_cian_rem,
    "ciano_keep=", n_cian_keep,
    "traco_tras=", n_pret,
    "casaco=", n_coat,
    "ouro_cinto=", n_ouro,
    "luva=", n_luva,
)
