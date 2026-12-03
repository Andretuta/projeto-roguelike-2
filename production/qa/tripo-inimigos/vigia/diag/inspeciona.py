import bpy, sys, json
import numpy as np
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\tools\blender")
import boneco_3d_para_tiras as B
pivo, arms, malhas, acoes = B._acoes_do_glb(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\vigia-multivista\vigia_rig_v1.glb")
print("ARMS", [a.name for a in arms], "ACOES", acoes)
arm = arms[0]
print("BONES", [b.name for b in arm.pose.bones])
for o in malhas:
    print("MALHA", o.name, len(o.data.vertices), [g.name for g in o.vertex_groups], [m.name for m in o.data.materials], [m.type for m in o.modifiers])
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, len(o.data.vertices) if o.type=="MESH" else "")
for im in bpy.data.images: print("IMG", im.name, im.size[:])
