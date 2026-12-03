#!/usr/bin/env python3
"""pos_ambiente3d.py - da cor final e do mapa de normal em 1x a partir dos passes do ambiente3d.py.

[2] Artista Tecnico, 01/12/2026 (prova 1 do ambiente em 3D; regras em design/ambiente-3d.md):
- cor = rampa de 3 tons da paleta do nivel, por material, com borda dura (o passe de luz so escolhe o tom);
  a foto CC0 entrou so como relevo no passe de luz;
- contorno #0B0C16 de 2 px (Freestyle); nos tiles com 65% de opacidade, so nas juntas e nas vigas;
- casa a media da peca com a do arquivo 2D que ela substitui (L +-3, croma +-3, matiz +-10), mexendo so na
  luz e no croma da rampa (e no matiz dos materiais frios);
- normal: media dos vetores por pixel de 1x, renormalizada; fundo (128, 128, 255).

  python -I pos_ambiente3d.py --passes <pasta da peca> --saida <png da cor> --normal <png do normal>
         [--alvo <png 2D de hoje>] [--peca chao|parede|pilar|portao|peso|corda] [--relatorio <json>]
         [--ondula <px em 1x>] [--variacao]

Rodada 1 de ajustes (visto do [2] Diretor de Arte, 02/12): --ondula entorta as juntas das lajes (ruido periodico, emenda
nos 4 lados), --variacao poe tom e matiz por laje e sujeira de junta/manchas em 15% das lajes (chao); o mostrador_iv
recolore por raio (aros externos e engrenagem em #6B4A1E, algarismos em #8A6A2A, miolo de pedra escura); pilar e peso
com latao e tinta nos tons pedidos.
"""
import argparse
import json
import math
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi

TINTA = (11, 12, 22)

# rampa por material: (L escuro, L medio, L claro), croma, matiz  (CIELAB LCh, D65)
PALETA = {
    "vazio": ((4.0, 5.0, 6.0), 6.0, 270.0),
    "tinta": ((5.0, 5.0, 5.0), 8.0, 275.0),
    "junta": ((8.0, 10.0, 12.0), 5.0, 235.0),
    "pedra": ((15.0, 21.0, 29.0), 7.5, 232.0),
    "pedra2": ((13.0, 19.0, 26.0), 7.0, 236.0),
    "madeira": ((16.0, 24.0, 34.0), 13.0, 62.0),
    "ferro": ((17.0, 26.0, 38.0), 8.0, 240.0),
    "ferro2": ((22.0, 32.0, 46.0), 7.0, 240.0),
    "latao": ((30.0, 42.0, 56.0), 28.0, 76.0),
    "corda": ((15.0, 25.0, 37.0), 9.0, 178.0),
    "mostrador": ((36.0, 44.0, 52.0), 8.0, 80.0),
    "pedra3": ((19.0, 26.0, 34.0), 7.0, 232.0),
    "pedra4": ((14.0, 20.0, 25.0), 9.0, 205.0),
    "pedra5": ((17.0, 23.0, 31.0), 6.0, 250.0),
    "pintura": ((17.0, 26.0, 37.0), 13.0, 196.0),
    "mancha": ((22.0, 29.0, 36.0), 4.5, 215.0),
    "salitre": ((11.0, 15.0, 20.0), 6.0, 220.0),
    # ajuste da rodada 1: sujeira da laje (pedra escurecida) e miolo escuro do mostrador (sem casar com a media)
    "mancha_laje": ((12.5, 15.5, 19.0), 7.5, 232.0),
    "pedra_esc": ((10.0, 13.0, 16.0), 7.0, 236.0),
}


