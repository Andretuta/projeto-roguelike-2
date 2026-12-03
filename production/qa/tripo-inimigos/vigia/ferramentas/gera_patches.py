# -*- coding: utf-8 -*-
"""gera_patches.py <saida.png>
Gera a tira 2048x256 colada na base da textura 2048x2048 do Vigia:
- [0..256]: mostrador do relogio (marfim acinzentado #AEA793, 12 marcas de tinta sem numero nem hora legivel,
            brilho sutil de vidro abaixo de #B9B2A0, pino central apagado).
- [256..512]: peso em forma de lente do pendulo (aro de latao escuro #8A6A2A / #6B4A1E, miolo ferro #4A4F5C/#6B7285).
- [512..2048]: blocos 128x256 com cores da paleta de inimigo (ferro #4A4F5C/#6B7285, latao #8A6A2A/#6B4A1E).
"""
import sys
import math
from PIL import Image, ImageDraw

S = 4

def hexa(h):
    return tuple(int(h[i:i+2], 16) for i in (1, 3, 5))

# 1. MOSTRADOR (256x256, supersampled 4x)
N = 256 * S
im = Image.new("RGB", (N, N), hexa("#4A4F5C"))
d = ImageDraw.Draw(im)
c = N / 2.0
R = N / 2.0 - 4 * S

# Fundo marfim envelhecido acinzentado (#AEA793), sombra de borda interna sob o aro
d.ellipse((c - R, c - R, c + R, c + R), fill=hexa("#847E6D"))
d.ellipse((c - R * 0.94, c - R * 0.94, c + R * 0.94, c + R * 0.94), fill=hexa("#AEA793"))

# Brilho sutil de vidro em faixas diagonais (teto #B3AD9B < #B9B2A0)
vidro = Image.new("RGBA", (N, N), (0, 0, 0, 0))
dv = ImageDraw.Draw(vidro)
dv.polygon([
    (c - R * 0.80, c - R * 0.10),
    (c - R * 0.10, c - R * 0.80),
    (c + R * 0.18, c - R * 0.80),
    (c - R * 0.80, c + R * 0.18),
], fill=(179, 173, 155, 145))
dv.polygon([
    (c - R * 0.62, c + R * 0.30),
    (c + R * 0.30, c - R * 0.62),
    (c + R * 0.42, c - R * 0.62),
    (c - R * 0.62, c + R * 0.42),
], fill=(179, 173, 155, 88))
mask_vidro = Image.new("L", (N, N), 0)
ImageDraw.Draw(mask_vidro).ellipse((c - R * 0.91, c - R * 0.91, c + R * 0.91, c + R * 0.91), fill=255)
im = Image.composite(Image.alpha_composite(im.convert("RGBA"), vidro).convert("RGB"), im, mask_vidro)
d = ImageDraw.Draw(im)

# Aneis finos internos de mostrador
d.ellipse((c - R * 0.92, c - R * 0.92, c + R * 0.92, c + R * 0.92), outline=hexa("#756F5F"), width=6 * S)
d.ellipse((c - R * 0.66, c - R * 0.66, c + R * 0.66, c + R * 0.66), outline=hexa("#938D7B"), width=3 * S)

# So 12 marcas de tinta escura (sem algarismo e sem ponteiro marcando hora)
MARC = hexa("#262932")
for k in range(12):
    ang = math.radians(k * 30.0)
    cardinal = (k % 3 == 0)
    r0 = 0.67 if cardinal else 0.74
    r1 = 0.89
    w = (8.5 if cardinal else 5.2) * S
    x0 = c + math.sin(ang) * R * r0
    y0 = c - math.cos(ang) * R * r0
    x1 = c + math.sin(ang) * R * r1
    y1 = c - math.cos(ang) * R * r1
    d.line((x0, y0, x1, y1), fill=MARC, width=int(w))

# Pequeno eixo/pino central neutro (sem ponteiros nem hora legivel)
d.ellipse((c - 12 * S, c - 12 * S, c + 12 * S, c + 12 * S), fill=hexa("#63461D"))
d.ellipse((c - 8 * S, c - 8 * S, c + 8 * S, c + 8 * S), fill=hexa("#84662B"))
d.ellipse((c - 4 * S, c - 4 * S, c + 4 * S, c + 4 * S), fill=hexa("#2E323C"))

dial = im.resize((256, 256), Image.LANCZOS)

# 2. PESO-LENTE DO PENDULO (256x256, aro latao escuro #8A6A2A, miolo ferro #4A4F5C)
im = Image.new("RGB", (N, N), hexa("#84662B"))
d = ImageDraw.Draw(im)
d.ellipse((c - R, c - R, c + R, c + R), fill=hexa("#64471E"))
d.ellipse((c - R * 0.96, c - R * 0.96, c + R * 0.96, c + R * 0.96), fill=hexa("#84662B"))
d.ellipse((c - R * 0.78, c - R * 0.78, c + R * 0.78, c + R * 0.78), fill=hexa("#583E1A"))
d.ellipse((c - R * 0.72, c - R * 0.72, c + R * 0.72, c + R * 0.72), fill=hexa("#4A4F5C"))
d.ellipse((c - R * 0.56, c - R * 0.56, c + R * 0.56, c + R * 0.56), outline=hexa("#6B7285"), width=5 * S)
d.ellipse((c - R * 0.23, c - R * 0.23, c + R * 0.23, c + R * 0.23), fill=hexa("#84662B"))
d.ellipse((c - R * 0.13, c - R * 0.13, c + R * 0.13, c + R * 0.13), fill=hexa("#424754"))
for k in range(4):
    ang = math.radians(k * 90 + 45)
    rx = c + math.cos(ang) * R * 0.87
    ry = c + math.sin(ang) * R * 0.87
    d.ellipse((rx - 6 * S, ry - 6 * S, rx + 6 * S, ry + 6 * S), fill=hexa("#543A18"))
peso = im.resize((256, 256), Image.LANCZOS)

# 3. TIRA COMPLETA 2048x256
tira = Image.new("RGB", (2048, 256), hexa("#4A4F5C"))
tira.paste(dial, (0, 0))
tira.paste(peso, (256, 0))

# Swatches harmonizados com o corpo recolorido e a paleta oficial do inimigo
swatches = [
    "#86672B",  # 0: latao principal (#8A6A2A levemente envelhecido)
    "#63461D",  # 1: latao sombra (#6B4A1E)
    "#4A4F5C",  # 2: ferro base
    "#6B7285",  # 3: ferro claro / gume
    "#333742",  # 4: ferro escuro / fresta
    "#575D6D",  # 5: ferro medio
    "#917131",  # 6: latao destaque controlado (sem ouro)
]
for i, h in enumerate(swatches):
    tira.paste(Image.new("RGB", (128, 256), hexa(h)), (512 + 128 * i, 0))

tira.save(sys.argv[1])
print("PATCHES_OK", sys.argv[1])
