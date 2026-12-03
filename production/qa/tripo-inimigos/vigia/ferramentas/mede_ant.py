import sys, os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
arm,ob=P.carrega(sys.argv[sys.argv.index("--")+1])
A.aplica(arm,"idle",0,4,"se"); W=arm.matrix_world
cab0=np.array((W@arm.pose.bones["Cabeca"].head)[:]); pel0=np.array((W@arm.pose.bones["Bacia"].head)[:])
A.aplica(arm,"aviso_a",0,4,"se")
for a in ("aviso_a","aviso_b","aviso_c","aviso_d"):
    for k in range(4):
        A.aplica(arm,a,k,4,"se"); W=arm.matrix_world
        cab=np.array((W@arm.pose.bones["Cabeca"].head)[:])-cab0
        pel=np.array((W@arm.pose.bones["Bacia"].head)[:])-pel0
        pes=[np.array((W@arm.pose.bones["Pe_"+l].head)[:]) for l in "DE"]
        ref=A._REF
        err=[float(np.linalg.norm(pes[i]-ref[l])) for i,l in enumerate("DE")]
        kn=[arm.pose.bones["Canela_"+l].matrix_basis.to_euler() for l in "DE"]
        print("M %s q%d  cab_dz=%.3f cab_dy=%.3f  bacia(dx,dy,dz)=(%.3f,%.3f,%.3f) erro_pes=%.4f/%.4f"%(a,k,cab[2],cab[1],*pel,*err),flush=True)
