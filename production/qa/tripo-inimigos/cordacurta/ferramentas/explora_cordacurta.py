# -*- coding: utf-8 -*-
"""explora_cordacurta.py - Blender -b: posicao dos ossos chave, cor da textura por vertice, onde esta o latao da chave.
Uso: blender -b --factory-startup --python este.py -- <glb> <saida.json>"""
import bpy, sys, json, math
import numpy as np
from mathutils import Vector
glb, out = sys.argv[sys.argv.index("--")+1:][:2]
bpy.ops.import_scene.gltf(filepath=glb)
arm=[o for o in bpy.data.objects if o.type=="ARMATURE"][0]
m=max([o for o in bpy.data.objects if o.type=="MESH"],key=lambda o:len(o.data.vertices))
me=m.data
img=[i for i in bpy.data.images if i.size[0]>100][0]
W,H=img.size; px=np.array(img.pixels[:]).reshape(H,W,4)
uv=me.uv_layers.active.data
col=np.zeros((len(me.vertices),3)); cnt=np.zeros(len(me.vertices))
for l in me.loops:
    u=uv[l.index].uv; x=int(u.x*(W-1))%W; y=int(u.y*(H-1))%H
    col[l.vertex_index]+=px[y,x,:3]; cnt[l.vertex_index]+=1
col/=np.maximum(cnt,1)[:,None]
P=np.array([ (m.matrix_world@v.co)[:] for v in me.vertices])
r,g,b=col[:,0],col[:,1],col[:,2]
brass=(r>0.5)&(g>0.35)&(b<0.35)&(r-b>0.3)&(g/np.maximum(r,1e-3)>0.62)
res={"brass_n":int(brass.sum())}
if brass.sum():
    B=P[brass]; res["brass_min"]=B.min(0).round(3).tolist(); res["brass_max"]=B.max(0).round(3).tolist(); res["brass_med"]=np.median(B,0).round(3).tolist()
    top=brass&(P[:,2]>0.45)
    res["brass_topo_n"]=int(top.sum())
    if top.sum():
        T=P[top]; res["topo_min"]=T.min(0).round(3).tolist(); res["topo_max"]=T.max(0).round(3).tolist()
vg={g.index:g.name for g in m.vertex_groups}
def dom(i):
    gs=[(g.weight,vg[g.group]) for g in me.vertices[i].groups]
    return max(gs)[1] if gs else None
if brass.sum():
    d={}
    for i in np.where(brass&(P[:,2]>0.45))[0]:
        k=dom(i); d[k]=d.get(k,0)+1
    res["latao_topo_dom"]=d
res["ossos"]={b.name:{"h":[round(x,3) for x in (arm.matrix_world@b.head_local)],"t":[round(x,3) for x in (arm.matrix_world@b.tail_local)]} for b in arm.data.bones if not any(s in b.name for s in("Twist","Ring","Mid","Index","Pinky","Thumb","Eye","Share"))}
res["bbox"]=[P.min(0).round(3).tolist(),P.max(0).round(3).tolist()]
# regioes por osso dominante: bbox
reg={}
for i in range(len(me.vertices)):
    k=dom(i); reg.setdefault(k,[]).append(i)
res["regioes"]={k:{"n":len(v),"min":P[v].min(0).round(2).tolist(),"max":P[v].max(0).round(2).tolist()} for k,v in reg.items() if k and len(v)>300}
# ambar (olho)
amb=(r>0.7)&(g>0.4)&(g<0.7)&(b<0.2)&(~brass)
res["ambar_n"]=int(amb.sum())
if amb.sum(): res["ambar_med"]=np.median(P[amb],0).round(3).tolist()
json.dump(res,open(out,"w"),indent=1)
print("EXPLORA_OK")
