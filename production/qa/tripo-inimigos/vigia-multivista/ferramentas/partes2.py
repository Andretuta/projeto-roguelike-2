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

PARTES = ["Tronco", "Bacia", "Cabeca", "Chave", "Braco_D", "Pendulo", "Braco_E", "CuboLaminas", "Lamina_hora", "Lamina_minuto",
          "Coxa_E", "Canela_E", "Pe_E", "Coxa_D", "Canela_D", "Pe_D"]
idx = {n: i for i, n in enumerate(PARTES)}
Z_ARM, Z_NECK, Z_PELV_TOP, Z_PELV_BOT, Z_KNEE, Z_ANKLE = 0.112, 0.262, -0.003, -0.075, -0.185, -0.405
Z_SH, Z_WRIST, Y_MANGA = 0.163, -0.068, 0.176   # ombro (borda de baixo da ombreira), punho esquerdo (acima do cubo), |y| minimo da manga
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
lab[M["armL"] & (lab == BODY)] = idx["Braco_E"]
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

for ax, val in ((2, Z_SH), (2, Z_WRIST), (2, Z_ARM), (2, Z_NECK), (2, Z_PELV_TOP), (2, Z_PELV_BOT), (2, Z_KNEE), (2, Z_ANKLE)):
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
fpart[(Ls == idx["Pendulo"]) & (cz >= Z_ARM)] = idx["Tronco"]
fpart[(Ls == idx["Braco_E"]) & (cz >= Z_ARM)] = idx["Tronco"]
fpart[(Ls == idx["Braco_E"]) & (cz < Z_WRIST)] = idx["CuboLaminas"]
# mangas: faixa lateral logo abaixo da ombreira (z entre o corte do ombro e a borda de baixo da ombreira)
cand = isbody | (Ls == idx["Braco_E"]) | (Ls == idx["Pendulo"])
manga = cand & (cz >= Z_ARM) & (cz < Z_SH) & (np.abs(cy) > Y_MANGA)
fpart[manga & (cy < 0)] = idx["Braco_D"]
fpart[manga & (cy > 0)] = idx["Braco_E"]
fpart[(Ls == idx["Cabeca"]) & (cz < Z_NECK)] = idx["Tronco"]
assert (fpart >= 0).all()
# limpeza: em cada peca de braco fica so o maior pedaco conectado; o resto volta para o Tronco
_Pq0 = np.round(Ps.reshape(-1, 3) * 1e6).astype(np.int64)
_u, _pid = np.unique(_Pq0, axis=0, return_inverse=True); _pid = _pid.reshape(-1, 3)
for nome in ("Braco_D", "Braco_E", "Pendulo", "CuboLaminas"):
    sel = np.where(fpart == idx[nome])[0]
    if not len(sel): continue
    e = np.concatenate([_pid[sel][:, [0, 1]], _pid[sel][:, [1, 2]], _pid[sel][:, [2, 0]]])
    g = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(_u), len(_u)))
    nc, lab_c = connected_components(g, directed=False)
    fc = lab_c[_pid[sel][:, 0]]
    ids_, cnt_ = np.unique(fc, return_counts=True)
    keep = ids_[np.argmax(cnt_)]
    out = sel[fc != keep]
    print("limpeza", nome, "componentes", len(ids_), "faces mantidas", int((fc == keep).sum()), "devolvidas ao Tronco", len(out))
    fpart[out] = idx["Tronco"]

# ---- solda posicoes e duplica vertices por peca
Pq = np.round(Ps.reshape(-1, 3) * 1e6).astype(np.int64)
rows = np.concatenate([Pq, np.repeat(fpart, 3)[:, None].astype(np.int64)], axis=1)
uq, inv = np.unique(rows, axis=0, return_inverse=True)
inv = inv.reshape(-1)
Vn = np.zeros((len(uq), 3)); Vn[inv] = Ps.reshape(-1, 3)
Fn = inv.reshape(-1, 3).astype(np.int64)
print("vertices apos separar", len(Vn))

# ---- tampa os cortes: lacos de borda ordenados + triangulacao por 'ear clipping' no plano do laco (UV de ferro liso)
UV_IRON = np.array([0.9434, 0.8652])

def loops_de_borda(Fp):
    e = np.concatenate([Fp[:, [0, 1]], Fp[:, [1, 2]], Fp[:, [2, 0]]])
    ek = np.sort(e, 1); kk = ek[:, 0].astype(np.int64) * (len(Vn) + 1) + ek[:, 1]
    u_, inv2, cn = np.unique(kk, return_inverse=True, return_counts=True)
    bd = e[cn[inv2] == 1]
    nxt = {}
    for a_, b_ in bd: nxt.setdefault(int(a_), []).append(int(b_))
    usados = set(); loops = []
    for a_ in list(nxt):
        if a_ in usados: continue
        seq = [a_]; usados.add(a_); cur = a_
        while True:
            cand = [x for x in nxt.get(cur, []) if x not in usados or x == a_]
            if not cand: break
            nx = cand[0]
            if nx == a_: break
            seq.append(nx); usados.add(nx); cur = nx
        if len(seq) >= 3: loops.append(seq)
    return loops

