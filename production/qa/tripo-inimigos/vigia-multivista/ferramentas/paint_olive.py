# -*- coding: utf-8 -*-
"""paint_olive.py (rodada de textura 04/12: latao amarelo -> oliva #8A6A2A, realce so #A8803A, nada acima de #B8862F; ferro pela regra #4A4F5C/#3A3E4A/#6B7285; opcao ferro_caixa=1: caixa da cabeca em ferro escuro). Base: paint.py - recolore a textura do Vigia (multivista v1) por posicao 3D dos triangulos.
Entrada: mesh_new.npz (de geom.py) + tex_orig.png.  Saida: tex_new.png + medidas_cor.json"""
import json, sys, os
FERRO_CAIXA = os.environ.get('FERRO_CAIXA', '0') == '1'
SAIDA_TEX = os.environ.get('SAIDA_TEX', 'tex_olive.png')
SAIDA_MED = os.environ.get('SAIDA_MED', 'medidas_cor_olive.json')
import numpy as np
from PIL import Image
from lib import *
from raster import raster_faces

d = np.load("mesh_new.npz")
V = d["V"].astype(np.float64); F = d["F"]; UV = d["UV"].astype(np.float64)
tex = np.array(Image.open("tex_orig.png").convert("RGB")).astype(np.float64) / 255.0
H, W, _ = tex.shape
out = tex.copy()
med = {}

IRON_D = hexrgb("3A3E4A"); IRON = hexrgb("4A4F5C"); IRON_L = hexrgb("6B7285")
BR_S = hexrgb("5A431F"); BR = hexrgb("8A6A2A"); BR_L = hexrgb("B8862F"); BR_F = hexrgb("A8803A"); BR_D = hexrgb("6B4A1E")

def hsv(c):
    mx = c.max(-1); mn = c.min(-1); S = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    hh = np.zeros_like(mx); dd = mx - mn; m = dd > 1e-6
    rm = m & (mx == r); gm = m & (mx == g) & ~rm; bm = m & ~rm & ~gm
    hh[rm] = ((g - b)[rm] / dd[rm]) % 6; hh[gm] = (b - r)[gm] / dd[gm] + 2; hh[bm] = (r - g)[bm] / dd[bm] + 4
    return hh * 60.0, S, mx

def ramp(t, stops):
    """t em 0..1, stops lista de cores (N,3) igualmente espacadas"""
    stops = np.array(stops); n = len(stops) - 1
    t = np.clip(t, 0, 1) * n
    i = np.minimum(t.astype(int), n - 1); f = (t - i)[..., None]
    return stops[i] * (1 - f) + stops[i + 1] * f

# ---------------------------------------------------------- normais e grupos de faces
Pf = V[F]; nrm = np.cross(Pf[:, 1] - Pf[:, 0], Pf[:, 2] - Pf[:, 0]); nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
head = d["head"]; loft = d["loft"]
fh = np.nonzero(head[F].all(1))[0]
c = V[head]
Rh = (c[:, 1].max() - c[:, 1].min()) / 2
zc = c[:, 2].max() - Rh
print("cabeca: raio %.4f centro z %.4f" % (Rh, zc))

# ---------------------------------------------------------- 1. latao global: <= #B8862F, hue/sat de #8A6A2A
Lt, at, bt = rgb2lab(out)
h, S, Vv = hsv(out)
brass = np.clip((S - 0.28) / 0.12, 0, 1) * ((h > 20) & (h < 62)) * np.clip((Vv - 0.12) / 0.10, 0, 1)
# luminancia -> rampa de latao (L 20 -> sombra, 46.8 -> #8A6A2A, 59.4 -> #B8862F)
tL = np.interp(Lt, [18, 32, 46.8, 59.4, 68], [0.0, 0.25, 0.5, 0.75, 1.0])
newbr = ramp(tL, [BR_D * 0.82, BR_D, BR, BR, BR_F])   # oliva: base #8A6A2A, realce #A8803A so no topo; #B8862F nao e mais usado
out = out * (1 - brass[..., None]) + newbr * brass[..., None]
med["latao_pixels_remapeados"] = int((brass > 0.5).sum())

