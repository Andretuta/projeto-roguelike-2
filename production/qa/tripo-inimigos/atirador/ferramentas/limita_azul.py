# uso: python -I limita_azul.py <pasta> <padrao.png> ... -> em todo pixel com alfa>0 onde (B-R > 40 e R < 60) limita B a R+40 (azul = 0 pela regra do Diretor de Arte). Devolve a contagem.
import sys, glob, os, numpy as np
from PIL import Image
pasta = sys.argv[1]; pads = sys.argv[2:] or ["*.png"]
tot = 0; nf = 0
for p in pads:
    for f in sorted(glob.glob(os.path.join(pasta, p))):
        if f.endswith("_n.png"): continue
        im = np.array(Image.open(f).convert("RGBA")); r = im[..., 0].astype(int); b = im[..., 2].astype(int)
        m = (im[..., 3] > 0) & (b - r > 40) & (r < 60)
        n = int(m.sum()); tot += n; nf += 1
        if n:
            im[..., 2] = np.where(m, np.clip(r + 40, 0, 255), im[..., 2]).astype(np.uint8)
            Image.fromarray(im, "RGBA").save(f)
print("LIMITA_AZUL arquivos", nf, "px corrigidos", tot)
