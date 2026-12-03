# -*- coding: utf-8 -*-
"""foto_cam.py - fotos de um GLB (Workbench, cor da textura, sem luz) por camera livre, sem janela.
blender -b --factory-startup --python foto_cam.py -- <glb> <pasta_saida> <vista> [<vista> ...]
vista = nome:dx,dy,dz:cx,cy,cz:ortho   (dx,dy,dz = direcao da camera ao alvo; cx,cy,cz = centro; ortho = largura vista em m)"""
import os, sys
import bpy
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
glb, saida = os.path.abspath(a[0]), os.path.abspath(a[1])
os.makedirs(saida, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sh = sc.display.shading; sh.light = os.environ.get("FOTO_LUZ","FLAT"); sh.color_type = "TEXTURE"
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.55, 0.57, 0.6)
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x = 900; sc.render.resolution_y = 900
cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"
cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); sc.camera = cam
alvo = bpy.data.objects.new("alvo", None); sc.collection.objects.link(alvo)
tr = cam.constraints.new("TRACK_TO"); tr.target = alvo; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
for v in a[2:]:
    nome, d, c, o = v.split(":")
    d = Vector([float(x) for x in d.split(",")]).normalized(); c = Vector([float(x) for x in c.split(",")])
    alvo.location = c; cd.ortho_scale = float(o); cam.location = c + d * 5
    sc.render.filepath = os.path.join(saida, nome + ".png")
    bpy.ops.render.render(write_still=True)
print("FOTO_CAM_OK")
