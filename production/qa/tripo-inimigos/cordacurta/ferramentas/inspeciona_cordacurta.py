"""inspeciona_atirador.py - Blender -b: ossos, malha, pesos por região. Uso: blender -b --factory-startup --python este.py -- <glb> <saida.json>"""
import bpy, sys, json, math
from mathutils import Vector
glb, out = sys.argv[sys.argv.index("--")+1:][:2]
bpy.ops.import_scene.gltf(filepath=glb)
arms=[o for o in bpy.data.objects if o.type=="ARMATURE"]; mesh=[o for o in bpy.data.objects if o.type=="MESH"]
r={"armaduras":len(arms),"malhas":[m.name for m in mesh]}
arm=arms[0]
r["ossos"]={}
for b in arm.data.bones:
    h=arm.matrix_world@b.head_local; t=arm.matrix_world@b.tail_local
    r["ossos"][b.name]={"pai":b.parent.name if b.parent else None,"head":[round(x,4) for x in h],"tail":[round(x,4) for x in t]}
m=max(mesh,key=lambda o:len(o.data.vertices))
r["verts"]=len(m.data.vertices); r["rot"]=[round(math.degrees(x),1) for x in arm.matrix_world.to_euler()]
ws=[v.co for v in m.data.vertices]
mw=m.matrix_world
bb=[mw@v.co for v in m.data.vertices]
r["bbox_min"]=[round(min(p[i] for p in bb),3) for i in range(3)]; r["bbox_max"]=[round(max(p[i] for p in bb),3) for i in range(3)]
vg={g.index:g.name for g in m.vertex_groups}
dom={}; nflu=0
for v in m.data.vertices:
    gs=sorted(((g.weight,vg[g.group]) for g in v.groups),reverse=True)
    if gs: dom[gs[0][1]]=dom.get(gs[0][1],0)+1
    if len(gs)>4: nflu+=1
r["dominante"]=dict(sorted(dom.items(),key=lambda kv:-kv[1]))
r["acoes"]=[a.name for a in bpy.data.actions]
json.dump(r,open(out,"w"),indent=1)
print("INSPECAO_OK",len(r["ossos"]),r["verts"],r["bbox_min"],r["bbox_max"])
