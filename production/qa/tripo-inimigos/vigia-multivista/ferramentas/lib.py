import numpy as np
def srgb2lin(c): c=np.asarray(c,dtype=np.float64); return np.where(c<=0.04045,c/12.92,((c+0.055)/1.055)**2.4)
def rgb2lab(rgb):  # rgb 0..1
    l=srgb2lin(rgb)
    M=np.array([[0.4124564,0.3575761,0.1804375],[0.2126729,0.7151522,0.0721750],[0.0193339,0.1191920,0.9503041]])
    xyz=l@M.T/np.array([0.95047,1.0,1.08883])
    f=np.where(xyz>0.008856,np.cbrt(xyz),7.787*xyz+16/116)
    L=116*f[...,1]-16; a=500*(f[...,0]-f[...,1]); b=200*(f[...,1]-f[...,2]); return L,a,b
def hexrgb(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in (0,2,4)])/255.0
