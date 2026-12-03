"""mede_esticamento.py - alongamento das arestas do casaco (z 0.12..0.66, fora da besta) nas poses de esforço. -- <glb> <rotulo> <saida.json>"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import pose_lib as P
glb, rot, out = sys.argv[sys.argv.index("--")+1:][:3]
arm, ob = P.carrega(glb)
me = ob.data; n = len(me.vertices)
E = np.array([e.vertices[:] for e in me.edges])
rest = np.array([v.co[:] for v in me.vertices])
vg = {g.index: g.name for g in ob.vertex_groups}
fing = np.zeros(n, bool)
for v in me.vertices:
    w = sum(g.weight for g in v.groups if any(k in vg[g.group] for k in ("Pinky","Ring","Mid","Index","Thumb","Hand")))
    fing[v.index] = w > 0.3
zc = rest[:, 2]
sel = (zc > 0.12) & (zc < 0.66) & ~fing
em = sel[E[:, 0]] & sel[E[:, 1]]
E = E[em]
L0 = np.linalg.norm(rest[E[:, 0]] - rest[E[:, 1]], axis=1); ok = L0 > 0.006; E = E[ok]; L0 = L0[ok]
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "poses_def.py")).read())
res = {}
for tag in TAGS:
    pose(arm, tag)
    dg = bpy.context.evaluated_depsgraph_get(); ev = ob.evaluated_get(dg)
    X = np.array([(v.co)[:] for v in ev.data.vertices])
    L = np.linalg.norm(X[E[:, 0]] - X[E[:, 1]], axis=1) / L0
    res[tag] = {"p99": round(float(np.percentile(L, 99)), 3), "max": round(float(L.max()), 2), "acima_1_5": int((L > 1.5).sum()), "acima_2": int((L > 2).sum()), "arestas": int(len(L))}
json.dump({rot: res}, open(out, "w"), indent=1); print("ESTIC", rot, json.dumps(res))
