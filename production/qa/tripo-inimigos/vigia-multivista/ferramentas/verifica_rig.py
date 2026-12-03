import sys, os, bpy, numpy as np
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(a[0]))
arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]; ms = [o for o in bpy.data.objects if o.type == "MESH"]
print("ARMATURES", [o.name for o in arms], "MESHES", [(o.name, len(o.data.vertices)) for o in ms])
ar = arms[0]
print("BONES", [b.name for b in ar.data.bones])
m = [o for o in ms if len(o.data.vertices) > 1000][0]
vgn = [g.name for g in m.vertex_groups]
print("VGROUPS", vgn)
# pesos: cada vertice tem exatamente 1 grupo com peso 1.0?
cnt = {}; bad = 0
for v in m.data.vertices:
    gs = [(g.group, g.weight) for g in v.groups if g.weight > 1e-4]
    if len(gs) != 1 or abs(gs[0][1] - 1.0) > 1e-3: bad += 1
print("VERTS_SEM_PESO_100PCT_EM_1_OSSO", bad, "de", len(m.data.vertices))
print("ACTIONS", [(x.name, len(x.fcurves) if hasattr(x, 'fcurves') else '?') for x in bpy.data.actions])
dg = bpy.context.evaluated_depsgraph_get()
def bbox():
    dg = bpy.context.evaluated_depsgraph_get(); ev = m.evaluated_get(dg); me = ev.to_mesh()
    P = np.array([v.co[:] for v in me.vertices]); ev.to_mesh_clear(); return P
P0 = bbox(); print("BBOX_REPOUSO", P0.min(0).round(3), P0.max(0).round(3))
pb = ar.pose.bones["Pendulo"]; pb.rotation_mode = "XYZ"
import math
pb.rotation_euler = (0, math.radians(60), 0); bpy.context.view_layer.update()
P1 = bbox(); print("BBOX_PENDULO_GIRADO", P1.min(0).round(3), P1.max(0).round(3))
print("MOVEU", float(np.abs(P1 - P0).max()))
