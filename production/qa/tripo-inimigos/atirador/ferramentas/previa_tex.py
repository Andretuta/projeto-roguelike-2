"""previa_tex.py - confere a textura nova (Workbench): frente e costas, corpo e cabeca de perto.
blender -b --factory-startup --python previa_tex.py -- <glb> <saida_dir>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import pose_lib as P
glb, saida = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(saida, exist_ok=True)
arm, ob = P.carrega(glb)
P.zera(arm)
sc, cam = P.prepara_render((520, 640), ortho=1.25)
for nome, az, el, centro, orto in (("frente", -30, 8, (0, 0, 0.5), 1.25), ("costas", 150, 8, (0, 0, 0.5), 1.25),
                                   ("cab_frente", -30, 5, (0.03, 0, 0.9), 0.32), ("cab_costas", 150, 5, (-0.03, 0, 0.9), 0.32),
                                   ("ombros_costas", 160, 10, (-0.03, 0, 0.78), 0.45)):
    sc.camera.data.ortho_scale = orto
    P.aponta_cam(cam, Vector(centro), az, el)
    sc.render.filepath = os.path.join(saida, f"{nome}.png")
    bpy.ops.render.render(write_still=True)
print("PREVIA_TEX_OK")
