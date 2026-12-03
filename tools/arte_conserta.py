# -*- coding: utf-8 -*-
"""Consertos de bancada da arte da Torre das Horas (30/11/2026, [2] Diretor de Arte).

Aplica as receitas do "acabamento unico" (design/direcao-de-arte.md, secao 1.1)
numa COPIA de cada PNG, em outra pasta. NUNCA sobrescreve o original: quem
aplica no jogo (o [2] Artista Tecnico) move o original para antigo/ e copia a
saida para assets/art/, depois roda tools/arte_qc.py. Nao abre janela.

Uso:
    python -I tools/arte_conserta.py personagem ARQ.png [ARQ2.png ...] --saida PASTA
    python -I tools/arte_conserta.py cenario    ARQ.png [...] --saida PASTA
    python -I tools/arte_conserta.py piso       ARQ.png [...] --saida PASTA

personagem: so aplica o que o arte_qc.py reprova, nesta ordem:
    contorno  afina o contorno para 2 px (preenche os aneis de dentro com a cor do corpo)
    nitidez   unsharp (se mole) ou desfoque leve (se duro) ate entrar na faixa
    tinta     leva o preto e o marrom escuro para a tinta #0B0C16
cenario:    tinta (preto puro) e aureola (alfa limpo e borda com a cor de dentro)
piso:       leva a textura de piso para a cor e a luz do alvo (Lab: L*1,25+2, a e b x0,58, so na pedra azul: o latao fica)
"""
import argparse
import os
import sys
import tempfile

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arte_qc  # noqa: E402

INK = np.array([0x0B, 0x0C, 0x16], np.float32)
NITIDEZ_ALVO = 1500.0   # ponto de chegada do unsharp (dentro da faixa 1300 a 2900)
NITIDEZ_TETO = 2500.0   # ponto de chegada do desfoque


def le(caminho):
    return np.asarray(Image.open(caminho).convert("RGBA")).copy()


def grava(a, caminho):
    os.makedirs(os.path.dirname(os.path.abspath(caminho)), exist_ok=True)
    Image.fromarray(a, "RGBA").save(caminho)


def mede_array(a):
    fd, tmp = tempfile.mkstemp(suffix=".png")
    os.close(fd)
    try:
        Image.fromarray(a, "RGBA").save(tmp)
        return tmp
    except Exception:
        os.remove(tmp)
        raise


def medir(a, nome):
    """Mede um array como se fosse o arquivo `nome` (o grupo vem do nome)."""
    d = tempfile.mkdtemp()
    p = os.path.join(d, nome)
    Image.fromarray(a, "RGBA").save(p)
    try:
        return arte_qc.mede(p)
    finally:
        os.remove(p)
        os.rmdir(d)


def tinta(a, T=60.0, p=0.7):
    """Escuros (maior canal abaixo de T) caminham para a tinta do jogo. Preto puro vira #0B0C16."""
    rgb = a[..., :3].astype(np.float32)
    m = rgb.max(-1, keepdims=True)
    w = np.clip(1.0 - m / T, 0.0, 1.0) ** p
    o = rgb + (INK - rgb) * w
    r = a.copy()
    r[..., :3] = np.clip(np.round(o), 0, 255).astype(np.uint8)
    return r


def aneis(alfa):
    """Indice do anel de cada pixel, de fora para dentro (0 = o de fora); -1 = fora da figura."""
    solido = alfa >= 128
    idx = np.full(alfa.shape, -1, np.int16)
    atual = solido
    for k in range(40):
        prox = arte_qc.erode(atual)
        idx[atual & ~prox] = k
        atual = prox
        if not atual.any():
            break
    return idx


def afina_contorno(a, de, para=2):
    """De `de` px para `para` px: o anel mais de dentro do contorno recebe a cor do corpo, um por vez."""
    r = a.copy()
    idx = aneis(r[..., 3])
    for k in range(de - 1, para - 1, -1):
        alvo = idx == k
        fonte = idx > k
        if not alvo.any() or not fonte.any():
            continue
        _, (iy, ix) = ndimage.distance_transform_edt(~fonte, return_indices=True)
        r[alvo, :3] = r[iy[alvo], ix[alvo], :3]
    return r


def unsharp(a, sigma=1.0, quanto=0.8):
    rgb = a[..., :3].astype(np.float32)
    bor = np.stack([ndimage.gaussian_filter(rgb[..., c], sigma) for c in range(3)], -1)
    o = rgb + quanto * (rgb - bor)
    r = a.copy()
    vis = a[..., 3] > 0
    r[..., :3][vis] = np.clip(np.round(o[vis]), 0, 255).astype(np.uint8)
    return r


def desfoca(a, sigma=0.5):
    f = a.astype(np.float32)
    al = f[..., 3:4] / 255.0
    pre = np.concatenate([f[..., :3] * al, f[..., 3:4]], -1)
    b = np.stack([ndimage.gaussian_filter(pre[..., c], sigma) for c in range(4)], -1)
    al2 = np.clip(b[..., 3:4] / 255.0, 1e-4, 1)
    out = np.concatenate([b[..., :3] / al2, b[..., 3:4]], -1)
    return np.clip(np.round(out), 0, 255).astype(np.uint8)


def acerta_nitidez(a, nome):
    lo, hi = arte_qc.REGRAS["personagem_nitidez"]
    n = medir(a, nome).get("nitidez", 0.0)
    r = a
    if n < lo:
        for quanto in (0.6, 0.9, 1.2, 1.6, 2.0, 2.6):
            r = unsharp(a, 1.0, quanto)
            n = medir(r, nome).get("nitidez", 0.0)
            if n >= NITIDEZ_ALVO:
                break
    elif n > hi:
        for sigma in (0.35, 0.45, 0.55, 0.65, 0.8, 1.0):
            r = desfoca(a, sigma)
            n = medir(r, nome).get("nitidez", 0.0)
            if n <= NITIDEZ_TETO:
                break
    return r


