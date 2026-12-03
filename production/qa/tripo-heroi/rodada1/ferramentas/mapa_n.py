"""mapa_n.py <nor.png> <final_rgba.png> <saida_n.png>: mapa de relevo do quadro
final. Dentro da figura, a normal da passada (camera, OpenGL, ja em 0..255);
no anel de contorno que o acabamento pos para fora, a normal do vizinho de
dentro mais perto; fundo (128,128,255). RGB, como os _n_ do jogo."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
nor = np.asarray(Image.open(sys.argv[1]).convert("RGBA"))
fin = np.asarray(Image.open(sys.argv[2]).convert("RGBA"))
fig = nor[..., 3] >= 128
sol = fin[..., 3] >= 128
out = np.zeros(nor.shape[:2] + (3,), np.uint8)
out[:] = (128, 128, 255)
idx = ndimage.distance_transform_edt(~fig, return_distances=False, return_indices=True)
viz = nor[idx[0], idx[1], :3]
out[sol] = viz[sol]
out[fig] = nor[fig, :3]
Image.fromarray(out, "RGB").save(sys.argv[3])
