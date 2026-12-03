# -*- coding: utf-8 -*-
"""geom.py - deformacao da malha do Vigia (multivista v1) so por posicao de vertice, em numpy.
Entrada: mesh_orig.npz (V, F, UV) = malha do GLB bruto depois de remove_doubles(1e-5).
Saida:   mesh_new.npz  (V, F, UV) + medidas.json
Eixos: frente do boneco = +X, largura = Y (pendulo em -Y, laminas em +Y), altura = Z (-0.5..0.5).
"""
import json, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

P = dict(
    xc=0.025,            # centro do torso em X
    torso_k=0.40,        # +30% de profundidade do torso (1,30x)
    head_grow=1.15,      # cabeca cresce em Y e Z
    head_depth_final=0.072,  # profundidade final do disco (35% da original 0.235)
    head_shift=0.05,    # avanca o disco em relacao ao centro do torso
    head_zc=0.395, loft_a=0.250, loft_b=0.284, neck_y0=0.085, neck_y1=0.115,
    arm_open_target=26.0,    # graus do tronco
    lens_k=0.54,
    lens_rim=0.35,
    blade_thick=0.5,
)
for a in sys.argv[1:]:
    k, v = a.split("=")
    P[k] = float(v)

d = np.load("mesh_orig.npz")
V0 = d["V"].astype(np.float64); F0 = d["F"].copy(); UV0 = d["UV"].astype(np.float64)
V = V0.copy()

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)

def comps(vmask, F):
    fm = vmask[F].all(1); Fs = F[fm]; n = len(V0)
    e = np.concatenate([Fs[:, [0, 1]], Fs[:, [1, 2]], Fs[:, [2, 0]]])
    g = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n))
    nc, lab = connected_components(g, directed=False)
    return np.where(vmask, lab, -1)

def biggest(lab, pt):
    ids, cnt = np.unique(lab[lab >= 0], return_counts=True)
    return lab == ids[np.argmax(cnt)]

x, y, z = V0[:, 0], V0[:, 1], V0[:, 2]
ay = np.abs(y)

# ---------------------------------------------------------------- conjuntos
armL = biggest(comps((y > 0.19) & (z < 0.125), F0), None)       # braco das laminas (+Y)
armR = biggest(comps((y < -0.19) & (z < 0.125), F0), None)      # braco do pendulo (-Y)
print("armL", armL.sum(), "armR", armR.sum())

# ---------------------------------------------------------------- 1. lente do peso (R) em coords originais
wsel = armR & (z < -0.26)
_w = wsel & (z < -0.285)
cw = np.array([0.024, (V0[_w, 1].min() + V0[_w, 1].max()) / 2, (V0[_w, 2].min() + V0[_w, 2].max()) / 2])
Rw = 0.5 * (V0[wsel & (z < -0.285), 1].max() - V0[wsel & (z < -0.285), 1].min())
print("peso centro", cw.round(4), "raio", round(Rw, 4))
r = np.hypot(y - cw[1], z - cw[2]) / Rw
kz = ss(-0.265, -0.295, z)
klens = 1 + (P["lens_k"] * (1 - P["lens_rim"] * np.minimum(r, 1.0) ** 2) - 1) * kz
V[wsel, 0] = cw[0] + (x[wsel] - cw[0]) * klens[wsel]

# ---------------------------------------------------------------- 2. laminas (L)
# 3 laminas no bruto (x=-0.04 atras, x=0.0205 centro/interna, x=0.0805 frente). Fica interna + frente (movida p/ o centro).
back = armL & (x < -0.01) & (z < -0.134)
front = armL & (x > 0.045) & (z < -0.14)
sh = 0.0805 - 0.0205
wsh = ss(-0.140, -0.215, z)
V[front, 0] = x[front] - sh * wsh[front]
# espessura 50%: so abaixo da ponta do cubo
bl = armL & (z < -0.145) & ~back
kb = 1 - (1 - P["blade_thick"]) * ss(-0.150, -0.185, z)
xb = V[:, 0].copy()
V[bl, 0] = 0.0205 + (xb[bl] - 0.0205) * kb[bl]
delete_v = back.copy()

