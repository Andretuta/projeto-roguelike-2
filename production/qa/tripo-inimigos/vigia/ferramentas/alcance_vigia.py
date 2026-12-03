# -*- coding: utf-8 -*-
"""alcance_vigia.py <glb> <saida.json> [anims=ataque_a,...] : alcance horizontal do desenho para a DIREITA da tela em U (px de arte / 45,25), por quadro, se e ne,
contado a partir do centro dos pes (pivo). Usa a malha deformada (projecao ortografica 2:1 do jogo). Calibrado contra as medidas do atlas v3 (LEIA_ME da foto)."""
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
a = sys.argv[sys.argv.index("--") + 1:]
kv = dict(x.split("=", 1) for x in a[2:])
anims = kv.get("anims", "ataque_a,ataque_b,ataque_c,ataque_d,aviso_a,aviso_b,aviso_c,aviso_d").split(",")
for k_, v_ in kv.items():
    if k_.startswith("t_"): A.TUNE[k_[2:]] = float(v_)
arm, ob = P.carrega(a[0])
vg = {g.index: g.name for g in ob.vertex_groups}
dono = np.array([vg[max(v.groups, key=lambda x: x.weight).group] for v in ob.data.vertices])
PES = np.where(np.isin(dono, ["Pe_D", "Pe_E"]))[0]
def tela(V, d):
    ang = math.radians((45 if d == "se" else 135) + 270)
    c, s = math.cos(ang), math.sin(ang)
    return np.stack([c*V[:, 0] - s*V[:, 1], 0.866*V[:, 2] + 0.5*(s*V[:, 0] + c*V[:, 1])], 1)
def malha():
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
    V = np.array([(ob.matrix_world @ v.co)[:] for v in me.vertices]); ev.to_mesh_clear(); return V
A.aplica(arm, "idle", 0, 4, "se"); V0 = malha()
CX, CY = (V0[PES, 0].min() + V0[PES, 0].max()) / 2, (V0[PES, 1].min() + V0[PES, 1].max()) / 2
ESC = {}
for d in ("se", "ne"):
    t = tela(V0, d); ESC[d] = 300.0 / (t[:, 1].max() - t[:, 1].min())
res = {}
for anim in anims:
    n = A.QUADROS[anim]
    for k in range(n):
        for d in ("se", "ne"):
            A.aplica(arm, anim, k, n, d); V = malha(); t = tela(V, d)
            px0 = tela(np.array([[CX, CY, 0.0]]), d)[0, 0]
            dir_ = (t[:, 0].max() - px0) * ESC[d] / 45.25
            esq = (px0 - t[:, 0].min()) * ESC[d] / 45.25
            cima = (t[:, 1].max() - t[PES, 1].min()) * ESC[d]
            res.setdefault(f"{anim}_{d}", {})[k] = {"direita_U": round(float(dir_), 2), "esquerda_U": round(float(esq), 2), "topo_px": round(float(cima), 0)}
    print("ALC", anim, flush=True)
json.dump(res, open(a[1], "w"), indent=1)
for kk, v in res.items(): print("R", kk, {q: (x["direita_U"], x["esquerda_U"]) for q, x in v.items()})
