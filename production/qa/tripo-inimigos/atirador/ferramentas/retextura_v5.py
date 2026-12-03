# -*- coding: utf-8 -*-
"""retextura_v5.py - rodada de cor do Atirador (04/12 pedida em 01/12/2026): ferro #4A4F5C/#3A3E4A com luz #6B7285 so na borda de cima (~15%), latao #8A6A2A (luz #A8803A, sombra #6B4A1E) em aro/mostrador da cabeca, ombreiras, cotovelos, joelhos, cinto com 2 fivelas e botas; mediana de L da frente ~30 e das costas ~27.
Base: retextura_v2.py (rodada do Diretor de Arte, 01/12/2026): textura do Atirador.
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
F_BASE, F_LUZ = hexc(kv.get("f_base", "#4A4F5C")), hexc(kv.get("f_luz", "#6B7285"))
F_SOMBRA = hexc(kv.get("f_sombra", "#3A3E4A"))
BR_D, BR, BR_L = hexc("#6B4A1E"), hexc("#8A6A2A"), hexc("#A8803A")
LUZ_DE = float(kv.get("luz_de", "0.975"))   # a luz so entra de tf2 acima desse corte (0 = como antes; 0.8 = so nas bordas)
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
GANHO = float(kv.get("ganho", "0.62"))
LUZ_SEM = kv.get("luz_sem_ganho", "1") == "1"
LUZ_B = float(kv.get("luz_back_de", "0.975"))
LUZ_G = float(kv.get("luz_g", "0.80"))      # ganho que a luz (tom alto) recebe: 1 = #6B7285 inteiro
g_c = GANHO + (LUZ_G - GANHO) * np.clip((f - LUZ_B) / (1.0 - LUZ_B), 0, 1) if LUZ_SEM else GANHO + 0 * f
ferro_c = FERRO[None, None, :] * f[..., None] * g_c[..., None]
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
# v6: vincos do casaco e das pernas nas costas (abaixo das ombreiras): linhas de tinta que dao detalhe interno sem clarear nada (nitidez sem subir a luz)
CB = float(kv.get("crease_back_deg", "999"))
n_lb = 0
if CB < 180:
    cosb = np.cos(np.radians(CB))
    edges_b = {}
    for ti in range(len(pos)):
        if cen[ti, 0] > -0.005 or mao[ti] > 0.5 or not (float(kv.get("crease_back_z0", "0.10")) < cen[ti, 2] <= 0.70):
            continue
        for a, b in ((0, 1), (1, 2), (2, 0)):
            ka, kb = key(pos[ti, a]), key(pos[ti, b])
            edges_b.setdefault((ka, kb) if ka < kb else (kb, ka), []).append((ti, a, b))
    LB = int(kv.get("linha_b_texels", "11"))
    for e, lst in edges_b.items():
        if len(lst) != 2 or float(np.dot(nrm[lst[0][0]], nrm[lst[1][0]])) > cosb:
            continue
        for (ti, a, b) in lst:
            pa = (uvs[ti, a, 0] * Wd, (1 - uvs[ti, a, 1]) * H)
            pb = (uvs[ti, b, 0] * Wd, (1 - uvs[ti, b, 1]) * H)
            dr.line([pa, pb], fill=tuple(int(c) for c in TINTA), width=LB)
        n_lb += 1
lin = np.asarray(im_res).astype(np.float32)
res = np.where(alvo[..., None], lin, res)   # a tinta so vale onde o texel e so-de-costas (a frente nao muda)

# ===================== FRENTE =====================
frente_so = m_front & ~m_besta & ~alvo
fq = np.percentile(lum[frente_so & ~quente], 90)
tf = np.clip(lum_s / max(fq, 1e-3), 0, 1)
tom_f = np.where(tf < 0.22, 0.0, np.where(tf < 0.55, 0.5, 1.0))
tf2 = tom_f * 0.70 + tf * 0.30
FG = float(kv.get("f_ganho", "0.55"))
FGL = float(kv.get("luz_g", "0.80")) if kv.get("luz_sem_ganho", "1") == "1" else FG
_sb, _bb = F_SOMBRA * FG, F_BASE * FG        # sombra e base levam o ganho; a luz (#6B7285) fica como pedida
ferro_f = np.where((tf2 < 0.35)[..., None], _sb + (_bb - _sb) * (tf2 / 0.35)[..., None],
                   _bb + (F_LUZ * FGL - _bb) * np.clip((tf2 - max(0.35, LUZ_DE)) / (1.0 - max(0.35, LUZ_DE)), 0, 1)[..., None])
lift = frente_so & ~quente
res[lift] = ferro_f[lift]
LCAP = np.array([0xA8, 0x80, 0x3A], np.float32)
q = frente_so & quente
res[q] = np.minimum(res[q], LCAP[None, :])

# linhas de tinta (v5): vincos fortes do casaco, do tronco e dos membros na FRENTE; dao detalhe interno (nitidez) sem clarear o miolo
CF = float(kv.get("crease_front_deg", "30"))
if CF < 180:
    im_f = Image.fromarray(np.clip(res, 0, 255).astype(np.uint8))
    drf = ImageDraw.Draw(im_f)
    cosf = np.cos(np.radians(CF))
    edges_f = {}
    for ti in range(len(pos)):
        if cen[ti, 0] < 0.0 or mao[ti] > 0.5 or not (0.10 < cen[ti, 2] < 0.86):
            continue
        for a, b in ((0, 1), (1, 2), (2, 0)):
            ka, kb = key(pos[ti, a]), key(pos[ti, b])
            edges_f.setdefault((ka, kb) if ka < kb else (kb, ka), []).append((ti, a, b))
    n_lf = 0
    LF = int(kv.get("linha_f_texels", "11"))
    for e, lst in edges_f.items():
        if len(lst) != 2:
            continue
        if float(np.dot(nrm[lst[0][0]], nrm[lst[1][0]])) > cosf:
            continue
        for (ti, a, b) in lst:
            pa = (uvs[ti, a, 0] * Wd, (1 - uvs[ti, a, 1]) * H)
            pb = (uvs[ti, b, 0] * Wd, (1 - uvs[ti, b, 1]) * H)
            drf.line([pa, pb], fill=tuple(int(c) for c in TINTA), width=LF)
        n_lf += 1
    lin_f = np.asarray(im_f).astype(np.float32)
    res = np.where((frente_so & ~quente)[..., None], lin_f, res)
else:
    n_lf = 0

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

# ===================== LATAO POR POSICAO 3D (v5) =====================
nb = np.where(mao <= 0.5)[0]
Pall, m_all = rasteriza(nb, np.concatenate([pos[nb], wsh[nb][..., None]], axis=2))
PX, PY, PZ, PW = Pall[..., 0], Pall[..., 1], Pall[..., 2], Pall[..., 3]
ay = np.abs(PY)
def esfera(cx, cy, cz, rr):
    return np.sqrt((PX - cx) ** 2 + (PY - cy) ** 2 + (PZ - cz) ** 2) < rr
ombro = (PW > float(kv.get("w_ombro", "0.55"))) & (PZ > float(kv.get("z_ombro", "0.80"))) & (ay > 0.06)
cot = esfera(-0.045, 0.10, 0.68, float(kv.get("r_cot", "0.030"))) | esfera(-0.06, -0.13, 0.68, float(kv.get("r_cot", "0.030")))
joe = esfera(-0.035, 0.05, 0.43, float(kv.get("r_joe", "0.036"))) | esfera(-0.035, -0.05, 0.43, float(kv.get("r_joe", "0.036")))
ZC5 = float(kv.get("z_cinto", 0.628))
cinto5 = np.abs(PZ - ZC5) < float(kv.get("h_cinto", "0.008"))
bota = (PZ < float(kv.get("z_bico", "0.04"))) & (PX > 0.01)
cano = np.zeros_like(bota)
cabeca5 = (PZ > float(kv.get("z_cab", "0.862")))
REGS = kv.get('regs', 'ombro,cot,joe,cinto,bota').split(',')
sel5 = np.zeros_like(m_all)
for nome_, msk_ in (('ombro', ombro), ('cot', cot), ('joe', joe), ('cinto', cinto5), ('bota', bota), ('cab', cabeca5)):
    if nome_ in REGS:
        sel5 |= msk_
latao5 = m_all & ~face & sel5
ink = (np.abs(res - TINTA[None, None, :]).sum(-1) < 30) | marcas
latao5 &= ~ink
# 2 fivelas (escuras) no cinto, frente e costas
fiv5 = np.zeros_like(latao5)
for sgn in (-1, 1):
    fiv5 |= m_all & (np.abs(PY - sgn * 0.045) < 0.0105) & (np.abs(PZ - ZC5) < 0.0125)
tb = np.clip(lum_s / max(np.percentile(lum[latao5], 90) if latao5.any() else 0.4, 1e-3), 0, 1)
cor5 = np.where((tb < 0.30)[..., None], BR_D, np.where((tb < 0.90)[..., None], BR, BR_L)) * 1.0
# latao so onde o pedido manda: o que era latao no resto do corpo (casaco, peito, punhos, barras) vira ferro; besta e mostrador ficam
sat_r = (res.max(-1) - res.min(-1)) / 255.0
quente_r = (res[..., 0] > res[..., 2] + 14) & (sat_r > 0.1)
permit = latao5 | dial | (dil(m_besta, 2) if kv.get('besta_latao', '1') == '1' else np.zeros_like(m_all)) | (alvo & (cinto | fenda | fivela | aro | parafusos | fiv))
if kv.get("sem_latao_extra", "1") == "1":
    des = quente_r & m_all & ~permit
    res = np.where((des & alvo)[..., None], ferro_c, res)
    res = np.where((des & ~alvo)[..., None], ferro_f, res)
    n_des = int(des.sum())
else:
    n_des = 0
if kv.get("besta_ferro", "1") == "1":
    # besta: o latao dela vira ferro escuro (so para medir / opcao), mantendo a luz da textura
    bq = m_besta & quente_r & ~m_all
    tb_ = np.clip(lum_s / max(np.percentile(lum[bq], 90) if bq.any() else 0.4, 1e-3), 0, 1)
    ferro_b = F_SOMBRA[None, None, :] + (F_BASE - F_SOMBRA)[None, None, :] * tb_[..., None]
    if kv.get("besta_modo", "pos") == "pos":
        # v6: latao da besta so nas pontas do arco e no fuste/gatilho (por posicao 3D); o resto vira ferro escuro
        Pbes, m_bes_pos = rasteriza(besta, pos[besta])
        axb = np.array([0.657, -0.129, -0.743]); axb /= np.linalg.norm(axb)
        cb = pos[besta].reshape(-1, 3).mean(0)
        dd_ = Pbes - cb
        sb = dd_ @ axb
        pb_ = np.linalg.norm(dd_ - sb[..., None] * axb, axis=-1)
        pontas = m_bes_pos & (pb_ > float(kv.get("arco_ponta_perp", "0.088")))
        fuste = m_bes_pos & (sb > float(kv.get("fuste_s0", "-0.03"))) & (sb < float(kv.get("fuste_s1", "0.07"))) & (pb_ < float(kv.get("fuste_perp", "0.034")))
        keep_b = bq & (pontas | fuste)
        res = np.where(keep_b[..., None], np.minimum(res, LCAP[None, None, :]), res)
        res = np.where((bq & ~keep_b)[..., None], ferro_b * FG, res)
        bq = np.zeros_like(bq)
    keepq = float(kv.get("besta_latao_q", "0.30")) if kv.get("besta_modo", "pos") != "pos" else 0.0      # fracao do latao da besta que fica (as partes mais claras da textura)
    if keepq > 0 and bq.any():
        thr = np.percentile(lum_s[bq], 100 * (1 - keepq))
        bq_f = bq & (lum_s < thr)
        bq_k = bq & (lum_s >= thr)
        res = np.where(bq_k[..., None], np.minimum(res, LCAP[None, None, :]), res)
        bq = bq_f
    res = np.where(bq[..., None], ferro_b * FG, res)
res = np.where(latao5[..., None], cor5, res)
res = np.where((fiv5 & latao5)[..., None], BR_D[None, None, :] * 0.9, res)
resto = m_all & ~alvo & ~m_front & ~m_besta & ~dial
# v6: flancos (|nx| pequeno, nem frente nem costas): na vista de costas (ne) viram ~metade do corpo e estavam na textura original, escuros (L ~10). Levam o mesmo ferro das costas, com peso que cai para 0 em nx=+0,2 (a frente nao muda)
RG = float(kv.get("resto_g", "0"))
if RG > 0:
    Nx_, _m = rasteriza(nb, np.repeat(nrm[nb][:, None, 0:1], 3, axis=1))
    wr = np.clip((float(kv.get("resto_nx1", "0.20")) - Nx_[..., 0]) / (float(kv.get("resto_nx1", "0.20")) - float(kv.get("resto_nx0", "-0.20"))), 0, 1)
    sat_q = (res.max(-1) - res.min(-1)) / 255.0
    q_now = (res[..., 0] > res[..., 2] + 14) & (sat_q > 0.1)
    m_r = resto & ~latao5 & ~q_now & ~ink
    alvo_r = np.clip(wr * RG, 0, 1)[..., None]
    lift_r = ferro_c * float(kv.get("resto_esc", "1.0"))
    res = np.where(m_r[..., None], res * (1 - alvo_r) + np.maximum(res, lift_r) * alvo_r, res)
Lr_ = L_(res)
Image.fromarray(np.clip(res, 0, 255).astype(np.uint8)).save(saida)
rel = {"resto_texels": int(resto.sum()), "resto_L_mediana": float(np.median(Lr_[resto])) if resto.any() else None, "resto_L_p25_p75": [float(np.percentile(Lr_[resto], 25)), float(np.percentile(Lr_[resto], 75))] if resto.any() else None, "front_so_L_mediana": float(np.median(Lr_[frente_so])), "alvo_L_p25_p50_p75": [float(np.percentile(Lr_[alvo], q)) for q in (25, 50, 75)],
"texels_costas": int(alvo.sum()), "L_mediana_costas_depois": float(np.median(L_(res[alvo]))),
       "L_mediana_frente_ferro_depois": float(np.median(L_(res[lift]))),
       "arestas_de_tinta_ombreira": n_lin, "texels_dobras": int(dobras.sum()), "texels_mostrador": int(dial.sum()), "texels_latao_v5": int(latao5.sum()), "arestas_tinta_frente": n_lf, "texels_latao_extra_virou_ferro": n_des, "params": kv}
print(json.dumps(rel))
if rel_path:
    json.dump(rel, open(rel_path, "w"), indent=1)
