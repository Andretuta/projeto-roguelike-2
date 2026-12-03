import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
d=np.load("mesh_orig.npz"); V=d["V"].astype(np.float64); F=d["F"]
def comps(vmask):
    fm=vmask[F].all(1); Fs=F[fm]
    n=len(V)
    e=np.concatenate([Fs[:,[0,1]],Fs[:,[1,2]],Fs[:,[2,0]]])
    g=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(n,n))
    nc,lab=connected_components(g,directed=False)
    lab=np.where(vmask,lab,-1)
    return lab
if __name__=="__main__":
    for side,sg in (("L",1),("R",-1)):
        vm=(sg*V[:,1]>0.19)&(V[:,2]<0.125)
        lab=comps(vm)
        ids,cnt=np.unique(lab[lab>=0],return_counts=True)
        o=np.argsort(-cnt)
        print(side,"candidatos",vm.sum())
        for i in o[:6]:
            P=V[lab==ids[i]]; print("  comp",ids[i],cnt[i],P.min(0).round(3),P.max(0).round(3))