def hex_lch(hx):
    rgb = np.array([int(hx[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float64)
    L, A, B = srgb_to_lab(rgb)
    return float(L), float(math.hypot(A, B)), float(math.degrees(math.atan2(B, A)) % 360)


def _rampa_latao():
    """latao em tons exatos do pedido do DA: sombra #6B4A1E, luz #8A6A2A, teto #B8862F (nunca acima)."""
    l1, c1, h1 = hex_lch("#6B4A1E")
    l2, c2, h2 = hex_lch("#8A6A2A")
    l3, c3, h3 = hex_lch("#B8862F")
    return {
        # engrenagem central e aros: #6B4A1E com luz #8A6A2A
        "latao_esc": ((l1 - 4.0, l1, l2), c1, h1),
        # algarismos, moldura do IV: de #6B4A1E ate #B8862F, sem realce acima
        "latao_num": ((l1, l2, l3), c2, h2),
        # pilar: sombra #6B4A1E, meio #7E5A22, luz #B8862F
        # (hoje: marrom L 38,9 C 25 h 72; a prova 3 saiu laranja e vivo demais)
        "latao_pilar": ((l1, 39.5, 50.0), 27.0, 72.5),
    }
FRIOS = {"mancha_laje", "pedra_esc", "pedra", "pedra2", "pedra3", "pedra4", "pedra5", "junta", "ferro", "ferro2", "corda", "pintura", "mancha", "salitre"}
# materiais que guardam o proprio matiz quando a peca casa com a de hoje (corda verde-acinzentada, tinta do peso)
PROPRIO_MATIZ = {"corda", "pintura", "mancha", "salitre"}
# 4o tom: aresta virada para a luz (vinco do chanfro) sobe tanto de L acima do claro
REALCE_L = {"latao": 12.0, "ferro2": 4.0, "*": 8.0, "latao_esc": 0.0, "latao_num": 0.0, "latao_pilar": 0.0}
# materiais com tom exato: nao entram no casamento de luz/croma com o arquivo 2D de hoje
# pecas que casam so a pedra (familia fria) com o 2D, sem puxar a media geral (o latao tem tom exato)
SEM_FASE_GLOBAL = {"mostrador_iv"}
FIXAS = {"pedra_esc", "latao_esc", "latao_num", "latao_pilar"}
SEM_REALCE = {"vazio", "tinta", "junta", "mostrador"}
# codigos que o pos acrescenta (mascaras): nao vem do render
CODIGO_MASCARA = {"mancha": 30, "salitre": 31, "pintura": 32, "mancha_laje": 33, "pedra_esc": 34, "latao_esc": 35,
                  "latao_num": 36, "latao_pilar": 37}

# limiar do tom: ("abs", [escuro<a, claro>b]) na luz 0..1, ou ("quantil", [qa, qb]) por material na peca
LIMIAR = {
    "chao": {"*": ("abs", [0.645, 0.765]), "latao": ("abs", [0.58, 0.76]), "junta": ("abs", [0.0, 2.0])},
    "chao_b": {"*": ("abs", [0.645, 0.765]), "junta": ("abs", [0.0, 2.0])},
    "chao_c": {"*": ("abs", [0.645, 0.765]), "latao": ("abs", [0.58, 0.76]), "junta": ("abs", [0.0, 2.0])},
    "mostrador_iv": {"*": ("abs", [0.645, 0.765]), "latao": ("abs", [0.56, 0.75]), "ferro2": ("abs", [0.58, 0.76]),
                     "junta": ("abs", [0.0, 2.0])},
    "parede": {"*": ("quantil", [20, 78]), "madeira": ("quantil", [15, 85]), "ferro": ("abs", [0.40, 0.66]),
               "ferro2": ("abs", [0.40, 0.66]), "junta": ("abs", [0.0, 2.0])},
    "pilar": {"*": ("abs", [0.33, 0.70])},
    "peso": {"*": ("abs", [0.33, 0.70])},
    "corda": {"*": ("abs", [0.30, 0.66]), "corda": ("quantil", [30, 84])},
    "portao": {"*": ("abs", [0.35, 0.72])},
}
# o portao troca o ouro pelo latao #B8862F (pedido do Diretor de Arte): nao casa com a media do portao de hoje
PALETA_PECA = {
    "portao": {"latao": ((36.0, 47.0, 58.0), 36.0, 76.0), "pedra": ((13.0, 20.0, 28.0), 24.0, 282.0),
               "pedra2": ((11.0, 17.0, 24.0), 22.0, 284.0)},
    # no mostrador_iv o latao acompanha o medalhao do nivel 1 (frio/envelhecido, sem estourar)
    "mostrador_iv": {"latao": ((32.0, 43.0, 54.0), 26.0, 76.0)},
    # ajuste do DA: peso 3D tinha o azul baixo (+5 no canal azul, mais saturacao e valor); pilar com latao mais escuro
    "peso": {"pintura": "FIXA:#1C4351:3.0:2.5"},
}
# materiais de tom exato so nesta peca ("pintura" do peso: corpo azul de hoje, sem casar com a media)
FIXAS_PECA = {"peso": {"pintura"}}
# no pilar o codigo "latao" usa a rampa latao_pilar (tons exatos, sem casar com o 2D)
RENOMEIA_PECA = {"pilar": {"latao": "latao_pilar"}}
CASA = {"chao": True, "chao_b": True, "chao_c": True, "mostrador_iv": True, "parede": True, "pilar": True, "peso": True,
        "corda": True, "portao": False}


# ---------------------------------------------------------------- cor
def lab_to_srgb(L, a, b):
    fy = (L + 16) / 116
    fx = fy + a / 500
    fz = fy - b / 200

    def finv(t):
        return np.where(t ** 3 > 0.008856, t ** 3, (t - 16 / 116) / 7.787)
    X, Y, Z = finv(fx) * 0.95047, finv(fy), finv(fz) * 1.08883
    M = np.array([[3.2406, -1.5372, -0.4986], [-0.9689, 1.8758, 0.0415], [0.0557, -0.2040, 1.0570]])
    rgb = np.stack([X, Y, Z], -1) @ M.T
    rgb = np.clip(rgb, 0, 1)
    rgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * rgb ** (1 / 2.4) - 0.055)
    return np.clip(rgb * 255 + 0.5, 0, 255)


def srgb_to_lab(rgb):
    c = rgb / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ M.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return 116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])


