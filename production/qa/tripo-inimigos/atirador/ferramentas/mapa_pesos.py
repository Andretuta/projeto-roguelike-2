"""mapa_pesos.py - pinta cada vértice pela cor do osso dominante e renderiza 4 vistas. -- <glb> <saida.png>"""
import os, sys, math, colorsys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector
import pose_lib as P
glb,saida=sys.argv[sys.argv.index("--")+1:][:2]
arm,ob=P.carrega(glb)
vg={g.index:g.name for g in ob.vertex_groups}
CAT={"L_Thigh":(0.1,0.2,1),"R_Thigh":(0.1,0.8,0.1),"L_Calf":(0,0.9,0.9),"R_Calf":(0.6,0.9,0.2),"Pelvis":(1,0,1),"L_Forearm":(1,1,0),"L_Hand":(1,0.5,0),"R_Hand":(0.6,0.3,0),"Waist":(0.9,0.5,0.5),"Spine01":(0.5,0.2,0.2),"Head":(0.8,0.8,0.8),"L_Upperarm":(0.9,0.9,0.5),"R_Upperarm":(0.6,0.6,0.3)}
def cor(n):
    if n in CAT: return CAT[n]
    if n.startswith("L_") and any(k in n for k in ("Pinky","Ring","Mid","Index","Thumb")): return (1,0,0)
    if n.startswith("R_") and any(k in n for k in ("Pinky","Ring","Mid","Index","Thumb")): return (0.5,0,0)
    return (0.4,0.4,0.4)
def _cor_old(n):
    h=(zlib.crc32(n.encode())%360)/360.0
    return colorsys.hsv_to_rgb(h,0.85,0.95)
ca=ob.data.color_attributes.new("dom","FLOAT_COLOR","POINT")
for v in ob.data.vertices:
    gs=sorted(((g.weight,vg[g.group]) for g in v.groups),reverse=True)
    c=cor(gs[0][1]) if gs else (1,1,1)
    ca.data[v.index].color=(*c,1)
sc,cam=P.prepara_render((520,640),ortho=1.2)
sc.view_settings.view_transform="Standard"; sc.display.shading.color_type="VERTEX"; sc.display.shading.light="FLAT"
centro=Vector((0,0,0.42))
for az in (0,90,180,270):
    P.aponta_cam(cam,centro,az); sc.render.filepath=saida+f".{az}.png"; bpy.ops.render.render(write_still=True)
names=sorted(set(vg.values()))
print("LEGENDA", {n:[round(x,2) for x in cor(n)] for n in ["L_Thigh","R_Thigh","Pelvis","L_Pinky3","L_Calf","R_Calf","Waist","Spine01","Head"]})
