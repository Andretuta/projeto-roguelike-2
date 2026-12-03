# Junta as 6 fotos de fotos_modelo.py numa folha. Uso: python -I folha.py <pasta> <prefixo>
import sys, os
from PIL import Image, ImageDraw
pasta, pref = sys.argv[1], sys.argv[2]
nomes = ['1_ladoA','2_ladoB','3_perfil1','4_perfil2','5_tres_quartos_A','6_tres_quartos_B']
o = Image.new('RGB', (450*6, 600+30), (20, 22, 34)); d = ImageDraw.Draw(o)
for i, n in enumerate(nomes):
    o.paste(Image.open(os.path.join(pasta, '%s_%s.png' % (pref, n))).resize((450, 600), Image.LANCZOS), (i*450, 30))
    d.text((i*450+8, 8), n, fill=(230, 230, 230))
p = os.path.join(pasta, '%s_folha_6_lados_2700x630.png' % pref); o.save(p); print(p)
