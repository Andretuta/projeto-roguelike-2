# -*- coding: utf-8 -*-
"""retextura_costas.py - clareia as COSTAS da textura do Atirador (Tripo) para o ferro do jogo, sem tocar na frente.
python -I retextura_costas.py <pasta_tex (textura_original.png + tris_uv.npz)> <saida.png> [relatorio.json]

1. Rasteriza no espaço UV: posição 3D (x,y,z) e o "lado" de cada texel (normal do triângulo: x<-0.2 costas, x>0.2 frente;
   texel usado por frente E costas fica de fora: a frente não muda).
2. Nos texels só-de-costas: levanta a luz para o ferro #4A4F5C em 3 tons (luz/base/sombra) mantendo as formas da textura original
   (placas, dobras) e o latão existente sobe para #8A6A2A.
3. Detalhes de latão pintados por posição 3D (cinto, fivela-engrenagem na cintura, fenda central, bainha) repetindo a frente.
"""
import json, sys, os
import numpy as np
from PIL import Image
pasta, saida = sys.argv[1], sys.argv[2]
rel_path = sys.argv[3] if len(sys.argv) > 3 else ""
kv = dict(a.split("=", 1) for a in sys.argv[4:])
T = np.load(os.path.join(pasta, "tris_uv.npz"))
uvs, nrm, pos, mao = T["uvs"], T["nrm"], T["pos"], T["mao"]
tex = np.asarray(Image.open(os.path.join(pasta, "textura_original.png")).convert("RGB")).astype(np.float32)
H, Wd = tex.shape[:2]

def rasteriza(sel_idx, valor_por_tri):
    """valor_por_tri: (n, 3 vértices, k) interpolado; devolve (H,W,k) e máscara"""
    k = valor_por_tri.shape[2]
    out = np.zeros((H, Wd, k), np.float32); m = np.zeros((H, Wd), bool)
    for ii, ti in enumerate(sel_idx):
        uv = uvs[ti]; px = uv[:, 0] * Wd; py = (1 - uv[:, 1]) * H
        x0, x1 = int(np.floor(px.min())), int(np.ceil(px.max())); y0, y1 = int(np.floor(py.min())), int(np.ceil(py.max()))
        x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, Wd - 1), min(y1, H - 1)
        if x1 < x0 or y1 < y0: continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (py[1] - py[2]) * (px[0] - px[2]) + (px[2] - px[1]) * (py[0] - py[2])
        if abs(d) < 1e-9: continue
        a = ((py[1] - py[2]) * (gx - px[2]) + (px[2] - px[1]) * (gy - py[2])) / d
        b = ((py[2] - py[0]) * (gx - px[2]) + (px[0] - px[2]) * (gy - py[2])) / d
        c = 1 - a - b
        ins = (a >= -0.02) & (b >= -0.02) & (c >= -0.02)
        if not ins.any(): continue
        v = a[..., None] * valor_por_tri[ii, 0] + b[..., None] * valor_por_tri[ii, 1] + c[..., None] * valor_por_tri[ii, 2]
        sub = out[y0:y1 + 1, x0:x1 + 1]; sm = m[y0:y1 + 1, x0:x1 + 1]
        sub[ins] = v[ins]; sm |= ins
    return out, m

besta = np.where(mao > 0.5)[0]
costas = np.where((nrm[:, 0] < -0.2) & (mao <= 0.5))[0]
frente = np.where(nrm[:, 0] > 0.2)[0]
_, m_front = rasteriza(frente, np.zeros((len(frente), 3, 1), np.float32))
P, m_back = rasteriza(costas, pos[costas])
_, m_besta = rasteriza(besta, np.zeros((len(besta), 3, 1), np.float32))
so_costas = m_back & ~m_front & ~m_besta
# dilata 1 px a máscara de costas para cobrir a emenda, mas não onde é frente
from PIL import ImageFilter
def dil(m, r=1):
    im = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * r + 1)); return np.asarray(im) > 0
alvo = dil(so_costas, 1) & ~m_front & ~m_besta
print("texels costas", int(alvo.sum()), "frente", int(m_front.sum()))

