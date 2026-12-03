# -*- coding: utf-8 -*-
"""foto_chave.py - Blender -b: fotos de perto da chave em varios angulos (diagnostico do eixo de giro).
blender -b --factory-startup --python este.py -- <glb_rig> <pasta_saida> [spin=0]"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
import pose_lib as P
import anim_cordacurta as A
a = sys.argv[sys.argv.index("--") + 1:]; glb, saida = os.path.abspath(a[0]), os.path.abspath(a[1]); kv = dict(x.split("=", 1) for x in a[2:])
os.makedirs(saida, exist_ok=True)
arm, m = P.carrega(glb)
sc, cam = P.prepara_render(res=(500, 500), ortho=0.55)
sc.display.shading.light = "FLAT"; sc.view_settings.view_transform = "Standard"
A.pose(arm, chave=float(kv.get("spin", "0")))
alvo = Vector((-0.05, -0.12, 0.6))
for nome, (az, el) in {"costas": (270, 10), "lado": (0, 5), "lado2": (180, 5), "cima": (270, 80), "frente3q": (60, 25)}.items():
    P.aponta_cam(cam, alvo, az, elev=el, dist=4)
    sc.render.filepath = os.path.join(saida, f"chave_{nome}.png"); bpy.ops.render.render(write_still=True)
print("FOTO_OK")
