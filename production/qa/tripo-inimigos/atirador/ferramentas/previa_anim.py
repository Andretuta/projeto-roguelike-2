"""previa_anim.py - folha de conferência rápida (Workbench) dos quadros de cada animação, vista lateral e 3/4.
blender -b --factory-startup --python previa_anim.py -- <glb> <pasta_saida> [anim ...]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import pose_lib as P
import anim_atirador as A

args = sys.argv[sys.argv.index("--") + 1:]
glb, saida = args[0], args[1]
os.makedirs(saida, exist_ok=True)
anims = {"idle": 4, "andar": 4, "aviso": 4, "ataque": 3, "dano": 2, "morte": 6}
sel = args[2:] or list(anims)
arm, ob = P.carrega(glb)
sc, cam = P.prepara_render((360, 420), ortho=1.35)
for an in sel:
    n = anims[an]
    for k in range(n):
        A.aplica(arm, an, k, n)
        for vista, az, el in (("lado", -90, 0), ("tq", -45, 25)):
            P.aponta_cam(cam, Vector((0, 0, 0.5)), az, el)
            sc.render.filepath = os.path.join(saida, f"{an}_{k}_{vista}.png")
            bpy.ops.render.render(write_still=True)
print("PREVIA_OK")
