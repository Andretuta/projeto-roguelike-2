import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import pose_lib as P
arm, ob = P.carrega(sys.argv[sys.argv.index("--")+1]); me = ob.data
vg = {g.index: g.name for g in ob.vertex_groups}
V = np.array([v.co[:] for v in me.vertices])
w = np.array([sum(g.weight for g in v.groups if vg[g.group] == "L_Hand") for v in me.vertices])
B = V[w > 0.6]; print("verts besta", len(B), "centro", B.mean(0).round(3), "min", B.min(0).round(3), "max", B.max(0).round(3))
c = B.mean(0); u, s, vt = np.linalg.svd(B - c, full_matrices=False); ax = vt[0]
if ax[0] < 0: ax = -ax
t = (B - c) @ ax; print("eixo", ax.round(3), "extremos", (c + ax * t.min()).round(3), (c + ax * t.max()).round(3), "comprimento", round(float(t.max() - t.min()), 3))
b = arm.data.bones
for n in ("L_Hand", "L_Forearm", "L_Upperarm", "L_Clavicle", "R_Hand", "R_Forearm", "R_Upperarm", "Head", "Spine02", "L_Foot", "R_Foot"):
    print(n, np.array(b[n].head_local).round(3), np.array(b[n].tail_local).round(3))
# largura em y ao longo do eixo (limbos do arco)
for q in np.linspace(t.min(), t.max(), 9):
    m = np.abs(t - q) < 0.015; 
    if m.any(): print(round(q, 3), (c + ax*q).round(3), "largura y", round(float(B[m][:,1].max() - B[m][:,1].min()), 3))
