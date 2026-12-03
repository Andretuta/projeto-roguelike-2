# -*- coding: utf-8 -*-
"""partes.py - separa a malha do Vigia em PECAS RIGIDAS (uma por osso), com cortes PLANOS, tampa os cortes e calcula os pivos.
Entrada: mesh_new.npz (geom.py).  Saida: mesh_rig.npz (V, F, UV, fpart) e partes.json.
Frente = +X; E (esquerda do boneco, lado das laminas) = +Y; D (direita, lado do pendulo) = -Y."""
import json, sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

d = np.load("mesh_new.npz")
V = d["V"].astype(np.float64); F = d["F"].copy(); UV = d["UV"].astype(np.float64)
M = {k: d[k] for k in ("armL", "armR", "wsel", "bl", "head", "key", "plate", "weight")}
nV = len(V)
z = V[:, 2]; y = V[:, 1]; x = V[:, 0]

PARTES = ["Tronco", "Bacia", "Cabeca", "Chave", "Pendulo", "CuboLaminas", "Lamina_hora", "Lamina_minuto",
          "Coxa_E", "Canela_E", "Pe_E", "Coxa_D", "Canela_D", "Pe_D"]
idx = {n: i for i, n in enumerate(PARTES)}
Z_ARM, Z_NECK, Z_PELV_TOP, Z_PELV_BOT, Z_KNEE, Z_ANKLE = 0.112, 0.262, -0.003, -0.075, -0.185, -0.405
BODY = -2

def comps_sub(mask):
    fm = mask[F].all(1); Fs = F[fm]
    e = np.concatenate([Fs[:, [0, 1]], Fs[:, [1, 2]], Fs[:, [2, 0]]])
    g = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(nV, nV))
    nc, l = connected_components(g, directed=False)
    return np.where(mask, l, -1)

# ---- rotulos provisorios por vertice
lb = comps_sub(M["bl"])
ids, cnt = np.unique(lb[lb >= 0], return_counts=True)
big = ids[np.argsort(-cnt)[:2]]
cent = {int(b): V[lb == b].mean(0) for b in big}
b_ext = max(cent, key=lambda b: cent[b][1]); b_int = [b for b in cent if b != b_ext][0]
long_ext = np.ptp(V[lb == b_ext][:, 2]); long_int = np.ptp(V[lb == b_int][:, 2])
lab = np.full(nV, BODY, np.int32)
lab[M["plate"]] = idx["Tronco"]
lab[M["head"] & (lab == BODY)] = idx["Cabeca"]
lab[M["key"] & (lab == BODY)] = idx["Chave"]
lab[M["armR"] & (lab == BODY)] = idx["Pendulo"]
lab[M["armL"] & (lab == BODY)] = idx["CuboLaminas"]
hora, minu = (b_int, b_ext) if long_ext >= long_int else (b_ext, b_int)   # a mais comprida e o minuto
lab[lb == minu] = idx["Lamina_minuto"]; lab[lb == hora] = idx["Lamina_hora"]
fl = lab[F]
flab = np.where(fl[:, 0] == fl[:, 1], fl[:, 0], np.where(fl[:, 0] == fl[:, 2], fl[:, 0], np.where(fl[:, 1] == fl[:, 2], fl[:, 1], fl[:, 0])))

# ---- sopa de triangulos + cortes planos
Ps = V[F]; Us = UV.copy(); Ls = flab.copy()
print("faces", len(Ps))

def slice_plane(Ps, Us, Ls, axis, val, only=None):
    s = Ps[:, :, axis] - val
    neg = s < -1e-9
    crossing = neg.any(1) & (~neg).any(1)
    if only is not None: crossing &= only
    keep = ~crossing
    nP, nU, nL = [Ps[keep]], [Us[keep]], [Ls[keep]]
    outP, outU, outL = [], [], []
    for i in np.where(crossing)[0]:
        p = Ps[i]; u = Us[i]; ng = neg[i]
        n_neg = ng.sum()
        lone = int(np.where(ng)[0][0]) if n_neg == 1 else int(np.where(~ng)[0][0])
        o = [lone, (lone + 1) % 3, (lone + 2) % 3]
        A, B, C = p[o]; uA, uB, uC = u[o]
        def inter(pa, ua, pb, ub):
            if tuple(pa) > tuple(pb): pa, ua, pb, ub = pb, ub, pa, ua
            t = (val - pa[axis]) / (pb[axis] - pa[axis])
            q = pa + (pb - pa) * t; q[axis] = val
            return q, ua + (ub - ua) * t
        qAB, uAB = inter(A, uA, B, uB); qAC, uAC = inter(A, uA, C, uC)
        tris = [((A, qAB, qAC), (uA, uAB, uAC)), ((qAB, B, C), (uAB, uB, uC)), ((qAB, C, qAC), (uAB, uC, uAC))]
        for tp, tu in tris:
            outP.append(np.array(tp)); outU.append(np.array(tu)); outL.append(Ls[i])
    if outP:
        nP.append(np.array(outP)); nU.append(np.array(outU)); nL.append(np.array(outL))
    return np.concatenate(nP), np.concatenate(nU), np.concatenate(nL)

