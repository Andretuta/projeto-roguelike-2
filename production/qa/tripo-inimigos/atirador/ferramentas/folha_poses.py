import sys, os
from PIL import Image, ImageDraw
pasta, rot, saida = sys.argv[1:4]
tags=["descanso","bracos_no_alto","passo_fundo","corrida","torcao_mira"]; vis=["frente","tres_quartos","costas"]
w,h=440,560; s=0.6; W,H=int(w*s),int(h*s)
im=Image.new("RGB",(W*3,H*5+0),(40,40,48))
d=ImageDraw.Draw(im)
for i,t in enumerate(tags):
    for j,v in enumerate(vis):
        p=os.path.join(pasta,f"{rot}_{t}_{v}.png")
        a=Image.open(p).convert("RGB").resize((W,H),Image.LANCZOS)
        im.paste(a,(j*W,i*H)); d.text((j*W+4,i*H+4),f"{t} {v}",fill=(255,255,0))
im.save(saida); print(im.size)