# --- 2. luz
FERRO = np.array([0x4A, 0x4F, 0x5C], np.float32); LATAO = np.array([0x8A, 0x6A, 0x2A], np.float32)
lum = (0.2126 * tex[..., 0] + 0.7152 * tex[..., 1] + 0.0722 * tex[..., 2]) / 255.0
sat = (tex.max(-1) - tex.min(-1)) / 255.0
quente = (tex[..., 0] > tex[..., 2] + 14) & (sat > 0.1)         # latão da textura original
# suaviza a luz para tons de borda dura, sem perder as formas
lum_s = np.asarray(Image.fromarray((np.clip(lum * 255, 0, 255)).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255.0
q70 = np.percentile(lum[alvo & ~quente], 85)
t = np.clip(lum_s / max(q70, 1e-3), 0, 1)
# 3 tons: sombra 0.50, base 0.78, luz 1.0 do ferro
T3 = [float(x) for x in kv.get('tons', '0.70,0.86,1.0').split(',')]
tom = np.where(t < 0.28, T3[0], np.where(t < 0.62, T3[1], T3[2]))
suave = float(kv.get("suave", 0.35))
f = tom * (1 - suave) + (0.5 + 0.5 * t) * suave
GANHO = float(kv.get("ganho", "1.0"))
ferro = FERRO[None, None, :] * f[..., None] * GANHO
latao_l = np.clip(lum_s / max(np.percentile(lum[alvo & quente], 90) if (alvo & quente).any() else 0.4, 1e-3), 0, 1)
latao = LATAO[None, None, :] * (0.55 + 0.45 * latao_l[..., None]) * (0.85 + 0.15 * GANHO)
novo = np.where(quente[..., None], latao, ferro)

# --- 3. detalhes de latão por posição (costas): x<0 = costas do boneco; y esquerda +; z altura
X, Y, Z = P[..., 0], P[..., 1], P[..., 2]
Zc = float(kv.get("z_cinto", 0.628))
cinto = alvo & (np.abs(Z - Zc) < 0.007)
fenda = alvo & (np.abs(Y) < 0.0035) & (Z > 0.22) & (Z < Zc - 0.02)
fivela = alvo & (np.hypot(Y, Z - (Zc + 0.045)) < 0.022) & (np.hypot(Y, Z - (Zc + 0.045)) > 0.011)   # anel de engrenagem na lombar
fivela_c = alvo & (np.hypot(Y, Z - (Zc + 0.045)) < 0.011)
zmin_barra = float(kv.get("z_barra", 0.20))
barra = alvo & (np.abs(Z - zmin_barra) < 0.006) & (np.abs(Y) < 0.07)
det = cinto | fenda | fivela | barra
ouro = LATAO[None, None, :] * (0.8 + 0.2 * np.clip(lum_s[..., None] / 0.2, 0, 1))
novo = np.where(det[..., None], ouro, novo)
novo = np.where(fivela_c[..., None], FERRO[None, None, :] * 0.5, novo)
res = tex.copy()
PISO = float(kv.get('piso_frente', '0.05'))   # levanta o preto da textura FORA das costas (o preto chapado vira tinta e engrossa o contorno)
if PISO > 0:
    res = (PISO * 255.0 + (1 - PISO) * res)
res[alvo] = novo[alvo]
Image.fromarray(np.clip(res, 0, 255).astype(np.uint8)).save(saida)
# medidas
def L_(rgb):
    c = np.where(rgb / 255 <= 0.04045, rgb / 255 / 12.92, ((rgb / 255 + 0.055) / 1.055) ** 2.4)
    y = 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)
r = {"texels_costas": int(alvo.sum()), "texels_frente": int(m_front.sum()),
     "L_mediana_costas_antes": float(np.median(L_(tex[alvo]))), "L_mediana_costas_depois": float(np.median(L_(res[alvo]))),
     "L_mediana_frente": float(np.median(L_(tex[m_front & ~m_back]))), "texels_detalhe_latao": int((det & alvo).sum()), "params": kv}
print(json.dumps(r))
if rel_path: json.dump(r, open(rel_path, "w"), indent=1)
