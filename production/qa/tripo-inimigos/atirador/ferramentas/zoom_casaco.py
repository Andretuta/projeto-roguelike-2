import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import pose_lib as P
glb, saida, rot = sys.argv[sys.argv.index("--")+1:][:3]
os.makedirs(saida, exist_ok=True)
arm, ob = P.carrega(glb)
sc, cam = P.prepara_render((700, 700), ortho=0.75)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "poses_def.py")).read())
c = Vector((0, 0, 0.38))
for tag in ("passo_fundo", "corrida"):
    pose(arm, tag)
    for nome, az in (("frente", 0), ("tres_quartos", 40), ("costas", 180), ("lado", 90)):
        P.aponta_cam(cam, c, az); sc.render.filepath = os.path.join(saida, f"{rot}_{tag}_{nome}.png"); bpy.ops.render.render(write_still=True)
print("ZOOM_OK")
