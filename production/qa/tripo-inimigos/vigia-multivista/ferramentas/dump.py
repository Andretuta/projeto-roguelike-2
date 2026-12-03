import sys, bpy, bmesh, numpy as np
src=sys.argv[sys.argv.index("--")+1]; out=sys.argv[sys.argv.index("--")+2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ob=[o for o in bpy.data.objects if o.type=="MESH"][0]
bpy.context.view_layer.objects.active=ob
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bm=bmesh.new(); bm.from_mesh(ob.data)
bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=1e-5)
bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
uvl=bm.loops.layers.uv.active
V=np.array([v.co[:] for v in bm.verts],dtype=np.float32)
F=np.array([[v.index for v in f.verts] for f in bm.faces],dtype=np.int32)
UV=np.array([[l[uvl].uv[:] for l in f.loops] for f in bm.faces],dtype=np.float32)
np.savez(out,V=V,F=F,UV=UV)
print("DUMP",V.shape,F.shape,UV.shape)
