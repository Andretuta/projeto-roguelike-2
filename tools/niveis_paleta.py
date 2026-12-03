# -*- coding: utf-8 -*-
"""Paletas dos seis niveis, contraste, tira de amostras e troca de cor das pecas do kit (por codigo, sem o jogo).
Dono: [2] Diretor de Arte (30/11/2026). Roda da raiz do projeto, sem janela:
    python -I tools/niveis_paleta.py                      metricas e tira (production/qa/arte-qc/niveis/)
    python -I tools/niveis_paleta.py --recolore N piso|parede ARQ.png [ARQ2.png ...] --saida PASTA
O --recolore leva a pedra da textura para a cor do nivel N (so o L, o croma e o matiz; o latao fica) e grava uma COPIA
na pasta de saida; nunca sobrescreve. Quem entra no jogo e quem roda arte_qc.py depois e o [2] Artista Tecnico.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import arte_qc  # noqa: E402
import arte_conserta as ac  # noqa: E402

SAIDA = os.path.join(RAIZ, "production", "qa", "arte-qc", "niveis")
FONTE = "C:/Windows/Fonts/segoeui.ttf"
FONTE_B = "C:/Windows/Fonts/segoeuib.ttf"

MARFIM = (0xF4, 0xEA, 0xD5)
PERIGO = (0xE5, 0x38, 0x3B)
TEMPO = (0x3F, 0xE0, 0xE8)
PRESSA = (0xFF, 0x9F, 0x1C)
ECO = (0x9B, 0x6B, 0xFF)
FERRUGEM = (0x5F, 0xBF, 0x7A)
TINTA = (0x0B, 0x0C, 0x16)
AMBIENTE_ATUAL = (0x5A, 0x6C, 0xAE)  # herói no salão azul (aprovado)


def lch(L, C, h):
    a = C * math.cos(math.radians(h))
    b = C * math.sin(math.radians(h))
    return np.array([L, a, b], np.float32)


def para_rgb(l):
    return tuple(int(v) for v in ac.lab_para_rgb(np.array([[l]], np.float32))[0, 0])


def hexa(rgb):
    return "#%02X%02X%02X" % tuple(rgb)


def lab_de(rgb):
    return arte_qc.lab(np.array([[rgb]], np.uint8))[0, 0]


def dE(a, b):
    return float(np.sqrt(((np.asarray(a, np.float32) - np.asarray(b, np.float32)) ** 2).sum()))


# ---------------------------------------------------------------- os seis niveis
# piso e parede: (L, croma, matiz) da pedra/material; o resto em hex.
NIVEIS = {
    1: dict(nome="Casa dos Pesos", hora="madrugada", piso=(21, 8, 232), parede=(27, 10, 228),
            apoio=(26, 13, 65), luz="#A9BDD8", luz2="#E6D5A0", sombra="#0E1320",
            apoio_nome="madeira escura e ferro"),
    2: dict(nome="Casa das Molas", hora="manhã e fornalha", piso=(19, 3, 45), parede=(29, 15, 60),
            apoio=(38, 38, 62), luz="#F8D198", luz2="#E39A6B", sombra="#14131C",
            apoio_nome="cobre e ferro quente"),
    3: dict(nome="Casa dos Sinos", hora="XII · meio-dia", piso=(26, 5, 85), parede=(52, 9, 80),
            apoio=(40, 36, 72), luz="#FFF1D2", luz2="#BFD4EC", sombra="#2A3040",
            apoio_nome="bronze dos sinos"),
    4: dict(nome="Oficina dos Autômatos", hora="tarde", piso=(19, 4, 85), parede=(34, 15, 78),
            apoio=(35, 22, 55), luz="#D9B771", luz2="#C3A869", sombra="#1B1620",
            apoio_nome="madeira, bancadas e ferro"),
    5: dict(nome="Câmara do Pêndulo", hora="crepúsculo", piso=(20, 17, 302), parede=(26, 22, 305),
            apoio=(25, 6, 280), luz="#B8A6E0", luz2="#D98A4A", sombra="#120E22",
            apoio_nome="ferro escuro e ouro baixo"),
    6: dict(nome="Salão da Meia-Noite", hora="meia-noite", piso=(18, 19, 275), parede=(22, 19, 268),
            apoio=(55, 52, 85), luz="#C9D8FF", luz2="#FFE2A8", sombra="#0B0C16",
            apoio_nome="latão do salão (já pronto)"),
}
DELTA_HEROI = 30.0  # luz do casaco do herói no lado da sombra = luz do piso + 30


def ambiente_para(Lalvo, matiz, croma=14.0):
    """Cor de `ambient` do shader de ator que deixa o marfim no lado da sombra com a luz Lalvo e o tom do nivel.
    O shader mistura 0,9 do ambiente: sombra = marfim * (1 - 0,9 * (1 - amb)); resolvido por canal."""
    marfim = np.array(MARFIM, np.float32) / 255.0
    alvo = np.array(para_rgb(lch(Lalvo, croma, matiz)), np.float32) / 255.0
    a = np.clip((alvo / marfim - 0.1) / 0.9, 0.0, 1.0)
    sombra = marfim * (1 - 0.9 * (1 - a))
    L = lab_de(tuple(int(round(v * 255)) for v in sombra))[0]
    return tuple(int(round(v * 255)) for v in a), abs(L - Lalvo)


def sombra_do_herói(amb):
    a = np.array(amb, np.float32) / 255.0
    marfim = np.array(MARFIM, np.float32) / 255.0
    s = marfim * (1 - 0.9 * (1 - a))
    return tuple(int(round(v * 255)) for v in s)


def prepara_niveis():
    out = {}
    for n, d in NIVEIS.items():
        r = dict(d)
        r["piso_rgb"] = para_rgb(lch(*(d["piso"][0], d["piso"][1], d["piso"][2])))
        r["parede_rgb"] = para_rgb(lch(*(d["parede"][0], d["parede"][1], d["parede"][2])))
        r["apoio_rgb"] = para_rgb(lch(*(d["apoio"][0], d["apoio"][1], d["apoio"][2])))
        alvo_L = d["piso"][0] + DELTA_HEROI if n != 6 else lab_de(sombra_do_herói(AMBIENTE_ATUAL))[0]
        if n == 6:
            r["ambiente"], r["ambiente_erro"] = AMBIENTE_ATUAL, 0.0
        else:
            r["ambiente"], r["ambiente_erro"] = ambiente_para(alvo_L, d["parede"][2])
        r["heroi_sombra_rgb"] = sombra_do_herói(r["ambiente"])
        out[n] = r
    return out


# ---------------------------------------------------------------- metricas de contraste
def metricas(N):
    linhas = []
    for n, r in N.items():
        piso = lab_de(r["piso_rgb"])
        luz = np.array(para_rgb_hex(r["luz"]), np.float32)
        # piso aceso por uma poca da luz-chave (35% da cor da luz sobre o piso, mais claro)
        lit = para_rgb_lab_mistura(r["piso_rgb"], para_rgb_hex(r["luz"]), 0.35)
        lit = lab_de(lit)
        # area de perigo: 55% do piso aceso + 45% do vermelho (preenchimento da engine)
        comp = 0.55 * lit + 0.45 * lab_de(PERIGO)
        heroi = lab_de(r["heroi_sombra_rgb"])
        cobre = lab_de((0xA5, 0x52, 0x2A))
        linhas.append(dict(
            nivel=n,
            piso_L=round(float(piso[0]), 1), piso_croma=round(float(np.hypot(piso[1], piso[2])), 1),
            piso_aceso_L=round(float(lit[0]), 1),
            heroi_sombra_L=round(float(heroi[0]), 1),
            contraste_heroi_piso=round(float(heroi[0] - piso[0]), 1),
            dE_perigo_piso=round(dE(lab_de(PERIGO), piso), 1),
            dE_perigo_composto_vs_piso_aceso=round(dE(comp, lit), 1),
            dE_ciano_piso=round(dE(lab_de(TEMPO), piso), 1),
            dE_eco_piso=round(dE(lab_de(ECO), piso), 1),
            dE_pressa_piso=round(dE(lab_de(PRESSA), piso), 1),
            dE_cobre_piso=round(dE(cobre, piso), 1),
            ambiente=hexa(r["ambiente"]),
        ))
    return linhas


def para_rgb_hex(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def para_rgb_lab_mistura(rgb, luz, k):
    """Mistura em RGB linear aproximada: piso*(1-k) + luz*k*(escurece a luz para nao passar do piso demais)."""
    a = np.array(rgb, np.float32)
    b = np.array(luz, np.float32) * 0.55
    return tuple(int(round(v)) for v in (a * (1 - k) + b * k))


# ---------------------------------------------------------------- recolorir uma textura do kit
def lch_de_lab(L):
    c = np.hypot(L[..., 1], L[..., 2])
    h = np.degrees(np.arctan2(L[..., 2], L[..., 1]))
    return L[..., 0], c, h


def recolore(caminho, alvo, protege_latao=True):
    """Leva uma textura de pedra para (L, croma, matiz) do alvo. O latão (b* alto) fica como está."""
    a = ac.le(caminho)
    L = arte_qc.lab(a[..., :3].reshape(-1, 3)).reshape(a.shape[:2] + (3,))
    peso = np.clip((14.0 - L[..., 2]) / 10.0, 0.0, 1.0) if protege_latao else np.ones(a.shape[:2], np.float32)
    # mediana da pedra
    vis = a[..., 3] > 128  # so os pixels visiveis contam para a mediana (a cor dos transparentes e lixo)
    m = (peso > 0.99) & vis
    if m.sum() < 50:
        return a
    Lm, Cm, Hm = [float(np.median(v[m])) for v in lch_de_lab(L)]
    Lt, Ct, Ht = alvo
    k = Ct / max(Cm, 1e-3)
    dh = math.radians(Ht - Hm)
    cs, sn = math.cos(dh), math.sin(dh)
    a2 = (L[..., 1] * cs - L[..., 2] * sn) * k
    b2 = (L[..., 1] * sn + L[..., 2] * cs) * k
    L2 = np.clip(L[..., 0] + (Lt - Lm), 1.5, 96.0)
    novo = np.stack([L2, a2, b2], -1)
    mix = L.copy()
    for i in range(3):
        mix[..., i] = peso * novo[..., i] + (1 - peso) * L[..., i]
    r = a.copy()
    r[..., :3] = ac.lab_para_rgb(mix)
    return r


# ---------------------------------------------------------------- a tira
def fonte(tam, negrito=False):
    return ImageFont.truetype(FONTE_B if negrito else FONTE, tam)


def recorta_figura(caminho, quadro=0, tam=256):
    im = Image.open(caminho).convert("RGBA").crop((quadro * tam, 0, quadro * tam + tam, tam))
    bb = im.getbbox()
    return im.crop(bb), bb


def sombreia(figura, amb, ciano_fica=True, cabeca_frac=0.3, luz=None):
    """Simula o shader de ator: o ambiente escurece o corpo (0,9) e a cabeca leva metade; o ciano fica."""
    a = np.asarray(figura).astype(np.float32)
    rgb = a[..., :3] / 255.0
    amb = np.array(amb, np.float32) / 255.0
    h = a.shape[0]
    y = np.arange(h, dtype=np.float32)[:, None, None] / max(h - 1, 1)
    forca = np.where(y < cabeca_frac, 0.45, 0.9)
    eff = 1.0 - forca * (1.0 - amb[None, None, :])
    out = rgb * eff
    if luz is not None:
        luz = np.array(luz, np.float32) / 255.0
        topo = np.clip(1.0 - y / 0.7, 0, 1) * 0.30
        out = out * (1 - topo) + np.minimum(rgb * luz[None, None, :] * 1.05, 1.0) * topo
    if ciano_fica:
        cy = (np.minimum(rgb[..., 1], rgb[..., 2]) - rgb[..., 0] > 0.16)[..., None]
        out = np.where(cy, rgb, out)
    r = a.copy()
    r[..., :3] = np.clip(out * 255.0, 0, 255)
    return Image.fromarray(r.round().astype(np.uint8), "RGBA")


def painel(n, r, W=420, H=560):
    d = r
    base = Image.new("RGBA", (W, H), tuple(r["sombra_rgb"]) + (255,))
    # parede (recolorida do kit) e piso (idem)
    parede_src = os.path.join(RAIZ, "assets/art/environment/env_torre01_parede_alta_a_tile_1152x1152.png")
    piso_src = os.path.join(RAIZ, "assets/art/environment/env_torre01_piso_laje_tile_1024.png")
    pw = Image.fromarray(recolore(parede_src, d["parede"]), "RGBA").crop((300, 380, 300 + W, 380 + 230))
    pf = Image.fromarray(recolore(piso_src, d["piso"]), "RGBA").crop((100, 100, 100 + W, 100 + 330))
    # escurece o alto da parede ate a tinta (a engine faz isso)
    wa = np.asarray(pw).astype(np.float32)
    g = np.linspace(0.35, 1.0, wa.shape[0])[:, None, None]
    tinta = np.array(r["sombra_rgb"], np.float32)
    wa[..., :3] = wa[..., :3] * g + tinta * (1 - g)
    pw = Image.fromarray(wa.round().astype(np.uint8), "RGBA")
    base.alpha_composite(pw, (0, 70))
    base.alpha_composite(pf, (0, 300))
    # poca de luz-chave no piso, aditiva suave
    luz = np.array(para_rgb_hex(d["luz"]), np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    cx, cy = 215, 430
    dist = np.sqrt(((xx - cx) / 190.0) ** 2 + ((yy - cy) / 95.0) ** 2)
    k = np.clip(1.0 - dist, 0, 1) ** 1.6 * 0.38
    arr = np.asarray(base).astype(np.float32)
    arr[..., :3] = arr[..., :3] * (1 - k[..., None]) + luz[None, None, :] * 0.62 * k[..., None]
    base = Image.fromarray(np.clip(arr, 0, 255).round().astype(np.uint8), "RGBA")
    dr = ImageDraw.Draw(base, "RGBA")
    # area de perigo (elipse 2:1 do golpe do inimigo): preenchimento 45% + borda de 3 px com fio de tinta
    ex, ey = 290, 470
    rx, ry = 92, 46
    over = Image.new("RGBA", base.size, (0, 0, 0, 0))
    do = ImageDraw.Draw(over)
    do.ellipse((ex - rx, ey - ry, ex + rx, ey + ry), fill=PERIGO + (115,), outline=PERIGO + (255,), width=3)
    base.alpha_composite(over)
    # figuras
    # tira do heroi da Rodada 4: o RESERVA a move para antigo/ depois do atlas recortado (Rodada 5)
    tira_heroi = os.path.join(RAIZ, "assets/art/characters/char_heroi_idle_se_256.png")
    if not os.path.exists(tira_heroi):
        tira_heroi = os.path.join(RAIZ, "assets/art/characters/antigo/heroi_3d_r4_2026-12-01/char_heroi_idle_se_256.png")
    heroi, bbh = recorta_figura(tira_heroi)
    inim, bbi = recorta_figura(os.path.join(RAIZ, "assets/art/characters/char_cordacurta_idle_se_256.png"))
    luzrgb = para_rgb_hex(d["luz"])
    heroi = sombreia(heroi, d["ambiente"], luz=luzrgb)
    inim = sombreia(inim, d["ambiente"], luz=luzrgb)
    # sombras de contato
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
    ds = ImageDraw.Draw(sh)
    for fx, fy, w in ((140, 470, 70), (ex, ey, 62)):
        ds.ellipse((fx - w // 2, fy - w // 4, fx + w // 2, fy + w // 4), fill=TINTA + (130,))
    base.alpha_composite(sh)
    base.alpha_composite(inim, (ex - inim.width // 2, ey - inim.height + 8))
    base.alpha_composite(heroi, (140 - heroi.width // 2, 470 - heroi.height + 8))
    # marca de tempo: dois cortes de luz no inimigo e anel de 12 marcas no chao
    over = Image.new("RGBA", base.size, (0, 0, 0, 0))
    do = ImageDraw.Draw(over)
    cxm, cym = ex, ey - inim.height // 2 + 10
    for off, ang in ((-10, 0.35), (12, -0.25)):
        dx, dy = 28 * math.cos(ang), 28 * math.sin(ang)
        do.line((cxm - dx, cym + off - dy, cxm + dx, cym + off + dy), fill=TEMPO + (140,), width=8)
        do.line((cxm - dx, cym + off - dy, cxm + dx, cym + off + dy), fill=(0xC9, 0xFB, 0xFF, 255), width=3)
    for i in range(12):
        t = 2 * math.pi * i / 12 - math.pi / 2
        px, py = ex + 24 * math.cos(t), ey + 12 * math.sin(t)
        do.ellipse((px - 2, py - 2, px + 2, py + 2), fill=TEMPO + (255 if i < 8 else 70,))
    base.alpha_composite(over)
    # titulo e chips
    dr = ImageDraw.Draw(base, "RGBA")
    dr.rectangle((0, 0, W, 66), fill=(11, 12, 22, 215))
    dr.text((14, 8), "Nível %d · %s" % (n, d["nome"]), font=fonte(21, True), fill=MARFIM)
    dr.text((14, 38), d["hora"], font=fonte(17), fill=(0xC9, 0xD2, 0xE8))
    chips = [("piso", d["piso_rgb"]), ("parede", d["parede_rgb"]), ("apoio", d["apoio_rgb"]),
             ("luz", para_rgb_hex(d["luz"])), ("sombra", d["sombra_rgb"])]
    x = 10
    for nome, c in chips:
        dr.rectangle((x, H - 64, x + 70, H - 36), fill=tuple(c) + (255,), outline=(240, 240, 240, 255))
        dr.text((x + 1, H - 34), nome, font=fonte(13), fill=MARFIM)
        dr.text((x + 1, H - 20), hexa(c), font=fonte(12), fill=(0xC9, 0xD2, 0xE8))
        x += 82
    return base


def tira(N):
    W, H = 420, 560
    cv = Image.new("RGBA", (W * 6 + 5 * 6, H + 44), (11, 12, 22, 255))
    for n in range(1, 7):
        r = N[n]
        r["sombra_rgb"] = para_rgb_hex(r["sombra"])
        cv.alpha_composite(painel(n, r, W, H), ((n - 1) * (W + 6), 0))
    d = ImageDraw.Draw(cv)
    d.text((14, H + 10), "Herói e Corda-Curta reais, sombreados pela luz de cada nível. Elipse vermelha = área de perigo (só perigo). Cortes e pontos ciano = poder do tempo (só tempo). Amostra por código, não é arte final.", font=fonte(17), fill=(0xC9, 0xD2, 0xE8))
    return cv


def recolore_cli():
    i = sys.argv.index("--recolore")
    nivel, alvo = int(sys.argv[i + 1]), sys.argv[i + 2]
    saida = sys.argv[sys.argv.index("--saida") + 1]
    arqs = []
    for a in sys.argv[i + 3:]:
        if a == "--saida":
            break
        arqs.append(a)
    d = NIVEIS[nivel]
    os.makedirs(saida, exist_ok=True)
    for c in arqs:
        nome = os.path.basename(c)
        if "_n_" in nome or nome.endswith("_n.png"):
            print(nome, "-> mapa de normais, ignorado")
            continue
        r = recolore(c, d[alvo])
        Image.fromarray(r, "RGBA").save(os.path.join(saida, nome))
        print(nome, "-> nivel %d (%s), alvo %s %s" % (nivel, d["nome"], alvo, d[alvo]))


def main():
    if "--recolore" in sys.argv:
        recolore_cli()
        return
    N = prepara_niveis()
    os.makedirs(SAIDA, exist_ok=True)
    if "--metricas" in sys.argv or len(sys.argv) == 1:
        linhas = metricas(N)
        for l in linhas:
            print(l)
        for n, r in N.items():
            print(n, r["nome"], "piso", hexa(r["piso_rgb"]), "parede", hexa(r["parede_rgb"]), "apoio", hexa(r["apoio_rgb"]),
                  "luz", r["luz"], r["luz2"], "sombra", r["sombra"], "ambiente_heroi", hexa(r["ambiente"]),
                  "heroi_sombra", hexa(r["heroi_sombra_rgb"]), "erro", round(r["ambiente_erro"], 1))
        with open(os.path.join(SAIDA, "niveis_metricas.json"), "w", encoding="utf-8") as f:
            json.dump(linhas, f, ensure_ascii=False, indent=1)
    if "--tira" in sys.argv or len(sys.argv) == 1:
        t = tira(N)
        t.convert("RGB").save(os.path.join(SAIDA, "niveis_tira_amostras_cor.png"))
        print("tira gravada", t.size)


if __name__ == "__main__":
    main()
