import json, glob, sys, numpy as np
from PIL import Image
R=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"; B=r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\cordacurta"
def lab(rgb):
    c=rgb/255.0; lin=np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
    M=np.array([[0.4124,0.3576,0.1805],[0.2126,0.7152,0.0722],[0.0193,0.1192,0.9505]])
    xyz=lin@M.T/np.array([0.95047,1,1.08883]); f=np.where(xyz>0.008856,np.cbrt(xyz),7.787*xyz+16/116)
    return 116*f[:,1]-16, 500*(f[:,0]-f[:,1]), 200*(f[:,1]-f[:,2])
def hsv(rgb):
    c=rgb/255.0; mx=c.max(1); mn=c.min(1); d=mx-mn+1e-9
    h=np.where(mx==c[:,0],((c[:,1]-c[:,2])/d)%6,np.where(mx==c[:,1],(c[:,2]-c[:,0])/d+2,(c[:,0]-c[:,1])/d+4))*60
    return h, d/(mx+1e-9), mx
def load(files):
    rows=[]
    for f in files:
        im=np.asarray(Image.open(f).convert("RGBA")).reshape(-1,4); m=im[:,3]>200; rows.append(im[m,:3].astype(float))
    return np.concatenate(rows)
def cor(rgb):
    L,a,b=lab(rgb); h,s,v=hsv(rgb)
    cu=(h>5)&(h<30)&(s>0.45)&(L>12); fe=(s<0.40)&(L<55)&~cu
    return dict(cobre_L_p10_p50_p90=np.percentile(L[cu],[10,50,90]).round(1).tolist(), cobre_hue=float(np.median(h[cu]).round(1)), cobre_sat=float(np.median(s[cu]).round(2)),
        ferro_L_p10_p50_p90=np.percentile(L[fe],[10,50,90]).round(1).tolist(), ferro_RGB_med=np.median(rgb[fe],0).round(0).tolist(), n_cobre=int(cu.sum()), n_ferro=int(fe.sum()))
def vermelho(f, q):
    im=np.asarray(Image.open(f).convert("RGBA"))[:, q*256:(q+1)*256]
    r,g,b,a=[im[...,i].astype(int) for i in range(4)]
    return int(((a>200)&(r>120)&(g<115)&(b<115)&(r>2.0*g)&(abs(g-b)<45)).sum())
out={}
hoje=[R+r"\assets\art\characters\char_cordacurta_idle_se_256.png",R+r"\assets\art\characters\char_cordacurta_andar_se_256.png"]
novo=[B+r"\render\tiras_grade\char_cordacurta_idle_se_256.png",B+r"\render\tiras_grade\char_cordacurta_andar_se_256.png"]
out["cor_hoje"]=cor(load(hoje)); out["cor_novo"]=cor(load(novo))
out["vermelho_px_ataque_q0"]={"hoje_se":vermelho(R+r"\assets\art\characters\char_cordacurta_ataque_se_256.png",0),"novo_se":vermelho(B+r"\render\tiras_grade\char_cordacurta_ataque_se_256.png",0),"novo_ne":vermelho(B+r"\render\tiras_grade\char_cordacurta_ataque_ne_256.png",0)}
out["vermelho_px_aviso_q3"]={"hoje_se":vermelho(R+r"\assets\art\characters\char_cordacurta_aviso_se_256.png",3),"novo_se":vermelho(B+r"\render\tiras_grade\char_cordacurta_aviso_se_256.png",3),"novo_ne":vermelho(B+r"\render\tiras_grade\char_cordacurta_aviso_ne_256.png",3)}
info=json.load(open(r"E:\TIMERUSH-rascunhos-inimigos\cordacurta\render4x_r2\info_cordacurta.json"))
eixo={}
for a in ("idle","andar"):
    for s in ("se","ne"):
        v=info["anims"][a][s]; eixo[a+"_"+s]={"tronco_graus":[v[k]["tronco_graus"] for k in sorted(v)],"pes_a_chave_graus":[v[k]["pes_a_chave_graus"] for k in sorted(v)]}
out["eixo_tronco_tela"]=eixo
out["key_face"]=info.get("key_face"); out["tune"]=info.get("tune")
json.dump(out,open(B+r"\provas\medidas_r2.json","w"),indent=1)
print(json.dumps(out,indent=1))

