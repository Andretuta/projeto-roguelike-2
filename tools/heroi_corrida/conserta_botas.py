"""Corrida de frente do herói: tira o preto chapado das solas (q0, q2, q3) e da perna de trás (q0).
Chefe, 02/12/2026. Uso: conserta_botas.py <tira_entrada.png> <tira_saida.png> [--listar]
Regra: mancha de tinta "gorda" (sobra depois de erodir 2 px, isto é, não é contorno) vira cor:
sola (abaixo da barra da calça) = marrom escuro da bota; perna (acima) = azul-marinho de sombra da calça.
O contorno de 2 px em volta fica como está."""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

CELL = 256
QUADROS = [0, 2, 3, 7]
Y_SOLA = 196          # abaixo disto, mancha gorda é sola de bota
SOLA = (88, 58, 42)   # marrom escuro (sombra da bota dos outros quadros)
SOLA_ESC = (66, 43, 33)
PERNA = (38, 38, 58)  # sombra da calça (a calça é 56,56,80)

src, dst = sys.argv[1], sys.argv[2]
listar = "--listar" in sys.argv
im = Image.open(src).convert("RGBA")
a = np.array(im)
n = a.shape[1] // CELL
for q in range(n):
    cell = a[:, q * CELL:(q + 1) * CELL]
    rgb = cell[..., :3].astype(int)
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    ink = (cell[..., 3] > 200) & (lum < 34)
    core = ndi.binary_erosion(ink, structure=np.ones((5, 5), bool))
    lab, k = ndi.label(core)
    for i in range(1, k + 1):
        comp = lab == i
        size = int(comp.sum())
        ys, xs = np.nonzero(comp)
        if listar:
            print(f"q{q} mancha {i}: {size} px, x {xs.min()}-{xs.max()}, y {ys.min()}-{ys.max()}")
        if q not in QUADROS or size < 12 or ys.min() < 150:
            continue
        # preenche o miolo: volta 1 px (sobra contorno de 2 px), só dentro da tinta
        fill = ndi.binary_dilation(comp, structure=np.ones((3, 3), bool)) & ink
        if ys.mean() >= Y_SOLA:
            cell[fill, 0], cell[fill, 1], cell[fill, 2] = SOLA
            # metade de baixo do miolo um tom mais escuro (sombra, 2 tons, sem degradê)
            low = comp & (np.arange(CELL)[:, None] > (ys.min() + ys.max()) / 2.0)
            cell[low, 0], cell[low, 1], cell[low, 2] = SOLA_ESC
            print(f"q{q}: sola {int(fill.sum())} px em x {xs.min()}-{xs.max()}, y {ys.min()}-{ys.max()}")
        else:
            cell[fill, 0], cell[fill, 1], cell[fill, 2] = PERNA
            print(f"q{q}: perna {int(fill.sum())} px em x {xs.min()}-{xs.max()}, y {ys.min()}-{ys.max()}")
Image.fromarray(a).save(dst)
print("ok", dst)
