# -*- coding: utf-8 -*-
"""monta.py - monta o GLB do Vigia a partir de mesh_new.npz + textura nova.
blender -b --factory-startup --python monta.py -- <glb_bruto> <npz> <textura.png> <saida.glb>"""
import sys, os, numpy as np, bpy
a = sys.argv[sys.argv.index("--") + 1:]
src, npz, tex, out = a[0], a[1], a[2], a[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
me = ob.data
d = np.load(npz)
V, F, UV = d["V"].astype(np.float64), d["F"], d["UV"]
me.clear_geometry()
me.from_pydata(V.tolist(), [], F.tolist())
me.update()
uvl = me.uv_layers.new(name="UVMap")
uvl.data.foreach_set("uv", UV.reshape(-1, 2).astype(np.float32).ravel())
for p in me.polygons:
    p.use_smooth = True
    p.material_index = 0
if not me.materials:
    raise SystemExit("sem material")
img = bpy.data.images.load(os.path.abspath(tex))
img.name = "Vigia_Textura_Ajustada"
img.pack()
for mat in bpy.data.materials:
    if mat.node_tree:
        for n in mat.node_tree.nodes:
            if n.type == "TEX_IMAGE":
                n.image = img
bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
bpy.context.view_layer.objects.active = ob
os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out), export_format="GLB", export_image_format="AUTO", use_selection=True)
me.calc_loop_triangles()
print("MONTA_OK tris", len(me.loop_triangles), "verts", len(me.vertices))
