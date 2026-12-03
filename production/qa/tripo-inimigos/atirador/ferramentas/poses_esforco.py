# -*- coding: utf-8 -*-
"""poses_esforco.py - poses de esforço do Atirador (antes/depois de conserto de pesos), 3 vistas cada.
blender -b --factory-startup --python poses_esforco.py -- <glb> <pasta_saida> <rotulo>"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import pose_lib as P

glb, saida, rot = sys.argv[sys.argv.index("--") + 1:][:3]
os.makedirs(saida, exist_ok=True)
arm, ob = P.carrega(glb)
sc, cam = P.prepara_render()

def pose(tag):
    P.zera(arm)
    if tag == "descanso":
        return
    if tag == "bracos_no_alto":
        for n in ("L_Upperarm", "R_Upperarm"):
            P.gira_ate(arm, n, P.VF, 115, lambda p: p.z)
    elif tag == "passo_fundo":
        P.gira_ate(arm, "L_Thigh", P.VL, 65, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Calf", P.VL, 60, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Thigh", P.VL, 35, lambda p: -p.dot(P.VF))
    elif tag == "corrida":
        P.gira_ate(arm, "L_Thigh", P.VL, 40, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Calf", P.VL, 35, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Thigh", P.VL, 30, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Calf", P.VL, 50, lambda p: -p.dot(P.VF))
        P.gira_ate(arm, "R_Upperarm", P.VL, 40, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Upperarm", P.VL, 40, lambda p: -p.dot(P.VF))
    elif tag == "torcao_mira":
        for n in ("Waist", "Spine01", "Spine02"):
            P.gira(arm, n, P.VZ, 22)
        P.gira_ate(arm, "L_Upperarm", P.VL, 80, lambda p: p.dot(P.VF))
        P.gira_ate(arm, "L_Upperarm", P.VF, 35, lambda p: p.z)

tags = ["descanso", "bracos_no_alto", "passo_fundo", "corrida", "torcao_mira"]
centro = Vector((0, 0, 0.5))
for tag in tags:
    pose(tag)
    for nome, az in (("frente", 0), ("tres_quartos", 40), ("costas", 180)):
        P.aponta_cam(cam, centro, az)
        sc.render.filepath = os.path.join(saida, f"{rot}_{tag}_{nome}.png")
        bpy.ops.render.render(write_still=True)
print("POSES_OK")
