#!/usr/bin/env python3
"""porta3_ruido.py - porta 3 do aceite do ambiente em 3D (design/ambiente-3d.md).

Dono: [2] Diretor de Arte (02/12/2026). Uso:
  python -I tools/porta3_ruido.py --base foto_hoje.png novo.png [--base outra_hoje.png outro_novo.png ...]
  python -I tools/porta3_ruido.py foto.png ...            (so imprime as medidas)

Mede em cada foto (1280x720 ou maior), com HUD e heroi mascarados (pixels de luz Lab > 62, dilatados):
  ruido_lap   : media do Laplaciano em cinza (alta frequencia do cenario);
  L_cenario   : luz Lab media do cenario;
  L_p99       : percentil 99,5 da luz do cenario (os pontos mais claros);
  L_heroi_p99 : percentil 99 da luz do heroi (o mais claro da tela).
Com --base (foto de hoje seguida da foto nova, mesma camera e mesma cena) confere os limites:
  1. ruido da nova <= 1,3x o de hoje;
  2. luz media do cenario dentro de +-3 L de hoje (+-5 L em foto 'perto' da lanterna: use --perto);
  3. margem do heroi: L_heroi_p99 - L_p99 do cenario >= 35.
Sai com 1 se algum limite falha. Limites 4 e 5 do relevo (normal, aviso sem relevo, luz so quente, oscilacao) nao
sao medidos aqui: vistos a olho e por `python -I tools/arte_qc.py --tela --nivel 1 --andar 1 foto.png`.
"""
import argparse
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd


def lab_l(a):
    a = a / 255.0
    lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    y = 0.2126 * lin[..., 0] + 0.7152 * lin[..., 1] + 0.0722 * lin[..., 2]
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)


def mede(caminho):
    im = Image.open(caminho).convert("RGB")
    a = np.asarray(im).astype(float)
    h, w, _ = a.shape
    luz = lab_l(a)
    m = np.ones((h, w), bool)
    m[: int(0.2 * h), : int(0.35 * w)] = False   # HUD esquerdo (vida, badalada)
    m[: int(0.16 * h), int(0.8 * w):] = False    # HUD direito (andar, onda)
    heroi = nd.binary_dilation(luz > 62, iterations=14)
    m &= ~heroi
    g = np.asarray(im.convert("L")).astype(float)
    lap = np.abs(g[2:, 1:-1] + g[:-2, 1:-1] + g[1:-1, 2:] + g[1:-1, :-2] - 4 * g[1:-1, 1:-1])
    r = {
        "ruido_lap": round(float(lap[m[1:-1, 1:-1]].mean()), 3),
        "L_cenario": round(float(luz[m].mean()), 2),
        "L_p99": round(float(np.percentile(luz[m], 99.5)), 1),
    }
    cl = luz[luz > 62]
    r["L_heroi_p99"] = round(float(np.percentile(cl, 99)), 1) if cl.size else 0.0
    return r


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("fotos", nargs="*")
    ap.add_argument("--base", nargs=2, action="append", metavar=("HOJE", "NOVA"))
    ap.add_argument("--perto", action="store_true", help="foto de perto: tolera +-5 L na luz media")
    args = ap.parse_args()
    for f in args.fotos:
        print(f, mede(f))
    ruins = 0
    for hoje, nova in args.base or []:
        a, b = mede(hoje), mede(nova)
        falhas = []
        if b["ruido_lap"] > 1.3 * a["ruido_lap"]:
            falhas.append("ruido %.2f > 1,3x de hoje (%.2f)" % (b["ruido_lap"], a["ruido_lap"]))
        lim = 5 if args.perto else 3
        if abs(b["L_cenario"] - a["L_cenario"]) > lim:
            falhas.append("luz media do cenario %.1f fora de +-%d de hoje (%.1f)" % (b["L_cenario"], lim, a["L_cenario"]))
        if b["L_heroi_p99"] - b["L_p99"] < 35:
            falhas.append("margem do heroi %.1f L (minimo 35)" % (b["L_heroi_p99"] - b["L_p99"]))
        ruins += 1 if falhas else 0
        print(("REPROVADO " if falhas else "passa     ") + nova, "hoje", a, "nova", b, "->", "; ".join(falhas) or "ok")
    sys.exit(1 if ruins else 0)


if __name__ == "__main__":
    main()