# ---------------------------------------------------------- 2. mostrador: creme -> #AEA793 (teto)
fd = fh[(nrm[fh, 0] > 0.6)]
m, pos, fid = raster_faces(fd, F, UV, V)
m_dial_frente = m.copy()
ys, xs = np.nonzero(m)
px = out[ys, xs]
Lp, ap, bp = rgb2lab(px)
hp, Sp, Vp = hsv(px)
cream = (Lp > 52) & (Sp < 0.32)
if cream.sum():
    ref = np.median(Lp[cream]); med["mostrador_L_antes"] = float(ref)
    tgt = hexrgb("AEA793")
    Ltgt = rgb2lab(tgt)[0]
    k = (tgt[None, :] * (Lp[cream] / ref)[:, None] * (0.97 + 0.03))
    k = np.minimum(k, hexrgb("B1AA97"))
    px2 = px.copy(); px2[cream] = np.clip(k, 0, 1)
    out[ys, xs] = px2
    med["mostrador_pixels"] = int(cream.sum())

# ---------------------------------------------------------- 3. lado do tambor da cabeca: caixa de latao ligada ao aro (some a "alca" de ferro)
fs = fh[np.abs(nrm[fh, 0]) < 0.45]
m, pos, fid = raster_faces(fs, F, UV, V)
ys, xs = np.nonzero(m)
px = out[ys, xs]; Lp = rgb2lab(px)[0]
p = pos[ys, xs]
dy = p[:, 1]; dz = p[:, 2] - zc
rad = np.hypot(dy, dz) + 1e-9
up = np.clip(dz / rad, -1, 1)
# posicao ao longo da profundidade (x): frente = aro, tras = chapa de ferro
xf = V[head][:, 0].max(); xb = V[head][(V[head][:, 2] > zc - 0.05)][:, 0].min()
tx = np.clip((p[:, 0] - xb) / max(xf - xb, 1e-6), 0, 1)      # 1 = frente
ink = np.clip((16 - Lp) / 10.0, 0, 1)                         # tinta do desenho
lit = np.clip((up - 0.2) / 0.6, 0, 1)                         # luz em cima
latao = ramp(0.28 + 0.34 * (1 - np.abs(up)) * 0 + 0.22 * lit + 0.18 * np.clip((p[:, 0] - xb) / max(xf - xb, 1e-6), 0, 1), [BR_D, BR, BR, BR_F])
latao = np.where(((tx < 0.22))[:, None], ramp(0.15 + 0.2 * lit, [BR_D, BR_D, BR])[:, :] if False else IRON * (0.82 + 0.2 * lit[:, None]), latao)   # borda de tras em ferro
latao = np.where((tx > 0.88)[:, None], BR_D * (0.9 + 0.3 * lit[:, None]), latao)      # filete escuro na quina da frente
new = latao * (1 - 0.65 * ink[:, None]) + hexrgb("2B2E38") * (0.65 * ink[:, None])
if FERRO_CAIXA:
    caixa_fe = IRON * (0.78 + 0.45 * lit[:, None])
    caixa_fe = np.where((tx > 0.88)[:, None], IRON_D, caixa_fe)
    new = caixa_fe * (1 - 0.65 * ink[:, None]) + hexrgb("2B2E38") * (0.65 * ink[:, None])
out[ys, xs] = new
med["lado_cabeca_pixels"] = int(m.sum())

# aro frontal chanfrado: borda de fora clara (#A8803A), de dentro escura (#6B4A1E)
fr = fh[(nrm[fh, 0] > 0.6)]
m, pos, fid = raster_faces(fr, F, UV, V)
ys, xs = np.nonzero(m)
p = pos[ys, xs]; px = out[ys, xs]
rho_ = np.hypot(p[:, 1], p[:, 2] - zc)
Lp = rgb2lab(px)[0]; hp, Sp, Vp = hsv(px)
isb = (Sp > 0.38) & (Lp > 25) & (rho_ > 0.100)
t_out = np.clip((rho_ - 0.112) / 0.012, 0, 1)
t_in = np.clip((0.108 - rho_) / 0.008, 0, 1)
col = px.copy()
col[isb] = px[isb] * (1 - 0.7 * t_out[isb, None]) + BR_F * (0.7 * t_out[isb, None])
col[isb] = col[isb] * (1 - 0.6 * t_in[isb, None]) + BR_D * (0.6 * t_in[isb, None])
out[ys, xs] = col

