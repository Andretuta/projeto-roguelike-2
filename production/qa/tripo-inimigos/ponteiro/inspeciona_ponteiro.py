import bpy, sys, numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index("--")+1])
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, tuple(round(x,3) for x in o.location), tuple(round(x,3) for x in o.scale), tuple(round(x,1) for x in o.rotation_euler))
    if o.type=="MESH":
        V=np.array([(o.matrix_world@v.co)[:] for v in o.data.vertices]); print(" verts",len(V),"min",V.min(0).round(3),"max",V.max(0).round(3), "mats",[m.name for m in o.data.materials])
        for m in o.data.materials:
            for n in m.node_tree.nodes:
                if n.type=="TEX_IMAGE": print(" tex", n.image.name, n.image.size[:])
                if n.type=="BSDF_PRINCIPLED": print(" base", tuple(round(x,3) for x in n.inputs["Base Color"].default_value), "linked", n.inputs["Base Color"].is_linked)
