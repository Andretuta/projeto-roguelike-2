"""Sem HDR 2D x com HDR 2D, mesmos quadros (tela inteira a 50%).
uso: python -I hdr_lado.py <pasta_sem> <pasta_com> <saida.png> <titulo>"""
import sys
from PIL import Image, ImageDraw, ImageFont
a, b, out, title = sys.argv[1:5]
N = ['00-sem-efeito', 'hit_spark_2d-maneki-020', 'hit_spark_2d-maneki-080', 'slash_smear_2d-maneki-050', 'shockwave_2d-maneki-050', 'shockwave_2d-maneki-120', 'shockwave_2d-maneki-260']
f = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 18)
s = Image.new('RGB', (1300, 50 + len(N) * 390), (18, 18, 26))
g = ImageDraw.Draw(s)
g.text((10, 10), title, font=f, fill=(255, 255, 255))
for i, n in enumerate(N):
    y = 50 + i * 390
    for k, (src, lab) in enumerate(((a, 'sem HDR 2D'), (b, 'com HDR 2D'))):
        im = Image.open('%s/%s.png' % (src, n)).convert('RGB').resize((640, 360), Image.LANCZOS)
        s.paste(im, (10 + k * 650, y + 24))
        g.text((10 + k * 650, y), '%s  -  %s' % (n, lab), font=f, fill=(220, 220, 220))
s.save(out)
print('ok', out)
