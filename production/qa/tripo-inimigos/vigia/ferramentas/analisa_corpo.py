# -*- coding: utf-8 -*-
import sys, bpy, bmesh, json
import numpy as np
a = sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
ob=[o for o in bpy.context.scene.objects if o.type=="MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in ob: o.select_set(True)
bpy.context.view_layer.objects.active=ob[0]
bpy.ops.object.join(); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
o=bpy.context.object
P=np.array([v.co[:] for v in o.data.vertices])
def box(n,x0,x1,y0,y1,z0,z1):
    m=(P[:,0]>=x0)&(P[:,0]<=x1)&(P[:,1]>=y0)&(P[:,1]<=y1)&(P[:,2]>=z0)&(P[:,2]<=z1)
    q=P[m]
    print(n,"n=",m.sum(),"x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f"%(q[:,0].min(),q[:,0].max(),q[:,1].min(),q[:,1].max(),q[:,2].min(),q[:,2].max()) if m.any() else "")
    return q
# torso frontal: caixa grande
q=box("torso",-0.4,0.4,-0.14,0.14,-0.1,0.19)
h,e=np.histogram(q[:,0],bins=np.arange(-0.3,0.34,0.02))
print("hist x torso:",[(round(ee,2),int(hh)) for hh,ee in zip(h,e)])
q=box("chave peito",0.0,0.4,-0.10,0.06,-0.06,0.13)
h,e=np.histogram(q[:,0],bins=np.arange(0.0,0.34,0.01))
print("hist x chave:",[(round(ee,2),int(hh)) for hh,ee in zip(h,e)])
box("ombreira dir",-0.4,0.4,-0.38,-0.15,0.04,0.21)
box("ombreira esq",-0.4,0.4,0.15,0.38,0.04,0.21)
box("costas",-0.4,-0.1,-0.14,0.14,-0.1,0.19)
