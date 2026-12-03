#!/usr/bin/env python3
"""arte_origem3d.py - confere o desenho de origem (frente, fundo liso) que vai para o Tripo.

Dono: [2] Diretor de Arte (02/12/2026). Uso:
  python -I tools/arte_origem3d.py desenho.png [outro.png ...] [--json] [--paisagem]

Mede o que da para medir (a olho continua o resto: pose, proporcao, estilo):
  - formato retrato 3:4 (tolerancia 3%) e altura minima 1536 px;
  - fundo liso cinza claro (bordas da imagem: croma baixo, luz 85 a 97, desvio pequeno): sem moldura, sem degrade;
  - o boneco e UM so, centrado (centro dentro de 6% da largura), enche a altura (85% a 97%) e a largura cabe (<= 92%);
  - sem sombra no chao: pixels de transicao suave perto dos pes;
  - bracos abertos: a figura e mais larga que 38% da sua altura (pose em A) e equilibrada (esquerda/direita 0,7 a 1,4);
  - estimativa de cabecas de altura pela largura por linha (APROXIMADA, confirme a olho; alvo 4 a 4,5);
  - tinta: preto puro (#000) quase ausente.
Sempre rode tambem `python -I tools/arte_qc.py desenho.png` (modo peca: preto puro, azul da tinta, claros, vermelho e ciano).
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image


def mede(caminho, paisagem=False):
    im = Image.open(caminho).convert("RGB")
    if paisagem:
        # corpo mais largo que alto (Tique, besouro de 6 patas): a imagem e 4:3 deitada; giramos 90 graus e usamos
        # as mesmas regras (o lado maior do boneco enche 85 a 97% do lado maior da imagem); simetria, "estreita" e cabecas nao valem
        im = im.transpose(Image.ROTATE_90)
    a = np.asarray(im).astype(float)
    h, w, _ = a.shape
    m = {"arquivo": os.path.basename(caminho), "tamanho": "%dx%d" % (w, h)}
    f = []
    prop = w / h
    if abs(prop - 0.75) > 0.03:
        f.append("formato %.3f, precisa de retrato 3:4 (0,75)" % prop)
    if h < 1536:
        f.append("altura %d px, minimo 1536" % h)
    # fundo: anel de 2% nas bordas
    b = max(4, int(0.02 * min(w, h)))
    borda = np.concatenate([a[:b].reshape(-1, 3), a[-b:].reshape(-1, 3), a[:, :b].reshape(-1, 3), a[:, -b:].reshape(-1, 3)])
    fundo = np.median(borda, axis=0)
    desvio = float(np.mean(np.std(borda, axis=0)))
    lum = float(fundo.mean() / 255 * 100)
    croma = float(fundo.max() - fundo.min())
    m.update({"fundo_rgb": [int(x) for x in fundo], "fundo_luz": round(lum, 1), "fundo_croma": round(croma, 1), "fundo_desvio": round(desvio, 2)})
    if not (85 <= lum <= 97):
        f.append("fundo com luz %.0f, precisa de cinza claro (85 a 97)" % lum)
    if croma > 12:
        f.append("fundo colorido (croma %.0f), precisa de cinza liso" % croma)
    if desvio > 4:
        f.append("fundo nao e liso (desvio %.1f nas bordas: moldura, degrade ou textura)" % desvio)
    dist = np.sqrt(((a - fundo) ** 2).sum(axis=2))
    mask = dist > 38
    # tira ruido isolado
    ys, xs = np.where(mask)
    if len(ys) == 0:
        return m, ["nao achei boneco"]
    # linhas/colunas com area significativa
    col = mask.sum(axis=0) > 2
    lin = mask.sum(axis=1) > 2
    y0, y1 = np.where(lin)[0][[0, -1]]
    x0, x1 = np.where(col)[0][[0, -1]]
    bh = (y1 - y0 + 1) / h
    bw = (x1 - x0 + 1) / w
    cx = ((x0 + x1) / 2) / w
    m.update({"altura_pct": round(100 * bh, 1), "largura_pct": round(100 * bw, 1), "centro_x_pct": round(100 * cx, 1)})
    if bh < 0.85:
        f.append("o boneco ocupa so %.0f%% da altura (minimo 85%%: faca o maior possivel)" % (100 * bh))
    if bh > 0.97:
        f.append("o boneco encosta no topo ou no pe da imagem (%.0f%%, maximo 97%%)" % (100 * bh))
    if bw > 0.92:
        f.append("largura %.0f%% da imagem, encosta nas laterais (maximo 92%%)" % (100 * bw))
    if abs(cx - 0.5) > 0.06:
        f.append("boneco fora do centro (centro em %.0f%% da largura)" % (100 * cx))
    # mais de um boneco: duas massas separadas por vazio largo na horizontal
    cheia = mask[y0:y1 + 1].sum(axis=0) > 2
    vazios = 0
    run = 0
    visto = False
    maior_vazio = 0
    for v in cheia[x0:x1 + 1]:
        if v:
            if visto and run > 0:
                maior_vazio = max(maior_vazio, run)
            run = 0
            visto = True
        else:
            run += 1
    m["maior_vazio_lateral_px"] = int(maior_vazio)
    if maior_vazio > 0.12 * w:
        f.append("ha um vazio lateral de %d px dentro do boneco: duas figuras? (a espada vai em desenho separado)" % maior_vazio)
    # largura / altura e equilibrio
    razao = (x1 - x0 + 1) / (y1 - y0 + 1)
    esq = float(mask[y0:y1 + 1, : int(w / 2)].sum())
    dir_ = float(mask[y0:y1 + 1, int(w / 2):].sum())
    eq = esq / max(dir_, 1.0)
    m.update({"largura_sobre_altura": round(razao, 2), "equilibrio_esq_dir": round(eq, 2)})
    if razao < 0.38 and not paisagem:
        f.append("figura estreita (%.2f da altura): bracos colados ao corpo? precisa de pose em A (~45 graus)" % razao)
    if not (0.7 <= eq <= 1.4) and not paisagem:
        f.append("figura desequilibrada (esq/dir %.2f): bracos ou capa em lados diferentes; para o esqueleto precisa ser quase simetrica" % eq)
    # sombra: pixels de transicao suave (dist entre 6 e 38) numa faixa de 8% abaixo e dos lados dos pes
    pe0 = y1 - int(0.06 * (y1 - y0))
    faixa = dist[pe0: min(h, y1 + int(0.06 * h)), :]
    suave = ((faixa > 6) & (faixa <= 38)).sum()
    total = max(1, faixa.size)
    m["sombra_pct"] = round(100.0 * suave / total, 2)
    if suave / total > 0.02:
        f.append("sombra provavel no chao (%.1f%% da faixa dos pes com tom suave; precisa de zero sombra)" % (100.0 * suave / total))
    # cabecas de altura (aproximado): largura por linha; a cabeca e o primeiro "calombo"; o ombro e o salto de largura
    larg = mask[y0:y1 + 1].sum(axis=1).astype(float)
    k = max(3, len(larg) // 200)
    ls = np.convolve(larg, np.ones(k) / k, mode="same")
    topo = ls[: int(0.08 * len(ls))]
    ref = float(np.max(ls[: int(0.22 * len(ls))]))
    cab = None
    pico = float(np.max(ls[: int(0.15 * len(ls))]))
    # primeiro ponto, depois do pico da cabeca, em que a largura cai ao menos a 70% do pico (pescoco) ...
    i_pico = int(np.argmax(ls[: int(0.15 * len(ls))]))
    pescoco = None
    for i in range(i_pico, int(0.30 * len(ls))):
        if ls[i] < 0.7 * pico:
            pescoco = i
            break
    if pescoco is not None and not paisagem:
        cab = len(ls) / pescoco
        m["cabecas_estimadas"] = round(cab, 1)
        if not (3.6 <= cab <= 5.2):
            f.append("proporcao estimada %.1f cabecas (alvo 4 a 4,5; estimativa grosseira, confirme a olho)" % cab)
    else:
        m["cabecas_estimadas"] = None
    m["preto_puro_pct"] = round(100.0 * float(((a.max(axis=2) < 6) & mask).sum()) / max(1, int(mask.sum())), 2)
    if m["preto_puro_pct"] > 1.0:
        f.append("preto puro (%.1f%% do boneco): a tinta e #0B0C16, nunca #000" % m["preto_puro_pct"])
    return m, f


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("arquivos", nargs="+")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--paisagem", action="store_true", help="boneco mais largo que alto (Tique): imagem 4:3 deitada")
    args = ap.parse_args()
    ruins = 0
    for c in args.arquivos:
        m, f = mede(c, args.paisagem)
        ruins += 1 if f else 0
        if args.json:
            print(json.dumps({"medidas": m, "falhas": f}, ensure_ascii=False))
        else:
            print(("REPROVADO " if f else "passa     ") + m["arquivo"], m, "->", "; ".join(f) or "ok")
    print("\n%d desenhos, %d com falha" % (len(args.arquivos), ruins))
    sys.exit(1 if ruins else 0)


if __name__ == "__main__":
    main()
