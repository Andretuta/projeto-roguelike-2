import sys, numpy as np
from PIL import Image
def lstar(rgb):
    c=rgb/255.0; lin=np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
    y=0.2126*lin[...,0]+0.7152*lin[...,1]+0.0722*lin[...,2]
    f=np.where(y>216/24389,np.cbrt(y),(24389/27*y+16)/116); return 116*f-16
for p in sys.argv[1:]:
    im=np.asarray(Image.open(p).convert('RGBA')).astype(float)
    a=im[...,3]>200; r,g,b=im[...,0],im[...,1],im[...,2]
    br=a&(r-b>45); fe=a&~br
    L=lstar(im[...,:3])
    print(p.split('\\')[-2], 'iron L p10/50/90', np.percentile(L[fe],[10,50,90]).round(1).tolist(), 'frac>46', round(float((L[fe]>46).mean()),3), '| brass n', int(br.sum()), 'L p10/50/90', np.percentile(L[br],[10,50,90]).round(1).tolist())
