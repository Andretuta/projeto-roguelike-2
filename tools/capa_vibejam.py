# -*- coding: utf-8 -*-
"""Capa do Vibe Jam (1280x720) montada por codigo, sem gerar imagem (sem creditos).
Uso (da raiz do projeto):  python -I <este arquivo> A|B
A = arte-alvo do Salao como fundo + heroi grande no mostrador + titulo.
B = captura real do jogo como fundo + titulo.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/"
SAIDA = RAIZ + "production/release/vibejam-dev/capa/"
CINZEL = RAIZ + "assets/fonts/cinzel/Cinzel[wght].ttf"
INK = (11, 12, 22)
W, H = 1280, 720


def cinzel(px, peso=700):
    f = ImageFont.truetype(CINZEL, px)
    f.set_variation_by_axes([peso])
    return f


def gradiente_v(w, h, topo, base):
    t = np.linspace(0, 1, h)[:, None, None]
    a = np.array(topo, np.float32)[None, None, :] * (1 - t) + np.array(base, np.float32)[None, None, :] * t
    return Image.fromarray(np.repeat(a, w, axis=1).astype(np.uint8), "RGB")


def titulo(canvas, texto, cx, topo, px, espaco=6):
    """Cinzel Bold em ouro (gradiente ouro claro -> latao), contorno de tinta, sombra, fio de luz em cima."""
    f = cinzel(px)
    # largura com espacamento entre letras
    larg = [f.getlength(c) for c in texto]
    total = sum(larg) + espaco * (len(texto) - 1)
    x0 = cx - total / 2
    asc, desc = f.getmetrics()
    layer_h = asc + desc + 40
    pad = 30
    mask = Image.new("L", (int(total) + 2 * pad, layer_h), 0)
    md = ImageDraw.Draw(mask)
    x = pad
    for c, l in zip(texto, larg):
        md.text((x, 20), c, font=f, fill=255)
        x += l + espaco
    # contorno (dilatar) e sombra
    grande = mask.filter(ImageFilter.MaxFilter(2 * max(3, px // 16) + 1))
    sombra = grande.filter(ImageFilter.GaussianBlur(7))
    base = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    sh = Image.new("RGBA", mask.size, (5, 6, 14, 255)); sh.putalpha(sombra.point(lambda v: int(v * 0.85)))
    base.alpha_composite(sh, (0, 8))
    ink = Image.new("RGBA", mask.size, INK + (255,)); ink.putalpha(grande)
    base.alpha_composite(ink)
    ouro = gradiente_v(mask.width, mask.height, (242, 212, 112), (176, 124, 36)).convert("RGBA")
    # faixa clara no terco de cima das letras
    ouro.putalpha(mask)
    base.alpha_composite(ouro)
    # fio fino de luz na borda de cima das letras
    luz = mask.filter(ImageFilter.MinFilter(3))
    topo_l = Image.new("L", mask.size, 0)
    arr_m = np.array(mask).astype(np.int16); arr_s = np.roll(arr_m, 3, axis=0)
    topo_arr = np.clip(arr_m - arr_s, 0, 255).astype(np.uint8)
    lt = Image.new("RGBA", mask.size, (236, 214, 150, 255)); lt.putalpha(Image.fromarray(topo_arr))
    base.alpha_composite(lt)
    canvas.alpha_composite(base, (int(x0 - pad), int(topo - 20)))
    return int(x0), int(x0 + total)


def vinheta(img, forca=0.55):
    a = np.array(img.convert("RGB")).astype(np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
    k = 1 - forca * np.clip((d - 0.55) / 0.85, 0, 1) ** 1.6
    a *= k[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGBA")


def faixa_topo(img, altura, alfa=0.78):
    a = np.array(img.convert("RGBA")).astype(np.float32)
    t = np.clip(1 - np.arange(H) / altura, 0, 1) ** 1.4
    k = (alfa * t)[:, None, None]
    ink = np.array(INK + (255,), np.float32)[None, None, :]
    a = a * (1 - k) + ink * k
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def heroi(escala, espelho=False):
    im = Image.open(RAIZ + "assets/art/concept/brutos-ilustrador/char_heroi_ataque1_se_r2.png").convert("RGBA")
    cel = im.crop((780, 40, 1420, 520))  # quadro 2 da folha: o golpe com a lanca
    bb = cel.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
    cel = cel.crop(bb)
    cel = cel.resize((round(cel.width * escala), round(cel.height * escala)), Image.LANCZOS)
    if espelho:
        cel = cel.transpose(Image.FLIP_LEFT_RIGHT)
    return cel


def anel_badalada(canvas, cx, cy, rx):
    """Anel de ciano do tempo no chao (elipse 2:1), com brilho: a Badalada."""
    ry = rx // 2
    glow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=(63, 224, 232, 255), width=6)
    g1 = glow.filter(ImageFilter.GaussianBlur(10))
    arr = np.array(g1).astype(np.float32); arr[..., 3] = np.clip(arr[..., 3] * 1.6, 0, 255)
    canvas.alpha_composite(Image.fromarray(arr.astype(np.uint8), "RGBA"))
    fino = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(fino)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=(63, 224, 232, 235), width=3)
    d.ellipse((cx - rx + 6, cy - ry + 3, cx + rx - 6, cy + ry - 3), outline=(201, 251, 255, 120), width=1)
    canvas.alpha_composite(fino)


def sombra_chao(canvas, cx, cy, rx):
    s = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(s).ellipse((cx - rx, cy - rx // 3, cx + rx, cy + rx // 3), fill=(5, 6, 14, 150))
    canvas.alpha_composite(s.filter(ImageFilter.GaussianBlur(6)))


def capa_a():
    src = Image.open(RAIZ + "assets/art/concept/alvo_salao_interior_2688x1520.png").convert("RGB")
    bg = src.crop((540, 312, 2688, 1520)).resize((W, H), Image.LANCZOS).convert("RGBA")
    c = vinheta(bg, 0.5)
    c = faixa_topo(c, 300, 0.8)
    # heroi em pe no mostrador (centro do mostrador ~ (540, 620) na capa)
    h = heroi(0.80, espelho=False)
    fx, fy = 548, 650  # pes
    sombra_chao(c, fx, fy - 6, 150)
    anel_badalada(c, 540, 624, 215)
    c.alpha_composite(h, (fx - h.width // 2, fy - h.height))
    titulo(c, "TIMERUSH", W // 2, 34, 148, espaco=10)
    return c.convert("RGB")


def capa_b(arquivo, caixa):
    src = Image.open(arquivo).convert("RGB")
    bg = src.crop(caixa).resize((W, H), Image.LANCZOS).convert("RGBA")
    c = vinheta(bg, 0.5)
    c = faixa_topo(c, 290, 0.82)
    titulo(c, "TIMERUSH", W // 2, 34, 148, espaco=10)
    return c.convert("RGB")


if __name__ == "__main__":
    modo = sys.argv[1]
    os.makedirs(SAIDA, exist_ok=True)
    if modo == "A":
        im = capa_a(); nome = "capa_A_arte-alvo_1280x720.png"
    else:
        im = capa_b(sys.argv[2], tuple(int(v) for v in sys.argv[3].split(","))); nome = "capa_B_jogo_1280x720.png"
    im.save(SAIDA + nome, optimize=True)
    im.resize((320, 180), Image.LANCZOS).save(SAIDA + nome.replace("1280x720", "teste_320x180"), optimize=True)
    print(nome, im.size, os.path.getsize(SAIDA + nome))
