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
bm=bmesh.new(); bm.from_mesh(o.data)
bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5)
bm.verts.ensure_lookup_table()
print("verts",len(bm.verts),"faces",len(bm.faces))
# cabeca: z>0.18, |y|<0.16, excluindo ilha da haste (x<0,-0.34<y<-0.2,z>0.07)
V=[v for v in bm.verts if v.co.z>0.17 and abs(v.co.y)<0.16 and not (v.co.x<0 and -0.34<v.co.y<-0.2 and v.co.z>0.07)]
P=np.array([[v.co.x,v.co.y,v.co.z] for v in V])
print("cabeca verts",len(V),"x",P[:,0].min(),P[:,0].max(),"y",P[:,1].min(),P[:,1].max(),"z",P[:,2].min(),P[:,2].max())
for z0 in np.arange(0.17,0.43,0.02):
    m=(P[:,2]>=z0)&(P[:,2]<z0+0.02)
    if m.any(): print("z %.2f n=%5d x %.3f..%.3f y %.3f..%.3f"%(z0,m.sum(),P[m,0].min(),P[m,0].max(),P[m,1].min(),P[m,1].max()))
uv=bm.loops.layers.uv.active
# faces do mostrador: normal x>0.85, centroide na cabeca
F=[f for f in bm.faces if f.normal.x>0.85 and 0.2<f.calc_center_median().z<0.36 and abs(f.calc_center_median().y)<0.1 and f.calc_center_median().x>-0.1]
U=np.array([l[uv].uv[:] for f in F for l in f.loops])
c=np.array([f.calc_center_median()[:] for f in F])
print("mostrador faces",len(F),"uv u",U[:,0].min(),U[:,0].max(),"v",U[:,1].min(),U[:,1].max(),"pos x",c[:,0].min(),c[:,0].max(),"y",c[:,1].min(),c[:,1].max(),"z",c[:,2].min(),c[:,2].max())
import math
F2=[f for f in bm.faces if f.calc_center_median().x>-0.088 and math.hypot(f.calc_center_median().y-0.014,f.calc_center_median().z-0.30)<0.066]
print("dial faces",len(F2))
tri=[[ (l[uv].uv.x,l[uv].uv.y) for l in f.loops] for f in F2]
json.dump(tri,open("E:/TIMERUSH-rascunhos-anim3d/vigia/dial_uv.json","w"))
c2=np.array([f.calc_center_median()[:] for f in F2]); print("pos",c2.min(0),c2.max(0))
# vertices 3D do mostrador: x medio por raio
for r in (0.0,0.02,0.04,0.055,0.065,0.075):
    q=[f.calc_center_median().x for f in F2 if abs(math.hypot(f.calc_center_median().y-0.016,f.calc_center_median().z-0.30)-r)<0.006]
    if q: print("raio",r,"x",min(q),max(q),len(q))
print("--- histograma x dos centros de face, raio<0.07 do centro do mostrador (y .014 z .30)")
cs=[(f.calc_center_median(),f) for f in bm.faces]
sel=[(c,f) for c,f in cs if math.hypot(c.y-0.014,c.z-0.30)<0.07 and c.x>-0.2]
xs=np.array([c.x for c,f in sel])
h,e=np.histogram(xs,bins=np.arange(-0.2,-0.02,0.01))
for hh,ee in zip(h,e): print("x %.2f n=%d"%(ee,hh))
