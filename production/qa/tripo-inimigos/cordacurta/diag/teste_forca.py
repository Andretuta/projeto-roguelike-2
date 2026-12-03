import importlib.util, sys, numpy as np
from PIL import Image
sp=importlib.util.spec_from_file_location("pc", sys.argv[1]+r"\ferramentas\pos_cordacurta_v4.py"); pc=importlib.util.module_from_spec(sp); sp.loader.exec_module(pc)
R=r"E:\TIMERUSH-rascunhos-inimigos\cordacurta\render4x_v3"
# L do render bruto na regiao do braco
toon=np.asarray(Image.open(R+r"\aviso_ne_01_toon.png").convert("RGBA"),np.float32)/255
a=toon[...,3]>0.5
L=pc.lstar(toon[...,:3]); print("L pct 5/25/50/75/95 bruto aviso_ne_01:",np.percentile(L[a],[5,25,50,75,95]).round(1))
outs=[]
for pl in (0.85,0.4,0.0):
    row=[]
    for q in ("aviso_ne_01","aviso_ne_02","aviso_ne_03","andar_ne_00"):
        c,_,_=pc.processa_quadro(R+"\\"+q,forca_interna=pl)
        im=Image.fromarray(c); bg=Image.new("RGBA",im.size,(40,44,56,255)); bg.alpha_composite(im); row.append(bg.convert("RGB").resize((384,384),Image.NEAREST))
    outs.append(row)
W=Image.new("RGB",(384*4,384*3))
for i,r in enumerate(outs):
    for j,im in enumerate(r): W.paste(im,(j*384,i*384))
W.save(sys.argv[1]+r"\diag\teste_forca.png")


