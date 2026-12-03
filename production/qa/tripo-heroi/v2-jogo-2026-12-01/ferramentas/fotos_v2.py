# -*- coding: utf-8 -*-
"""Fotos de um GLB (com ou sem esqueleto) de 6 lados, sem janela, com a cor da textura e sem luz.
Uso: blender -b --factory-startup --python fotos_modelo.py -- <glb> <pasta_saida> [prefixo]
Tambem escreve medidas.json (triangulos, caixa, altura, cabecas aproximadas nao: so a caixa)."""
import json, math, os, sys
import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
glb, saida = os.path.abspath(args[0]), os.path.abspath(args[1])
pref = args[2] if len(args) > 2 else "modelo"
os.makedirs(saida, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
malhas = [o for o in bpy.data.objects if o.type == "MESH" and len(o.data.vertices) > 100]; [bpy.data.objects.remove(o, do_unlink=True) for o in list(bpy.data.objects) if o.type == "MESH" and len(o.data.vertices) <= 100]
pts, tris = [], 0
for ob in malhas:
    ob.data.calc_loop_triangles(); tris += len(ob.data.loop_triangles)
    pts += [ob.matrix_world @ v.co for v in ob.data.vertices]
mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
c = (mn + mx) / 2; ext = mx - mn
R = {"malhas": len(malhas), "triangulos": tris, "min": list(mn), "max": list(mx), "tamanho": list(ext),
     "ossos": sum(len(o.data.bones) for o in bpy.data.objects if o.type == "ARMATURE"),
     "imagens": [[i.name, i.size[0], i.size[1]] for i in bpy.data.images]}
json.dump(R, open(os.path.join(saida, pref + "_medidas.json"), "w"), indent=1)

sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sh = sc.display.shading
sh.light = "FLAT"; sh.color_type = "TEXTURE"
sc.render.film_transparent = False
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.55, 0.57, 0.6)
sc.render.resolution_x = 900; sc.render.resolution_y = 1200
sc.view_settings.view_transform = "Standard"
cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"
cam_d.ortho_scale = max(ext.z, max(ext.x, ext.y) * 1.34) * 1.08
cam = bpy.data.objects.new("cam", cam_d); sc.collection.objects.link(cam); sc.camera = cam
alvo = bpy.data.objects.new("alvo", None); sc.collection.objects.link(alvo); alvo.location = c
tr = cam.constraints.new("TRACK_TO"); tr.target = alvo; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
D = max(ext) * 4
# eixo lateral = o mais largo (bracos abertos); a frente fica no outro eixo. O sinal da frente nao e
# garantido: as fotos saem como lado A e lado B e quem olha diz qual e a frente.
if ext.x >= ext.y:
    f, l = Vector((0, -1, 0)), Vector((1, 0, 0))
else:
    f, l = Vector((1, 0, 0)), Vector((0, 1, 0))
vistas = {"1_ladoA": f, "2_ladoB": -f, "3_perfil1": l, "4_perfil2": -l,
          "5_tres_quartos_A": f * 0.7 + l * 0.7 + Vector((0, 0, 0.45)),
          "6_tres_quartos_B": -f * 0.7 - l * 0.7 + Vector((0, 0, 0.45))}
for nome, d in vistas.items():
    v = Vector(d).normalized()
    cam.location = c + v * D
    sc.render.filepath = os.path.join(saida, "%s_%s.png" % (pref, nome))
    bpy.ops.render.render(write_still=True)
print("FOTOS_OK", json.dumps(R)[:400])

