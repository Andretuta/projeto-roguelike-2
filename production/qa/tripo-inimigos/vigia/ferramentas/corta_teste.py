# -*- coding: utf-8 -*-
"""corta_teste.py <glb_in> <glb_out> ymax zmax [ymin]  - apaga faces com TODOS os vertices em y<ymax e z<zmax (teste de corte do braco direito)."""
import sys, bpy, bmesh
a = sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
ob=[o for o in bpy.context.scene.objects if o.type=="MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in ob: o.select_set(True)
bpy.context.view_layer.objects.active=ob[0]
bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
o=bpy.context.object
bm=bmesh.new(); bm.from_mesh(o.data)
ymax,zmax=float(a[2]),float(a[3])
dv=[v for v in bm.verts if v.co.y<ymax and v.co.z<zmax and not (v.co.x<0 and -0.34<v.co.y<-0.2 and v.co.z>0.07)]
bmesh.ops.delete(bm,geom=dv,context="VERTS")
bm.to_mesh(o.data); bm.free()
bpy.ops.export_scene.gltf(filepath=a[1],export_format="GLB",export_image_format="AUTO")
print("OK")