# ---------------------------------------------------------- 4. costas da cabeca: disco de ferro + 6 rebites de latao
fb = fh[(nrm[fh, 0] < -0.6)]
m, pos, fid = raster_faces(fb, F, UV, V)
ys, xs = np.nonzero(m)
px = out[ys, xs]; p = pos[ys, xs]
Lp = rgb2lab(px)[0]
dy = p[:, 1]; dz = p[:, 2] - zc
rho = np.hypot(dy, dz)
# preto liso -> ferro #4A4F5C (so o que ficou abaixo de L 22 dentro do disco)
dark = (Lp < 24) & (rho < Rh * 0.80)
px2 = px.copy()
tt = np.clip((Lp[dark] - 5) / 20.0, 0, 1)
px2[dark] = ramp(0.45 + 0.55 * tt, [IRON_D, IRON, IRON])
# rebites: 6 em volta, raio 0.060, diametro 0.015
rr = 0.058; rv = 0.0055
ang0 = np.radians(30)
for k in range(6):
    a = ang0 + k * np.pi / 3
    cy, cz = rr * np.cos(a), rr * np.sin(a)
    q = np.hypot(dy - cy, dz - cz)
    ins = q < rv
    ring = (q >= rv) & (q < rv * 1.45)
    tl = np.clip(0.5 + 0.5 * (-(dy - cy) * 0.6 + (dz - cz) * 0.8) / rv, 0, 1)
    px2[ins] = ramp(tl[ins], [BR_D, BR, BR, BR_F])
    px2[ring] = hexrgb("2B2E38")
out[ys, xs] = px2
med["rebites_costas_cabeca"] = 6

# ---------------------------------------------------------- 5. pescoco entre coluna e disco (laco esticado) -> ferro
fl = np.nonzero(loft[F].any(1) & ~(head[F].all(1)) & (Pf[:, :, 2].min(1) > 0.262))[0]
m, pos, fid = raster_faces(fl, F, UV, V)
ys, xs = np.nonzero(m)
px = out[ys, xs]; Lp = rgb2lab(px)[0]
tt = np.clip((Lp - 10) / 30.0, 0, 1)
new = ramp(0.2 + 0.7 * tt, [IRON_D, IRON, IRON_L * 0.9])
out[ys, xs] = np.maximum(new, hexrgb("2B2E38"))
med["pescoco_pixels"] = int(m.sum())

# ---------------------------------------------------------- 6. laminas: ferro #4A4F5C com luz #6B7285
fbld = np.nonzero(d["bl"][F].all(1) & (Pf[:, :, 2].max(1) < -0.17))[0]
m, pos, fid = raster_faces(fbld, F, UV, V)
ys, xs = np.nonzero(m)
px = out[ys, xs]
Lp = rgb2lab(px)[0]; hp, Sp, Vp = hsv(px)
warm = (Sp > 0.28) & (Lp > 22)
# luz #6B7285 nas arestas (latao antigo) e nas faces claras; miolo ferro; entalhe escuro (nunca preto puro)
tt = np.clip((Lp - 12) / 38.0, 0, 1)
newiron = ramp(0.15 + 0.6 * tt, [hexrgb("33373F"), IRON, IRON_L])
newiron = np.where(warm[:, None], IRON_L * 0.97, newiron)
out[ys, xs] = newiron
med["laminas_faces"] = int(len(fbld)); med["laminas_pixels"] = int(m.sum())

