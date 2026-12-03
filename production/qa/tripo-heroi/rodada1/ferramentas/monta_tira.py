import sys
from PIL import Image
# monta_tira.py <pasta> <prefixo> <dir> <n> <saida.png>
pasta, pre, d, n, saida = sys.argv[1:6]
n = int(n)
t = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
for k in range(n):
    im = Image.open("%s/%s_%s_%02d.png" % (pasta, pre, d, k)).convert("RGBA")
    a = im.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    im.putalpha(a)
    px = Image.new("RGBA", im.size, (0, 0, 0, 0)); px.paste(im, (0, 0), a)
    t.paste(px, (256 * k, 0))
t.save(saida)
