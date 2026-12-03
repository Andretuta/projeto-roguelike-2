# -*- coding: utf-8 -*-
"""Controle de qualidade de arte da Torre das Horas.

Mede cada PNG contra as regras de design/direcao-de-arte.md e aponta o que
foge. Nao abre janela, nao altera nenhum arquivo de arte.

Uso:
    python -I tools/arte_qc.py                       (confere assets/art do jogo)
    python -I tools/arte_qc.py caminho/da/imagem.png (confere um arquivo novo)
    python -I tools/arte_qc.py --saida production/qa/arte-qc

O que mede (criado em 30/11/2026 pelo chefe, a partir das criticas a
"arte de IA sem controle de qualidade"):
    nome e tamanho ......... o tamanho no nome bate com o arquivo
    margem ................. 2 px transparentes em volta de cada quadro
    contorno ............... grossura, se fecha a figura, cor da tinta
    preto puro ............. a tinta do jogo e #0B0C16, nunca #000000
    aureola ................ borda clara meio transparente em volta da figura
    cores .................. quantas cores fazem 95% da figura
    degrade ................ quanto da figura e degrade suave (o estilo pede borda dura)
    tom ..................... desvio para o amarelo (vicio de imagem de IA)
    nitidez ................ imagem borrada por ampliacao
    vermelho e ciano ....... proibidos no cenario (sao perigo e tempo)
"""
import argparse
import json
import os
import re
import sys

import numpy as np
from PIL import Image

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TINTA = (0x0B, 0x0C, 0x16)
PERIGO = (0xE5, 0x38, 0x3B)
TEMPO = (0x3F, 0xE0, 0xE8)


