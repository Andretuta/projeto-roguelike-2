# -*- coding: utf-8 -*-
"""retextura_v2.py - rodada do Diretor de Arte (01/12/2026): textura do Atirador.
python -I retextura_v2.py <pasta_tex2 (textura_original.png + tris_uv.npz do extrai_uv2.py)> <saida.png> [relatorio.json] [k=v ...]
Tudo por POSICAO 3D (metros; 1 px de sprite = 7,4 mm), sem desenho novo:
 COSTAS (ne): ferro #4A4F5C em 3 tons de borda dura (0,62/0,82/1,00), ombreiras separadas por linha de tinta #0B0C16 de 1 px
   (arestas da malha onde o peso de ombro cruza 0,5), cinto de latao #8A6A2A com 2 fivelas #6B4A1E, costura central de tinta ao lado da de latao,
   aro de latao em volta da cabeca por tras com 3 parafusos, pontos escuros (L 12-14) nas dobras do casaco.
 FRENTE (se): ferro mais claro (base #5A6070, luz #6B7285; sombra #4A4F5C), latao das juntas mantido (teto #A8803A); mostrador na cabeca:
   aro #8A6A2A, fundo marfim envelhecido acinzentado (<= #B9B2A0), 12 marcas de tinta, 2 ponteiros curtos apagados."""
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

pasta, saida = sys.argv[1], sys.argv[2]
rel_path = sys.argv[3] if len(sys.argv) > 3 and "=" not in sys.argv[3] else ""
kv = dict(a.split("=", 1) for a in sys.argv[3:] if "=" in a)
T = np.load(os.path.join(pasta, "tris_uv.npz"))
uvs, nrm, pos, mao, cen, vid, wsh = T["uvs"], T["nrm"], T["pos"], T["mao"], T["cen"], T["vid"], T["wsh"]
tex = np.asarray(Image.open(os.path.join(pasta, "textura_original.png")).convert("RGB")).astype(np.float32)
H, Wd = tex.shape[:2]


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


FERRO, LATAO, LATAO_SOMBRA, TINTA = hexc("#4A4F5C"), hexc("#8A6A2A"), hexc("#6B4A1E"), hexc("#0B0C16")
F_BASE, F_LUZ = hexc(kv.get("f_base", "#5A6070")), hexc(kv.get("f_luz", "#6B7285"))
F_SOMBRA = hexc(kv.get("f_sombra", "#4A4F5C"))
LUZ_DE = float(kv.get("luz_de", "0.0"))   # a luz so entra de tf2 acima desse corte (0 = como antes; 0.8 = so nas bordas)
MARFIM = hexc(kv.get("marfim", "#AEA793"))


def rasteriza(sel_idx, valor_por_tri):
    k = valor_por_tri.shape[2]
    out = np.zeros((H, Wd, k), np.float32)
    m = np.zeros((H, Wd), bool)
    for ii, ti in enumerate(sel_idx):
        uv = uvs[ti]
        px = uv[:, 0] * Wd
        py = (1 - uv[:, 1]) * H
        x0, x1 = max(int(np.floor(px.min())), 0), min(int(np.ceil(px.max())), Wd - 1)
        y0, y1 = max(int(np.floor(py.min())), 0), min(int(np.ceil(py.max())), H - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
        if abs(d) < 1e-9:
            continue
        a = ((py[1] - py[2]) * (gx - px[2]) + (px[2] - px[1]) * (gy - py[2])) / d
        b = ((py[2] - py[0]) * (gx - px[2]) + (px[0] - px[2]) * (gy - py[2])) / d
        c = 1 - a - b
        ins = (a >= -0.02) & (b >= -0.02) & (c >= -0.02)
        if not ins.any():
            continue
        v = a[..., None] * valor_por_tri[ii, 0] + b[..., None] * valor_por_tri[ii, 1] + c[..., None] * valor_por_tri[ii, 2]
        sub = out[y0:y1 + 1, x0:x1 + 1]
        sm = m[y0:y1 + 1, x0:x1 + 1]
        sub[ins] = v[ins]
        sm |= ins
    return out, m


def dil(m, r=1):
    return np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * r + 1))) > 0


def L_(rgb):
    c = np.where(rgb / 255 <= 0.04045, rgb / 255 / 12.92, ((rgb / 255 + 0.055) / 1.055) ** 2.4)
    y = 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)


