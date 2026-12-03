# -*- coding: utf-8 -*-
"""folga_vigia.py -- <glb> <saida.json>
Por quadro: (1) folga do pendulo (so a haste/peso, sem o ombro) ao corpo; (2) folga das laminas ao corpo (unid. do modelo, corpo = 1.0 = 300 px; contato < 0.012 ~ 3.5 px);
(3) area projetada do peso do pendulo (casco convexo na tela se e ne) como fracao da do parado q0."""
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, numpy as np
from mathutils.kdtree import KDTree
import pose_lib as P
import anim_vigia as A
a = sys.argv[sys.argv.index("--") + 1:]
arm, ob = P.carrega(a[0])
vg = {g.index: g.name for g in ob.vertex_groups}
me0 = ob.data
dono = np.array([vg[max(v.groups, key=lambda x: x.weight).group] for v in me0.vertices])
P.zera(arm)
REST = np.array([(ob.matrix_world @ v.co)[:] for v in me0.vertices])
PEN_ALL = dono == "Pendulo"
OMBRO_D = np.array((arm.matrix_world @ arm.pose.bones["Braco_D"].head)[:])
PEN = np.where(PEN_ALL & (np.linalg.norm(REST - OMBRO_D, axis=1) > 0.14))[0]
PESO = np.where(PEN_ALL & (REST[:, 2] < -0.23) & (np.abs(REST[:, 1] + 0.42) < 0.09))[0]
LAM = np.where(np.isin(dono, ["Lamina_hora", "Lamina_minuto"]))[0]
CORPO = np.where(~np.isin(dono, ["Pendulo", "Braco_D", "Braco_E", "CuboLaminas", "Lamina_hora", "Lamina_minuto", "Chave"]))[0]
print("N", len(PEN), len(PESO), len(LAM), len(CORPO), flush=True)
def hull_area(pts):
    pts = sorted(set(map(tuple, np.round(pts, 4))))
    if len(pts) < 3: return 0.0
    def cross(o, a_, b): return (a_[0]-o[0])*(b[1]-o[1]) - (a_[1]-o[1])*(b[0]-o[0])
    lo = []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0: lo.pop()
        lo.append(p)
    up = []
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0: up.pop()
        up.append(p)
    h = lo[:-1] + up[:-1]
    return abs(sum(h[i][0]*h[(i+1) % len(h)][1] - h[(i+1) % len(h)][0]*h[i][1] for i in range(len(h)))) / 2.0
def tela(V, d):
    ang = math.radians(45 + 270 if d == "se" else 135 + 270)
    c, s = math.cos(ang), math.sin(ang)
    x = c*V[:, 0] - s*V[:, 1]; y = s*V[:, 0] + c*V[:, 1]
    return np.stack([x, 0.866*V[:, 2] + 0.5*y], 1)
def dist(ia, ib, V):
    kd = KDTree(len(ib))
    for j, i in enumerate(ib): kd.insert(V[i], j)
    kd.balance()
    return min(kd.find(V[i])[2] for i in ia)
res = {}; base = {}
for anim, n in A.QUADROS.items():
    for k in range(n):
        for d in ("se", "ne"):
            A.aplica(arm, anim, k, n, d)
            ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
            V = np.array([(ob.matrix_world @ v.co)[:] for v in me.vertices])
            ev.to_mesh_clear()
            ar = hull_area(tela(V[PESO], d))
            if anim == "idle" and k == 0: base[d] = ar
            r = res.setdefault(f"{anim}_{k}", {})
            r[f"peso_area_{d}"] = ar
            if d == "se":
                Vl = [tuple(v) for v in V]
                r["pendulo_corpo"] = round(float(dist(PEN[::3], CORPO[::3], Vl)), 4)
                r["laminas_corpo"] = round(float(dist(LAM[::3], CORPO[::3], Vl)), 4)
    print("F", anim, flush=True)
for key, r in res.items():
    for d in ("se", "ne"):
        r[f"peso_rel_{d}"] = round(r.pop(f"peso_area_{d}") / base[d], 2)
json.dump({"base_area": base, "quadros": res}, open(a[1], "w"), indent=1)
print("FOLGA_OK")