def lab(rgb):
    c = rgb.astype(np.float32) / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.array(
        [[0.4124564, 0.3575761, 0.1804375],
         [0.2126729, 0.7151522, 0.0721750],
         [0.0193339, 0.1191920, 0.9503041]], dtype=np.float32)
    xyz = lin @ m.T
    xyz = xyz / np.array([0.95047, 1.0, 1.08883], dtype=np.float32)
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16.0 / 116.0)
    return np.stack(
        [116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def lab1(cor):
    return lab(np.array([[cor]], dtype=np.uint8))[0, 0]


def erode(m):
    p = np.pad(m, 1, constant_values=False)
    return m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]


def grupo_de(nome):
    if nome.startswith("char_heroi"):
        return "heroi"
    if nome.startswith("char_cordacurta"):
        return "corda-curta"
    if nome.startswith("char_atirador"):
        return "atirador"
    if nome.startswith("char_"):
        return "personagem"
    if nome.startswith("vfx_"):
        return "efeito"
    if nome.startswith("ui_carta_arte_"):
        return "carta-arte"
    if nome.startswith("ui_"):
        return "interface"
    if "_tile_" in nome:
        return "cenario: textura que repete"
    if "_decal_" in nome:
        return "cenario: decalque"
    if nome.startswith("env_"):
        return "cenario: peca"
    return "outro"


def confere_nome(nome, w, h):
    erros = []
    if not re.fullmatch(r"[a-z0-9_]+\.png", nome):
        erros.append("nome fora do padrao (so minusculas, numeros e _)")
    quadro = None
    if re.search(r"_atlas_unico(?:_n)?\.png$", nome):
        # Atlas recortado do jogo (schema trimmed_atlas_v1, o do heroi desde 01/12/2026): uma imagem
        # com todos os quadros recortados, sem tamanho de quadro no nome. A margem por quadro nao se
        # mede aqui (quem confere os retangulos e o teste tests/unit/test_actor_sprite_atlas.gd).
        return erros, quadro
    m = re.search(r"_(\d+)x(\d+)(?:_ph)?\.png$", nome)
    if m:
        qw, qh = int(m.group(1)), int(m.group(2))
        if (w, h) != (qw, qh) and not (w % qw == 0 and h % qh == 0):
            erros.append("tamanho no nome %dx%d, arquivo %dx%d" % (qw, qh, w, h))
        quadro = (qw, qh)
    else:
        m = re.search(r"_(\d+)(?:_ph)?\.png$", nome)
        if m:
            q = int(m.group(1))
            if w % q or h % q:
                erros.append("quadro %d no nome, arquivo %dx%d" % (q, w, h))
            quadro = (q, q)
        else:
            erros.append("nome sem tamanho")
    return erros, quadro


def e_mapa_de_normais(nome):
    return "_n_" in nome or nome.endswith("_n.png")


def mede_normais(caminho):
    """Mapa de normais nao e cor: confere tamanho, fundo reto e comprimento do vetor.

    Achado do [2] Artista Tecnico em 30/11/2026: a regua de cor reprovava os mapas
    por "ciano" e por margem, e isso e dado de direcao, nao pintura.
    """
    nome = os.path.basename(caminho)
    a = np.asarray(Image.open(caminho).convert("RGBA"))
    h, w = a.shape[:2]
    r = {"arquivo": nome, "grupo": "mapa de normais", "largura": w, "altura": h, "erros_nome": []}
    erros, _ = confere_nome(nome, w, h)
    r["erros_nome"] = erros
    par = os.path.join(os.path.dirname(caminho), re.sub(r"_n(_|\.png$)", r"\1", nome, count=1))
    visivel = a[..., 3] > 8
    if os.path.exists(par) and par != caminho:
        cor = np.asarray(Image.open(par).convert("RGBA"))
        meia = cor.shape[0] == 2 * h and cor.shape[1] == 2 * w
        alfa_cor = cor[..., 3]
        if meia:
            # Relevo em METADE da largura e da altura da cor (o atlas do heroi, 01/12/2026): o shader
            # le a mesma UV normalizada, entao casa pixel a pixel. Para medir o fundo reto, cada texel
            # do relevo vale um bloco 2x2 da cor: so e "fundo" se o bloco inteiro e transparente.
            r["relevo_meia_resolucao"] = True
            alfa_cor = alfa_cor.reshape(h, 2, w, 2).max(axis=(1, 3))
        if not meia and cor.shape[:2] != (h, w):
            r["erros_nome"].append("tamanho diferente da arte %s (%dx%d contra %dx%d; so vale igual ou metade)" % (
                os.path.basename(par), w, h, cor.shape[1], cor.shape[0]))
        else:
            fora = (alfa_cor <= 8) & (a[..., 3] >= 250)
            if fora.sum() > 20:
                d = np.abs(a[..., :3][fora].astype(np.int32) - np.array([128, 128, 255])).max(1)
                r["fundo_reto_pct"] = round(100 * float((d <= 6).sum()) / float(fora.sum()), 1)
    else:
        r["erros_nome"].append("nao achei a arte de cor deste mapa")
    if visivel.sum() > 20:
        v = a[..., :3][visivel].astype(np.float32) / 127.5 - 1.0
        comp = np.sqrt((v * v).sum(1))
        r["vetor_ok_pct"] = round(100 * float(((comp > 0.85) & (comp < 1.15)).sum()) / len(comp), 1)
    return r


def mede(caminho):
    nome = os.path.basename(caminho)
    if e_mapa_de_normais(nome):
        return mede_normais(caminho)
    im = Image.open(caminho)
    modo = im.mode
    im = im.convert("RGBA")
    a = np.asarray(im)
    h, w = a.shape[:2]
    rgb = a[..., :3]
    alfa = a[..., 3]
    r = {"arquivo": nome, "grupo": grupo_de(nome), "largura": w, "altura": h, "modo": modo}
    erros, quadro = confere_nome(nome, w, h)
    r["erros_nome"] = erros

    cheio = alfa >= 250
    visivel = alfa > 8
    n_cheio = int(cheio.sum())
    r["tem_transparencia"] = bool((alfa < 250).any())
    if n_cheio < min(50, 0.05 * w * h):
        r["vazio"] = True
        return r
    L = lab(rgb)
    lum = L[..., 0]

    # margem de cada quadro (so tiras de personagem e efeito)
    if quadro and r["grupo"] in ("heroi", "corda-curta", "atirador", "personagem", "efeito"):
        qw, qh = quadro
        menor = 999
        for y0 in range(0, h, qh):
            for x0 in range(0, w, qw):
                v = visivel[y0:y0 + qh, x0:x0 + qw]
                if not v.any():
                    continue
                ys, xs = np.where(v)
                menor = min(menor, int(xs.min()), int(ys.min()), qw - 1 - int(xs.max()), qh - 1 - int(ys.max()))
        r["margem_px"] = menor
        r["quadros"] = (w // qw) * (h // qh)

    # contorno: aneis de fora para dentro
    if r["tem_transparencia"]:
        solido = alfa >= 128
        escuro = lum < 25
        aneis = []
        atual = solido
        for _ in range(10):
            prox = erode(atual)
            anel = atual & ~prox
            n = int(anel.sum())
            aneis.append(float((escuro & anel).sum()) / n if n else 0.0)
            atual = prox
        grossura = 0
        for f in aneis:
            if f >= 0.5:
                grossura += 1
            else:
                break
        r["contorno_px"] = grossura
        r["contorno_fecha_pct"] = round(100 * aneis[0], 1)

        # aureola: borda meio transparente mais clara que a beira da figura
        meia = (alfa > 8) & (alfa < 250)
        beira = cheio & ~erode(cheio)
        if meia.sum() > 20 and beira.sum() > 20:
            r["borda_meia_pct"] = round(100 * float(meia.sum()) / float(visivel.sum()), 2)
            r["aureola_delta_L"] = round(float(lum[meia].mean() - lum[beira].mean()), 1)
            r["borda_clara_pct"] = round(100 * float((lum[meia] > 70).sum()) / float(meia.sum()), 1)

    # tinta
    tinta = cheio & (lum < 15)
    if tinta.sum() > 30:
        px = rgb[tinta].astype(np.float32)
        r["tinta_pct"] = round(100 * float(tinta.sum()) / n_cheio, 1)
        r["tinta_rgb_media"] = [round(float(v), 1) for v in px.mean(0)]
        r["tinta_preto_puro_pct"] = round(100 * float((px.max(1) <= 6).sum()) / len(px), 1)
        r["tinta_azul_menos_vermelho"] = round(float(px[:, 2].mean() - px[:, 0].mean()), 1)

    # cores
    op = rgb[cheio]
    q = (op >> 4).astype(np.int32)
    chave = (q[:, 0] << 8) | (q[:, 1] << 4) | q[:, 2]
    cont = np.sort(np.bincount(chave, minlength=4096))[::-1]
    acum = np.cumsum(cont) / float(cont.sum())
    r["cores_95"] = int(np.searchsorted(acum, 0.95) + 1)
    exatas = np.unique(op.reshape(-1, 3), axis=0)
    r["cores_exatas"] = int(len(exatas))

    # degrade e nitidez, no miolo
    miolo = erode(erode(cheio))
    if miolo.sum() > 200:
        d = np.abs(lum[:, 1:] - lum[:, :-1])
        par = miolo[:, 1:] & miolo[:, :-1]
        dv = d[par]
        r["chapado_pct"] = round(100 * float((dv < 0.4).sum()) / len(dv), 1)
        r["degrade_pct"] = round(100 * float(((dv >= 0.4) & (dv < 3)).sum()) / len(dv), 1)
        r["borda_dura_pct"] = round(100 * float((dv >= 3).sum()) / len(dv), 1)
        lp = np.zeros_like(lum)
        lp[1:-1, 1:-1] = (lum[:-2, 1:-1] + lum[2:, 1:-1] + lum[1:-1, :-2] + lum[1:-1, 2:] - 4 * lum[1:-1, 1:-1])
        r["nitidez"] = round(float(lp[erode(miolo)].var()) if erode(miolo).sum() > 50 else 0.0, 1)

    # tom
    Lo = L[cheio]
    r["L_medio"] = round(float(Lo[:, 0].mean()), 1)
    r["a_medio"] = round(float(Lo[:, 1].mean()), 1)
    r["b_medio"] = round(float(Lo[:, 2].mean()), 1)
    claro = Lo[:, 0] > 75
    if claro.sum() > 50:
        r["claros_pct"] = round(100 * float(claro.sum()) / len(Lo), 1)
        r["claros_a"] = round(float(Lo[claro, 1].mean()), 1)
        r["claros_b"] = round(float(Lo[claro, 2].mean()), 1)

    # vermelho de perigo e ciano de tempo
    for chave_cor, cor in (("vermelho_perigo_pct", PERIGO), ("ciano_tempo_pct", TEMPO)):
        alvo = lab1(cor)
        dist = np.sqrt(((Lo - alvo) ** 2).sum(1))
        r[chave_cor] = round(100 * float((dist < 22).sum()) / len(Lo), 2)
    if r["grupo"] == "carta-arte":
        mede_carta_arte(r, nome, rgb, cheio, Lo, lum)
    return r


NAIPES = {"pressa": (0xFF, 0x9F, 0x1C), "pausa": (0x3F, 0xE0, 0xE8), "eco": (0x9B, 0x6B, 0xFF), "ferrugem": (0x5F, 0xBF, 0x7A)}
OURO = (0xF2, 0xC9, 0x4C)
COMBOS = {"estilhaco": ("pausa", "ferrugem"), "tempo_guardado": ("pausa", "eco"), "pos_imagem": ("pressa", "eco"), "friccao": ("pressa", "ferrugem")}


def mede_carta_arte(r, nome, rgb, cheio, Lo, lum):
    """Ilustracao de carta (ui_carta_arte_<naipe>_<vaga>_392x256.png): 392x256, opaca, lida em 1/4 do tamanho."""
    m = re.match(r"ui_carta_arte_([a-z]+)_", nome)
    naipe = m.group(1) if m else None
    r["naipe"] = naipe
    esperados = [naipe] if naipe in NAIPES else []
    if naipe == "combo":
        mc = re.match(r"ui_carta_arte_combo_([a-z_]+?)_\d+x\d+\.png", nome)
        esperados = list(COMBOS.get(mc.group(1) if mc else "", ()))
    r["naipes"] = esperados
    pct = {}
    for k, cor in NAIPES.items():
        dist = np.sqrt(((Lo - lab1(cor)) ** 2).sum(1))
        pct[k] = round(100 * float((dist < 22).sum()) / len(Lo), 2)
    r["naipe_pct"] = min([pct[k] for k in esperados] or [0.0])
    r["outro_naipe_max_pct"] = max([v for k, v in pct.items() if k not in esperados] or [0.0])
    dist = np.sqrt(((Lo - lab1(OURO)) ** 2).sum(1))
    r["ouro_pct"] = round(100 * float((dist < 22).sum()) / len(Lo), 2)
    r["transparente_pct"] = round(100 * float((~cheio).sum()) / cheio.size, 2)
    # leitura a 1/4 do tamanho (98x64): contraste entre o claro e o escuro e variacao
    h, w = lum.shape
    pequena = np.asarray(Image.fromarray(rgb.astype(np.uint8)).resize((max(1, w // 4), max(1, h // 4)), Image.BOX))
    lp = lab(pequena)[..., 0]
    r["quarto_contraste_L"] = round(float(np.percentile(lp, 95) - np.percentile(lp, 5)), 1)
    r["quarto_desvio_L"] = round(float(lp.std()), 1)


# Ilustracao de carta (design/cartas-arte.md, 02/12/2026; limites provisorios, o Diretor de Arte calibra na 1a carta aprovada)
REGRAS_CARTA = {
    "tamanho": (392, 256), "preto_puro_max_pct": 5.0, "degrade_max_pct": 40.0, "borda_dura_fracao_min": 0.45,
    "naipe_pct": (1.5, 15.0), "outro_naipe_max_pct": 1.5, "vermelho_max_pct": 1.0, "ouro_max_pct": 4.0,
    "L_medio": (10.0, 40.0), "quarto_contraste_min": 40.0, "quarto_desvio_min": 14.0,
}


def veredito_carta(x, f):
    R = REGRAS_CARTA
    if (x["largura"], x["altura"]) != R["tamanho"]:
        f.append("tamanho %dx%d, a janela pede %dx%d" % (x["largura"], x["altura"], R["tamanho"][0], R["tamanho"][1]))
    if not x.get("naipes"):
        f.append("nome sem naipe valido (pressa, pausa, eco ou ferrugem; combo: estilhaco, tempo_guardado, pos_imagem, friccao): ui_carta_arte_<naipe>_<vaga>_392x256.png")
    if x.get("transparente_pct", 0) > 0:
        f.append("carta-arte tem transparencia (%.1f%%): precisa ser opaca" % x["transparente_pct"])
    if x.get("degrade_pct", 0) > R["degrade_max_pct"]:
        f.append("degrade suave demais (%.0f%%, maximo %.0f%%)" % (x["degrade_pct"], R["degrade_max_pct"]))
    # fundo liso ocupa ~80% da carta, entao a borda dura mede-se contra o degrade (so as transicoes), nao contra tudo
    bd, dg = x.get("borda_dura_pct", 0.0), x.get("degrade_pct", 0.0)
    if bd + dg > 0 and bd / (bd + dg) < R["borda_dura_fracao_min"]:
        f.append("borda dura so em %.0f%% das transicoes (minimo %.0f%%): a arte esta mole" % (100 * bd / (bd + dg), 100 * R["borda_dura_fracao_min"]))
    lo, hi = R["naipe_pct"]
    if x.get("naipes") and not (lo <= x.get("naipe_pct", 0) <= hi):
        f.append("cor do naipe em %.1f%% da arte (esperado %.1f a %.0f%%: acento, nao fundo)" % (x.get("naipe_pct", 0), lo, hi))
    if x.get("outro_naipe_max_pct", 0) > R["outro_naipe_max_pct"]:
        f.append("cor de outro naipe em %.1f%% (maximo %.1f%%)" % (x["outro_naipe_max_pct"], R["outro_naipe_max_pct"]))
    if x.get("vermelho_perigo_pct", 0) > R["vermelho_max_pct"]:
        f.append("vermelho de perigo (%.1f%%): nao e aviso" % x["vermelho_perigo_pct"])
    if x.get("ouro_pct", 0) > R["ouro_max_pct"]:
        f.append("ouro em %.1f%% (maximo %.0f%%, so brilho)" % (x["ouro_pct"], R["ouro_max_pct"]))
    lo, hi = R["L_medio"]
    if not (lo <= x.get("L_medio", lo) <= hi):
        f.append("luz media %.0f fora de %.0f a %.0f (fundo azul-noite, escuro)" % (x["L_medio"], lo, hi))
    if x.get("quarto_contraste_L", 99) < R["quarto_contraste_min"] or x.get("quarto_desvio_L", 99) < R["quarto_desvio_min"]:
        f.append("nao le a 1/4 do tamanho (contraste %.0f, desvio %.0f; minimos %.0f e %.0f)" % (
            x.get("quarto_contraste_L", 0), x.get("quarto_desvio_L", 0), R["quarto_contraste_min"], R["quarto_desvio_min"]))
    return f


# Limites de 30/11/2026, tirados da medicao da arte que ja esta no jogo.
# Quem ajusta e o [2] Diretor de Arte; mudou aqui, anota em design/direcao-de-arte.md.
REGRAS = {
    "margem_min_px": 2,
    "preto_puro_max_pct": 25.0,          # da tinta; a tinta do jogo e #0B0C16
    "aureola_delta_L_max": 8.0,          # borda meio transparente mais clara que a beira
    "aureola_borda_clara_min_pct": 3.0,
    "cenario_vermelho_max_pct": 0.5,     # vermelho e so perigo
    "cenario_ciano_max_pct": 0.5,        # ciano e so tempo
    # Acabamento unico dos bonecos (30/11/2026, [2] Diretor de Arte; direcao-de-arte.md, secao 1.1):
    "personagem_contorno_px": (2, 2),    # uma caneta so: 2 px a 1x, de qualquer tamanho de figura
    "personagem_contorno_fecha_min_pct": 95.0,
    "personagem_nitidez": (1300.0, 2900.0),
    "personagem_preto_puro_max_pct": 5.0,   # da tinta; o alvo e 0
    "personagem_tinta_azul_min": 3.0,       # azul menos vermelho da tinta; #0B0C16 da +11, marrom da negativo
    "personagem_degrade_max_pct": 40.0,     # estilo B: borda dura, sem degrade suave
    "personagem_borda_dura_min_pct": 38.0,
    # Captura da tela do jogo (30/11/2026): a regua e o alvo do Salao (alvo_salao_interior_2688x1520.png),
    # que mede pedra com croma 14 a 21 e luz 16 a 22 e latao em 8,5%. O quadro B aprovado tem 86% de azul.
    "tela_pedra_croma_max": 26.0,        # mediana do croma Lab dos pixels azulados (b < 0)
    "tela_pedra_luz_min": 14.0,          # mediana da luz L dos mesmos pixels
    "tela_latao_min_pct": 4.0,           # PISO por foto: % do cenario em latao (matiz 25 a 60, sat > 0,4); vistas de borda mostram o muro de fora
    "tela_latao_media_min_pct": 6.0,     # MEDIA do conjunto de fotos de um passeio (o alvo do Salao tem 8,5%)
}
PERSONAGENS = ("heroi", "corda-curta", "atirador", "personagem")


def veredito(x):
    """Lista o que foge das regras. Lista vazia = passou."""
    f = list(x.get("erros_nome", []))
    if "erro" in x:
        return ["arquivo ilegivel: " + x["erro"]]
    if x.get("vazio"):
        return f + ["imagem vazia"]
    g = x["grupo"]
    if g == "mapa de normais":
        if x.get("fundo_reto_pct", 100) < 98:
            f.append("fundo do mapa fora de (128,128,255) em %.0f%%" % (100 - x["fundo_reto_pct"]))
        if x.get("vetor_ok_pct", 100) < 95:
            f.append("vetor com comprimento longe de 1 em %.0f%% do mapa" % (100 - x["vetor_ok_pct"]))
        return f
    if g == "carta-arte":
        if x.get("tinta_preto_puro_pct", 0) > REGRAS_CARTA["preto_puro_max_pct"]:
            f.append("preto puro em %.0f%% da tinta (a tinta e #0B0C16)" % x["tinta_preto_puro_pct"])
        return veredito_carta(x, f)
    if x.get("margem_px", 99) < REGRAS["margem_min_px"]:
        f.append("margem de %d px (minimo 2)" % x["margem_px"])
    teto_preto = REGRAS["personagem_preto_puro_max_pct"] if g in PERSONAGENS else REGRAS["preto_puro_max_pct"]
    if x.get("tinta_preto_puro_pct", 0) > teto_preto:
        f.append("preto puro em %.0f%% da tinta (a tinta e #0B0C16)" % x["tinta_preto_puro_pct"])
    if (x.get("aureola_delta_L", 0) > REGRAS["aureola_delta_L_max"]
            and x.get("borda_clara_pct", 0) >= REGRAS["aureola_borda_clara_min_pct"]):
        f.append("aureola clara na borda")
    if g.startswith("cenario"):
        if x.get("vermelho_perigo_pct", 0) > REGRAS["cenario_vermelho_max_pct"]:
            f.append("vermelho de perigo no cenario (%.1f%%)" % x["vermelho_perigo_pct"])
        if x.get("ciano_tempo_pct", 0) > REGRAS["cenario_ciano_max_pct"]:
            f.append("ciano de tempo no cenario (%.1f%%)" % x["ciano_tempo_pct"])
    if g in PERSONAGENS:
        lo, hi = REGRAS["personagem_contorno_px"]
        c = x.get("contorno_px")
        if c is not None and not (lo <= c <= hi):
            f.append("contorno de %d px (o padrao e %d a %d)" % (c, lo, hi))
        t = x.get("tinta_azul_menos_vermelho")
        if t is not None and t < REGRAS["personagem_tinta_azul_min"]:
            f.append("tinta puxada para o marrom ou neutra (azul menos vermelho %.1f, minimo %.1f; a #0B0C16 da +11)"
                     % (t, REGRAS["personagem_tinta_azul_min"]))
        if x.get("degrade_pct", 0) > REGRAS["personagem_degrade_max_pct"]:
            f.append("degrade suave demais (%.0f%%, maximo %.0f%%)" % (x["degrade_pct"], REGRAS["personagem_degrade_max_pct"]))
        if x.get("borda_dura_pct", 100) < REGRAS["personagem_borda_dura_min_pct"]:
            f.append("pouca borda dura (%.0f%%, minimo %.0f%%)" % (x["borda_dura_pct"], REGRAS["personagem_borda_dura_min_pct"]))
        if x.get("contorno_fecha_pct", 100) < REGRAS["personagem_contorno_fecha_min_pct"]:
            f.append("contorno nao fecha a figura (%.0f%%)" % x["contorno_fecha_pct"])
        lo, hi = REGRAS["personagem_nitidez"]
        n = x.get("nitidez")
        if n is not None and n < lo:
            f.append("mais borrado que os outros personagens (nitidez %.0f, faixa %.0f a %.0f)" % (n, lo, hi))
        if n is not None and n > hi:
            f.append("mais duro que os outros personagens (nitidez %.0f, faixa %.0f a %.0f)" % (n, lo, hi))
    return f


# O HUD nao e cenario (decisao do Diretor de Arte, 30/11/2026): a regua mede a pedra e o latao da SALA, nao a tela de
# comandos. Retangulos do HUD em 1920x1080 (x0, y0, x1, y1), escalados para outros tamanhos de captura:
# faixa de dicas de baixo, bloco de vida/Badalada/Esquiva no canto de cima a esquerda, andar/onda no canto de cima a direita.
HUD_RETANGULOS = ((0, 1008, 1920, 1080), (0, 30, 640, 175), (1700, 30, 1900, 125))
SEM_HUD = True  # --com-hud desliga


def cena_mask(largura, altura):
    """Mascara (altura, largura) booleana: True onde e cenario, False onde o HUD fica em cima."""
    m = np.ones((altura, largura), bool)
    if SEM_HUD:
        k = largura / 1920.0
        for x0, y0, x1, y1 in HUD_RETANGULOS:
            m[int(y0 * k):int(np.ceil(y1 * k)), int(x0 * k):int(np.ceil(x1 * k))] = False
    return m


def mede_tela(caminho):
    """Mede uma captura da tela do jogo: o azul esta saturado e escuro demais? ha latao suficiente?"""
    im = Image.open(caminho).convert("RGB")
    a = np.asarray(im)
    L = lab(a.reshape(-1, 3))
    cena = cena_mask(im.width, im.height).reshape(-1)
    azulado = (L[:, 2] < 0) & cena
    hsv = np.asarray(im.convert("HSV")).astype(np.float32).reshape(-1, 3)
    H = hsv[:, 0] * 360.0 / 255.0
    S = hsv[:, 1] / 255.0
    V = hsv[:, 2] / 255.0
    latao = (H > 25) & (H < 60) & (S > 0.4) & (V > 0.35) & cena
    ped = L[azulado]
    return {
        "arquivo": os.path.basename(caminho),
        "tamanho": "%dx%d" % im.size,
        "azul_pct": round(100.0 * float(azulado.sum()) / cena.sum(), 1),
        "latao_pct": round(100.0 * float(latao.sum()) / cena.sum(), 2),
        "pedra_luz": round(float(np.median(ped[:, 0])), 1) if len(ped) else None,
        "pedra_croma": round(float(np.median(np.hypot(ped[:, 1], ped[:, 2]))), 1) if len(ped) else None,
    }


def veredito_tela(t):
    f = []
    if t["pedra_croma"] is not None and t["pedra_croma"] > REGRAS["tela_pedra_croma_max"]:
        f.append("azul saturado demais (croma %.1f, maximo %.0f; o alvo mede 14 a 21)" % (t["pedra_croma"], REGRAS["tela_pedra_croma_max"]))
    if t["pedra_luz"] is not None and t["pedra_luz"] < REGRAS["tela_pedra_luz_min"]:
        f.append("pedra escura demais (luz %.1f, minimo %.0f; o alvo mede 16 a 22)" % (t["pedra_luz"], REGRAS["tela_pedra_luz_min"]))
    if t["latao_pct"] < REGRAS["tela_latao_min_pct"]:
        f.append("pouco latao (%.1f%%, piso por foto %.0f%%; a media do passeio tem de dar %.0f%%)" % (t["latao_pct"], REGRAS["tela_latao_min_pct"], REGRAS["tela_latao_media_min_pct"]))
    return f


def carrega_regras_niveis():
    """Regras de tela por nivel (tools/arte_qc_niveis.json). Dados, nao codigo: o Diretor de Arte ajusta o arquivo."""
    import json
    with open(os.path.join(RAIZ, "tools", "arte_qc_niveis.json"), encoding="utf-8") as fh:
        return json.load(fh)


def mede_tela_nivel(caminho):
    """Mede uma captura para a regra de um nivel: a 'pedra' e tudo o que tem croma Lab <= 32 e luz de 8 a 75
    (pedra, madeira, ferro; sem latao vivo, fogo, vermelho, ciano nem branco). Matiz pela mediana de a e b."""
    im = Image.open(caminho).convert("RGB")
    L = lab(np.asarray(im).reshape(-1, 3))
    c = np.hypot(L[:, 1], L[:, 2])
    cena = cena_mask(im.width, im.height).reshape(-1)
    m = (c <= 32.0) & (L[:, 0] >= 8.0) & (L[:, 0] <= 75.0) & cena
    ped = L[m]
    if len(ped) == 0:
        return None
    hsv = np.asarray(im.convert("HSV")).astype(np.float32).reshape(-1, 3)
    H, S, V = hsv[:, 0] * 360.0 / 255.0, hsv[:, 1] / 255.0, hsv[:, 2] / 255.0
    return {
        "arquivo": os.path.basename(caminho),
        "pedra_pct": round(100.0 * float(m.sum()) / cena.sum(), 1),
        "pedra_luz": round(float(np.median(ped[:, 0])), 1),
        "pedra_croma": round(float(np.median(np.hypot(ped[:, 1], ped[:, 2]))), 1),
        "pedra_matiz": round(float(np.degrees(np.arctan2(np.median(ped[:, 2]), np.median(ped[:, 1]))) % 360.0), 0),
        "claro_pct": round(100.0 * float(((L[:, 0] > 82.0) & cena).sum()) / cena.sum(), 2),
        "latao_pct": round(100.0 * float(((H > 25) & (H < 60) & (S > 0.4) & (V > 0.35) & cena).sum()) / cena.sum(), 1),
    }


def veredito_tela_nivel(t, r):
    f = []
    if t is None:
        return ["sem pedra na captura"]
    lo, hi = r["pedra_matiz"]
    if not (lo <= t["pedra_matiz"] <= hi):
        f.append("matiz da pedra %d fora de %d a %d (a cor do nivel mudou)" % (t["pedra_matiz"], lo, hi))
    lo, hi = r["pedra_croma"]
    if not (lo <= t["pedra_croma"] <= hi):
        f.append("croma da pedra %.1f fora de %g a %g" % (t["pedra_croma"], lo, hi))
    lo, hi = r["pedra_luz"]
    if not (lo <= t["pedra_luz"] <= hi):
        f.append("luz da pedra %.1f fora de %g a %g" % (t["pedra_luz"], lo, hi))
    if t["claro_pct"] > r["claro_pct_max"]:
        f.append("claro demais: %.2f%% dos pixels acima de L 82 (maximo %.1f%%; o marfim do heroi precisa ser o mais claro)" % (t["claro_pct"], r["claro_pct_max"]))
    if r.get("latao_min_pct") is not None and t["latao_pct"] < r["latao_min_pct"]:
        f.append("pouco latao (%.1f%%, minimo %g%%)" % (t["latao_pct"], r["latao_min_pct"]))
    return f


def lista_padrao():
    base = os.path.join(RAIZ, "assets", "art")
    saida = []
    for pasta in ("characters", "environment", "ui", "vfx"):
        for d, _, arqs in os.walk(os.path.join(base, pasta)):
            if "antigo" in d.replace("\\", "/").split("/"):
                continue
            for f in sorted(arqs):
                if f.endswith(".png"):
                    saida.append(os.path.join(d, f))
    return saida


def mediana(linhas, chave):
    v = [x[chave] for x in linhas if chave in x]
    return round(float(np.median(v)), 1) if v else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("arquivos", nargs="*")
    ap.add_argument("--saida", default=None)
    ap.add_argument("--tela", action="store_true",
                    help="os arquivos sao capturas da tela do jogo: mede azul, luz e latao")
    ap.add_argument("--andar", type=int, default=None,
                    help="com --nivel: usa as faixas mais estreitas daquele andar (a luz de cada andar muda so por cor)")
    ap.add_argument("--nivel", type=int, default=None,
                    help="1 a 6: mede as capturas pela regra daquele nivel (tools/arte_qc_niveis.json); o 6 tambem aplica a regra do azul de --tela")
    ap.add_argument("--com-hud", action="store_true",
                    help="mede a tela inteira, HUD incluido (o padrao mede so o cenario: ver HUD_RETANGULOS)")
    args = ap.parse_args()
    global SEM_HUD
    SEM_HUD = not args.com_hud
    if args.nivel is not None:
        r = dict(carrega_regras_niveis()[str(args.nivel)])
        if args.andar is not None and "andares" not in r:
            ap.error("o nivel %d nao tem regras por andar: rode sem --andar" % args.nivel)
        if args.andar is not None:
            r.update(r["andares"][str(args.andar)])
            r["nome"] = "%s, andar %d (%s)" % (r["nome"], args.andar, r["andares"][str(args.andar)]["nome"])
        ruins = 0
        lataos = []
        for c in args.arquivos:
            t = mede_tela_nivel(c)
            if t is not None:
                lataos.append(t["latao_pct"])
            f = veredito_tela_nivel(t, r)
            if args.nivel == 6:
                f += [x for x in veredito_tela(mede_tela(c)) if "latao" not in x]  # o latao ja foi medido acima
            ruins += 1 if f else 0
            print(("REPROVADO " if f else "passa     ") + os.path.basename(c), t, "->", "; ".join(f) or "ok")
        print("\n%d capturas do nivel %d (%s), %d reprovadas" % (len(args.arquivos), args.nivel, r["nome"], ruins))
        if r.get("latao_media_min_pct") is not None and len(lataos) > 1:
            media = sum(lataos) / len(lataos)
            print("media do latao do conjunto: %.2f%% (minimo %g%%) -> %s" % (media, r["latao_media_min_pct"], "ok" if media >= r["latao_media_min_pct"] else "REPROVADO"))
        return
    if args.tela:
        ruins = 0
        medidas = []
        for c in args.arquivos:
            t = mede_tela(c)
            f = veredito_tela(t)
            ruins += 1 if f else 0
            medidas.append(t["latao_pct"])
            print(("REPROVADO " if f else "passa     ") + t["arquivo"], t, "->", "; ".join(f) or "ok")
        print("\n%d capturas, %d reprovadas" % (len(args.arquivos), ruins))
        if len(medidas) > 1:
            media = sum(medidas) / len(medidas)
            ok_media = media >= REGRAS["tela_latao_media_min_pct"]
            print("media do latao do passeio: %.2f%% (minimo %.0f%%) -> %s" % (media, REGRAS["tela_latao_media_min_pct"], "ok" if ok_media else "REPROVADO"))
        return
    arquivos = args.arquivos or lista_padrao()
    linhas = []
    for c in arquivos:
        try:
            linhas.append(mede(c))
        except Exception as e:  # arquivo ilegivel tambem e achado
            linhas.append({"arquivo": os.path.basename(c), "grupo": "erro", "erro": str(e)})

    grupos = {}
    for x in linhas:
        grupos.setdefault(x["grupo"], []).append(x)
    chaves = ["contorno_px", "contorno_fecha_pct", "tinta_preto_puro_pct", "tinta_azul_menos_vermelho",
              "aureola_delta_L", "borda_clara_pct", "cores_95", "degrade_pct", "borda_dura_pct",
              "nitidez", "b_medio", "claros_b", "vermelho_perigo_pct", "ciano_tempo_pct", "margem_px"]
    print("grupo | n | " + " | ".join(chaves))
    resumo = {}
    for g in sorted(grupos):
        resumo[g] = {"n": len(grupos[g])}
        for k in chaves:
            resumo[g][k] = mediana(grupos[g], k)
        print(g, "|", len(grupos[g]), "|", " | ".join(str(resumo[g][k]) for k in chaves))

    print("\nVEREDITO")
    reprovados = 0
    por_grupo = {}
    for x in linhas:
        x["falhas"] = veredito(x)
        pg = por_grupo.setdefault(x["grupo"], [0, 0])
        pg[0] += 1
        if x["falhas"]:
            reprovados += 1
            pg[1] += 1
            print(" REPROVADO", x["arquivo"], "->", "; ".join(x["falhas"]))
    print("\n%d arquivos, %d passam, %d reprovados" % (len(linhas), len(linhas) - reprovados, reprovados))
    for g in sorted(por_grupo):
        print("  %s: %d de %d passam" % (g, por_grupo[g][0] - por_grupo[g][1], por_grupo[g][0]))
    resumo["_veredito"] = {"arquivos": len(linhas), "reprovados": reprovados,
                           "por_grupo": {g: {"total": v[0], "reprovados": v[1]} for g, v in por_grupo.items()}}

    if args.saida:
        os.makedirs(args.saida, exist_ok=True)
        with open(os.path.join(args.saida, "arte_qc.json"), "w", encoding="utf-8") as f:
            json.dump({"resumo": resumo, "arquivos": linhas}, f, ensure_ascii=False, indent=1)
        print("\ngravado em", os.path.join(args.saida, "arte_qc.json"))


if __name__ == "__main__":
    main()
