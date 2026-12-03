import numpy as np, json
from scipy.spatial import cKDTree
d=np.load("mesh_new.npz"); o=np.load("mesh_orig.npz")
V=d["V"].astype(np.float64); F=d["F"]; Vo=o["V"].astype(np.float64); Fo=o["F"]
R={}
esc=json.load(open("medidas_geom.json"))["escala_final"]
# buracos
e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); ek=np.sort(e,1)
key=ek[:,0].astype(np.int64)*len(V)+ek[:,1]; u,c=np.unique(key,return_counts=True)
R["arestas_de_borda_buracos"]=int((c==1).sum()); R["arestas_nao_manifold"]=int((c>2).sum())
R["triangulos"]=int(len(F)); R["triangulos_bruto"]=int(len(Fo))
# esticamento (faces mantidas)
kf=d["keep_faces"]; n_old=len(kf)
P=V[F[:n_old]]; Po=Vo[Fo[kf]]
def area(P): return 0.5*np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)
def maxedge(P): return np.max([np.linalg.norm(P[:,i]-P[:,(i+1)%3],axis=1) for i in range(3)],axis=0)
ar=area(P)/np.maximum(area(Po),1e-12)
me=maxedge(P)/np.maximum(maxedge(Po),1e-12)
R["esticamento_area_p99_9"]=float(np.percentile(ar,99.9)); R["esticamento_area_max"]=float(ar.max())
R["aresta_maior_razao_p99_9"]=float(np.percentile(me,99.9)); R["aresta_maior_razao_max"]=float(me.max())
R["faces_com_area>2.2x"]=int((ar>2.2).sum())
R["aresta_maxima_nova_m"]=float(maxedge(P).max())
# tronco
def chest(Vv,sc=1.0):
    z0,z1=(0.10*sc,0.25*sc)
    m=(Vv[:,2]>z0-0.5*0)&(False)
    return None
# em coords originais -> z_orig; em novas: z_new=(z-zmin)*esc-0.5. Sem a chave (x>-0.09 orig) :
sel_o=(Vo[:,2]>0.10)&(Vo[:,2]<0.25)&(np.abs(Vo[:,1])<0.15)&(Vo[:,0]>-0.095)
R["torso_profundidade_antes"]=float(Vo[sel_o,0].max()-Vo[sel_o,0].min())
# novo: usar a mesma faixa de z original -> z novo
zmin_o=Vo[:,2].min()
sel=(V[:,2]>0.10)&(V[:,2]<0.25)&(np.abs(V[:,1])<0.15)
# encontra o dorso: x do dorso = max dos x minimos por fatia, descartando chave por |y|>0.11?
back=[];front=[]
for z0 in np.arange(0.10,0.25,0.01):
    m=sel&(V[:,2]>=z0)&(V[:,2]<z0+0.01)&(np.abs(V[:,1])>0.11)   # laterais do tronco (sem chave nem coluna)
    if m.sum(): back.append(V[m,0].min()); front.append(V[m,0].max())
R["torso_profundidade_depois_laterais"]=float(np.mean(front)-np.mean(back))
m0=(Vo[:,2]>0.10)&(Vo[:,2]<0.25)&(np.abs(Vo[:,1])<0.15)&(np.abs(Vo[:,1])>0.11)&(Vo[:,0]>-0.095)
R["torso_profundidade_antes_laterais"]=float(Vo[m0,0].max()-Vo[m0,0].min())*0+float(np.mean([Vo[m0&(Vo[:,2]>=z0)&(Vo[:,2]<z0+0.01),0].max()-Vo[m0&(Vo[:,2]>=z0)&(Vo[:,2]<z0+0.01),0].min() for z0 in np.arange(0.10,0.25,0.01) if (m0&(Vo[:,2]>=z0)&(Vo[:,2]<z0+0.01)).sum()]))
R["bbox_profundidade_com_chave_antes"]=float((Vo[:,0].max()-Vo[:,0].min()))
R["bbox_profundidade_com_chave_depois"]=float(V[:,0].max()-V[:,0].min())
R["bbox_largura_antes"]=float(Vo[:,1].max()-Vo[:,1].min()); R["bbox_largura_depois"]=float(V[:,1].max()-V[:,1].min())
# cabeca
head=d["head"]; H=V[head]
Rh=(H[:,1].max()-H[:,1].min())/2
R["cabeca_diametro_altura"]=float(2*Rh/1.0)
zc=H[:,2].max()-Rh
slab=H[(H[:,2]>zc-0.5*Rh)&(H[:,2]<zc+0.5*Rh)]
R["cabeca_profundidade"]=float(slab[:,0].max()-slab[:,0].min())
Ho=Vo[(Vo[:,2]>0.285)&(np.hypot(Vo[:,1],Vo[:,2]-0.395)<0.118)]
Ho=Ho[(Ho[:,2]>0.32)&(Ho[:,2]<0.47)]
R["cabeca_profundidade_antes"]=float(Ho[:,0].max()-Ho[:,0].min()); R["cabeca_diametro_antes"]=float(Ho[:,1].max()-Ho[:,1].min())
R["cabeca_prof_razao"]=R["cabeca_profundidade"]/R["cabeca_profundidade_antes"]
# peso
W=V[d["weight"]]
cy,cz=(W[:,1].min()+W[:,1].max())/2,(W[:,2].min()+W[:,2].max())/2
# rotacionado: diametro = maior distancia entre dois pontos aproximada por 2*max raio do centroide da borda
cen=W[:,1:3].mean(0); rad=np.linalg.norm(W[:,1:3]-cen,axis=1)
dia=2*np.percentile(rad,99.5)
R["peso_diametro"]=float(dia); R["peso_espessura"]=float(W[:,0].max()-W[:,0].min()); R["peso_espessura_sobre_diametro"]=float((W[:,0].max()-W[:,0].min())/dia)
Wo=Vo[(Vo[:,2]<-0.285)&(Vo[:,1]<-0.2)&(Vo[:,0]<0.07)&(Vo[:,0]>-0.03)]
R["peso_espessura_antes"]=float(Wo[:,0].max()-Wo[:,0].min())
# laminas: espessura x
bl=d["bl"]&(V[:,2]<-0.15)  # em coords novas aproximado
Bn=V[bl]
R["lamina_x_espessura_depois"]=float(Bn[:,0].max()-Bn[:,0].min())
# angulos dos bracos
def ang(mask,zlo,zhi):
    sel=mask&(V[:,2]>zlo)&(V[:,2]<zhi)
    A=np.polyfit(V[sel,2],V[sel,1],1); return float(np.degrees(np.arctan(abs(A[0]))))
armL=d["armL"]; armR=d["armR"]
zmid=(-0.5+0.5)  # sem uso
zL=V[armL,2]; 
R["braco_esq_laminas_angulo_graus"]=ang(armL,-0.08,0.07)
R["braco_dir_pendulo_angulo_graus"]=ang(armR,-0.25,0.07)
# folga pendulo-corpo
rest=V[~armR&~armL]
tree=cKDTree(rest)
pend=V[armR&(V[:,2]<0.02)]
dist,_=tree.query(pend); R["pendulo_folga_minima_ao_corpo"]=float(dist.min())
armLv=V[armL&(V[:,2]<-0.12)]
dist2,_=tree.query(armLv); R["laminas_folga_minima_a_perna"]=float(dist2.min())
tree2=cKDTree(Vo[~(np.zeros(len(Vo),bool))])
json.dump(R,open("medidas_geom_final.json","w"),indent=1)
for k,v in R.items(): print(k, round(v,4) if isinstance(v,float) else v)
