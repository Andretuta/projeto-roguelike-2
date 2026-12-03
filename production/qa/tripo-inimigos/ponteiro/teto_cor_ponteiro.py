"""teto_cor_ponteiro.py - Diretor de Arte (01/12): haste clara demais; nenhum pixel acima de #B9B2A0; teto da haste #8A92A6 (L~60).
Comprime o claro em CIELAB (joelho em L=48 ate o teto 60), sem mexer em alfa, tom (a,b so encolhem junto) nem no contorno de tinta.
python -I teto_cor_ponteiro.py <atlas.png> <saida.png> [teto_L=60] [joelho=48]"""
import sys, json
import numpy as np
from PIL import Image
src, dst = sys.argv[1:3]
TETO = float(sys.argv[3]) if len(sys.argv) > 3 else 60.0
JOE = float(sys.argv[4]) if len(sys.argv) > 4 else 48.0
im = np.array(Image.open(src).convert("RGBA")).astype(np.float64)
rgb = im[..., :3] / 255.0; a = im[..., 3]
lin = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
M = np.array([[0.4124564, 0.3575761, 0.1804375], [0.2126729, 0.7151522, 0.0721750], [0.0193339, 0.1191920, 0.9503041]])
W = np.array([0.95047, 1.0, 1.08883])
def tolab(l):
    xyz = l @ M.T / W
    f = np.where(xyz > 216/24389, np.cbrt(xyz), (24389/27 * xyz + 16) / 116)
    return np.stack([116*f[..., 1]-16, 500*(f[..., 0]-f[..., 1]), 200*(f[..., 1]-f[..., 2])], -1)
def fromlab(lab):
    fy = (lab[..., 0] + 16) / 116; fx = fy + lab[..., 1]/500; fz = fy - lab[..., 2]/200
    f = np.stack([fx, fy, fz], -1)
    xyz = np.where(f**3 > 216/24389, f**3, (116*f - 16) / (24389/27)) * W
    l = xyz @ np.linalg.inv(M).T
    l = np.clip(l, 0, 1)
    return np.where(l <= 0.0031308, l * 12.92, 1.055 * l ** (1/2.4) - 0.055)
lab = tolab(lin)
L = lab[..., 0]
antes = L[a > 8]
alto = float(L[a > 8].max())
# compressao: L<=JOE intacto; JOE..alto -> JOE..TETO (linear)
Ln = np.where(L > JOE, JOE + (L - JOE) * (TETO - JOE) / max(alto - JOE, 1e-6), L)
k = np.where(L > 1e-6, Ln / np.maximum(L, 1e-6), 1.0)
lab2 = lab.copy(); lab2[..., 0] = Ln; lab2[..., 1] *= np.where(L > JOE, k, 1.0); lab2[..., 2] *= np.where(L > JOE, k, 1.0)
out = (np.clip(fromlab(lab2), 0, 1) * 255 + 0.5).astype(np.uint8)
res = np.concatenate([out, im[..., 3:].astype(np.uint8)], -1)
Image.fromarray(res, "RGBA").save(dst)
# medidas: pixels mais claros que #B9B2A0 (luminancia relativa), antes e depois
def pct_acima(img):
    r = img[..., :3] / 255.0
    l = np.where(r <= 0.04045, r / 12.92, ((r + 0.055) / 1.055) ** 2.4)
    Y = l @ np.array([0.2126729, 0.7151522, 0.0721750])
    ref = np.array([0xB9, 0xB2, 0xA0]) / 255.0
    rl = np.where(ref <= 0.04045, ref / 12.92, ((ref + 0.055) / 1.055) ** 2.4)
    Yref = float(rl @ np.array([0.2126729, 0.7151522, 0.0721750]))
    m = img[..., 3] > 8
    return float((Y[m] > Yref).mean() * 100), float(Y[m].max())
p0 = pct_acima(im); p1 = pct_acima(res.astype(np.float64))
print(json.dumps({"L_max_antes": round(alto, 1), "L_teto": TETO, "pct_acima_B9B2A0_antes": round(p0[0], 2), "pct_acima_B9B2A0_depois": round(p1[0], 2),
                  "Y_max_antes": round(p0[1], 3), "Y_max_depois": round(p1[1], 3)}))
