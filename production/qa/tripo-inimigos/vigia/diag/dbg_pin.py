import sys, os
sys.path.insert(0,"C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/production/qa/tripo-inimigos/vigia/ferramentas")
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
arm,ob=P.carrega(sys.argv[sys.argv.index("--")+1])
def err():
    W=arm.matrix_world
    return [round(float(np.linalg.norm(np.array((W@arm.pose.bones["Pe_"+l].head)[:])-A._REF[l])),4) for l in "DE"]
for a,k in (("aviso_a",1),("aviso_d",1),("aviso_a",1),("aviso_c",1),("aviso_a",1)):
    A.aplica(arm,a,k,4,"se"); print("DBG",a,k,err(), len(A._CACHE), flush=True)
print("KEYS"); 
for kk,v in A._CACHE.items(): print("DBG", kk[:70], v)
