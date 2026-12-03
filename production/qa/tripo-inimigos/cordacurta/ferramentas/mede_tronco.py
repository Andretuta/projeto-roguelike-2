import bpy, sys, os, json, math
import numpy as np
a=sys.argv[sys.argv.index("--")+1:]
bpy.ops.import_scene.gltf(filepath=a[0])
m=max([o for o in bpy.data.objects if o.type=="MESH"], key=lambda o: len(o.data.vertices))
me=m.data
P=np.array([(m.matrix_world@v.co)[:] for v in me.vertices])
names={vg.index:vg.name for vg in m.vertex_groups}
W=np.zeros((len(P),len(names)))
for i,v in enumerate(me.vertices):
    for g in v.groups: W[i,g.group]=g.weight
col={n:W[:,i] for i,n in names.items()}
print("bones",list(names.values()))
corpo=col["Corpo"]>0.95
print("P bbox",P.min(0).round(3),P.max(0).round(3))
res=[]
for z0 in np.arange(0.22,0.66,0.04):
    s=corpo&(P[:,2]>=z0)&(P[:,2]<z0+0.04)
    if s.sum()<50: continue
    q=P[s]
    cx=(q[:,0].min()+q[:,0].max())/2; cy=(q[:,1].min()+q[:,1].max())/2
    res.append((z0+0.02,cx,cy,int(s.sum()),(q[:,0].max()-q[:,0].min()),(q[:,1].max()-q[:,1].min())))
for r in res: print("z=%.2f cx=%.3f cy=%.3f n=%d wx=%.3f wy=%.3f"%r)
z=np.array([r[0] for r in res]); cx=np.array([r[1] for r in res]); cy=np.array([r[2] for r in res])
kx=np.polyfit(z,cx,1)[0]; ky=np.polyfit(z,cy,1)[0]
print("TILT x: %.1f deg, y: %.1f deg"%(math.degrees(math.atan(kx)),math.degrees(math.atan(ky))))
