import sys, bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[sys.argv.index("--")+1])
for o in bpy.data.objects:
    if o.type=="ARMATURE":
        print("ARM", o.name, len(o.pose.bones), "loc", tuple(round(x,3) for x in o.location), "rot", tuple(round(x,3) for x in o.rotation_euler), "scale", tuple(round(x,3) for x in o.scale))
        for pb in o.pose.bones:
            h=o.matrix_world@pb.head; print("BONE %-22s pai=%-16s head=(%.3f,%.3f,%.3f)"%(pb.name, pb.parent.name if pb.parent else "-", *h))
print("ACTIONS")
for a in bpy.data.actions: print("ACT", a.name, [round(x) for x in a.frame_range])
print("FPS", bpy.context.scene.render.fps)
