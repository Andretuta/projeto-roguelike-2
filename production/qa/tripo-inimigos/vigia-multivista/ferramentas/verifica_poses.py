import sys, os, bpy, numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a[0]))
m = [o for o in bpy.data.objects if o.type == "MESH" and len(o.data.vertices) > 1000][0]
print("ACOES", [x.name for x in bpy.data.actions], "frames", [int(x.frame_range[1]) for x in bpy.data.actions])
sc = bpy.context.scene
for f in (1, 2, 3, 6, 14):
    sc.frame_set(f); dg = bpy.context.evaluated_depsgraph_get(); ev = m.evaluated_get(dg); me = ev.to_mesh()
    P = np.array([v.co[:] for v in me.vertices]); ev.to_mesh_clear()
    print("FRAME", f, "min", P.min(0).round(3), "max", P.max(0).round(3))
