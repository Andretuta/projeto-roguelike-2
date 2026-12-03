import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import pose_lib as P
glb=sys.argv[sys.argv.index("--")+1]
arm,ob=P.carrega(glb)
b=arm.data.bones
def seg(a,c): return np.array(b[a].head_local), np.array(b[c].head_local)
segs=[seg("L_Thigh","L_Calf"),seg("L_Calf","L_Foot"),seg("R_Thigh","R_Calf"),seg("R_Calf","R_Foot")]
V=np.array([ (ob.matrix_world@v.co)[:] for v in ob.data.vertices])
def dseg(p,a,c):
    ab=c-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1); q=a+t[:,None]*ab; return np.linalg.norm(p-q,axis=1)
D=np.min([dseg(V,a,c) for a,c in segs],axis=0)
sel=(V[:,2]>0.15)&(V[:,2]<0.66)
print("verts z in 0.15..0.66:",sel.sum())
for zl in np.arange(0.15,0.66,0.05):
    m=(V[:,2]>=zl)&(V[:,2]<zl+0.05)
    h=np.histogram(D[m],bins=[0,0.01,0.02,0.03,0.04,0.06,0.09,0.15,1])[0]
    print(round(zl,2),m.sum(),h)
print("belt z?", [ (n,round(b[n].head_local[2],3)) for n in ("Pelvis","Waist","L_Thigh","L_Calf","L_Foot")])
