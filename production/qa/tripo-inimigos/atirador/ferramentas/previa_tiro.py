"""previa_tiro.py - confere a pose de mira nova: imagens (lado, 3/4, frente, costas) e medidas.
blender -b --factory-startup --python previa_tiro.py -- <glb> <pasta_saida> [u=1.0] [coice=0]"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Vector
import pose_lib as P, pose_tiro as T, anim_atirador as A
args = sys.argv[sys.argv.index("--") + 1:]
glb, saida = args[0], args[1]
kv = dict(a.split("=") for a in args[2:])
u = float(kv.get("u", "1")); co = float(kv.get("coice", "0"))
os.makedirs(saida, exist_ok=True)
arm, ob = P.carrega(glb)
vg = {g.index: g.name for g in ob.vertex_groups}
idx = np.array([i for i, v in enumerate(ob.data.vertices) if sum(g.weight for g in v.groups if vg[g.group] == "L_Hand") > 0.6])
P.zera(arm); T.guarda_repouso(arm)
A.pos_idle(arm, 0, 4)
A.mira_tiro(arm, u, coice=co)
res = {"joelho_frente_R": round(T.flexao_joelho(arm, "R"), 1), "joelho_tras_L": round(T.flexao_joelho(arm, "L"), 1),
       "dist_mao_direita_besta_m": {k: round(v, 3) for k, v in T.dist_mao_besta(arm, ob, idx).items()},
       "pe_R_z": round(P.cabeca(arm, "R_Foot").z, 3), "pe_L_z": round(P.cabeca(arm, "L_Foot").z, 3),
       "pe_R_xy": [round(c, 3) for c in P.cabeca(arm, "R_Foot")[:2]], "pe_L_xy": [round(c, 3) for c in P.cabeca(arm, "L_Foot")[:2]],
       "mao_E_head": [round(c, 3) for c in P.cabeca(arm, "L_Hand")], "mao_D_head": [round(c, 3) for c in P.cabeca(arm, "R_Hand")]}
print("MEDIDAS", json.dumps(res))
sc, cam = P.prepara_render((420, 520), ortho=1.35)
for vista, az, el in (("lado", -90, 0), ("tq", -45, 20), ("frente", 0, 5), ("costas", 180, 5), ("topo", -90, 80)):
    P.aponta_cam(cam, Vector((0, 0, 0.5)), az, el)
    sc.render.filepath = os.path.join(saida, f"tiro_{vista}.png")
    bpy.ops.render.render(write_still=True)
print("PREVIA_TIRO_OK")
