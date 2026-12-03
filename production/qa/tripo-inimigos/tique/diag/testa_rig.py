import sys, math, json
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\ferramentas")
import bpy
from mathutils import Vector
import rig_tique as R
import pose_lib as P
GLB=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb"
arm, ob, info = R.monta(GLB)
print("INFO", json.dumps(info["grupo_contagem"]))
for p,d in info["pernas"].items(): print("PERNA", p, [round(x,2) for x in d["h"]], [round(x,2) for x in d["j"]], [round(x,2) for x in d["t"]], round(d["L"],2))
sc=bpy.context.scene
sc.render.engine="BLENDER_WORKBENCH"; sc.render.resolution_x=600; sc.render.resolution_y=600
sc.display.shading.light="STUDIO"; sc.display.shading.color_type="TEXTURE"
sc.world=bpy.data.worlds.new("w"); sc.world.color=(0.5,0.52,0.56)
cd=bpy.data.cameras.new("c"); cd.type="ORTHO"; cd.ortho_scale=1.3
cam=bpy.data.objects.new("c",cd); sc.collection.objects.link(cam); sc.camera=cam
c0=Vector((0,0,0.33))
def foto(nome, pos):
    cam.location=pos; cam.rotation_euler=(c0-Vector(pos)).to_track_quat("-Z","Y").to_euler()
    sc.render.filepath=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\diag\r_%s.png"%nome
    bpy.ops.render.render(write_still=True)
P.zera(arm); foto("rep", (0.001,0,5))
Z=Vector((0,0,1)); X=Vector((1,0,0))
P.gira(arm,"Coxa_E1",Z,25)
P.gira(arm,"Coxa_D2",Z,-25)
P.gira(arm,"Coxa_E3",Z,-25)
foto("pose", (0.001,0,5))
P.zera(arm)
P.gira(arm,"Coxa_E1",X,-30)   # levanta (gira em torno de X no quadril)
P.gira(arm,"Coxa_D3",X,30)
foto("lev", (0.001,-5,0.2))
