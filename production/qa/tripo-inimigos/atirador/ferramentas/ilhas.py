import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import pose_lib as P
glb=sys.argv[sys.argv.index("--")+1]
arm,ob=P.carrega(glb)
me=ob.data; n=len(me.vertices)
V=np.array([v.co[:] for v in me.vertices])
# solda virtual por posição
key=np.round(V*1e4).astype(np.int64); _,uid=np.unique(key,axis=0,return_inverse=True)
par=list(range(uid.max()+1))
def f(a):
    while par[a]!=a: par[a]=par[par[a]]; a=par[a]
    return a
for e in me.edges:
    a,b=f(uid[e.vertices[0]]),f(uid[e.vertices[1]])
    if a!=b: par[a]=b
comp=np.array([f(u) for u in uid]); ids,cnt=np.unique(comp,return_counts=True)
vg={g.index:g.name for g in ob.vertex_groups}
print("ilhas",len(ids))
for i in np.argsort(-cnt)[:12]:
    m=comp==ids[i]; 
    dom={}
    for vi in np.where(m)[0][::7]:
        gs=sorted(((g.weight,vg[g.group]) for g in me.vertices[vi].groups),reverse=True)
        if gs: dom[gs[0][1]]=dom.get(gs[0][1],0)+1
    top=sorted(dom.items(),key=lambda kv:-kv[1])[:4]
    print(cnt[i],np.round(V[m].min(0),2),np.round(V[m].max(0),2),top)
