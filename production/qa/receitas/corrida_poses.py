"""Bancada: poses soltas da corrida (uma imagem por pose, 1024x1536) -> folha limpa de 1 fileira para o heroi_folha.py.
As figuras soltas vem ~10x maiores que no jogo e com o traco fino demais para essa reducao; aqui o traco e engrossado
antes de reduzir, e cada pose e posta na mesma escala (fator por pose, medido pela cabeca).
Uso: python -I tools/corrida_poses.py <saida_folha.png> <traco_px> <nome=fator> [<nome=fator> ...]
     nome = arquivo em brutos-ilustrador sem .png; fator = escala relativa da pose (1.0 = como veio)"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage

from acabamento import clean_alpha, dehalo

B = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/assets/art/concept/brutos-ilustrador/"
INK = np.array([11, 12, 22], np.float32)


def disk(r):
    y, x = np.mgrid[-r:r + 1, -r:r + 1]
    return (x * x + y * y) <= r * r


def thicken(img, r, r_in=None):
    """Engrossa o traco: as linhas escuras de dentro crescem r px e o contorno de fora ganha r px de tinta."""
    a = np.array(img).astype(np.float32)
    al = a[:, :, 3] / 255.0
    lum = a[:, :, :3].max(axis=2)
    solid = al > 0.5
    ink = solid & (lum < 62)
    # so linhas: tira as areas escuras grandes (calca, camisa), que nao sao traco
    lines = ink & ~ndimage.binary_opening(ink, structure=disk(7))
    r_in = r // 2 if r_in is None else r_in
    grow = (ndimage.binary_dilation(lines, structure=disk(r_in)) & solid) if r_in > 0 else lines
    out = a.copy()
    out[grow, :3] = INK
    if r > 0:
        ring = ndimage.binary_dilation(solid, structure=disk(r)) & ~solid
        out[ring, :3] = INK
        out[ring, 3] = 255
    return Image.fromarray(out.astype(np.uint8), 'RGBA')


def biggest(img):
    a = np.array(img)
    lab, k = ndimage.label(a[:, :, 3] > 24, structure=np.ones((3, 3)))
    if k > 1:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, k + 1))
        keep = lab == (1 + int(np.argmax(sizes)))
        a[:, :, 3] = np.where(keep, a[:, :, 3], 0)
    ys, xs = np.where(a[:, :, 3] > 24)
    return Image.fromarray(a, 'RGBA').crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def main():
    out, r = sys.argv[1], int(sys.argv[2])
    figs = []
    for spec in sys.argv[3:]:
        name, f = spec.split('=')
        im = Image.open(B + name + '.png').convert('RGBA')
        im = dehalo(clean_alpha(im, 60, 235))
        im = biggest(thicken(im, max(0, int(round(r / float(f))))))
        f = float(f)
        im = im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)
        figs.append(im)
        print(name, 'fator', f, '->', im.size)
    gap = 80
    W = sum(i.width for i in figs) + gap * (len(figs) + 1)
    H = max(i.height for i in figs) + 2 * gap
    # celulas de mesma largura, para o cut_grid do heroi_folha achar uma figura por coluna
    cw = max(i.width for i in figs) + gap
    sheet = Image.new('RGBA', (cw * len(figs), H), (0, 0, 0, 0))
    for k, im in enumerate(figs):
        sheet.alpha_composite(im, (k * cw + (cw - im.width) // 2, H - gap - im.height))
    sheet.save(out)
    print('folha', out, sheet.size)


if __name__ == '__main__':
    main()
