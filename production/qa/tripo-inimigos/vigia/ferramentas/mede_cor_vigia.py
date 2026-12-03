# mede_cor_vigia.py <png...>: metricas de cor do Vigia por quadro final 512 (ferro, latao oliva, mostrador, azul, teto)
import sys, json, numpy as np
from PIL import Image
def lstar(rgb):
    c=rgb/255.0; lin=np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
    y=0.2126*lin[...,0]+0.7152*lin[...,1]+0.0722*lin[...,2]
    f=np.where(y>216/24389,np.cbrt(y),(24389/27*y+16)/116); return 116*f-16
def Lh(h):
    return float(lstar(np.array([[int(h[0:2],16),int(h[2:4],16),int(h[4:6],16)]],float))[0])
out={}
for p in sys.argv[1:]:
    im=np.asarray(Image.open(p).convert('RGBA')).astype(float)
    a=im[...,3]>200; r,g,b=im[...,0],im[...,1],im[...,2]
    L=lstar(im[...,:3])
    verm=a&(r>150)&(g<120)&(r-g>60)
    marfim=a&(L>62)&(r-b<45)&(r-b>=0)&~verm          # mostrador claro
    latao=a&(r-b>=45)&~verm&~marfim
    ferro=a&~latao&~marfim&~verm&(L>14)
    d={}
    d["ferro_L_p5_p50_p90"]=np.percentile(L[ferro],[5,50,90]).round(1).tolist()
    d["ferro_pct_abaixo_L24"]=round(float((L[ferro]<24).mean()*100),1)
    d["ferro_pct_luz_>=#6B7285"]=round(float((L[ferro]>=Lh('6B7285')-3).mean()*100),1)
    d["latao_n"]=int(latao.sum()); 
    if latao.any():
        d["latao_L_p50_p95"]=np.percentile(L[latao],[50,95]).round(1).tolist()
        d["latao_pct_acima_#B8862F"]=round(float((L[latao]>Lh('B8862F')+0.3).mean()*100),2)
        d["latao_rgb_mediana"]=np.median(im[latao][:,:3],0).round().tolist()
    if marfim.any():
        d["mostrador_n"]=int(marfim.sum()); d["mostrador_rgb_mediana"]=np.median(im[marfim][:,:3],0).round().tolist()
    d["px_acima_L72_6_sem_vermelho"]=int((a&~verm&(L>72.6)).sum())
    d["azul_vivo_px"]=int((a&((b-r)>40)&(r<60)).sum())
    d["opacos"]=int(a.sum())
    out[p.replace(chr(92),"/").split("/")[-3]+"/"+p.replace(chr(92),"/").split("/")[-1]]=d
print(json.dumps(out,indent=1,ensure_ascii=False))
