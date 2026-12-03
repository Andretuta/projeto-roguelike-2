import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import pose_lib as P
glb, saida = sys.argv[sys.argv.index("--")+1:][:2]
arm, ob = P.carrega(glb)
sc, cam = P.prepara_render((600, 800), ortho=1.15)
c = Vector((0, 0, 0.5))
for nome, az in (("frente", 0), ("tq_frente", 45), ("lado", 90), ("tq_costas", 135), ("costas", 180), ("tq_costas2", -135)):
    P.aponta_cam(cam, c, az, elev=30); sc.render.filepath = f"{saida}_{nome}.png"; bpy.ops.render.render(write_still=True)
print("VISTAS_OK")