def ear_clip(P3):
    n = len(P3); c = P3.mean(0)
    A = P3 - c; Pn = np.roll(P3, -1, axis=0)
    nv = np.cross(P3 - c, Pn - c).sum(0)
    if np.linalg.norm(nv) < 1e-14: return None
    nv /= np.linalg.norm(nv)
    ref = np.array([1.0, 0, 0]) if abs(nv[0]) < 0.9 else np.array([0, 1.0, 0])
    u = np.cross(nv, ref); u /= np.linalg.norm(u); v = np.cross(nv, u)
    X = np.stack([A @ u, A @ v], 1)
    idx_ = list(range(n)); tris = []
    guard = 0
    while len(idx_) > 3 and guard < 20 * n:
        guard += 1; m = len(idx_); achou = False
        for ii in range(m):
            a_, b_, c_ = idx_[ii - 1], idx_[ii], idx_[(ii + 1) % m]
            pa, pb, pc = X[a_], X[b_], X[c_]
            cr = (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0])
            if cr <= 1e-15: continue
            resto = [k for k in idx_ if k not in (a_, b_, c_)]
            if resto:
                Q = X[resto]
                d1 = (pb[0] - pa[0]) * (Q[:, 1] - pa[1]) - (pb[1] - pa[1]) * (Q[:, 0] - pa[0])
                d2 = (pc[0] - pb[0]) * (Q[:, 1] - pb[1]) - (pc[1] - pb[1]) * (Q[:, 0] - pb[0])
                d3 = (pa[0] - pc[0]) * (Q[:, 1] - pc[1]) - (pa[1] - pc[1]) * (Q[:, 0] - pc[0])
                dentro = (d1 > 0) & (d2 > 0) & (d3 > 0)
                if dentro.any(): continue
            tris.append((a_, b_, c_)); idx_.pop(ii); achou = True; break
        if not achou:
            # sem orelha (laco auto-intersectante): leque no que sobrou
            for k in range(1, len(idx_) - 1): tris.append((idx_[0], idx_[k], idx_[k + 1]))
            idx_ = idx_[:3]; break
    if len(idx_) == 3: tris.append(tuple(idx_))
    return tris

Fcap, UVcap, fpart_cap = [], [], []; rep = {}
for p, nome in enumerate(PARTES):
    sel = np.where(fpart == p)[0]
    if not len(sel): continue
    loops = loops_de_borda(Fn[sel]); rep[nome] = len(loops)
    for seq in loops:
        seq_r = seq[::-1]                      # a tampa percorre a borda no sentido contrario ao das faces
        tris = ear_clip(Vn[seq_r])
        if tris is None: continue
        for a_, b_, c_ in tris:
            Fcap.append([seq_r[a_], seq_r[b_], seq_r[c_]]); UVcap.append([UV_IRON, UV_IRON, UV_IRON]); fpart_cap.append(p)
print("lacos de corte tampados por peca:", rep, "faces de tampa", len(Fcap))
Vall = Vn
Fall = np.vstack([Fn, np.array(Fcap, dtype=np.int64)])
UVall = np.concatenate([Us, np.array(UVcap)], axis=0)
fpart_all = np.concatenate([fpart, np.array(fpart_cap)])
nF0 = len(Fn)

# ---- pivos e ossos (coordenadas novas)
Vp = {n: Vall[np.unique(Fall[(fpart_all == i)])] for n, i in idx.items()}
xc = 0.025
def band(name, zlo, zhi):
    P = Vp[name]; m = (P[:, 2] >= zlo) & (P[:, 2] <= zhi)
    return P[m].mean(0)
def centro(name, z0, dz=0.012):
    P = Vp[name]; m = (P[:, 2] >= z0 - dz) & (P[:, 2] <= z0 + dz)
    c = P[m].mean(0); c[2] = z0; return c
sh_D = centro("Braco_D", Z_SH, 0.006); sh_E = centro("Braco_E", Z_SH, 0.006)
piv_pend = centro("Braco_D", Z_ARM, 0.004)                      # onde a haste sai da manga
pend_ponta = Vp["Pendulo"][Vp["Pendulo"][:, 2] < -0.26].mean(0)   # centro da lente
punho = centro("Braco_E", Z_WRIST, 0.006)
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
    c = Vp["Coxa_" + lado].mean(0); p_ = Vp["Pe_" + lado]
    yy = c[1]; xl = 0.035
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
    ("Braco_D", sh_D, piv_pend, "Tronco"),
    ("Pendulo", piv_pend, pend_ponta, "Braco_D"),
    ("Braco_E", sh_E, punho, "Tronco"),
    ("CuboLaminas", punho, hub, "Braco_E"),
    ("Lamina_hora", hub, tip_hor, "CuboLaminas"),
    ("Lamina_minuto", hub, tip_min, "CuboLaminas"),
]
for lado in ("E", "D"):
    L = legs[lado]
    BONES += [("Coxa_" + lado, L["hip"], L["knee"], "Bacia"), ("Canela_" + lado, L["knee"], L["ankle"], "Coxa_" + lado), ("Pe_" + lado, L["ankle"], L["toe"], "Canela_" + lado)]
np.savez("mesh_rig2.npz", V=Vall.astype(np.float32), F=Fall.astype(np.int32), UV=UVall.astype(np.float32), fpart=fpart_all.astype(np.int32), nF0=np.int32(nF0))
json.dump({"partes": PARTES, "planos_de_corte_z": dict(ombro=Z_ARM, pescoco=Z_NECK, cintura=Z_PELV_TOP, quadril=Z_PELV_BOT, joelho=Z_KNEE, tornozelo=Z_ANKLE),
           "ossos": [dict(nome=n, cabeca=h.tolist(), cauda=t_.tolist(), pai=p) for n, h, t_, p in BONES],
           "cortes_tampados": rep, "faces_por_peca": {n: int((fpart_all == i).sum()) for n, i in idx.items()}}, open("partes2.json", "w"), indent=1)
print("PARTES_OK", len(Vall), len(Fall))
for n, h, t_, p in BONES:
    print("%-14s cabeca %s cauda %s pai %s" % (n, np.round(h, 3), np.round(t_, 3), p))