# ---------------------------------------------------------------- 3. torso, pescoco, cabeca
# pesos (coords originais)
wz = ss(-0.07, 0.0, z)                                    # sobe do quadril
m_arm = ss(0.185, 0.205, ay) * (1 - ss(0.095, 0.125, z))  # exclui braco abaixo do ombro
wt = wz * (1 - m_arm)
xcl = np.clip(x - P["xc"], -0.115, 0.115)
x_torso = x + P["torso_k"] * wt * xcl

# loft pescoco->cabeca
t_loft = ss(P["loft_a"], P["loft_b"], z)
rh = np.hypot(y, z - P["head_zc"])
mh = (1 - ss(0.113, 0.121, rh)) * ss(0.280, 0.287, z)
m_c = np.maximum(mh, 1 - ss(P["neck_y0"], P["neck_y1"], ay))
th = t_loft * m_c
kh = P["head_depth_final"] / 0.235
x_head = P["xc"] + (x - P["xc"]) * kh + P["head_shift"]
Vx = (1 - th) * x_torso + th * x_head
# a chave de corda atras (|y|<0.1) acompanha o dorso: ja vem do clamp acima
# crescimento da cabeca em Y e Z
t2 = ss(0.275, 0.295, z) * m_c
g = 1 + (P["head_grow"] - 1) * t2
Vy = y * g
Vz = P["head_zc"] + (z - P["head_zc"]) * g
Vz = np.where(z > 0.2, Vz, z)
# aplica nas partes que nao sao braco/peso/laminas (ja alteradas)
alt = armL | armR
V[~alt, 0] = Vx[~alt]
# parte dos bracos acima do corte (zona de transicao do ombro) tambem acompanha o torso
V[alt, 0] = V[alt, 0] + (x_torso[alt] - x[alt])
V[:, 1] = np.where(alt & (z < 0.2), V[:, 1], Vy)
V[:, 2] = np.where(alt & (z < 0.2), V[:, 2], Vz)

# ---------------------------------------------------------------- 4. bracos abrem
def rot_arm(mask, sign, pivot, ang_deg):
    ang = np.radians(ang_deg) * sign   # sign=+1 esquerdo (+Y) abre para +Y
    wa = 1 - ss(0.085, 0.125, z)
    a = ang * wa
    dy = V[:, 1] - pivot[1]; dz = V[:, 2] - pivot[2]
    ny = pivot[1] + dy * np.cos(a) - dz * np.sin(a)
    nz = pivot[2] + dy * np.sin(a) + dz * np.cos(a)
    V[mask, 1] = ny[mask]; V[mask, 2] = nz[mask]

def axis_angle(mask, zlo, zhi):
    sel = mask & (z > zlo) & (z < zhi)
    zz = V0[sel, 2]; yy = V0[sel, 1]
    A = np.polyfit(zz, yy, 1)
    return np.degrees(np.arctan(abs(A[0]))), A

angL, AL = axis_angle(armL, -0.07, 0.07)
angR, AR = axis_angle(armR, -0.25, 0.07)
print("angulo atual braco L %.1f R %.1f" % (angL, angR))
dL = P["arm_open_target"] - angL
dR = P["arm_open_target"] - angR
pivL = np.array([0.0, np.polyval(AL, 0.108), 0.108])
pivR = np.array([0.0, np.polyval(AR, 0.108), 0.108])
rot_arm(armL, +1, pivL, dL)
rot_arm(armR, -1, pivR, dR)

