import bpy, bmesh, math, json
import numpy as np
from mathutils import Vector
GLB=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
ob=[o for o in bpy.data.objects if o.type=="MESH"][0]
me=ob.data
co=np.array([tuple(ob.matrix_world@v.co) for v in me.vertices])
bm=bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
seen=set(); isl=[]
for v in bm.verts:
    if v.index in seen: continue
    st=[v]; comp=[]; seen.add(v.index)
    while st:
        a=st.pop(); comp.append(a.index)
        for e in a.link_edges:
            b=e.other_vert(a)
            if b.index not in seen: seen.add(b.index); st.append(b)
    isl.append(np.array(comp))
cent=np.array([co[c].mean(0) for c in isl]); mn=np.array([co[c].min(0) for c in isl]); mx=np.array([co[c].max(0) for c in isl])
# hips (ponto de insercao sob o casco): 3 por lado
HIP={"E1":(0.14,-0.27,0.27),"E2":(0.17,0.0,0.27),"E3":(0.14,0.27,0.27),"D1":(-0.14,-0.27,0.27),"D2":(-0.17,0.0,0.27),"D3":(-0.14,0.27,0.27)}
grupo=[]
diag=np.linalg.norm(mx-mn,axis=1)
for i,c in enumerate(isl):
    x,y,z=cent[i]
    if z>0.44 and abs(x)<0.07 and abs(y)<0.15: g="Chave"
    elif diag[i]>0.30: g="Corpo"
    elif y<-0.36 and abs(x)<0.16 and z<0.36 and diag[i]<0.25: g="MandE" if x>=0 else "MandD"
    elif y<-0.28 and abs(x)<0.15: g="Corpo"
    else:
        fora=(abs(x)>0.285) or (z<0.25)
        if fora:
            g=min(HIP,key=lambda k: np.linalg.norm(np.array(HIP[k])-cent[i]*np.array([1,1,0.5])))
        else: g="Corpo"
    grupo.append(g)
cnt={}
for g in grupo: cnt[g]=cnt.get(g,0)+1
print("GRUPOS",cnt)
vg={}
cols={"MandE":(1,1,1),"MandD":(0.3,0.3,0.3),"Corpo":(0.8,0.8,0.8),"Chave":(1,1,0),"E1":(1,0,0),"E2":(0,1,0),"E3":(0,0,1),"D1":(1,0,1),"D2":(0,1,1),"D3":(1,0.5,0)}
ca=me.color_attributes.new("g","FLOAT_COLOR","POINT")
for gi,c in zip(grupo,isl):
    for vi in c: ca.data[vi].color=(*cols[gi],1)
json.dump({"grupo":grupo,"cent":cent.tolist(),"mn":mn.tolist(),"mx":mx.tolist()},open(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\diag\ilhas.json","w"))
sc=bpy.context.scene
sc.render.engine="BLENDER_WORKBENCH"; sc.render.resolution_x=700; sc.render.resolution_y=700
sc.display.shading.light="FLAT"; sc.display.shading.color_type="VERTEX"
sc.world=bpy.data.worlds.new("w"); sc.world.color=(0.2,0.2,0.25)
cd=bpy.data.cameras.new("c"); cd.type="ORTHO"; cd.ortho_scale=1.2
cam=bpy.data.objects.new("c",cd); sc.collection.objects.link(cam); sc.camera=cam
c0=Vector((0,0,0.33))
for nome,pos in (("topo",(0.001,0,5)),("y-",(0,-5,0.4)),("x+",(5,0,0.4))):
    cam.location=pos; cam.rotation_euler=(c0-Vector(pos)).to_track_quat("-Z","Y").to_euler()
    sc.render.filepath=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\tique\diag\c_%s.png"%nome
    bpy.ops.render.render(write_still=True)





