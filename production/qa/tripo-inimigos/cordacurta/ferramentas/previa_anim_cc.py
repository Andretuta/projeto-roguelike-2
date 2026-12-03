# -*- coding: utf-8 -*-
"""previa_anim_cc.py - Blender -b (Workbench, rapido): fotografa os quadros de cada animacao num 3/4 e de lado.
blender -b --factory-startup --python este.py -- <glb_rig> <pasta_saida> [anims=idle,andar,...] [az=55] [lean0=0]"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, math
from mathutils import Vector
import pose_lib as P
import anim_cordacurta as A
a = sys.argv[sys.argv.index("--") + 1:]
glb, saida = os.path.abspath(a[0]), os.path.abspath(a[1]); kv = dict(x.split("=", 1) for x in a[2:])
os.makedirs(saida, exist_ok=True)
arm, m = P.carrega(glb)
anims = kv.get("anims", ",".join(A.ANIMS)).split(",")
azs = [float(x) for x in kv.get("az", "55").split(",")]
lean0 = float(kv["lean0"]) if "lean0" in kv else None
sc, cam = P.prepara_render(res=(360, 440), ortho=1.25)
sc.display.shading.light = "FLAT"; sc.view_settings.view_transform = "Standard"
for anim in anims:
    n = A.QUADROS[anim]
    for k in range(n):
        A.aplica(arm, anim, k, n, lean0)
        for az in azs:
            P.aponta_cam(cam, Vector((-0.1, 0.1, 0.38)), az, elev=18, dist=5)
            sc.render.filepath = os.path.join(saida, f"{anim}_{k:02d}_az{int(az)}.png"); bpy.ops.render.render(write_still=True)
print("PREVIA_OK")
