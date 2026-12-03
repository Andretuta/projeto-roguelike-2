# medidas_tique.py <pasta tiras_grade> <saida.json> [alvo.png]: metricas pedidas pelo Diretor de Arte
import sys, json, glob, os
import numpy as np
from PIL import Image
def slin(c):
    c=np.clip(c,0,1);return np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
def Lst(rgb):
    y=0.2126*slin(rgb[...,0])+0.7152*slin(rgb[...,1])+0.0722*slin(rgb[...,2])
    return np.where(y>0.008856,116*np.cbrt(y)-16,903.3*y)
L_A8803A=float(Lst(np.array([[0xA8,0x80,0x3A]])/255.0)[0])
def metr(px):
    """px: Nx3 0..255 dos pixels opacos"""
    rgb=px/255.0; L=Lst(rgb); r,g,b=px[:,0],px[:,1],px[:,2]
    verm=(r>150)&(g<120)&(r-g>60)
    quente=(r>b+10)&~verm&(L>14)
    frio=(b>=r)&(L>12)&~verm
    o={}
    o["casco_L_mediana"]=round(float(np.median(L[quente])),1)
    o["casco_L_p10"]=round(float(np.percentile(L[quente],10)),1)
    o["casco_pct_abaixo_L30"]=round(float((L[quente]<30).mean()*100),1)
    o["quentes_pct_acima_A8803A"]=round(float((L[quente]>L_A8803A+0.3).mean()*100),1)
    o["patas_L_mediana"]=round(float(np.median(L[frio])),1)
    o["azul_vivo_px"]=int(((b-r>40)&(r<60)).sum())
    o["px_acima_L72_6"]=int((L>72.6).sum())
    return o
pasta,saida=sys.argv[1],sys.argv[2]
SP={"idle":4,"andar":4,"aviso":3,"ataque":3,"dano":2,"morte":5}
allpx=[];verm_q={}
for an,n in SP.items():
    for d in("se","ne"):
        for k in range(n):
            a=np.array(Image.open(f"{pasta}/{an}_{d}_{k:02d}_128.png").convert("RGBA")).astype(float)
            m=a[...,3]>8
            allpx.append(a[m][:,:3])
            r,g,b=a[...,0],a[...,1],a[...,2]
            v=int((m&(r>150)&(g<120)&(r-g>60)).sum())
            if v: verm_q[f"{an}_{d}_q{k}"]=v
res=metr(np.concatenate(allpx))
res["vermelho_px_por_quadro"]=verm_q
if len(sys.argv)>3:
    t=np.array(Image.open(sys.argv[3]).convert("RGB")).astype(float)
    reg=t[40:120,0:470]    # linha 1x do alvo
    bg=np.array([46,48,62.0]); 
    bgc=reg[0,0]
    m=(np.abs(reg-bgc).sum(-1)>30)
    res["alvo_1x"]=metr(reg[m])
from scipy import ndimage
def espessura(pasta_):
    vals=[]
    for an,n in SP.items():
        for d in ("se","ne"):
            for k in range(n):
                a=np.array(Image.open(f"{pasta_}/{an}_{d}_{k:02d}_128.png").convert("RGBA")).astype(float)
                m=a[...,3]>128
                r,g,b=a[...,0],a[...,1],a[...,2]
                frio=m&(b>=r-2)                       # patas: ferro e tinta (nao quente)
                dt=ndimage.distance_transform_edt(frio)
                mx=ndimage.maximum_filter(dt,size=3)
                cr=(dt>0.99)&(dt>=mx)&frio             # cristas = eixo das patas
                if cr.sum(): vals.append(2*dt[cr].mean())
    return round(float(np.mean(vals)),2)
res["patas_espessura_px_media_ferro_e_tinta"]=espessura(pasta)
ant="render/atlas/antigo/v2_tiras_grade"
if os.path.isdir(ant): res["patas_espessura_px_v2_mesmo_metodo"]=espessura(ant)
json.dump(res,open(saida,"w"),indent=1,ensure_ascii=False); print(json.dumps(res,ensure_ascii=False,indent=1))
