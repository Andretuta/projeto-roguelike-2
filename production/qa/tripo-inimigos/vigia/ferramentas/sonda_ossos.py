import sys, os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import bpy, numpy as np
import pose_lib as P
import anim_vigia as A
arm,ob=P.carrega(sys.argv[sys.argv.index("--")+1])
A.aplica(arm,"idle",0,4,"se")
for pb in arm.pose.bones:
    h=arm.matrix_world@pb.head; t=arm.matrix_world@pb.tail
    print("BONE %-14s head=(%.3f,%.3f,%.3f) tail=(%.3f,%.3f,%.3f) pai=%s"%(pb.name,*h,*t,pb.parent.name if pb.parent else "-"))
dg=bpy.context.evaluated_depsgraph_get(); ev=ob.evaluated_get(dg); me=ev.to_mesh()
v=np.array([(ob.matrix_world@x.co)[:] for x in me.vertices]); print("MESH min",v.min(0),"max",v.max(0))
