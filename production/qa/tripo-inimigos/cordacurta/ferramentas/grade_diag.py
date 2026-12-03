"""grade_diag.py - desenha grade de coordenadas (0,1 U) sobre as vistas do mapa_grupos. python -I grade_diag.py <prefixo> <saida>"""
import sys
from PIL import Image, ImageDraw
pref,out=sys.argv[1:3]
PX=560.0
vistas={"frenteY":("x",-1,"z"),"ladoXp":("y",1,"z"),"topo":("x",1,"y")}  # horizontal, sinal, vertical
# frenteY: camera em +Y, direita da tela = -X. ladoXp: camera em +X, direita = +Y. topo: x para a direita, y para cima.
o=Image.new("RGB",(2100,700))
for i,(n,(h,sg,v)) in enumerate(vistas.items()):
    im=Image.open(f"{pref}_{n}.png").convert("RGB"); d=ImageDraw.Draw(im)
    cz=0.4 if v=="z" else 0.0
    for k in range(-6,7):
        val=k/10.0
        px=350+sg*val*PX
        d.line([(px,0),(px,700)],fill=(255,255,255) if k==0 else (90,90,110),width=1); d.text((px+2,2),f"{h}{val:+.1f}",fill=(255,255,0))
        py=350-(val-cz)*PX
        d.line([(0,py),(700,py)],fill=(255,255,255) if abs(val-cz)<1e-6 else (90,90,110),width=1); d.text((2,py+1),f"{v}{val:+.1f}",fill=(0,255,255))
    o.paste(im,(i*700,0))
o.save(out)
