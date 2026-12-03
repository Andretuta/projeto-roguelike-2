"""Folhas da trilha C do jam ([2] Artista Técnico): friso do elite e Hora Parada.
uso: python -I folhas_jam.py <pasta_fotos> <prefixo_saida> <rotulo_driver>"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

src, out, label = sys.argv[1], sys.argv[2], sys.argv[3]
F = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 18)
S = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 15)
demo = json.load(open(os.path.join(src, 'demo.json')))

# Friso: recortes em volta do elite.
x, y = demo['elite_na_tela']
box = (int(x - 130), int(y - 150), int(x + 130), int(y + 150))
names = ['el-00-sem-friso'] + ['el-%02d-friso' % i for i in range(1, 7)]
sheet = Image.new('RGB', (20 + 2 * 260 * len(names) // 2 + 20 * len(names), 2 * 300 + 70), (18, 18, 26))
g = ImageDraw.Draw(sheet)
g.text((10, 8), 'Friso dourado do elite  -  %s  -  antes (sem friso) e o brilho subindo (fotos a cada 0,4 s), ampliado 2x' % label, font=F, fill=(255, 255, 255))
for i, n in enumerate(names):
    im = Image.open(os.path.join(src, n + '.png')).convert('RGB').crop(box)
    im = im.resize((520, 600), Image.LANCZOS) if False else im
    sheet.paste(im.resize((260, 300), Image.LANCZOS) if False else im, (10 + i * 270, 40))
    g.text((10 + i * 270, 345), 'ANTES' if i == 0 else '+%.1f s' % (0.4 * i), font=S, fill=(220, 220, 220))
sheet = sheet.crop((0, 0, 20 + 270 * len(names), 370))
big = Image.new('RGB', (sheet.width, sheet.height + 620), (18, 18, 26))
big.paste(sheet, (0, 0))
gg = ImageDraw.Draw(big)
for k, n in enumerate(['el-00-sem-friso', 'el-03-friso']):
    im = Image.open(os.path.join(src, n + '.png')).convert('RGB').crop(box).resize((520, 600), Image.NEAREST)
    big.paste(im, (10 + k * 540, 380))
    gg.text((10 + k * 540, 380), 'antes' if k == 0 else 'com friso (2x)', font=S, fill=(255, 255, 255))
big.save(out + '-friso-elite.png')

# Hora Parada: quadros inteiros a 50%.
seq = [('hp-00-antes', 'ANTES'), ('hp-01-esfriando', 'tempo para: 0,07 s'), ('hp-02-fria', 'tela fria'),
       ('hp-03-marcas-3-golpe-saltando', '3 marcas (golpe novo salta)'), ('hp-04-marcas-12', '12 marcas'),
       ('hp-05-estalo-000', 'ESTALO 0 ms (clarao)'), ('hp-05-estalo-030', '30 ms'), ('hp-05-estalo-060', '60 ms'),
       ('hp-05-estalo-100', '100 ms'), ('hp-05-estalo-150', '150 ms'), ('hp-05-estalo-220', '220 ms'),
       ('hp-05-estalo-300', '300 ms'), ('hp-05-estalo-450', '450 ms'), ('hp-06-depois', 'DEPOIS')]
cols, w, h = 4, 640, 360
rows = (len(seq) + cols - 1) // cols
sheet = Image.new('RGB', (cols * (w + 10) + 10, rows * (h + 34) + 44), (18, 18, 26))
g = ImageDraw.Draw(sheet)
g.text((10, 10), 'Hora Parada (versao do jam)  -  %s  -  antes, durante e depois; o HUD nao muda' % label, font=F, fill=(255, 255, 255))
for i, (n, t) in enumerate(seq):
    c, r = i % cols, i // cols
    im = Image.open(os.path.join(src, n + '.png')).convert('RGB').resize((w, h), Image.LANCZOS)
    sheet.paste(im, (10 + c * (w + 10), 44 + r * (h + 34) + 24))
    g.text((10 + c * (w + 10), 44 + r * (h + 34)), t, font=S, fill=(230, 230, 230))
sheet.save(out + '-hora-parada.png')
print('ok')