for ax, val in ((2, Z_ARM), (2, Z_NECK), (2, Z_PELV_TOP), (2, Z_PELV_BOT), (2, Z_KNEE), (2, Z_ANKLE)):
    Ps, Us, Ls = slice_plane(Ps, Us, Ls, ax, val)
below = Ps[:, :, 2].max(1) <= Z_PELV_BOT + 1e-7
Ps, Us, Ls = slice_plane(Ps, Us, Ls, 1, 0.0, only=below)
a2 = np.linalg.norm(np.cross(Ps[:, 1] - Ps[:, 0], Ps[:, 2] - Ps[:, 0]), axis=1)
ok = a2 > 1e-13
Ps, Us, Ls = Ps[ok], Us[ok], Ls[ok]
print("faces depois dos cortes", len(Ps))

# ---- rotulos finais por face
cz = Ps[:, :, 2].mean(1); cy = Ps[:, :, 1].mean(1)
fpart = Ls.copy()
isbody = Ls == BODY
fpart[isbody & (cz >= Z_PELV_TOP)] = idx["Tronco"]
fpart[isbody & (cz < Z_PELV_TOP) & (cz >= Z_PELV_BOT)] = idx["Bacia"]
for lado, sg in (("E", cy >= 0), ("D", cy < 0)):
    leg = isbody & (cz < Z_PELV_BOT) & sg
    fpart[leg & (cz >= Z_KNEE)] = idx["Coxa_" + lado]
    fpart[leg & (cz < Z_KNEE) & (cz >= Z_ANKLE)] = idx["Canela_" + lado]
    fpart[leg & (cz < Z_ANKLE)] = idx["Pe_" + lado]
fpart[((Ls == idx["Pendulo"]) | (Ls == idx["CuboLaminas"])) & (cz >= Z_ARM)] = idx["Tronco"]
fpart[(Ls == idx["Cabeca"]) & (cz < Z_NECK)] = idx["Tronco"]
assert (fpart >= 0).all()

# ---- solda posicoes e duplica vertices por peca
Pq = np.round(Ps.reshape(-1, 3) * 1e6).astype(np.int64)
rows = np.concatenate([Pq, np.repeat(fpart, 3)[:, None].astype(np.int64)], axis=1)
uq, inv = np.unique(rows, axis=0, return_inverse=True)
inv = inv.reshape(-1)
Vn = np.zeros((len(uq), 3)); Vn[inv] = Ps.reshape(-1, 3)
Fn = inv.reshape(-1, 3).astype(np.int64)
print("vertices apos separar", len(Vn))

# ---- tampa os cortes (leque a partir do centro do laco, UV de ferro liso)
UV_IRON = np.array([0.9434, 0.8652])
Fcap, UVcap, fpart_cap = [], [], []
Vlist = [Vn]; nv = len(Vn); rep = {}
for p, nome in enumerate(PARTES):
    sel = np.where(fpart == p)[0]
    if not len(sel): continue
    Fp = Fn[sel]
    e = np.concatenate([Fp[:, [0, 1]], Fp[:, [1, 2]], Fp[:, [2, 0]]])
    ek = np.sort(e, 1); kk = ek[:, 0].astype(np.int64) * (len(Vn) + 1) + ek[:, 1]
    u_, inv2, cn = np.unique(kk, return_inverse=True, return_counts=True)
    bd = e[cn[inv2] == 1]
    adj = {}
    for a_, b_ in bd:
        adj.setdefault(int(a_), []).append(int(b_)); adj.setdefault(int(b_), []).append(int(a_))
    seen = set(); loops = 0
    for a_ in list(adj):
        if a_ in seen: continue
        stack = [a_]; comp = []
        while stack:
            q = stack.pop()
            if q in seen: continue
            seen.add(q); comp.append(q); stack += adj[q]
        loops += 1
        cpos = Vn[comp].mean(0)
        ci = nv; nv += 1; Vlist.append(cpos[None, :])
        cs = set(comp)
        for a2_, b2_ in bd:
            if int(a2_) in cs and int(b2_) in cs:
                Fcap.append([b2_, a2_, ci]); UVcap.append([UV_IRON, UV_IRON, UV_IRON]); fpart_cap.append(p)
    rep[nome] = loops
print("lacos de corte tampados por peca:", rep)
# as tampas finais sao feitas no Blender (rig_vigia.py, holes_fill = triangulacao correta de laco nao convexo); aqui so a malha cortada
Vall = Vn; Fall = Fn; UVall = Us; fpart_all = fpart
nF0 = len(Fn)
for p in range(len(PARTES)):
    caps = np.where((fpart_all == p) & (np.arange(len(Fall)) >= nF0))[0]
    if not len(caps): continue
    body = np.where((fpart_all == p) & (np.arange(len(Fall)) < nF0))[0]
    cen = Vall[np.unique(Fall[body])].mean(0)
    P2 = Vall[Fall[caps]]; n2 = np.cross(P2[:, 1] - P2[:, 0], P2[:, 2] - P2[:, 0]); c2 = P2.mean(1)
    flip = np.einsum("ij,ij->i", n2, c2 - cen) < 0
    Fall[caps[flip]] = Fall[caps[flip]][:, [0, 2, 1]]