def tom(L, C, h):
    ang = np.radians(np.asarray(h, dtype=np.float64))
    return lab_to_srgb(np.asarray(L, dtype=np.float64), C * np.cos(ang), C * np.sin(ang))


def media(img_rgba):
    a = np.asarray(img_rgba).reshape(-1, 4).astype(np.float64)
    m = a[:, 3] > 200
    L, A, B = srgb_to_lab(a[m, :3])
    am, bm = A.mean(), B.mean()
    return {"L": round(float(L.mean()), 2), "C": round(math.hypot(am, bm), 2),
            "h": round(math.degrees(math.atan2(bm, am)) % 360, 1)}


# ---------------------------------------------------------------- montagem
def carregar(pasta):
    info = json.load(open(os.path.join(pasta, "info.json"), encoding="utf-8"))
    luz = np.asarray(Image.open(os.path.join(pasta, "luz.png")).convert("RGBA")).astype(np.float64)
    tipo = np.asarray(Image.open(os.path.join(pasta, "tipo.png")).convert("RGBA")).astype(np.float64)
    nor = np.asarray(Image.open(os.path.join(pasta, "normal.png")).convert("RGBA")).astype(np.float64)
    lin = np.asarray(Image.open(os.path.join(pasta, "linhas.png")).convert("RGBA")).astype(np.float64)
    nomes = {v: k for k, v in info["tipos"].items()}
    cod = np.round(tipo[..., 0] / 255.0 * 16).astype(int)
    cod[tipo[..., 3] < 128] = 0
    return info, luz, cod, nomes, nor, lin


