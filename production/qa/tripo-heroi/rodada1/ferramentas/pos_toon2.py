"""pos_toon2.py <entrada.png> <saida.png> [mediana=3] [degrau_L=0]: acabamento final do render
toon do Blender (cores em 3 valores + linhas do casco invertido).
1) mediana NxN nas cores (so fora da tinta): tira o chuvisco da textura e
   mantem as bordas duras das faixas; 2) piso de luz L* >= 30 (como a
   ferramenta); 3) contorno de fora exato de 2 px #0B0C16 (1 px para fora e
   1 px para dentro, 4 vizinhos, a mesma regra do boneco_3d_para_tiras.py);
   as linhas de dentro do casco ficam. Alfa binario."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
CLARO_MIN = 30.0
TINTA = np.array([11, 12, 22], np.float32)
def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)
med = int(sys.argv[3]) if len(sys.argv) > 3 else 3
degrau = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
CLARO_MIN = float(sys.argv[5]) if len(sys.argv) > 5 else CLARO_MIN
a = np.asarray(Image.open(sys.argv[1]).convert("RGBA")).astype(np.float32)
alfa = a[..., 3] >= 128
rgb = a[..., :3].copy()
tinta = alfa & (np.abs(rgb - TINTA).max(-1) <= 3)
if med > 1:
    # mediana so entre pixels de cor: a tinta e o fundo nao entram (vira NaN)
    x = np.where((alfa & ~tinta)[..., None], rgb, np.nan)
    pad = med // 2
    xp = np.pad(x, ((pad, pad), (pad, pad), (0, 0)), constant_values=np.nan)
    pilhas = [xp[dy:dy + x.shape[0], dx:dx + x.shape[1]] for dy in range(med) for dx in range(med)]
    m = np.nanmedian(np.stack(pilhas, 0), 0)
    ok = (alfa & ~tinta)
    rgb[ok] = np.round(m[ok])
c = rgb / 255.0
y = 0.2126 * lin(c[..., 0]) + 0.7152 * lin(c[..., 1]) + 0.0722 * lin(c[..., 2])
L = np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)
baixo = alfa & ~tinta & (L < CLARO_MIN)
alvo = ((CLARO_MIN + 16) / 116) ** 3
ganho = np.where(baixo, alvo / np.maximum(y, 1e-4), 1.0)[..., None]
out = np.round(srgb(np.minimum(lin(c) * ganho, 1.0)) * 255)
if degrau > 0:
    # sem degrade: o L* de cada pixel de cor cai no degrau mais perto (a cor
    # escala junto, o matiz fica); dobra macia da textura vira passo duro
    cc = out / 255.0
    yy = 0.2126 * lin(cc[..., 0]) + 0.7152 * lin(cc[..., 1]) + 0.0722 * lin(cc[..., 2])
    LL = np.where(yy > 0.008856, 116 * np.cbrt(yy) - 16, 903.3 * yy)
    Lq = np.maximum(np.round(LL / degrau) * degrau, CLARO_MIN)
    yq = ((Lq + 16) / 116) ** 3
    g = np.where(alfa & ~tinta, yq / np.maximum(yy, 1e-4), 1.0)[..., None]
    out = np.round(srgb(np.minimum(lin(cc) * g, 1.0)) * 255)
cruz = ndimage.generate_binary_structure(2, 1)
fora = ndimage.binary_dilation(alfa, structure=cruz) & ~alfa
dentro = alfa & ~ndimage.binary_erosion(alfa, structure=cruz)
solido = alfa | fora
pinta = tinta | fora | dentro
out[pinta] = TINTA
o = np.zeros(a.shape, np.uint8)
o[..., :3] = out.astype(np.uint8)
o[..., 3] = np.where(solido, 255, 0)
o[~solido] = 0
Image.fromarray(o, "RGBA").save(sys.argv[2])
