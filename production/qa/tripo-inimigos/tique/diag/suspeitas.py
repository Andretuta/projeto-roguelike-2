import sys, json
sys.path.insert(0, r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\ferramentas")
import numpy as np
import rig_tique as R
import bpy
GLB=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb"
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=GLB)
ob=[o for o in bpy.data.objects if o.type=="MESH"][0]; me=ob.data
co=np.array([tuple(ob.matrix_world@v.co) for v in me.vertices])
il=R._ilhas(me)
for i,c in enumerate(il):
    p=co[c]; ce=p.mean(0); d=np.linalg.norm(p.max(0)-p.min(0))
    if d<=0.30 and not (ce[2]>0.44 and abs(ce[0])<0.07):
        fora=(abs(ce[0])>0.20) or (ce[2]<0.27)
        if fora and abs(ce[0])<0.27 and ce[2]>0.255:
            print("SUSPEITA", i, len(c), "centro", ce.round(2), "min", p.min(0).round(2), "max", p.max(0).round(2))
