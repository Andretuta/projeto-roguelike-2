# -*- coding: utf-8 -*-
"""Reduz a malha de um GLB (com ou sem esqueleto) para perto de N triangulos, guardando UV, textura e pesos.
Uso: blender -b --factory-startup --python reduz_malha.py -- <glb_entrada> <glb_saida> <triangulos>"""
import os, sys
import bpy
a = sys.argv[sys.argv.index("--") + 1:]
ent, sai, alvo = os.path.abspath(a[0]), os.path.abspath(a[1]), int(a[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ent)
for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
    ob.data.calc_loop_triangles(); n = len(ob.data.loop_triangles)
    if n <= alvo: continue
    bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new("reduz", "DECIMATE"); m.ratio = alvo / n; m.use_collapse_triangulate = True
    # o modificador de armadura tem de ficar por ultimo
    while ob.modifiers[0].name != "reduz":
        bpy.ops.object.modifier_move_up(modifier="reduz")
    bpy.ops.object.modifier_apply(modifier="reduz")
    ob.data.calc_loop_triangles(); print("REDUZIDO", ob.name, n, "->", len(ob.data.loop_triangles))
bpy.ops.export_scene.gltf(filepath=sai, export_format="GLB", export_animations=True, export_skins=True)
print("SALVO", sai)
