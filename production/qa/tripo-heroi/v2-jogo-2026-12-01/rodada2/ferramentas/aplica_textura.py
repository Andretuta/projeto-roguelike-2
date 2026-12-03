# -*- coding: utf-8 -*-
"""Troca a textura de cor de um GLB (com esqueleto) por um PNG e apaga a esfera auxiliar (Icosphere) se houver.
Uso: blender -b --factory-startup --python aplica_textura.py -- <glb_in> <png> <glb_out>"""
import os, sys
import bpy
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a[0]))
for o in [o for o in bpy.data.objects if o.type == "MESH" and len(o.data.vertices) < 100]:
    bpy.data.objects.remove(o, do_unlink=True)
novo = bpy.data.images.load(os.path.abspath(a[1])); novo.colorspace_settings.name = "sRGB"; novo.pack()
n = 0
for m in bpy.data.materials:
    for nd in (m.node_tree.nodes if m.use_nodes else []):
        if nd.type == "TEX_IMAGE": nd.image = novo; n += 1
bpy.ops.export_scene.gltf(filepath=os.path.abspath(a[2]), export_format="GLB", export_animations=False, export_skins=True)
print("APLICA_OK trocadas", n)
