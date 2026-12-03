import bpy, math
from mathutils import Vector, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb")
sc=bpy.context.scene
sc.render.engine="BLENDER_WORKBENCH"; sc.render.resolution_x=600; sc.render.resolution_y=600
sc.display.shading.light="STUDIO"; sc.display.shading.color_type="TEXTURE"
sc.world=bpy.data.worlds.new("w"); sc.world.color=(0.5,0.52,0.56)
cd=bpy.data.cameras.new("c"); cd.type="ORTHO"; cd.ortho_scale=1.3
cam=bpy.data.objects.new("c",cd); sc.collection.objects.link(cam); sc.camera=cam
c0=Vector((0,0,0.33))
views={"topo":(0,0,5,90,0,0),"lado_x+":(5,0,0.33,0),"lado_y-":(0,-5,0.33),"lado_x-":(-5,0,0.33),"lado_y+":(0,5,0.33)}
def aponta(pos):
    cam.location=pos; cam.rotation_euler=(c0-Vector(pos)).to_track_quat("-Z","Y").to_euler()
for nome,pos in (("topo",(0.001,0,5)),("x+",(5,0,0.7)),("x-",(-5,0,0.7)),("y-",(0,-5,0.7)),("y+",(0,5,0.7))):
    aponta(pos); sc.render.filepath=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\diag\v_%s.png"%nome
    bpy.ops.render.render(write_still=True)