def niveis(luz, cod, nomes, peca):
    """0/1/2 por pixel (escuro, medio, claro)."""
    lum = Image.fromarray(np.clip(luz[..., 0], 0, 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(9 if peca.startswith("chao") else 5))
    l = np.asarray(lum).astype(np.float64) / 255.0
    nv = np.ones(cod.shape, int)
    regras = LIMIAR[peca]
    for c, nome in nomes.items():
        m = cod == c
        if not m.any():
            continue
        modo, (a, b) = regras.get(nome, regras["*"])
        if modo == "quantil":
            a, b = np.percentile(l[m], [a, b])
        sub = np.ones(m.sum(), int)
        sub[l[m] < a] = 0
        sub[l[m] > b] = 2
        nv[m] = sub
    return nv


def pintar(cod, nv, nomes, paleta, dL, fam, var=None):
    """fam: {"frio"|"quente": (fator de croma, matiz alvo ou None)}. var: (dL por pixel, dh por pixel) so nos frios."""
    out = np.zeros(cod.shape + (3,))
    for c, nome in nomes.items():
        m = cod == c
        if not m.any() or nome not in paleta:
            continue
        Ls, C, h = paleta[nome]
        Ls = tuple(Ls) + (Ls[2] + REALCE_L.get(nome, REALCE_L["*"]),)
        if nome in FIXAS:
            pass
        elif nome not in ("vazio", "tinta"):
            Ls = tuple(x + dL for x in Ls)
            f = "frio" if nome in FRIOS else "quente"
            k, halvo, dLf = fam.get(f, (1.0, None, 0.0))
            Ls = tuple(x + dLf for x in Ls)
            C = C * k
            if halvo is not None and nome not in PROPRIO_MATIZ:
                h = halvo
        usa_var = var is not None and nome in FRIOS and nome not in FIXAS and nome not in ("junta", "vazio", "tinta")
        for k in range(4):
            mk = m & (nv == k)
            if mk.any():
                if usa_var:
                    out[mk] = tom(Ls[k] + var[0][mk], C * (1.1 if k == 3 else 1.0), h + var[1][mk])
                else:
                    out[mk] = tom(Ls[k], C * (1.1 if k == 3 else 1.0) if nome not in FIXAS else C, h)
    return out


def ruido(forma, escala, semente):
    """Ruido periodico (emenda nos 4 lados): branco filtrado por gaussiana na frequencia; 0..1."""
    rng = np.random.default_rng(semente)
    h, w = forma
    f = np.fft.fft2(rng.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    g = np.exp(-(fx ** 2 + fy ** 2) * (escala ** 2) * 2 * math.pi ** 2)
    r = np.real(np.fft.ifft2(f * g))
    r -= r.min()
    return r / max(r.max(), 1e-9)


def realce(nv, nor, cod, nomes):
    """Aresta com luz: pixel claro onde a normal muda depressa (chanfro, rebite, borda de cinta)."""
    v = nor[..., :3] / 255.0 * 2 - 1
    g = np.zeros(nv.shape)
    for ax in (0, 1):
        d = np.abs(np.diff(v, axis=ax)).sum(-1)
        if ax == 0:
            g[1:, :] = np.maximum(g[1:, :], d)
        else:
            g[:, 1:] = np.maximum(g[:, 1:], d)
    borda = g > 0.22
    pode = ~np.isin(cod, [c for c, n in nomes.items() if n in SEM_REALCE] + [0])
    out = nv.copy()
    out[borda & (nv == 2) & pode] = 3
    return out


def mascaras(peca, cod, nomes, nv):
    """Manchas de umidade na pedra da parede; tinta azul-esverdeada com lascas no corpo do peso."""
    inv = {n: c for c, n in nomes.items()}
    h, w = cod.shape
    if peca == "parede":
        pedra = np.isin(cod, [inv[n] for n in ("pedra", "pedra2", "junta") if n in inv])
        n = ruido((h, w), 0.016 * w, 41) * 0.7 + ruido((h, w), 0.005 * w, 42) * 0.3
        y = np.linspace(0, 1, h)[:, None]
        peso = 0.55 + 0.45 * np.clip((y - 0.35) / 0.65, 0, 1)
        campo = n * peso
        lim = np.percentile(campo[pedra], 93)
        mancha = pedra & (campo > lim)
        borda = pedra & (campo > lim - 0.02) & ~mancha
        for nome, msk in (("mancha", mancha), ("salitre", borda)):
            cod[msk] = CODIGO_MASCARA[nome]
            nomes[CODIGO_MASCARA[nome]] = nome
            nv[msk & (nv == 3)] = 2
    if peca == "peso" and "ferro" in inv:
        corpo = cod == inv["ferro"]
        n = ruido((h, w), 0.018 * w, 7) * 0.7 + ruido((h, w), 0.006 * w, 8) * 0.3
        lasca = n > np.percentile(n[corpo], 80) if corpo.any() else np.zeros_like(corpo)
        tinta = corpo & ~lasca
        cod[tinta] = CODIGO_MASCARA["pintura"]
        nomes[CODIGO_MASCARA["pintura"]] = "pintura"
    return cod, nomes, nv


def familia_2d(img):
    """Croma medio e matiz mediano dos pixels frios (matiz 150-310) e quentes (25-115) da peca 2D."""
    a = np.asarray(img).reshape(-1, 4).astype(np.float64)
    a = a[a[:, 3] > 200]
    L, A, B = srgb_to_lab(a[:, :3])
    C = np.hypot(A, B)
    h = np.degrees(np.arctan2(B, A)) % 360
    out = {}
    for f, (h0, h1) in (("frio", (150, 310)), ("quente", (25, 115))):
        m = (h >= h0) & (h <= h1) & (C > 2.0)
        if m.mean() > 0.03:
            out[f] = {"L": float(L[m].mean()), "C": float(C[m].mean()), "h": float(np.median(h[m])),
                      "fracao": float(m.mean())}
    return out


def familia_render(rgb, cod, nomes):
    out = {}
    for f in ("frio", "quente"):
        cods = [c for c, n in nomes.items() if (n in FRIOS) == (f == "frio") and n not in ("vazio", "tinta")
                and n not in FIXAS]
        m = np.isin(cod, cods)
        if m.mean() < 0.01:
            continue
        L, A, B = srgb_to_lab(rgb[m])
        out[f] = {"L": float(L.mean()), "C": float(np.hypot(A, B).mean())}
    return out


def reduzir_cor(rgb, alfa, tam):
    pre = np.dstack([rgb * alfa[..., None] / 255.0, alfa]).astype(np.float32)
    chans = [Image.fromarray(pre[..., i], "F").resize(tam, Image.LANCZOS) for i in range(4)]
    p = np.dstack([np.asarray(c) for c in chans])
    a = np.clip(p[..., 3], 0, 255)
    rgb1 = np.where(a[..., None] > 0.5, p[..., :3] * 255.0 / np.maximum(a[..., None], 1e-3), 0)
    # nada de preto puro (regra do DA): o mais escuro e a tinta #0B0C16
    preto = (a > 0.5) & (np.clip(rgb1, 0, 255).round().max(-1) < 8)
    rgb1[preto] = TINTA
    return Image.fromarray(np.dstack([np.clip(rgb1, 0, 255), a]).round().astype(np.uint8), "RGBA")


def reduzir_normal(nor, alfa, tam):
    v = nor[..., :3] / 255.0 * 2 - 1
    w = (alfa / 255.0).astype(np.float32)
    chans = [Image.fromarray((v[..., i] * w).astype(np.float32), "F").resize(tam, Image.BOX) for i in range(3)]
    ww = np.asarray(Image.fromarray(w, "F").resize(tam, Image.BOX))
    vv = np.dstack([np.asarray(c) for c in chans])
    n = np.linalg.norm(vv, axis=-1, keepdims=True)
    vv = np.where(n > 1e-4, vv / np.maximum(n, 1e-6), np.array([0, 0, 1.0]))
    fundo = ww < 0.02
    vv[fundo] = (0, 0, 1.0)
    rgb = np.clip((vv * 0.5 + 0.5) * 255 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(rgb, "RGB")


# ---------------------------------------------------------------- ajustes da rodada 1 (visto do DA, 02/12)
def ondular(arrs, amp_px, sigma_px, semente):
    """Entorta as juntas: deslocamento suave e periodico (emenda nos 4 lados) de ate amp_px; cod/tipo no vizinho mais
    proximo (ordem 0), o resto bilinear. arrs: lista de (array, ordem)."""
    h, w = arrs[0][0].shape[:2]
    dx = (ruido((h, w), sigma_px, semente) - 0.5) * 2.0 * amp_px
    dy = (ruido((h, w), sigma_px, semente + 1) - 0.5) * 2.0 * amp_px
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float64)
    co = [yy + dy, xx + dx]
    out = []
    for a, ordem in arrs:
        if a.ndim == 2:
            out.append(ndi.map_coordinates(a, co, order=ordem, mode="grid-wrap"))
        else:
            out.append(np.stack([ndi.map_coordinates(a[..., i], co, order=ordem, mode="grid-wrap")
                                 for i in range(a.shape[-1])], -1))
    return out


def lajes_ids(cod, nomes):
    """Numero de laje por pixel (0 = junta/vazio/latao), unindo as pecas que cruzam a emenda do tile."""
    inv = {n: c for c, n in nomes.items()}
    fora = [inv[n] for n in ("junta", "vazio", "latao", "tinta") if n in inv] + [0]
    mask = ~np.isin(cod, fora)
    h, w = mask.shape
    lab3, n3 = ndi.label(np.tile(mask, (3, 3)))
    mid = lab3[h:2 * h, w:2 * w]
    pai = np.arange(n3 + 1)

    def raiz(a):
        while pai[a] != a:
            pai[a] = pai[pai[a]]
            a = pai[a]
        return a
    for dy in (0, 1, 2):
        for dx in (0, 1, 2):
            if dy == 1 and dx == 1:
                continue
            viz = lab3[dy * h:(dy + 1) * h, dx * w:(dx + 1) * w]
            par = np.unique(np.stack([mid.ravel(), viz.ravel()], 1), axis=0)
            for a, b in par:
                if a and b:
                    ra, rb = raiz(int(a)), raiz(int(b))
                    if ra != rb:
                        pai[max(ra, rb)] = min(ra, rb)
    raizes = np.array([raiz(i) for i in range(n3 + 1)])
    ids = raizes[mid]
    ids[~mask] = 0
    return ids, mask


def variacao_chao(cod, nomes, nv, escala, semente=77, frac_suja=0.15):
    """Tom (+-2 L) e matiz (+-2,5 graus) por laje; sujeira de junta e manchas escuras em frac_suja das lajes."""
    ids, mask = lajes_ids(cod, nomes)
    h, w = cod.shape
    rng = np.random.default_rng(semente)
    uniq, cont = np.unique(ids[ids > 0], return_counts=True)
    n = int(ids.max()) + 1
    jL = np.zeros(n)
    jh = np.zeros(n)
    jL[uniq] = rng.uniform(-2.0, 2.0, len(uniq))
    jh[uniq] = rng.uniform(-2.5, 2.5, len(uniq))
    var = (jL[ids], jh[ids])
    # sujas: so lajes de tamanho decente (>= 0,45 U x 0,45 U), exatamente round(frac * n) lajes
    min_px = (0.45 * 64 * escala) ** 2
    cand = uniq[cont >= min_px]
    k = int(round(frac_suja * len(cand)))
    suj = rng.permutation(cand)[:k]
    sujo = np.isin(ids, suj)
    campo2 = ruido((h, w), 0.006 * w, semente + 6)
    campo = 0.68 * ruido((h, w), 0.016 * w, semente + 5) + 0.32 * campo2
    mancha = np.zeros((h, w), bool)
    for lid in suj:
        m = ids == lid
        lim = np.percentile(campo[m], 60)
        mancha |= m & (campo > lim)
    dist = ndi.distance_transform_edt(mask)
    junta = sujo & (dist <= 4.5 * escala) & (campo2 > 0.42)
    suja = (mancha | junta) & mask
    inv = {nm: c for c, nm in nomes.items()}
    pedras = [c for nm, c in inv.items() if nm.startswith("pedra")]
    suja &= np.isin(cod, pedras)
    cod = cod.copy()
    cod[suja] = CODIGO_MASCARA["mancha_laje"]
    nomes[CODIGO_MASCARA["mancha_laje"]] = "mancha_laje"
    info = {"lajes": int(len(uniq)), "lajes_sujas": int(len(suj)), "px_sujos_pct": round(100.0 * float(suja.mean()), 2)}
    return cod, var, info


def recolorir_mostrador(cod, nomes, escala, dial_esc):
    """Por raio: aros externos, aro do meio e engrenagem central em latao escuro; algarismos e moldura do IV em
    latao #8A6A2A; miolo (r <= 6,15 U antes da reducao) em pedra escura. Distancias em U do modelo sem escala."""
    h, w = cod.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float64)
    dx = xx + 0.5 - w / 2.0
    dy = yy + 0.5 - h / 2.0
    r_u = np.hypot(dx, dy) / (64.0 * escala * dial_esc)
    ang = np.degrees(np.arctan2(dx, -dy)) % 360.0
    iv = (ang >= 105.0) & (ang <= 135.0)
    inv = {nm: c for c, nm in nomes.items()}
    lat = cod == inv["latao"]
    ext = lat & ((r_u >= 13.8) | ((r_u >= 13.45) & ~iv))
    mid = lat & (r_u >= 9.8) & (r_u <= 10.42)
    eng = lat & (r_u <= 4.40)
    esc = ext | mid | eng
    num = lat & ~esc
    pedras = [c for nm, c in inv.items() if nm.startswith("pedra")]
    miolo = np.isin(cod, pedras) & (r_u <= 6.15)
    cod = cod.copy()
    cod[esc] = CODIGO_MASCARA["latao_esc"]
    cod[num] = CODIGO_MASCARA["latao_num"]
    cod[miolo] = CODIGO_MASCARA["pedra_esc"]
    for nm in ("latao_esc", "latao_num", "pedra_esc"):
        nomes[CODIGO_MASCARA[nm]] = nm
    return cod


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--passes", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--normal", required=True)
    ap.add_argument("--alvo")
    ap.add_argument("--peca")
    ap.add_argument("--relatorio")
    ap.add_argument("--ondula", type=float, default=0.0, help="amplitude das juntas em px de 1x (2 a 3)")
    ap.add_argument("--variacao", action="store_true", help="tom/matiz por laje e sujeira (chao)")
    ap.add_argument("--alvo-dl", type=float, default=0.0, help="soma ao L alvo dos frios (a silhueta 3D tem mais contorno)")
    a = ap.parse_args()
    info, luz, cod, nomes, nor, lin = carregar(a.passes)
    peca = a.peca or info["peca"]
    esc_render = float(info.get("escala", 1.0))
    extra = {}
    if a.ondula > 0:
        luz, nor, lin, codf = ondular([(luz, 1), (nor, 1), (lin, 1), (cod.astype(np.float64), 0)],
                                      a.ondula * esc_render, 0.012 * cod.shape[1], 91)
        cod = np.rint(codf).astype(int)
        extra["ondula_px_1x"] = a.ondula
    for velho, novo in RENOMEIA_PECA.get(peca, {}).items():
        for c, nm in list(nomes.items()):
            if nm == velho:
                nomes[c] = novo
    tam = tuple(info["tam"])
    paleta = dict(PALETA)
    paleta.update(_rampa_latao())
    for nm, v in PALETA_PECA.get(peca, {}).items():
        if isinstance(v, str) and v.startswith("FIXA:"):
            _, hx, dn, up = v.split(":")
            l0, c0, h0 = hex_lch(hx)
            v = ((l0 - float(dn), l0, l0 + float(up)), c0, h0)
        paleta[nm] = v
    FIXAS.update(FIXAS_PECA.get(peca, set()))
    alfa = luz[..., 3] if (info["tipo"] == "iso" or peca in ("portao", "mostrador_iv")) else np.full(cod.shape, 255.0)
    nv = niveis(luz, cod, nomes, peca)
    nv = realce(nv, nor, cod, nomes)
    cod, nomes, nv = mascaras(peca, cod, nomes, nv)
    var = None
    if a.variacao and peca.startswith("chao"):
        cod, var, vinfo = variacao_chao(cod, nomes, nv, esc_render)
        extra["variacao"] = vinfo
    if peca == "mostrador_iv":
        cod = recolorir_mostrador(cod, nomes, esc_render, float(info.get("dial_escala", 1.0)))
    linha_a = lin[..., 3] / 255.0 * float(info.get("linhas_alfa", 1.0))
    alvo = None
    if a.alvo:
        alvo = media(Image.open(a.alvo).convert("RGBA"))
    fam2d = familia_2d(Image.open(a.alvo).convert("RGBA")) if a.alvo else {}
    if a.alvo_dl and "frio" in fam2d:
        fam2d["frio"]["L"] += a.alvo_dl
        extra["alvo_dl"] = a.alvo_dl
    casa = alvo is not None and CASA.get(peca, True)
    fam = {f: (1.0, v["h"], 0.0) for f, v in fam2d.items()} if casa else {}
    dL = 0.0
    hist = []
    fase_global = False
    for it in range(10):
        base = pintar(cod, nv, nomes, paleta, dL, fam, var)
        rgb = base * (1 - linha_a[..., None]) + np.array(TINTA) * linha_a[..., None]
        al = np.maximum(alfa, lin[..., 3] * (1.0 if (info["tipo"] == "iso" or peca == "mostrador_iv") else 0.0))
        cor = reduzir_cor(rgb, al, tam)
        med = media(cor)
        fr = familia_render(base, cod, nomes)
        hist.append({"dL": round(dL, 2), "familias": {f: [round(v[0], 3), None if v[1] is None else round(v[1], 1),
                                                           round(v[2], 2)] for f, v in fam.items()},
                     "render_familias": {f: {k: round(x, 2) for k, x in v.items()} for f, v in fr.items()}, **med})
        if not casa:
            break
        if fase_global:
            eL = alvo["L"] - med["L"]
            if abs(eL) < 0.8:
                break
            fam = {f: (v[0], v[1], v[2] + eL) for f, v in fam.items()} if fam else fam
            dL += 0.0 if fam else eL
            continue
        ok = True
        for f, v in fam2d.items():
            if f in fr:
                k = fam[f][0] * max(0.4, min(2.5, v["C"] / max(fr[f]["C"], 0.5)))
                dLf = fam[f][2] + (v["L"] - fr[f]["L"])
                ok = ok and abs(v["C"] - fr[f]["C"]) < 0.8 and abs(v["L"] - fr[f]["L"]) < 0.8
                fam[f] = (k, v["h"], dLf)
        if ok:
            if peca in SEM_FASE_GLOBAL:
                break
            fase_global = True
    os.makedirs(os.path.dirname(os.path.abspath(a.saida)), exist_ok=True)
    cor.save(a.saida, optimize=True)
    reduzir_normal(nor, alfa, tam).save(a.normal, optimize=True)
    frac = {nomes[c]: round(float((cod == c).mean()), 4) for c in np.unique(cod) if c in nomes}
    tons = {nomes[c]: [round(float(((cod == c) & (nv == k)).sum() / max((cod == c).sum(), 1)), 3) for k in range(4)]
            for c in np.unique(cod) if c in nomes}
    rel = {"peca": peca, "tam": tam, "alvo_2d": alvo, "familias_2d": fam2d, "final": med, "casamento": hist, "fracao_material": frac,
           "fracao_tons": tons, "saida": a.saida, "normal": a.normal, **extra}
    print(json.dumps(rel, ensure_ascii=False))
    if a.relatorio:
        json.dump(rel, open(a.relatorio, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
