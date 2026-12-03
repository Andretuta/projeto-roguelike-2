"""Bancada do Diretor de Arte: acabamento dos brutos do Ilustrador (nao faz parte do jogo).
  python -I tools/acabamento.py info <img>
  python -I tools/acabamento.py tile <img> <saida> --size 512x256 [--crop x0,y0,x1,y1] [--band 48] [--no-v]
  python -I tools/acabamento.py pecas <folha> <prefixo_saida> [--min 2000] [--lo 40 --hi 235]
  python -I tools/acabamento.py limpa <img> <saida> [--lo 40 --hi 235]
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage


def clean_alpha(img, lo=40, hi=235):
    arr = np.array(img.convert('RGBA')).astype(np.float32)
    arr[:, :, 3] = np.clip((arr[:, :, 3] - lo) / float(hi - lo), 0, 1) * 255.0
    return Image.fromarray(arr.round().astype(np.uint8), 'RGBA')


def dehalo(img, glow_sat=None):
    """Tira halo claro semitransparente: zera o que sobrou de alfa fraco e desbota a borda para a cor de dentro."""
    a = np.array(img.convert('RGBA')).astype(np.float32)
    solid = a[:, :, 3] > 200
    # cor do pixel solido mais proximo, para a borda nao carregar brilho
    idx = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    near = a[idx[0], idx[1], :3]
    edge = (~solid) & (a[:, :, 3] > 0)
    a[edge, :3] = near[edge]
    return Image.fromarray(a.round().astype(np.uint8), 'RGBA')


def blend_wrap(arr, band, axis):
    """Emenda por mistura: corta `band` px do fim e mistura por cima do comeco (resultado menor em `band`)."""
    n = arr.shape[axis]
    a = np.moveaxis(arr, axis, 0).astype(np.float32)
    head, tail = a[:band], a[n - band:]
    w = np.linspace(0, 1, band).reshape((band,) + (1,) * (a.ndim - 1))
    w = w * w * (3 - 2 * w)
    out = a[:n - band].copy()
    out[:band] = tail * (1 - w) + head * w
    return np.moveaxis(out, 0, axis)


def seam_error(arr):
    """Diferenca media entre as bordas opostas (0 = emenda perfeita) comparada com a diferenca entre colunas vizinhas."""
    a = arr[:, :, :3].astype(np.float32)
    lr = np.abs(a[:, 0] - a[:, -1]).mean()
    tb = np.abs(a[0] - a[-1]).mean()
    nx = np.abs(a[:, 1:] - a[:, :-1]).mean()
    ny = np.abs(a[1:] - a[:-1]).mean()
    return lr, tb, nx, ny


def cmd_info(args):
    im = Image.open(args.img)
    a = np.array(im.convert('RGBA'))
    al = a[:, :, 3]
    print(args.img, im.size, im.mode, 'alfa min/max', al.min(), al.max(),
          'transparente %.1f%%' % (100.0 * (al < 8).mean()), 'meio-transparente %.1f%%' % (100.0 * ((al >= 8) & (al < 248)).mean()))
    lr, tb, nx, ny = seam_error(a)
    print('  emenda: esq/dir %.1f  cima/baixo %.1f  (vizinhos: %.1f / %.1f)' % (lr, tb, nx, ny))
    rgb = a[:, :, :3][al > 128].reshape(-1, 3).astype(np.float32)
    if len(rgb):
        print('  cor media', rgb.mean(axis=0).round().astype(int), 'p5', np.percentile(rgb, 5, axis=0).round().astype(int),
              'p95', np.percentile(rgb, 95, axis=0).round().astype(int))


def cmd_tile(args):
    im = Image.open(args.img).convert('RGB')
    if args.crop:
        im = im.crop(tuple(int(v) for v in args.crop.split(',')))
    a = np.array(im)
    print('antes ', 'esq/dir %.1f cima/baixo %.1f (vizinhos %.1f / %.1f)' % seam_error(a))
    a = blend_wrap(a, args.band, 1)
    if not args.no_v:
        a = blend_wrap(a, args.band, 0)
    a = np.clip(a, 0, 255).round().astype(np.uint8)
    print('depois', 'esq/dir %.1f cima/baixo %.1f (vizinhos %.1f / %.1f)' % seam_error(a))
    out = Image.fromarray(a, 'RGB')
    w, h = [int(v) for v in args.size.split('x')]
    out = out.resize((w, h), Image.LANCZOS)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    out.save(args.out, optimize=True)
    # previa 2x2 para olhar a emenda
    pv = Image.new('RGB', (w * 2, h * 2))
    for i in range(2):
        for j in range(2):
            pv.paste(out, (i * w, j * h))
    pv.save(args.out.replace('.png', '_2x2.jpg'), quality=90)
    print('salvo', args.out, out.size)


def cut_pieces(img, min_area=2000, grow=6):
    a = np.array(img)
    mask = a[:, :, 3] > 24
    fat = ndimage.binary_dilation(mask, iterations=grow)
    lab, k = ndimage.label(fat)
    out = []
    for i in range(1, k + 1):
        m = (lab == i) & mask
        if m.sum() < min_area:
            continue
        ys, xs = np.where(m)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        sub = a[y0:y1, x0:x1].copy()
        sub[:, :, 3] = np.where(m[y0:y1, x0:x1], sub[:, :, 3], 0)
        out.append(((x0, y0, x1, y1), Image.fromarray(sub, 'RGBA')))
    out.sort(key=lambda p: (round(p[0][1] / 200.0), p[0][0]))
    return out


def cmd_pecas(args):
    im = dehalo(clean_alpha(Image.open(args.sheet), args.lo, args.hi))
    ps = cut_pieces(im, args.min)
    os.makedirs(os.path.dirname(os.path.abspath(args.prefix)) or '.', exist_ok=True)
    for i, (bb, p) in enumerate(ps, 1):
        f = '%s_%02d.png' % (args.prefix, i)
        p.save(f)
        print(f, 'caixa', tuple(int(v) for v in bb), 'tamanho', p.size)


def cmd_limpa(args):
    im = dehalo(clean_alpha(Image.open(args.img), args.lo, args.hi))
    im.save(args.out, optimize=True)
    a = np.array(im)[:, :, 3]
    ys, xs = np.where(a > 24)
    print('salvo', args.out, im.size, 'caixa', xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest='cmd', required=True)
    a = sub.add_parser('info'); a.add_argument('img'); a.set_defaults(fn=cmd_info)
    b = sub.add_parser('tile'); b.add_argument('img'); b.add_argument('out'); b.add_argument('--size', required=True)
    b.add_argument('--crop', default=''); b.add_argument('--band', type=int, default=48); b.add_argument('--no-v', action='store_true')
    b.set_defaults(fn=cmd_tile)
    c = sub.add_parser('pecas'); c.add_argument('sheet'); c.add_argument('prefix'); c.add_argument('--min', type=int, default=2000)
    c.add_argument('--lo', type=int, default=40); c.add_argument('--hi', type=int, default=235); c.set_defaults(fn=cmd_pecas)
    d = sub.add_parser('limpa'); d.add_argument('img'); d.add_argument('out')
    d.add_argument('--lo', type=int, default=40); d.add_argument('--hi', type=int, default=235); d.set_defaults(fn=cmd_limpa)
    args = p.parse_args()
    args.fn(args)


if __name__ == '__main__':
    sys.exit(main())
