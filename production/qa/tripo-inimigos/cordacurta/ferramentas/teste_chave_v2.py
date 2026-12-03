# -*- coding: utf-8 -*-
"""teste_chave_v2.py - fotografa o giro da chave (0, 45, 90, 135 deg) de costas e de lado numa passada so."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
import pose_lib as P
import anim_cordacurta as A

glb, saida = [os.path.abspath(x) for x in sys.argv[sys.argv.index("--") + 1:][:2]]
os.makedirs(saida, exist_ok=True)
arm, m = P.carrega(glb)
# Liga preserve_volume (Dual Quaternion) no modificador Armature para evitar candy-wrapper
for mod in m.modifiers:
    if mod.type == "ARMATURE":
        mod.use_deform_preserve_volume = True
sc, cam = P.prepara_render(res=(420, 420), ortho=0.55)
sc.display.shading.light = "FLAT"; sc.view_settings.view_transform = "Standard"
alvo = Vector((-0.05, -0.12, 0.60))
for deg in (0, 45, 90, 135):
    A.pose(arm, chave=float(deg))
    for nome, (az, el) in {"costas": (270, 10), "lado": (0, 5)}.items():
        P.aponta_cam(cam, alvo, az, elev=el, dist=4)
        sc.render.filepath = os.path.join(saida, f"chv2_{nome}_{deg:03d}.png")
        bpy.ops.render.render(write_still=True)
print("CHV2_OK")
