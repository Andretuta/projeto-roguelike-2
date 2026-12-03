import sys, os, json, math, itertools
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
a = sys.argv[sys.argv.index("--") + 1:]
arm, ob = P.carrega(a[0])
vg = {g.index: g.name for g in ob.vertex_groups}
dono = np.array([vg[max(v.groups, key=lambda x: x.weight).group] for v in ob.data.vertices])
PES = np.where(np.isin(dono, ["Pe_D", "Pe_E"]))[0]
def tela(V, d):
    ang = math.radians((45 if d == "se" else 135) + 270); c, s = math.cos(ang), math.sin(ang)
    return np.stack([c*V[:, 0] - s*V[:, 1], 0.866*V[:, 2] + 0.5*(s*V[:, 0] + c*V[:, 1])], 1)
def malha():
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
    V = np.array([(ob.matrix_world @ v.co)[:] for v in me.vertices]); ev.to_mesh_clear(); return V
A.aplica(arm, "idle", 0, 4, "se"); V0 = malha()
CX, CY = (V0[PES, 0].min() + V0[PES, 0].max()) / 2, (V0[PES, 1].min() + V0[PES, 1].max()) / 2
ESC = {d: 300.0 / np.ptp(tela(V0, d)[:, 1]) for d in ("se", "ne")}
def reach(V, d, idx=None):
    t = tela(V, d); px0 = tela(np.array([[CX, CY, 0.0]]), d)[0, 0]
    return (t[:, 0].max() - px0) * ESC[d] / 45.25
modo = a[1]
out = []
if modo == "A":   # ataque A ne: braco esquerdo para a frente/direita da tela
    for twist, fwd, o, tw, shx in itertools.product((-20, -40, -60), (50, 70, 90), (10, 30, 50, 62), (-40, 0, 40), (0.0, 0.10, 0.2)):
        p = A.params("ataque_a", 0, 3, "ne"); p.update(twist=twist, e_fwd=fwd, e_out=o, e_tw=tw, shx=shx)
        A.pose(arm, **p); V = malha()
        out.append((round(float(reach(V, "ne")), 2), dict(twist=twist, e_fwd=fwd, e_out=o, e_tw=tw, shx=shx), round(float(tela(V, "ne")[:, 1].max() - tela(V, "ne")[PES, 1].min()) * ESC["ne"])))
out.sort(key=lambda r: -r[0])
for r in out[:25]: print("B", r)
