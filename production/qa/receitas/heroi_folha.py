"""Bancada: folha de animacao do heroi em grade (fileiras x colunas) -> tira de quadros 256x256 alinhada, GIF e folha de contato.
Alinha na horizontal pela cabeca (o tronco fica parado e as pernas mexem) e na vertical pela linha do chao da fileira.
Uso: python -I tools/heroi_folha.py <folha_limpa.png> <fileiras> <colunas> <saida_tira.png> --altura 126 [--fps 12] [--ordem 1,2,3...]
     [--ancora cabeca|pes] [--prefixo pasta/nome]"""
import argparse
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

F, PX, PY = 256, 128, 224
BG = (30, 42, 85)


def cut_grid(img, rows, cols):
    """Corta por componentes ligados e distribui pelas celulas da grade."""
    a = np.array(img)
    mask = a[:, :, 3] > 24
    lab, k = ndimage.label(mask, structure=np.ones((3, 3)))
    H, W = mask.shape
    cells = {}
    for i in range(1, k + 1):
        m = lab == i
        n = int(m.sum())
        if n < 12:
            continue
        cy, cx = ndimage.center_of_mass(m)
        key = (min(rows - 1, int(cy // (H / rows))), min(cols - 1, int(cx // (W / cols))))
        cells.setdefault(key, []).append(i)
    frames = []
    for r in range(rows):
        row = []
        for c in range(cols):
            m = np.isin(lab, cells.get((r, c), []))
            ys, xs = np.where(m)
            x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
            sub = a[y0:y1, x0:x1].copy()
            sub[:, :, 3] = np.where(m[y0:y1, x0:x1], sub[:, :, 3], 0)
            row.append((Image.fromarray(sub, 'RGBA'), (x0, y0, x1, y1)))
        frames.append(row)
    return frames


def head_x(im, frac=0.30):
    a = np.array(im)[:, :, 3] > 24
    top = a[:max(1, int(a.shape[0] * frac))]
    xs = np.where(top.any(axis=0))[0]
    return (xs.min() + xs.max() + 1) / 2.0


def feet_x(im, frac=0.10):
    a = np.array(im)[:, :, 3] > 24
    low = a[int(a.shape[0] * (1 - frac)):]
    xs = np.where(low.any(axis=0))[0]
    return (xs.min() + xs.max() + 1) / 2.0


def main():
    p = argparse.ArgumentParser()
    p.add_argument('sheet'); p.add_argument('rows', type=int); p.add_argument('cols', type=int); p.add_argument('out')
    p.add_argument('--altura', type=float, default=126.0, help='altura mediana da figura na tira, em px')
    p.add_argument('--escala', type=float, default=0.0)
    p.add_argument('--fps', type=float, default=12.0)
    p.add_argument('--ordem', default='')
    p.add_argument('--ancora', default='cabeca', choices=['cabeca', 'pes'])
    p.add_argument('--dx', type=int, default=0, help='desloca a figura inteira (a cabeca fica a frente do pivo na corrida)')
    p.add_argument('--sem-pulo', action='store_true', help='todo quadro com o ponto mais baixo na linha do chao (golpes: ninguem sai do chao)')
    p.add_argument('--dxs', default='', help='deslocamento em x de cada quadro, separados por virgula')
    p.add_argument('--dys', default='', help='quantos px cada quadro sobe (fase de voo da corrida), separados por virgula')
    p.add_argument('--prefixo', default='')
    p.add_argument('--compara', default='', help='tira pronta para por o 1o quadro ao lado na folha de contato')
    args = p.parse_args()

    img = Image.open(args.sheet).convert('RGBA')
    grid = cut_grid(img, args.rows, args.cols)
    flat = []
    for row in grid:
        ground = max(bb[3] for _, bb in row)          # linha do chao da fileira = o pe mais baixo
        for im, bb in row:
            flat.append((im, 0 if args.sem_pulo else ground - bb[3]))
    if args.ordem:
        flat = [flat[int(i) - 1] for i in args.ordem.split(',')]
    hs = [im.height for im, _ in flat]
    s = args.escala or args.altura / float(np.median(hs))
    print('alturas na folha', hs, 'escala %.4f' % s)
    strip = Image.new('RGBA', (F * len(flat), F), (0, 0, 0, 0))
    cells = []
    for i, (im, lift) in enumerate(flat):
        g = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
        ga = np.array(g); ga[:, :, 3][ga[:, :, 3] < 20] = 0; g = Image.fromarray(ga, 'RGBA')
        ax = head_x(g) if args.ancora == 'cabeca' else feet_x(g)
        x = int(round(PX - ax)) + args.dx + (int(args.dxs.split(',')[i]) if args.dxs else 0)
        y = PY + 4 - g.height - int(round(lift * s)) - (int(args.dys.split(',')[i]) if args.dys else 0)
        cell = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        cell.alpha_composite(g, (x, y))
        cut = x < 0 or y < 0 or x + g.width > F or y + g.height > F
        print('  quadro %d: %dx%d em (%d,%d), pe %d px acima do chao%s' % (i + 1, g.width, g.height, x, y, round(lift * s), '  CORTADO' if cut else ''))
        cells.append(cell)
        strip.alpha_composite(cell, (i * F, 0))
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    strip.save(args.out, optimize=True)
    print('tira', args.out, strip.size)
    if not args.prefixo:
        return
    # GIF 3x sobre a cor do piso
    gif = []
    for c in cells:
        b = Image.new('RGBA', (F, F), BG + (255,)); b.alpha_composite(c)
        gif.append(b.convert('RGB').resize((F * 3, F * 3), Image.NEAREST))
    gif[0].save(args.prefixo + '.gif', save_all=True, append_images=gif[1:], duration=int(1000 / args.fps), loop=0)
    # folha de contato: quadros lado a lado em 2x, com a linha do chao e o eixo do pivo; e a fileira em 1:1 embaixo
    extra = []
    if args.compara:
        ref = Image.open(args.compara).convert('RGBA').crop((0, 0, F, F))
        extra = [ref]
    allc = extra + cells
    sheet = Image.new('RGB', (F * 2 * len(allc), F * 2 + F), BG)
    d = ImageDraw.Draw(sheet)
    for i, c in enumerate(allc):
        b = Image.new('RGBA', (F, F), BG + (255,)); b.alpha_composite(c)
        sheet.paste(b.convert('RGB').resize((F * 2, F * 2), Image.LANCZOS), (i * F * 2, 0))
        d.line([(i * F * 2, PY * 2), ((i + 1) * F * 2, PY * 2)], fill=(229, 56, 59), width=1)
        d.line([(i * F * 2 + PX * 2, 0), (i * F * 2 + PX * 2, F * 2)], fill=(63, 224, 232), width=1)
        d.rectangle([i * F * 2, 0, (i + 1) * F * 2 - 1, F * 2 - 1], outline=(59, 74, 122))
        label = 'idle (referencia)' if (extra and i == 0) else str(i + (0 if extra else 1))
        d.text((i * F * 2 + 8, 6), label, fill=(244, 234, 213))
        sheet.paste(b.convert('RGB'), (i * F * 2 + F // 2, F * 2))
    sheet.save(args.prefixo + '_folha.png')
    print('previas', args.prefixo + '.gif', args.prefixo + '_folha.png')


if __name__ == '__main__':
    sys.exit(main())
