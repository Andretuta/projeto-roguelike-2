import sys, os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import bpy, numpy as np
import pose_lib as P
arm,ob=P.carrega(sys.argv[sys.argv.index("--")+1])
P.zera(arm)
me=ob.data; vg={g.index:g.name for g in ob.vertex_groups}
print("SHAPEKEYS", me.shape_keys, "nverts", len(me.vertices))
for nome in ("Lamina_hora","Lamina_minuto"):
    idx=[v.index for v in me.vertices if vg[max(v.groups,key=lambda x:x.weight).group]==nome]
    X=np.array([(ob.matrix_world@me.vertices[i].co)[:] for i in idx])
    c=X.mean(0); u,s,vt=np.linalg.svd(X-c,full_matrices=False)
    pr=(X-c)@vt.T
    print("LAM",nome,len(idx),"ext",np.round(pr.max(0)-pr.min(0),4),"eixos",np.round(vt,2).tolist(),"centro",np.round(c,3))
    n=np.array([me.vertices[i].normal[:] for i in idx]); print(" normais medias abs", np.round(np.abs(n).mean(0),2))
