import sys, glob, numpy as np
from PIL import Image
def lab(rgb):
    c=rgb/255.0; lin=np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
    M=np.array([[0.4124,0.3576,0.1805],[0.2126,0.7152,0.0722],[0.0193,0.1192,0.9505]])
    xyz=lin@M.T/np.array([0.95047,1,1.08883]); f=np.where(xyz>0.008856,np.cbrt(xyz),7.787*xyz+16/116)
    return 116*f[:,1]-16, 500*(f[:,0]-f[:,1]), 200*(f[:,1]-f[:,2])
def hsv(rgb):
    c=rgb/255.0; mx=c.max(1); mn=c.min(1); d=mx-mn+1e-9
    h=np.where(mx==c[:,0],((c[:,1]-c[:,2])/d)%6,np.where(mx==c[:,1],(c[:,2]-c[:,0])/d+2,(c[:,0]-c[:,1])/d+4))*60
    return h, d/(mx+1e-9), mx
def stats(files,tag):
    rows=[]
    for f in files:
        im=np.asarray(Image.open(f).convert("RGBA")).reshape(-1,4); m=im[:,3]>200; rgb=im[m,:3].astype(float)
        rows.append(rgb)
    rgb=np.concatenate(rows); L,a,b=lab(rgb); h,s,v=hsv(rgb)
    cu=(h>5)&(h<30)&(s>0.45)&(L>12)
    print("  cobre a/b med",np.median(a[cu]).round(1),np.median(b[cu]).round(1),"hue med",np.median(h[cu]).round(1),"sat med",np.median(s[cu]).round(2),"RGB med",np.median(rgb[cu],0), "RGB p10",np.percentile(rgb[cu],10,0),"p90",np.percentile(rgb[cu],90,0))
    fe=(s<0.40)&(L<55)&~cu
    print(tag,"n=%d cobre n=%d L p10/50/90=%s | ferro n=%d L p10/50/90=%s  RGBmed ferro=%s"%(len(L),cu.sum(),np.percentile(L[cu],[10,50,90]).round(1),fe.sum(),np.percentile(L[fe],[10,50,90]).round(1),np.median(rgb[fe],0)))
hoje=[f for f in glob.glob(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\characters\char_cordacurta_idle_se_256.png")+glob.glob(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\assets\art\characters\char_cordacurta_andar_se_256.png")]
novo=glob.glob(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\cordacurta\render\tiras_grade\char_cordacurta_idle_se_256.png")+glob.glob(r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\cordacurta\render\tiras_grade\char_cordacurta_andar_se_256.png")
stats(hoje,"hoje"); stats(novo,"novo")



