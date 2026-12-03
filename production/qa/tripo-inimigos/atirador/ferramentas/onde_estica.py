import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import pose_lib as P
glb = sys.argv[sys.argv.index("--")+1]
arm, ob = P.carrega(glb); me = ob.data
E = np.array([e.vertices[:] for e in me.edges]); rest = np.array([v.co[:] for v in me.vertices])
vg = {g.index: g.name for g in ob.vertex_groups}
dom = [vg[max(v.groups, key=lambda g: g.weight).group] if len(v.groups) else "-" for v in me.vertices]
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "poses_def.py")).read())
pose(arm, "passo_fundo")
ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); X = np.array([v.co[:] for v in ev.data.vertices])
L0 = np.linalg.norm(rest[E[:,0]]-rest[E[:,1]], axis=1); L = np.linalg.norm(X[E[:,0]]-X[E[:,1]], axis=1)/np.maximum(L0,1e-6)
m = (L > 2) & (L0 > 1e-5)
from collections import Counter
c = Counter(); zs = []
for a, b in E[m]:
    c[tuple(sorted((dom[a], dom[b])))] += 1; zs.append(rest[a][2])
print("TOTAL", int(m.sum())); print(c.most_common(10)); print("z hist", np.histogram(zs, bins=[0,0.15,0.3,0.45,0.6,0.75,1.0])[0])
print("L0 medio", L0[m].mean())