def conserta_personagem(caminho):
    nome = os.path.basename(caminho)
    a = le(caminho)
    m = medir(a, nome)
    feito = []
    c = m.get("contorno_px")
    if c is not None and c > arte_qc.REGRAS["personagem_contorno_px"][1]:
        a = afina_contorno(a, c, arte_qc.REGRAS["personagem_contorno_px"][1])
        feito.append("contorno %d->%d px" % (c, arte_qc.REGRAS["personagem_contorno_px"][1]))
    lo, hi = arte_qc.REGRAS["personagem_nitidez"]
    n = medir(a, nome).get("nitidez", 0.0)
    if n < lo or n > hi:
        a = acerta_nitidez(a, nome)
        feito.append("nitidez %.0f->%.0f" % (n, medir(a, nome).get("nitidez", 0.0)))
    m = medir(a, nome)
    if (m.get("tinta_preto_puro_pct", 0) > arte_qc.REGRAS["personagem_preto_puro_max_pct"]
            or m.get("tinta_azul_menos_vermelho", 99) < arte_qc.REGRAS["personagem_tinta_azul_min"]):
        a = tinta(a)
        feito.append("tinta para #0B0C16")
    return a, feito


def conserta_cenario(caminho):
    nome = os.path.basename(caminho)
    a = le(caminho)
    m = medir(a, nome)
    feito = []
    if m.get("tinta_preto_puro_pct", 0) > arte_qc.REGRAS["preto_puro_max_pct"]:
        a = tinta(a)
        feito.append("tinta para #0B0C16")
    if (m.get("aureola_delta_L", 0) > arte_qc.REGRAS["aureola_delta_L_max"]
            and m.get("borda_clara_pct", 0) >= arte_qc.REGRAS["aureola_borda_clara_min_pct"]):
        al = a[..., 3].astype(np.float32)
        a[..., 3] = (np.clip((al - 40.0) / 195.0, 0, 1) * 255.0).round().astype(np.uint8)
        solido = a[..., 3] > 200
        _, (iy, ix) = ndimage.distance_transform_edt(~solido, return_indices=True)
        borda = (~solido) & (a[..., 3] > 0)
        a[borda, :3] = a[iy[borda], ix[borda], :3]
        feito.append("aureola: alfa limpo e borda com a cor de dentro")
    return a, feito


# ---- piso: Lab -> RGB para regradear a cor da textura ----
def lab_para_rgb(L):
    fy = (L[..., 0] + 16.0) / 116.0
    fx = fy + L[..., 1] / 500.0
    fz = fy - L[..., 2] / 200.0

    def finv(t):
        return np.where(t ** 3 > 0.008856, t ** 3, (t - 16.0 / 116.0) / 7.787)

    xyz = np.stack([finv(fx) * 0.95047, finv(fy), finv(fz) * 1.08883], -1)
    m = np.array([[3.2404542, -1.5371385, -0.4985314],
                  [-0.9692660, 1.8760108, 0.0415560],
                  [0.0556434, -0.2040259, 1.0572252]], np.float32)
    lin = np.clip(xyz @ m.T, 0.0, 1.0)
    c = np.where(lin <= 0.0031308, 12.92 * lin, 1.055 * np.power(lin, 1 / 2.4) - 0.055)
    return np.clip(np.round(c * 255.0), 0, 255).astype(np.uint8)


def conserta_piso(caminho, ganho_L=1.25, soma_L=2.0, croma=0.58):
    a = le(caminho)
    L = arte_qc.lab(a[..., :3].reshape(-1, 3)).reshape(a.shape[:2] + (3,))
    L[..., 0] = L[..., 0] * ganho_L + soma_L
    # o croma so desce na pedra azul: o latao (b* positivo) fica como esta. O peso e 1 com b* <= 4
    # e cai a zero em b* = 14 (variante do [2] Artista Tecnico, 30/11/2026, depois que a copia sem
    # protecao deixou o latao dos arcos cáqui).
    w = np.clip((14.0 - L[..., 2]) / 10.0, 0.0, 1.0)
    f = 1.0 - (1.0 - croma) * w
    L[..., 1] *= f
    L[..., 2] *= f
    r = a.copy()
    r[..., :3] = lab_para_rgb(L)
    return r, ["piso: L x%.2f+%.0f, croma x%.2f" % (ganho_L, soma_L, croma)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("modo", choices=["personagem", "cenario", "piso"])
    ap.add_argument("arquivos", nargs="+")
    ap.add_argument("--saida", required=True)
    args = ap.parse_args()
    fn = {"personagem": conserta_personagem, "cenario": conserta_cenario, "piso": conserta_piso}[args.modo]
    for c in args.arquivos:
        nome = os.path.basename(c)
        if "_n_" in nome or nome.endswith("_n.png"):
            print(nome, "-> mapa de normais, ignorado (nao se mexe em mapa de normais)")
            continue
        antes = arte_qc.veredito(arte_qc.mede(c))
        a, feito = fn(c)
        dest = os.path.join(args.saida, nome)
        grava(a, dest)
        depois = arte_qc.veredito(arte_qc.mede(dest))
        print(nome)
        print("   fez:", "; ".join(feito) or "nada")
        print("   antes:", "; ".join(antes) or "passa")
        print("   depois:", "; ".join(depois) or "passa")


if __name__ == "__main__":
    main()
