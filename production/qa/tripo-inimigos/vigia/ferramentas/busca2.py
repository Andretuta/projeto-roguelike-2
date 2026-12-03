import sys, os, json, math, itertools
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
a = sys.argv[sys.argv.index("--") + 1:]
arm, ob = P.carrega(a[0]); modo = a[1]
vg = {g.index: g.name for g in ob.vertex_groups}
me0 = ob.data
dono = np.array([vg[max(v.groups, key=lambda x: x.weight).group] for v in me0.vertices])
PES = np.where(np.isin(dono, ["Pe_D", "Pe_E"]))[0]
LAM = np.where(np.isin(dono, ["Lamina_hora", "Lamina_minuto"]))[0]
P.zera(arm)
REST = np.array([(ob.matrix_world @ v.co)[:] for v in me0.vertices])
PESO = np.where((dono == "Pendulo") & (REST[:, 2] < -0.23) & (np.abs(REST[:, 1] + 0.42) < 0.09))[0]
def tela(V, d):
    ang = math.radians((45 if d == "se" else 135) + 270); c, s = math.cos(ang), math.sin(ang)
    return np.stack([c*V[:, 0] - s*V[:, 1], 0.866*V[:, 2] + 0.5*(s*V[:, 0] + c*V[:, 1])], 1)
def malha():
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
    V = np.array([(ob.matrix_world @ v.co)[:] for v in me.vertices]); ev.to_mesh_clear(); return V
def hull(pts):
    pts = sorted(set(map(tuple, np.round(pts, 4))))
    def cr(o, a_, b): return (a_[0]-o[0])*(b[1]-o[1]) - (a_[1]-o[1])*(b[0]-o[0])
    lo = []
    for p in pts:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], p) <= 0: lo.pop()
        lo.append(p)
    up = []
    for p in reversed(pts):
        while len(up) >= 2 and cr(up[-2], up[-1], p) <= 0: up.pop()
        up.append(p)
    h = lo[:-1] + up[:-1]
    return abs(sum(h[i][0]*h[(i+1) % len(h)][1] - h[(i+1) % len(h)][0]*h[i][1] for i in range(len(h)))) / 2.0
A.aplica(arm, "idle", 0, 4, "se"); V0 = malha()
CX, CY = (V0[PES, 0].min() + V0[PES, 0].max()) / 2, (V0[PES, 1].min() + V0[PES, 1].max()) / 2
ESC = {d: 300.0 / np.ptp(tela(V0, d)[:, 1]) for d in ("se", "ne")}
BASE = {d: hull(tela(V0[PESO], d)) for d in ("se", "ne")}
def reach(V, d):
    t = tela(V, d); px0 = tela(np.array([[CX, CY, 0.0]]), d)[0, 0]
    return (t[:, 0].max() - px0) * ESC[d] / 45.25
def reach_idx(V, d, idx):
    t = tela(V, d); px0 = tela(np.array([[CX, CY, 0.0]]), d)[0, 0]
    return (t[idx, 0].max() - px0) * ESC[d] / 45.25
res = []
if modo == "roll":
    for k in (2, 3):
        for roll in range(-90, 91, 15):
            p = A.params("aviso_c", k, 4, "se"); p["d_roll"] = roll
            A.pose(arm, **p); V = malha()
            res.append((k, roll, round(hull(tela(V[PESO], "se")) / BASE["se"], 2), round(hull(tela(V[PESO], "ne")) / BASE["ne"], 2)))
if modo == "D":
    for fwd, o, lean, shx, bob in itertools.product((60, 80, 100), (-15, 0, 15), (20, 32), (0.0, 0.1, 0.2), (-0.03, -0.06)):
        p = A.params("ataque_d", 1, 6, "se"); p.update(e_fwd=fwd, e_out=o, lean=lean, shx=shx, bob=bob, pin=True, pd=(0, 0), pe=(0, 0))
        A.pose(arm, **p); V = malha()
        zt = float(V[LAM, 2].min() - V[PES, 2].min())
        res.append((round(float(reach_idx(V, "se", LAM)), 2), round(float(reach_idx(V, "ne", LAM)), 2), round(zt, 2), dict(e_fwd=fwd, e_out=o, lean=lean, shx=shx, bob=bob), round(float(reach(V, "se")), 2), round(float(reach(V, "ne")), 2)))
if modo == "A2":
    for twist, fwd, o, tw, shx in itertools.product((-20, -40, -60), (40, 70, 90), (10, 40, 62), (-40, 0, 40), (0.0, 0.1, 0.2)):
        p = A.params("ataque_a", 0, 3, "ne"); p.update(twist=twist, e_fwd=fwd, e_out=o, e_tw=tw, shx=shx, pin=True, bob=-0.03, pd=(0, 0), pe=(0, 0))
        A.pose(arm, **p); V = malha()
        res.append((round(float(reach_idx(V, "ne", LAM)), 2), round(float(reach(V, "ne")), 2), round(float(V[LAM, 2].min() - V[PES, 2].min()), 2), dict(twist=twist, e_fwd=fwd, e_out=o, e_tw=tw, shx=shx)))
if modo == "B":
    for o, ho, tw in itertools.product((75, 85, 92), (0, 26, 45), (78, 90)):
        p = A.params("ataque_b", 0, 6, "se"); p.update(d_out=o, d_haste_out=ho, d_tw=tw)
        A.pose(arm, **p); V = malha()
        res.append((round(float(reach_idx(V, "se", PESO)), 2), round(float(reach_idx(V, "ne", PESO)), 2), dict(d_out=o, d_haste_out=ho, d_tw=tw)))
if modo == "C":
    for fwd, o, lean in itertools.product((50, 60, 70, 80), (0, 15, 30), (16, 24)):
        p = A.params("ataque_c", 0, 3, "se"); p.update(d_fwd=fwd, d_out=o, lean=lean)
        A.pose(arm, **p); V = malha()
        zp = float(V[PESO, 2].min() - V[PES, 2].min())
        res.append((round(float(reach_idx(V, "se", PESO)), 2), round(float(reach_idx(V, "ne", PESO)), 2), round(zp, 2), dict(d_fwd=fwd, d_out=o, lean=lean)))
for r in res: print("S", r)
