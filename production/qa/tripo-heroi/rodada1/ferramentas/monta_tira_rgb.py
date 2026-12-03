import sys
from PIL import Image
pasta, pre, d, n, saida = sys.argv[1:6]
n = int(n)
t = Image.new("RGB", (256 * n, 256), (128, 128, 255))
for k in range(n):
    t.paste(Image.open("%s/%s_%s_%02d.png" % (pasta, pre, d, k)).convert("RGB"), (256 * k, 0))
t.save(saida)
