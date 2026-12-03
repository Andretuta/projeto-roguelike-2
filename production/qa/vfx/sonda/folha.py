"""Folha de comparação: por efeito, linha maneki (ink) x linha placeholder, mesmos tempos.
uso: python -I folha.py <pasta_fotos> <saida.png> <titulo>"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont

src, out, title = sys.argv[1], sys.argv[2], sys.argv[3]
TIMES = [20, 50, 80, 120, 180, 260, 400, 600]
EFF = [('hit_spark_2d', 'faisca (spark)'), ('slash_smear_2d', 'corte (slash)'), ('shockwave_2d', 'anel (ring)')]
C = 300
font = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 18)
small = ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf', 15)
pts = json.load(open(os.path.join(src, 'pontos.json')))['pontos']
W = 150 + C * len(TIMES)
H = 50 + len(EFF) * (2 * C + 40)
sheet = Image.new('RGB', (W, H), (18, 18, 26))
g = ImageDraw.Draw(sheet)
g.text((10, 10), title, font=font, fill=(255, 255, 255))
for k, t in enumerate(TIMES):
    g.text((150 + k * C + 6, 30), '%d ms' % t, font=small, fill=(200, 200, 200))
y = 50
for name, ph in EFF:
    x0, y0 = pts[name]
    cy = y0 - 40 if name == 'shockwave_2d' else y0
    box = (int(x0 - C / 2), int(cy - C / 2), int(x0 + C / 2), int(cy + C / 2))
    for row, (kind, label) in enumerate((('maneki', name + '\nink'), ('placeholder', 'placeholder\n' + ph))):
        g.multiline_text((8, y + row * C + 8), label, font=small, fill=(255, 255, 255))
        for k, t in enumerate(TIMES):
            im = Image.open(os.path.join(src, '%s-%s-%03d.png' % (name, kind, t))).convert('RGB').crop(box)
            sheet.paste(im, (150 + k * C, y + row * C))
    y += 2 * C + 40
sheet.save(out)
print('ok', out, sheet.size)
