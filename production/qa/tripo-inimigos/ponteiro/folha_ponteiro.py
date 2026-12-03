"""folha_ponteiro.py - 16 direções do ponteiro sobre o chão escuro, 1x / 3x, com o retângulo vermelho de hoje (56x16) para comparar.
python -I folha_ponteiro.py <tiras_grade> <saida_prefixo>"""
import sys, os
from PIL import Image, ImageDraw
g, pref = sys.argv[1:3]
BG = (42, 44, 54, 255)
for esc in (1, 3):
    W, H = 128 * esc, 96 * esc
    im = Image.new("RGBA", (W * 8, H * 2 + 40 * esc), BG)
    d = ImageDraw.Draw(im)
    for i in range(16):
        f = Image.open(os.path.join(g, f"proj_ponteiro_voo_d{i:02d}_256.png")).convert("RGBA").crop((64, 80, 192, 176))
        if esc != 1: f = f.resize((W, H), Image.NEAREST)
        x, y = (i % 8) * W, (i // 8) * H
        im.alpha_composite(f, (x, y)); d.text((x + 3, y + 2), f"d{i:02d} {i*22.5:g}°", fill=(255, 255, 0, 255))
    # placeholder de hoje: 56x16 vermelho com tinta
    y0 = H * 2 + 6 * esc
    d.rectangle([4 * esc, y0, (4 + 62) * esc, y0 + 22 * esc], fill=(11, 12, 22, 255)); d.rectangle([7 * esc, y0 + 3 * esc, (7 + 56) * esc, y0 + 19 * esc], fill=(200, 40, 40, 255))
    d.text((80 * esc, y0 + 4 * esc), "hoje: retângulo vermelho 56x16", fill=(255, 255, 255, 255))
    im.convert("RGB").save(f"{pref}_{esc}x.png"); print(im.size)
