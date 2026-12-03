import sys, numpy as np, colorsys
from PIL import Image
def frac(path, nfr=4):
    im=np.asarray(Image.open(path).convert("RGBA")).astype(float)/255
    a=im[...,3]>0.8; rgb=im[...,:3]
    mx=rgb.max(-1); mn=rgb.min(-1); s=(mx-mn)/np.maximum(mx,1e-6)
    r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]
    h=np.zeros_like(mx); d=np.maximum(mx-mn,1e-6)
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60
    q=a&(s>0.30)&(h>20)&(h<65)&(mx>0.2)
    q0=a&(r>b+14/255)&(((mx-mn))>0.1)
    W=im.shape[1]//nfr
    return [(round(100*q[:,k*W:(k+1)*W].sum()/a[:,k*W:(k+1)*W].sum(),1), round(100*q0[:,k*W:(k+1)*W].sum()/a[:,k*W:(k+1)*W].sum(),1)) for k in range(nfr)]
for p in sys.argv[1:]:
    print(p.split("/")[-1], frac(p))