# ---------------------------------------------------------------- 5. deleta lamina de tras e fecha o furo
keep_v = ~delete_v
faces_keep = keep_v[F0].all(1)
F = F0[faces_keep]; UV = UV0[faces_keep]
# arestas de borda das faces mantidas (usadas 1 vez)
e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
fi = np.concatenate([np.arange(len(F))] * 3)
ek = np.sort(e, axis=1)
key = ek[:, 0].astype(np.int64) * len(V) + ek[:, 1]
u, inv, cnt = np.unique(key, return_inverse=True, return_counts=True)
border = cnt[inv] == 1
be = e[border]; bf = fi[border]; bpos = np.nonzero(border)[0]
# so as bordas que tocam vertices apagados (o corte), nao furos antigos da malha
touch = np.isin(be, np.nonzero(delete_v)[0]).any(1)
# a borda do corte: arestas cujo vertice vizinho tinha face apagada
vcut = np.unique(F0[~faces_keep]); vcut = vcut[~delete_v[vcut]]
sel = np.isin(be[:, 0], vcut) & np.isin(be[:, 1], vcut)
be = be[sel]; bf = bf[sel]; bpos = bpos[sel]
print("arestas do corte", len(be))
# UVs das arestas e ordem do laco
loopk = bpos // len(F)  # qual par (0,1),(1,2),(2,0)
newF = []; newUV = []; newV = []
nv = len(V)
# agrupa em lacos
adj = {}
for k, (a, b) in enumerate(be):
    adj.setdefault(int(a), []).append(k)
    adj.setdefault(int(b), []).append(k)
used = np.zeros(len(be), bool)
Vlist = [V]
for k0 in range(len(be)):
    if used[k0]:
        continue
    comp = []; stack = [k0]
    while stack:
        k = stack.pop()
        if used[k]:
            continue
        used[k] = True; comp.append(k)
        for v in be[k]:
            for k2 in adj[int(v)]:
                if not used[k2]:
                    stack.append(k2)
    ids = np.unique(be[comp])
    cpos = V[ids].mean(0)
    c_idx = nv + len(newV); newV.append(cpos)
    cuv = np.zeros(2); n = 0
    for k in comp:
        a, b = be[k]; f = bf[k]
        kk = loopk[k]
        ia, ib = [(0, 1), (1, 2), (2, 0)][kk]
        uva, uvb = UV[f, ia], UV[f, ib]
        # triangulo oposto ao sentido da face vizinha
        newF.append([b, a, c_idx]); newUV.append([uvb, uva, 0.5 * (uva + uvb)])
        cuv += uva + uvb; n += 2
    cuv /= n
    for t in range(len(newF) - len(comp), len(newF)):
        newUV[t][2] = cuv
    print("laco de corte: %d arestas, centro %s" % (len(comp), cpos.round(3)))
if newV:
    V = np.vstack([V, np.array(newV)])
    F = np.vstack([F, np.array(newF, dtype=np.int32)])
    UV = np.concatenate([UV, np.array(newUV)], axis=0)

# compacta vertices nao usados
used_v = np.zeros(len(V), bool); used_v[F.ravel()] = True
remap = -np.ones(len(V), np.int64); remap[used_v] = np.arange(used_v.sum())
V = V[used_v]; F = remap[F].astype(np.int32)
# indices dos conjuntos em coords novas (para o roteiro de textura)
def newidx(mask):
    m = np.zeros(len(used_v), bool); m[:len(mask)] = mask
    return m[used_v]

# ---------------------------------------------------------------- 6. normaliza altura 1.0, pes em -0.5
zmin, zmax = V[:, 2].min(), V[:, 2].max()
esc = 1.0 / (zmax - zmin)
V[:, 2] = (V[:, 2] - zmin) * esc - 0.5
V[:, 0] = (V[:, 0] - 0.0) * esc
V[:, 1] = V[:, 1] * esc
np.savez("mesh_new.npz", V=V.astype(np.float32), F=F, UV=UV.astype(np.float32),
         armL=newidx(armL), armR=newidx(armR), wsel=newidx(wsel), front=newidx(front), bl=newidx(bl),
         keep_faces=np.nonzero(faces_keep)[0], head=newidx(mh > 0.5), loft=newidx((th > 0.03) & ~(mh > 0.5)), weight=newidx(wsel & (z < -0.283)))

# ---------------------------------------------------------------- medidas
med = {}
med["escala_final"] = float(esc)
med["altura"] = float(V[:, 2].max() - V[:, 2].min())
med["tamanho_bbox"] = (V.max(0) - V.min(0)).round(4).tolist()
json.dump(med, open("medidas_geom.json", "w"), indent=1)
print("GEOM_OK", json.dumps(med))
