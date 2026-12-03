# -*- coding: utf-8 -*-
"""mapa_grupos.py - Blender -b: pinta cada vertice pela cor do osso dominante e fotografa de varios lados (esqueleto na pose de descanso).
Uso: blender -b --factory-startup --python este.py -- <glb> <pasta_saida> [modo]   modo: grupos | z | pesos:<osso>"""
import bpy, sys, os, math, colorsys
from mathutils import Vector
a=sys.argv[sys.argv.index("--")+1:]; glb,saida=os.path.abspath(a[0]),os.path.abspath(a[1]); modo=a[2] if len(a)>2 else "grupos"
os.makedirs(saida,exist_ok=True)
bpy.ops.import_scene.gltf(filepath=glb)
m=max([o for o in bpy.data.objects if o.type=="MESH"],key=lambda o:len(o.data.vertices))
for o in bpy.data.objects:
    if o.type=="MESH" and o is not m: o.hide_render=True
me=m.data
vg={g.index:g.name for g in m.vertex_groups}
nomes=sorted(vg.values())
cor={n:colorsys.hsv_to_rgb((i*0.61803)%1.0,0.85,0.95) for i,n in enumerate(nomes)}
ca=me.color_attributes.new("dbg","FLOAT_COLOR","POINT")
for v in me.vertices:
    if modo=="grupos":
        gs=sorted(((g.weight,vg[g.group]) for g in v.groups),reverse=True)
        c=cor[gs[0][1]] if gs else (0.5,0.5,0.5)
    elif modo.startswith("pesos:"):
        w=0.0
        for g in v.groups:
            if vg[g.group]==modo[6:]: w=g.weight
        c=(w,0.2,1-w)
    else:
        z=(m.matrix_world@v.co).z; c=colorsys.hsv_to_rgb(min(max(z/0.8,0),1)*0.7,0.9,0.95)
    ca.data[v.index].color=(c[0],c[1],c[2],1)
sc=bpy.context.scene
sc.render.engine="BLENDER_WORKBENCH"; sh=sc.display.shading; sh.light="FLAT"; sh.color_type=("TEXTURE" if modo=="tex" else "VERTEX")
sc.render.resolution_x=700; sc.render.resolution_y=700
sc.world=bpy.data.worlds.new("w"); sc.world.color=(0.2,0.2,0.25)
sc.view_settings.view_transform="Standard"
cd=bpy.data.cameras.new("c"); cd.type="ORTHO"; cd.ortho_scale=1.25
cam=bpy.data.objects.new("c",cd); sc.collection.objects.link(cam); sc.camera=cam
alvo=Vector((0,0,0.4))
for nome,d in {"frenteY":(0,1,0),"costasY":(0,-1,0),"ladoXp":(1,0,0),"ladoXn":(-1,0,0),"topo":(0,0.01,1)}.items():
    d=Vector(d).normalized(); cam.location=alvo+d*4
    cam.rotation_euler=(alvo-cam.location).to_track_quat("-Z","Y").to_euler()
    sc.render.filepath=os.path.join(saida,f"{modo.replace(':','_')}_{nome}.png"); bpy.ops.render.render(write_still=True)
if modo=="grupos":
    with open(os.path.join(saida,"legenda.txt"),"w") as f:
        for n in nomes: f.write("%s %s\n"%(n,tuple(round(x,2) for x in cor[n])))
print("MAPA_OK")