besta = np.where(mao > 0.5)[0]
costas = np.where((nrm[:, 0] < -0.2) & (mao <= 0.5))[0]
frente = np.where(nrm[:, 0] > 0.2)[0]
_, m_front = rasteriza(frente, np.zeros((len(frente), 3, 1), np.float32))
Pb, m_back = rasteriza(costas, pos[costas])
_, m_besta = rasteriza(besta, np.zeros((len(besta), 3, 1), np.float32))
so_costas = m_back & ~m_front & ~m_besta
alvo = dil(so_costas, 1) & ~m_front & ~m_besta
lum = (0.2126 * tex[..., 0] + 0.7152 * tex[..., 1] + 0.0722 * tex[..., 2]) / 255.0
sat = (tex.max(-1) - tex.min(-1)) / 255.0
quente = (tex[..., 0] > tex[..., 2] + 14) & (sat > 0.1)
lum_s = np.asarray(Image.fromarray(np.clip(lum * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255.0
res = tex.copy()
PISO = float(kv.get("piso_frente", "0.05"))
if PISO > 0:
    res = PISO * 255.0 + (1 - PISO) * res
base_piso = res.copy()

# ===================== COSTAS =====================
q70 = np.percentile(lum[alvo & ~quente], 85)
t = np.clip(lum_s / max(q70, 1e-3), 0, 1)
T3 = [float(x) for x in kv.get("tons", "0.62,0.82,1.0").split(",")]
tom = np.where(t < 0.28, T3[0], np.where(t < 0.62, T3[1], T3[2]))
suave = float(kv.get("suave", 0.35))
f = tom * (1 - suave) + (0.5 + 0.5 * t) * suave
GANHO = float(kv.get("ganho", "1.0"))
ferro_c = FERRO[None, None, :] * f[..., None] * GANHO
latao_l = np.clip(lum_s / max(np.percentile(lum[alvo & quente], 90) if (alvo & quente).any() else 0.4, 1e-3), 0, 1)
latao_c = LATAO[None, None, :] * (0.55 + 0.45 * latao_l[..., None])
novo = np.where(quente[..., None], latao_c, ferro_c)
X, Y, Z = Pb[..., 0], Pb[..., 1], Pb[..., 2]
Zc = float(kv.get("z_cinto", 0.628))
cinto = alvo & (np.abs(Z - Zc) < 0.007)
fenda = alvo & (np.abs(Y) < 0.0035) & (Z > 0.22) & (Z < Zc - 0.02)
fivela = alvo & (np.hypot(Y, Z - (Zc + 0.045)) < 0.022) & (np.hypot(Y, Z - (Zc + 0.045)) > 0.011)
fivela_c = alvo & (np.hypot(Y, Z - (Zc + 0.045)) < 0.011)
barra = alvo & (np.abs(Z - float(kv.get("z_barra", "0.20"))) < 0.006) & (np.abs(Y) < 0.07)
det = cinto | fenda | fivela | barra
ouro = LATAO[None, None, :] * (0.8 + 0.2 * np.clip(lum_s[..., None] / 0.2, 0, 1))
novo = np.where(det[..., None], ouro, novo)
novo = np.where(fivela_c[..., None], FERRO[None, None, :] * 0.5, novo)
# pontos escuros nas dobras do casaco (L 12 a 14)
casaco = alvo & (Z > 0.22) & (Z < Zc - 0.015) & ~quente & ~det
dobras = casaco & (t < float(kv.get("dobra", "0.16")))
ESCURO = hexc(kv.get("escuro", "#22252E"))
novo = np.where(dobras[..., None], ESCURO[None, None, :], novo)
# 2 fivelas pequenas (#6B4A1E) sobre o cinto, a +-4,5 cm do centro
fiv = np.zeros_like(alvo)
for sgn in (-1, 1):
    fiv |= alvo & (np.abs(Y - sgn * 0.045) < 0.0105) & (np.abs(Z - Zc) < 0.0125)
novo = np.where(fiv[..., None], LATAO_SOMBRA[None, None, :], novo)
# costura central de tinta (1 px = 7 mm) ao lado da de latao
costura = alvo & (np.abs(Y - 0.0065) < 0.0035) & (Z > 0.22) & (Z < Zc - 0.02)
novo = np.where(costura[..., None], TINTA[None, None, :], novo)
# aro de latao por tras da cabeca + 3 parafusos
cab = alvo & (Z > 0.84)
Zaro = float(kv.get("z_aro", "0.905"))
aro = cab & (np.abs(Z - Zaro) < 0.0065)
novo = np.where(aro[..., None], LATAO[None, None, :], novo)
parafusos = np.zeros_like(alvo)
for yy in (-0.04, 0.0, 0.04):
    parafusos |= cab & (np.hypot(Y - yy, Z - Zaro) < 0.0055)
novo = np.where(parafusos[..., None], LATAO_SOMBRA[None, None, :], novo)
res[alvo] = novo[alvo]

# linhas de tinta das ombreiras (arestas onde o peso de ombro cruza 0,5), so nas costas; 1 px de sprite = 7,4 mm ~ 14 texels
im_res = Image.fromarray(np.clip(res, 0, 255).astype(np.uint8))
dr = ImageDraw.Draw(im_res)
LIN = int(kv.get("linha_texels", "13"))
# vincos (angulo entre triangulos vizinhos > crease_deg) na regiao das ombreiras, so nas costas
CREASE = float(kv.get("crease_deg", "40"))
key = lambda p: tuple(np.round(p * 1e4).astype(np.int64))
edges = {}
for ti in range(len(pos)):
    if cen[ti, 0] > -0.005 or mao[ti] > 0.5 or not (0.70 < cen[ti, 2] < 0.87):
        continue
    for a, b in ((0, 1), (1, 2), (2, 0)):
        ka, kb = key(pos[ti, a]), key(pos[ti, b])
        edges.setdefault((ka, kb) if ka < kb else (kb, ka), []).append((ti, a, b))
n_lin = 0
cosc = np.cos(np.radians(CREASE))
for e, lst in edges.items():
    if len(lst) != 2:
        continue
    t1, t2 = lst[0][0], lst[1][0]
    if float(np.dot(nrm[t1], nrm[t2])) > cosc:
        continue
    ym = abs(float(cen[t1, 1]))
    if not (0.035 < ym < 0.15):
        continue
    for (ti, a, b) in lst:
        pa = (uvs[ti, a, 0] * Wd, (1 - uvs[ti, a, 1]) * H)
        pb = (uvs[ti, b, 0] * Wd, (1 - uvs[ti, b, 1]) * H)
        dr.line([pa, pb], fill=tuple(int(c) for c in TINTA), width=LIN)
    n_lin += 1
lin = np.asarray(im_res).astype(np.float32)
res = np.where(alvo[..., None], lin, res)   # a tinta so vale onde o texel e so-de-costas (a frente nao muda)

# ===================== FRENTE =====================
frente_so = m_front & ~m_besta & ~alvo
fq = np.percentile(lum[frente_so & ~quente], 90)
tf = np.clip(lum_s / max(fq, 1e-3), 0, 1)
tom_f = np.where(tf < 0.22, 0.0, np.where(tf < 0.55, 0.5, 1.0))
tf2 = tom_f * 0.70 + tf * 0.30
ferro_f = np.where((tf2 < 0.35)[..., None], F_SOMBRA + (F_BASE - F_SOMBRA) * (tf2 / 0.35)[..., None],
                   F_BASE + (F_LUZ - F_BASE) * np.clip((tf2 - max(0.35, LUZ_DE)) / (1.0 - max(0.35, LUZ_DE)), 0, 1)[..., None])
FG = float(kv.get("f_ganho", "1.0"))
lift = frente_so & ~quente
res[lift] = ferro_f[lift] * FG
LCAP = np.array([0xA8, 0x80, 0x3A], np.float32)
q = frente_so & quente
res[q] = np.minimum(res[q], LCAP[None, :])

# mostrador (cabeca, frente-direita): centro e raio em metros
cab_tri = np.where((cen[:, 2] > 0.84) & (nrm[:, 0] > 0.3) & (cen[:, 0] > 0.03))[0]
Pc, m_cab = rasteriza(cab_tri, pos[cab_tri])
CY, CZ, R = float(kv.get("d_y", "-0.008")), float(kv.get("d_z", "0.915")), float(kv.get("d_r", "0.047"))
U, V = Pc[..., 1] - CY, Pc[..., 2] - CZ
r = np.hypot(U, V) / R
ang = np.arctan2(U, V)  # 0 = 12 h (cima), cresce para +Y (esquerda do boneco)
dial = m_cab & (r < 1.0) & ~alvo
rim = dial & (r > 0.80)
face = dial & (r <= 0.80)
cor = res.copy()
cor[face] = MARFIM
cor[rim] = LATAO
ang_t = (ang % (2 * np.pi)) / (2 * np.pi) * 12
marcas = face & (r > 0.56) & (r < 0.76) & (np.abs(ang_t - np.round(ang_t)) * (2 * np.pi * 0.66 * R / 12) < 0.0034)
cor[marcas] = TINTA


def ponteiro(angulo, comp, larg):
    ux, vx = np.sin(angulo), np.cos(angulo)
    along = U * ux + V * vx
    perp = np.abs(U * vx - V * ux)
    return face & (along > -0.004) & (along < comp * R) & (perp < larg)


APAG = hexc(kv.get("ponteiro", "#5E5A4E"))
h_ = ponteiro(np.radians(-60), 0.52, 0.0036) | ponteiro(np.radians(60), 0.74, 0.0030)
cor[h_] = APAG
cor[face & (r < 0.09)] = LATAO_SOMBRA
res = np.where(dial[..., None], cor, res)
Image.fromarray(np.clip(res, 0, 255).astype(np.uint8)).save(saida)
rel = {"texels_costas": int(alvo.sum()), "L_mediana_costas_depois": float(np.median(L_(res[alvo]))),
       "L_mediana_frente_ferro_depois": float(np.median(L_(res[lift]))),
       "arestas_de_tinta_ombreira": n_lin, "texels_dobras": int(dobras.sum()), "texels_mostrador": int(dial.sum()), "params": kv}
print(json.dumps(rel))
if rel_path:
    json.dump(rel, open(rel_path, "w"), indent=1)
