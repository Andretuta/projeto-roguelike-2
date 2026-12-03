import sys, os, math, itertools
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
arm,ob=P.carrega(sys.argv[sys.argv.index("--")+1])
def tela(v):  # se: model -> screen (right, up)
    return (0.7071*(v[0]+v[1]), 0.866*v[2]+0.3536*(v[1]-v[0]))
res=[]
for fwd,out,tw,twist in itertools.product(range(-60,61,20),range(40,95,10),(0,24,48,72),(0,-10,-20)):
    p=A.params("aviso_a",3,4,"se"); p.update(e_fwd=fwd,e_out=out,e_tw=tw,twist=p.get("twist",0)+twist)
    A.pose(arm,**{k:v for k,v in p.items() if k!="chave"} , chave=p["chave"]) if False else A.pose(arm,**p)
    W=arm.matrix_world
    sh=W@arm.pose.bones["Braco_E"].head
    pts=[W@arm.pose.bones[n].tail for n in ("Lamina_hora","Lamina_minuto")]
    cab=W@arm.pose.bones["Cabeca"].head
    t=[tela(q-sh) for q in pts]; sc=tela(cab-sh)
    res.append((fwd,out,tw,twist,[ (round(a,2),round(b,2)) for a,b in t],(round(sc[0],2),round(sc[1],2))))
for r in res:
    ok=all(-0.14<=b<=0.06 and a>=0.30 for a,b in r[4])
    if ok: print("OK",r)
print("N",len(res))
