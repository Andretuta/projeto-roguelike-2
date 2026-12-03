"""fatias_y.py - extensao de cada fatia ao longo de Y (braco), sem a ilha da haste. blender -b --python fatias_y.py -- <glb>"""
import sys, json
import bpy, bmesh
import numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
ob = [o for o in bpy.data.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = ob
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
P = np.array([v.co[:] for v in ob.data.vertices])
for lado, (y0, y1) in (("DIREITO do boneco (y<0)", (-0.5, -0.1)), ("ESQUERDO do boneco (y>0)", (0.1, 0.5))):
    print(lado)
    for k in range(10):
        lo, hi = (y0 + (y1 - y0) * k / 10, y0 + (y1 - y0) * (k + 1) / 10)
        m = (P[:, 1] >= lo) & (P[:, 1] < hi) & ~((P[:, 0] < 0.0) & (P[:, 1] > -0.34) & (P[:, 1] < -0.2) & (P[:, 2] > 0.07))
        if m.any():
            c = P[m]; print("  y %.2f..%.2f n %5d x %.3f..%.3f z %.3f..%.3f" % (lo, hi, m.sum(), c[:,0].min(), c[:,0].max(), c[:,2].min(), c[:,2].max()))
