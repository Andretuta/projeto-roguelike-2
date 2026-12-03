# -*- coding: utf-8 -*-
"""Previa por codigo (PIL) de uma sala do nivel 1 ou 2, so com as pecas RECOLORIDAS (production/qa/arte-qc/niveis/nN/).
O que ainda falta desenhar aparece tracejado e rotulado. Montagem como a engine: piso deitado, paredes inclinadas,
objetos em pe ordenados por Y. Nao e captura do jogo. Roda da raiz do projeto: python -I tools/niveis_previa.py N [limpa]"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

RAIZ = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import niveis_paleta as NP  # noqa: E402

ENV = os.path.join(RAIZ, "assets", "art", "environment")
CH = os.path.join(RAIZ, "assets", "art", "characters")
SAIDA = os.path.join(RAIZ, "production", "qa", "arte-qc", "niveis")
W, H = 1920, 1080
CX, CY = 960, 250  # quina do fundo, no chao


def fonte(t, b=False):
    return ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf" if b else "C:/Windows/Fonts/segoeui.ttf", t)


def carrega(nivel, nome):
    p = os.path.join(SAIDA, "n%d" % nivel, nome + ".png")
    if not os.path.exists(p):
        p = os.path.join(ENV, nome + ".png")  # peca que nao precisou de troca (fica como esta)
    return Image.open(p).convert("RGBA")


def nova(nivel, prefixo):
    """peca nova gerada (production/qa/arte-qc/niveis/nN/novas/), pelo comeco do nome"""
    import glob
    c = sorted(glob.glob(os.path.join(SAIDA, "n%d" % nivel, "novas", prefixo + "*.png")))
    return Image.open(c[0]).convert("RGBA")


def decalque_iso(canvas, im, gx, gy, escala=64.0, angulo=0):
    """decalque de piso visto de cima (escala px por U), projetado 2:1 no chao, centro em (gx, gy) U"""
    if angulo:
        im = im.rotate(-angulo, expand=True, resample=Image.BICUBIC)
    x0, y0 = chao(gx, gy)
    S = escala
    cxs, cys = im.width / 2.0, im.height / 2.0
    # fonte(sx, sy) = centro + S * (gx', gy'), com gx' = dx/64 + dy/32 e gy' = dy/32 - dx/64
    a, b, c = S / 64.0, S / 32.0, cxs - S * (x0 / 64.0 + y0 / 32.0)
    d, e, f = -S / 64.0, S / 32.0, cys - S * (y0 / 32.0 - x0 / 64.0)
    out = im.transform(canvas.size, Image.AFFINE, (a, b, c, d, e, f), resample=Image.BICUBIC)
    canvas.alpha_composite(out)


def tile(im, w, h):
    out = Image.new("RGBA", (w, h))
    for y in range(0, h, im.height):
        for x in range(0, w, im.width):
            out.paste(im, (x, y))
    return out


def sample(tex, u, v):
    a = np.asarray(tex)
    h, w = a.shape[:2]
    ui = np.mod(np.floor(u).astype(np.int64), w)
    vi = np.mod(np.floor(v).astype(np.int64), h)
    return a[vi, ui]


def piso_iso(texpiso):
    """Piso deitado: cada U = 64 px no chao, projetado 2:1. Devolve imagem RGBA W x H (so abaixo da quina)."""
    sy, sx = np.mgrid[0:H, 0:W].astype(np.float32)
    dx, dy = sx - CX, sy - CY
    gx = (dx / 32.0 + dy / 16.0) / 2.0
    gy = (dy / 16.0 - dx / 32.0) / 2.0
    ok = (gx >= 0) & (gy >= 0)
    px = sample(texpiso, gx * 64.0, gy * 64.0)
    out = np.zeros((H, W, 4), np.uint8)
    out[ok] = px[ok]
    out[..., 3] = np.where(ok, 255, 0)
    return Image.fromarray(out, "RGBA")


def parede_iso(texparede, direita=True, tinta=(0x0E, 0x13, 0x20)):
    """Parede de frente inclinada: 2 texels por pixel de tela, base subindo 0,5 por pixel. texparede: altura 1152."""
    sy, sx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = (sx - CX) if direita else (CX - sx)
    base = CY + d * 0.5
    wy = base - sy
    wx = d * 2.0
    ok = (d >= 0) & (wy >= 0) & (wy < texparede.height)
    a = np.asarray(texparede)
    th, tw = a.shape[:2]
    ti = np.clip((th - 1 - wy).astype(np.int64), 0, th - 1)
    tj = np.mod(wx.astype(np.int64), tw)
    px = a[ti, tj].astype(np.float32)
    g = np.clip((wy - 560.0) / 590.0, 0, 1)[..., None]  # a engine escurece de cima para baixo
    px[..., :3] = px[..., :3] * (1 - g) + np.array(tinta, np.float32) * g
    out = np.zeros((H, W, 4), np.uint8)
    out[ok] = np.clip(px[ok], 0, 255).astype(np.uint8)
    out[..., 3] = np.where(ok, 255, 0)
    return Image.fromarray(out, "RGBA")


def chao(gx, gy):
    return CX + (gx - gy) * 32.0, CY + (gx + gy) * 16.0


def elipse_chao(canvas, gx, gy, r, fill, outline, width=3):
    x, y = chao(gx, gy)
    ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(ov).ellipse((x - r * 45.25, y - r * 22.63, x + r * 45.25, y + r * 22.63), fill=fill, outline=outline, width=width)
    canvas.alpha_composite(ov)


def tracejado(dr, caixa, rotulo, cor=(255, 255, 255, 210)):
    x0, y0, x1, y1 = caixa
    for x in range(int(x0), int(x1), 14):
        dr.line((x, y0, min(x + 7, x1), y0), fill=cor, width=2)
        dr.line((x, y1, min(x + 7, x1), y1), fill=cor, width=2)
    for y in range(int(y0), int(y1), 14):
        dr.line((x0, y, x0, min(y + 7, y1)), fill=cor, width=2)
        dr.line((x1, y, x1, min(y + 7, y1)), fill=cor, width=2)
    f = fonte(17, True)
    t = dr.textbbox((0, 0), rotulo, font=f)
    dr.rectangle((x0 + 2, y0 + 2, x0 + 10 + t[2], y0 + 8 + t[3]), fill=(11, 12, 22, 210))
    dr.text((x0 + 6, y0 + 3), rotulo, font=f, fill=(255, 235, 170, 255))


def figura(arquivo, quadro=0, alvo_h=144):
    im = Image.open(arquivo).convert("RGBA").crop((quadro * 256, 0, quadro * 256 + 256, 256))
    bb = im.getbbox()
    im = im.crop(bb)
    k = alvo_h / im.height
    return im.resize((max(1, round(im.width * k)), alvo_h), Image.LANCZOS)


def cola_pe(canvas, im, x, y):
    canvas.alpha_composite(im, (int(x - im.width / 2), int(y - im.height + 6)))


def sombra_contato(canvas, x, y, w):
    s = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(s).ellipse((x - w / 2, y - w / 5, x + w / 2, y + w / 5), fill=(11, 12, 22, 140))
    canvas.alpha_composite(s.filter(ImageFilter.GaussianBlur(2)))


def luz_aditiva(canvas, poligono, cor, forca):
    m = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(m).polygon(poligono, fill=int(255 * forca))
    m = m.filter(ImageFilter.GaussianBlur(14))
    a = np.asarray(canvas).astype(np.float32)
    k = (np.asarray(m).astype(np.float32) / 255.0)[..., None] * (a[..., 3:4] / 255.0)
    a[..., :3] = np.clip(a[..., :3] + k * np.array(cor, np.float32), 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def monta(nivel, rotulos=True, novas=False):
    d = NP.NIVEIS[nivel]
    ambiente = NP.prepara_niveis()[nivel]["ambiente"]
    luz = NP.para_rgb_hex(d["luz"])
    # --- piso: dois pisos do kit em tabuleiro de 1024 px, com a laje como trilha
    pb, pc = carrega(nivel, "env_torre01_piso_b_tile_1024"), carrega(nivel, "env_torre01_piso_tile_1024")
    lj = carrega(nivel, "env_torre01_piso_laje_tile_1024")
    if nivel == 2:
        pc = carrega(nivel, "env_torre01_piso_chapa_tile_1024")  # forja: chapa rebitada
    tex = Image.new("RGBA", (4096, 4096))
    for j in range(4):
        for i in range(4):
            tex.paste(lj if (i + j) % 3 == 0 else (pb if (i + j) % 2 else pc), (i * 1024, j * 1024))
    # mostrador da arena (so no nivel 1, o do Vigia): o medalhao do salao recolorido, com o IV escrito por codigo
    if nivel == 1:
        med = carrega(1, "env_torre01_decal_medalhao_640").resize((768, 768), Image.LANCZOS)
        px, py = 17 * 64, 12 * 64
        tex.alpha_composite(med, (px - 384, py - 384))
        t = ImageDraw.Draw(tex)
        f = fonte(150, True)
        t.text((px, py), "IV", font=f, fill=(0xE6, 0xD5, 0xA0, 235), anchor="mm")
    if novas and nivel == 2:
        arena = nova(2, "env_n2_arena_ferreiro")
        tex.alpha_composite(arena, (14 * 64 - arena.width // 2, 13 * 64 - arena.height // 2))
    sala = Image.new("RGBA", (W, H), tuple(NP.para_rgb_hex(d["sombra"])) + (255,))
    # --- paredes
    pa, pb2 = carrega(nivel, "env_torre01_parede_alta_a_tile_1152x1152"), carrega(nivel, "env_torre01_parede_alta_b_tile_1152x1152")
    janela = carrega(nivel, "env_torre01_parede_janela_alta_320x588")
    pil = carrega(nivel, "env_torre01_parede_pilastra_alta_260x1152")
    for lado in (False, True):
        wt = Image.new("RGBA", (2560, 1152))
        if novas and nivel == 1:
            vig = nova(1, "env_n1_parede_vigas_tile")
            vigm = vig.transpose(Image.FLIP_LEFT_RIGHT)
            for i in range(3):
                wt.paste(vig if (i + lado) % 2 == 0 else vigm, (i * 1152, 0))
        else:
            for i in range(3):
                wt.paste(pa if (i + lado) % 2 == 0 else pb2, (i * 1152, 0))
        for x in ((140, 2200) if (novas and nivel == 1) else (140, 1180, 2200)):
            if novas and nivel == 1:
                continue  # a parede nova ja tem os postes de madeira
            if novas and nivel == 2 and lado and x == 1180:
                continue  # o lugar da mola mestra
            wt.alpha_composite(pil, (x - 130, 0))
        for x in (660, 1700):
            wt.alpha_composite(janela, (x - 160, 1152 - 190 - 588))
        if novas and nivel == 1 and lado:
            import random
            rnd = random.Random(7)
            grupos = [nova(1, "env_n1_decal_riscos_" + t) for t in "abcdefgh"]
            frescos = [nova(1, "env_n1_decal_risco_fresco_" + t) for t in "abcde"]
            for j in range(6):  # mancha de riscos: grade solta, sem passar da janela
                for i in range(9):
                    gx0 = 1180 + i * 70 + rnd.randint(-6, 6)
                    gy0 = 420 + j * 62 + rnd.randint(-5, 5)
                    if 1540 <= gx0 + 30 <= 1860 and gy0 + 55 > 1152 - 190 - 588 and gy0 < 1152 - 190:
                        continue
                    wt.alpha_composite(rnd.choice(grupos), (gx0, gy0))
            for k in range(5):
                wt.alpha_composite(frescos[k], (1210 + k * 75, 800 + rnd.randint(-8, 8)))
        if novas and nivel == 2 and lado:
            mola = nova(2, "env_n2_mola_mestra")
            wt.alpha_composite(mola, (1164, 1152 - 110 - mola.height))
        sala.alpha_composite(parede_iso(wt, direita=lado, tinta=NP.para_rgb_hex(d["sombra"])))
    sala.alpha_composite(piso_iso(tex))
    # --- luz das janelas no piso (poca aditiva fraca); janelas a wx 660 e 1700 -> gx = wx/64
    for wx in (660, 1700):
        gx0 = wx / 64.0
        pts = [chao(gx0 - 1.5, 0), chao(gx0 + 1.5, 0), chao(gx0 + 6.5, 9), chao(gx0 + 3.5, 9)]
        sala = luz_aditiva(sala, pts, luz, 0.34 if nivel == 1 else 0.40)
    dr = ImageDraw.Draw(sala, "RGBA")
    # --- perigos e pecas do nivel
    falta = []
    if nivel == 1:
        elipse_chao(sala, 13, 8, 1.6, fill=NP.PERIGO + (112,), outline=NP.PERIGO + (255,), width=3)  # contrapeso: area = area real
        x, y = chao(13, 8)
        gx, gy = chao(6, 5)
        if novas:
            ps = nova(1, "env_n1_peso_grande")  # o peso que ja caiu e ficou como obstaculo, ao lado do aviso
            px, py = chao(18.5, 5.5)
            sombra_contato(sala, px, py, ps.width * 0.7)
            cola_pe(sala, ps, px, py)
            cs = nova(1, "env_n1_monte_corda")
            sombra_contato(sala, gx, gy, cs.width * 0.7)
            cola_pe(sala, cs, gx, gy)
        else:
            falta.append((x - 52, y - 150, x + 52, y - 8, "peso grande (gerar)"))
            falta.append((gx - 60, gy - 70, gx + 60, gy + 6, "monte de corda (gerar)"))
            falta.append((CX + 330, CY + 150, CX + 640, CY + 330, "riscos de contagem (gerar)"))  # na parede da direita
        # props reais recoloridos
        for nome, g, s in (("env_pilar_torre01_192x448", (4, 14), 1.0), ("env_caixote_torre01_106x118", (22, 5), 1.0),
                           ("env_contrapeso_torre01_94x120", (9, 18), 1.0)):
            im = carrega(1, nome)
            x, y = chao(*g)
            sombra_contato(sala, x, y, im.width * 0.7)
            cola_pe(sala, im, x, y)
    else:
        # placas de mola (sem vermelho) e respiros de vapor (aviso vermelho = area real): leitura por codigo
        for (g, ang) in (((9, 9), 0), ((19, 14), 1)):
            x, y = chao(*g)
            if novas:
                decalque_iso(sala, nova(2, "env_n2_placa_mola"), g[0], g[1], escala=64.0, angulo=90 * ang)
                continue
            s = 51
            dr.polygon([(x, y - s / 2), (x + s, y), (x, y + s / 2), (x - s, y)], fill=(0xA2, 0x7F, 0x23, 255), outline=(11, 12, 22, 255))
            dr.polygon([(x, y - s / 2 + 8), (x + s - 16, y), (x, y + s / 2 - 8), (x - s + 16, y)], outline=(0xF2, 0xC9, 0x4C, 255))
            dr.polygon([(x - 22, y), (x + 8, y - 12), (x + 8, y - 6), (x + 24, y - 6), (x + 24, y + 6), (x + 8, y + 6), (x + 8, y + 12)], fill=(11, 12, 22, 255))
            falta.append((x - s - 4, y - 70, x + s + 4, y - s / 2 - 2, "placa de mola (gerar)"))
        if novas:
            decalque_iso(sala, nova(2, "env_n2_respiro_vapor"), 16, 6, escala=64.0)
        elipse_chao(sala, 16, 6, 1.4, fill=NP.PERIGO + (112,), outline=NP.PERIGO + (255,), width=3)
        x, y = chao(16, 6)
        if novas:
            objetos = [("env_n2_fornalha", 7.5, 7.5), ("env_n2_bigorna", 22, 22), ("env_n2_molde_sino", 4, 20),
                       ("env_n2_sino_pequeno_a", 8.3, 23.0), ("env_n2_sino_pequeno_b", 6.2, 25.6)]
            for pref, gx, gy in sorted(objetos, key=lambda t: t[1] + t[2]):
                im = nova(2, pref)
                px, py = chao(gx, gy)
                sombra_contato(sala, px, py, im.width * 0.7)
                cola_pe(sala, im, px, py)
        else:
            falta.append((x - 60, y - 80, x + 60, y - 24, "respiro (gerar na folha da placa)"))
            falta.append((CX - 120, CY + 60, CX + 200, CY + 380, "fornalha (gerar)"))
            gx, gy = chao(22, 22)
            falta.append((gx - 50, gy - 100, gx + 50, gy - 6, "bigorna (gerar)"))
            gx, gy = chao(4, 20)
            falta.append((gx - 60, gy - 100, gx + 60, gy - 6, "molde de sino (gerar)"))
            falta.append((CX + 330, CY + 120, CX + 700, CY + 380, "mola-mestra remendada (gerar)"))
        for nome, g in (("env_pilar_torre01_192x448", (4, 11)), ("env_pilar_torre01_192x448", (26, 8)),
                        ("env_braseiro_torre01_78x128", (11, 3)), ("env_contrapeso_torre01_94x120", (7, 24)),
                        ("env_contrapeso_torre01_94x120", (8.7, 24.6))):
            im = carrega(2, nome)
            x, y = chao(*g)
            sombra_contato(sala, x, y, im.width * 0.7)
            cola_pe(sala, im, x, y)
    # --- heroi e inimigo, sombreados pela luz do nivel
    sh = NP.sombreia
    tira_heroi = os.path.join(CH, "char_heroi_idle_se_256.png")
    if not os.path.exists(tira_heroi):  # movida para antigo/ depois do atlas recortado (Rodada 5)
        tira_heroi = os.path.join(CH, "antigo", "heroi_3d_r4_2026-12-01", "char_heroi_idle_se_256.png")
    hero = sh(figura(tira_heroi), ambiente, luz=luz)
    ini = sh(figura(os.path.join(CH, "char_cordacurta_idle_se_256.png"), alvo_h=112), ambiente, luz=luz)
    hx, hy = chao(9.5, 12.5) if nivel == 1 else chao(13.5, 10.5)
    ix, iy = chao(13.8, 9.4) if nivel == 1 else chao(16.6, 9.0)
    for im, x, y in ((ini, ix, iy), (hero, hx, hy)):
        sombra_contato(sala, x, y, 70)
        cola_pe(sala, im, x, y)
    # --- rotulos das pecas que faltam por cima de tudo
    dr = ImageDraw.Draw(sala, "RGBA")
    if not rotulos:
        return sala
    for x0, y0, x1, y1, r in falta:
        tracejado(dr, (x0, y0, x1, y1), r)
    dr.rectangle((0, 0, W, 54), fill=(11, 12, 22, 225))
    dr.text((18, 8), "Nível %d · %s: prévia com as peças geradas no Higgsfield" % (nivel, d["nome"]) if novas else "Nível %d · %s: prévia só com peças recoloridas" % (nivel, d["nome"]), font=fonte(28, True), fill=(0xF4, 0xEA, 0xD5, 255))
    dr.rectangle((0, H - 44, W, H), fill=(11, 12, 22, 225))
    dr.text((18, H - 36), ("Prévia por código, não é captura do jogo nem arte final. Peças novas ainda fora de assets/art/environment (o chefe aprova a entrada). Vermelho = área de perigo; ciano não aparece (sem poder de tempo em cena)." if novas else "Prévia por código, não é captura do jogo nem arte final. Tracejado = peça que ainda falta desenhar. Vermelho = área de perigo; ciano não aparece (sem poder de tempo em cena)."),
            font=fonte(18), fill=(0xC9, 0xD2, 0xE8, 255))
    return sala


if __name__ == "__main__":
    n = int(sys.argv[1])
    limpa = len(sys.argv) > 2 and sys.argv[2] == "limpa"
    novas = len(sys.argv) > 2 and sys.argv[2] == "novas"
    im = monta(n, rotulos=not limpa, novas=novas)
    p = os.path.join(SAIDA, ("n%d_ref_limpa_1920x1080.png" if limpa else ("n%d_previa_sala_1920x1080.png" if not novas else "n%d_previa_sala_novas_1920x1080.png")) % n)
    im.convert("RGB").save(p)
    print(p)
