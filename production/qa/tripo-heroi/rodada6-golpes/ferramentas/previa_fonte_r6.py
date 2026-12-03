# Prévia sem janela da FONTE (manequim UAL2) nos mesmos quadros do ataque1 da rodada 6, câmera do jogo
# (elevação 30°, ortográfica), para comparar com o herói transferido. Espada = eixo Z local de hand_r.
#   blender -b --factory-startup -P previa_fonte_r6.py -- <glb> <saida> <azimute_graus>
import math
import os
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
glb, saida, az_g = argv[0], argv[1], float(argv[2])
os.makedirs(saida, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.render.resolution_x = 420
sc.render.resolution_y = 420
sc.display.shading.light = "STUDIO"
sc.display.shading.show_object_outline = True
sc.display.shading.color_type = "SINGLE"
sc.display.shading.single_color = (0.82, 0.78, 0.70)
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0.08, 0.10, 0.16)
cam_d = bpy.data.cameras.new("c")
cam_d.type = "ORTHO"
cam_d.ortho_scale = 3.4
cam = bpy.data.objects.new("c", cam_d)
sc.collection.objects.link(cam)
sc.camera = cam
bpy.ops.mesh.primitive_cube_add(size=1)
esp = bpy.context.object
esp.scale = (0.025, 0.06, 0.9)
esp.parent = arm
esp.parent_type = "BONE"
esp.parent_bone = "hand_r"
ad = arm.animation_data or arm.animation_data_create()
for tr in list(ad.nla_tracks):
    tr.mute = True
QUADROS = [("Sword_Regular_A", 2.5), ("Sword_Regular_A", 4.5), ("Sword_Regular_A", 6.0), ("Sword_Regular_A", 6.75),
           ("Sword_Regular_A", 7.5), ("Sword_Regular_A", 9.0), ("Sword_Regular_A_Rec", 3.0), ("Sword_Regular_A_Rec", 6.0)]
for k, (nome, f) in enumerate(QUADROS):
    act = bpy.data.actions[nome]
    ad.action = act
    if getattr(act, "slots", None):
        ad.action_slot = act.slots[0]
    sc.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
    bpy.context.view_layer.update()
    # espada: do punho ao longo do Z local da mão (o mesmo eixo usado no herói)
    hm = arm.matrix_world @ arm.pose.bones["hand_r"].matrix
    esp.matrix_world = hm @ __import__("mathutils").Matrix.Translation((0, 0, 0.45)) @ __import__("mathutils").Matrix.Diagonal((0.025, 0.06, 0.9, 1))
    pel = arm.matrix_world @ arm.pose.bones["pelvis"].head
    az = math.radians(az_g)
    el = math.radians(30)
    d = Vector((math.cos(el) * math.sin(az), -math.cos(el) * math.cos(az), math.sin(el)))
    alvo = Vector((pel.x, pel.y, 0.85))
    cam.location = alvo + d * 10
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(saida, "fonte_%02d.png" % k)
    bpy.ops.render.render(write_still=True)
print("PREVIA_FONTE_OK")