# ---------------------------------------------------------- 7. peso do pendulo: latao #8A6A2A + filete #A8803A de um lado so
fw = np.nonzero(d["wsel"][F].all(1))[0]
m, pos, fid = raster_faces(fw, F, UV, V)
ys, xs = np.nonzero(m)
px = out[ys, xs]; p = pos[ys, xs]
Pw = V[d["weight"]]
cy_w = (Pw[:, 1].min() + Pw[:, 1].max()) / 2; cz_w = (Pw[:, 2].min() + Pw[:, 2].max()) / 2
Rw = (Pw[:, 2].max() - Pw[:, 2].min()) / 2
Lp = rgb2lab(px)[0]
tt = np.clip((Lp - 20) / 40.0, 0, 1)
base = ramp(0.35 + 0.25 * tt, [BR_D, BR, BR, BR_F])
dy = (p[:, 1] - cy_w) / Rw; dz = (p[:, 2] - cz_w) / Rw
rr_ = np.hypot(dy, dz)
side = (dy * (-0.55) + dz * 0.83)                  # fora e acima
fil = np.clip((rr_ - 0.74) / 0.10, 0, 1) * np.clip((side - 0.05) / 0.30, 0, 1)
new = base * (1 - fil[:, None]) + BR_F * fil[:, None]
dark = np.clip((-0.2 - side) / 0.5, 0, 1) * np.clip((rr_ - 0.90) / 0.06, 0, 1)   # sombra do lado oposto
new = new * (1 - 0.6 * dark[:, None]) + BR_D * 0.6 * dark[:, None]
out[ys, xs] = new
med["peso_pixels"] = int(m.sum())

# ---------------------------------------------------------- 7b. regra do ferro: base #4A4F5C, sombra #3A3E4A, luz #6B7285 (~15%), tinta interna #22252E
m_uso, _, _ = raster_faces(np.arange(len(F)), F, UV, V)
Lc = rgb2lab(out)[0]
hc, Sc, Vc = hsv(out)
quente_t = (Sc > 0.28) & (out[..., 0] > out[..., 2])
dial_exc = m_dial_frente & (np.hypot(0, 0) == 0)
ferro_m = m_uso & ~quente_t & ~dial_exc
ferro_m &= ~(Lc > 60)         # creme do mostrador / brilho extremo ficam como estao (teto proprio na secao 8)
Lf0 = Lc[ferro_m]
q85 = np.percentile(Lf0, 85); q20 = np.percentile(Lf0, 20)
tI = np.clip((Lc - 12.0) / max(q85 - 12.0, 1e-3), 0, 1.15)
ferro_novo = np.where((tI < 0.45)[..., None], IRON_D + (IRON - IRON_D) * (tI / 0.45)[..., None],
                      IRON + (IRON_L - IRON) * np.clip((tI - 0.97) / 0.18, 0, 1)[..., None])
tinta_i = np.clip((14.0 - Lc) / 8.0, 0, 1)          # linhas do desenho: ficam escuras, sem preto puro
ferro_novo = ferro_novo * (1 - tinta_i[..., None]) + hexrgb("22252E") * tinta_i[..., None]
out = np.where(ferro_m[..., None], ferro_novo, out)
med["ferro_texels"] = int(ferro_m.sum()); med["ferro_L_q85_antes"] = float(q85); med["ferro_L_q20_antes"] = float(q20)
Lg = rgb2lab(out)[0]
med["ferro_L_mediana_depois"] = float(np.median(Lg[ferro_m])); med["ferro_pct_luz"] = float((tI[ferro_m] > 0.97).mean() * 100)

# teto do latao: nada de latao acima de #B8862F (L 59.4) fora do mostrador
Lq = rgb2lab(out)[0]; hq, Sq, Vq = hsv(out)
lat_over = (Sq > 0.28) & (out[..., 0] > out[..., 2]) & (Lq > 59.4) & ~m_dial_frente
out = np.where(lat_over[..., None], out * np.where(Lq > 0, 59.4 / np.maximum(Lq, 1e-3), 1)[..., None], out)
med["latao_acima_teto_cortados"] = int(lat_over.sum())

# ---------------------------------------------------------- 8. tetos finais: nada acima de #B9B2A0 (L 72.69); latao <= #B8862F
Lf = rgb2lab(out)[0]
lim = rgb2lab(hexrgb("B9B2A0"))[0]
over = Lf > lim - 1.6
if over.any():
    sc = ((lim - 1.6) / Lf)[over]
    out[over] = out[over] * sc[:, None]
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(SAIDA_TEX)
Lf = rgb2lab(out)[0]
med["L_max"] = float(Lf.max()); med["pct_acima_B9B2A0"] = float((Lf > lim).mean() * 100)
json.dump(med, open(SAIDA_MED, "w"), indent=1)
print("PAINT_OK", json.dumps(med))