# ---- pivos e ossos (coordenadas novas)
Vp = {n: Vall[np.unique(Fall[(fpart_all == i)])] for n, i in idx.items()}
xc = 0.025
def band(name, zlo, zhi):
    P = Vp[name]; m = (P[:, 2] >= zlo) & (P[:, 2] <= zhi)
    return P[m].mean(0)
piv_pend = band("Pendulo", Z_ARM - 0.012, Z_ARM + 0.002); piv_pend[2] = Z_ARM
piv_cubo = band("CuboLaminas", Z_ARM - 0.012, Z_ARM + 0.002); piv_cubo[2] = Z_ARM
wcen = Vp["Pendulo"][Vp["Pendulo"][:, 2] < -0.26].mean(0)
bl_top = Vp["Lamina_minuto"][:, 2].max(); bh_top = Vp["Lamina_hora"][:, 2].max()
yh = Vp["Lamina_hora"][Vp["Lamina_hora"][:, 2] > bh_top - 0.01][:, 1].mean()
ym = Vp["Lamina_minuto"][Vp["Lamina_minuto"][:, 2] > bl_top - 0.01][:, 1].mean()
hub = np.array([0.0205, (yh + ym) / 2, max(bl_top, bh_top) - 0.005])
Pk = Vp["Chave"]; chave_c = Pk.mean(0)
chave_base = np.array([Pk[:, 0].max(), 0.0, chave_c[2]])
cab = Vp["Cabeca"]
neck = np.array([cab[:, 0].mean(), 0.0, Z_NECK]); head_c = np.array([cab[:, 0].mean(), 0.0, cab[:, 2].mean()])
legs = {}
for lado in ("E", "D"):
    c = Vp["Coxa_" + lado].mean(0); k = Vp["Canela_" + lado].mean(0); p_ = Vp["Pe_" + lado]
    yy = c[1]
    xl = 0.035
    legs[lado] = dict(hip=np.array([xl, yy, Z_PELV_BOT + 0.012]), knee=np.array([xl, yy, -0.225]), ankle=np.array([xl, yy, -0.440]),
                      toe=np.array([p_[:, 0].max() - 0.01, yy, -0.440]))
tip_min = Vp["Lamina_minuto"][np.argmin(Vp["Lamina_minuto"][:, 2])]; tip_hor = Vp["Lamina_hora"][np.argmin(Vp["Lamina_hora"][:, 2])]
foot_c = np.array([xc, 0.0, -0.5])
BONES = [
    ("Raiz", foot_c, foot_c + [0, 0, 0.06], None),
    ("Bacia", np.array([xc, 0, -0.045]), np.array([xc, 0, Z_PELV_TOP]), "Raiz"),
    ("Tronco", np.array([xc, 0, Z_PELV_TOP]), np.array([xc, 0, 0.19]), "Bacia"),
    ("Cabeca", neck, head_c, "Tronco"),
    ("Chave", chave_base, chave_c - [0.08, 0, 0], "Tronco"),
    ("Pendulo", piv_pend, wcen, "Tronco"),
    ("CuboLaminas", piv_cubo, hub, "Tronco"),
    ("Lamina_hora", hub, tip_hor, "CuboLaminas"),
    ("Lamina_minuto", hub, tip_min, "CuboLaminas"),
]
for lado in ("E", "D"):
    L = legs[lado]
    BONES += [("Coxa_" + lado, L["hip"], L["knee"], "Bacia"), ("Canela_" + lado, L["knee"], L["ankle"], "Coxa_" + lado), ("Pe_" + lado, L["ankle"], L["toe"], "Canela_" + lado)]
np.savez("mesh_rig.npz", V=Vall.astype(np.float32), F=Fall.astype(np.int32), UV=UVall.astype(np.float32), fpart=fpart_all.astype(np.int32))
json.dump({"partes": PARTES, "planos_de_corte_z": dict(ombro=Z_ARM, pescoco=Z_NECK, cintura=Z_PELV_TOP, quadril=Z_PELV_BOT, joelho=Z_KNEE, tornozelo=Z_ANKLE),
           "ossos": [dict(nome=n, cabeca=h.tolist(), cauda=t_.tolist(), pai=p) for n, h, t_, p in BONES],
           "cortes_tampados": rep, "faces_por_peca": {n: int((fpart_all == i).sum()) for n, i in idx.items()}}, open("partes.json", "w"), indent=1)
print("PARTES_OK", len(Vall), len(Fall))
for n, h, t_, p in BONES:
    print("%-14s cabeca %s cauda %s pai %s" % (n, np.round(h, 3), np.round(t_, 3), p))
