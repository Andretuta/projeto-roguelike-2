# -*- coding: utf-8 -*-
"""ilhas_cc.py - Blender -b: ilhas de malha (vertices soldados por posicao) do Corda-Curta, com caixa e cor media."""
import bpy, sys, json
import numpy as np
glb,out=sys.argv[sys.argv.index("--")+1:][:2]
bpy.ops.import_scene.gltf(filepath=glb)
m=max([o for o in bpy.data.objects if o.type=="MESH"],key=lambda o:len(o.data.vertices)); me=m.data
P=np.array([(m.matrix_world@v.co)[:] for v in me.vertices])
key={}
for i,p in enumerate(P): key.setdefault(tuple(np.round(p,4)),[]).append(i)
rep=np.zeros(len(P),int); idx=0
for k,vs in key.items():
    for v in vs: rep[v]=vs[0]
par=list(range(len(P)))
def f(x):
    while par[x]!=x: par[x]=par[par[x]]; x=par[x]
    return x
for e in me.edges:
    a,b=f(rep[e.vertices[0]]),f(rep[e.vertices[1]])
    if a!=b: par[a]=b
lab=np.array([f(rep[i]) for i in range(len(P))])
us,cnt=np.unique(lab,return_counts=True)
o=np.argsort(-cnt)
res=[]
for j in o[:25]:
    s=lab==us[j]; res.append({"n":int(cnt[j]),"min":P[s].min(0).round(3).tolist(),"max":P[s].max(0).round(3).tolist()})
json.dump({"ilhas":len(us),"top":res},open(out,"w"),indent=1)
print("ILHAS",len(us))
