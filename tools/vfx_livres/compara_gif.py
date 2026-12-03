"""GIF lado a lado (codigo | kenney | pvfx) de uma cena da sonda tests/playtest/vfx_livres ([2] Artista Técnico, 02/12/2026).

Uso: python -I tools/vfx_livres/compara_gif.py <prefixo> <saida.gif> <t0> <t1> [ms por quadro] [x0,y0,x1,y1]
Os quadros foram gravados a 1/4 de velocidade e a cada 1/45 s de jogo; 40 ms por quadro dá meia velocidade real.
"""
import json
import os
import sys

from PIL import Image, ImageDraw


def main():
    prefix, out, t0, t1 = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
    ms = int(sys.argv[5]) if len(sys.argv) > 5 else 40
    box = tuple(int(v) for v in sys.argv[6].split(",")) if len(sys.argv) > 6 else (100, 70, 540, 340)
    cols = [("codigo", "antes (código)"), ("kenney", "Kenney (HD)"), ("pvfx", "PVFX (pixel)")]
    runs = {k: (f"{prefix}_{k}", json.load(open(f"{prefix}_{k}/vfx_livres.json", encoding="utf-8"))["quadros_lista"]) for k, _ in cols}
    w, h = box[2] - box[0], box[3] - box[1]
    pages = []
    step = 1.0 / 45.0
    t = t0
    while t <= t1:
        page = Image.new("RGB", (w * 3 + 8, h + 14), (40, 40, 40))
        d = ImageDraw.Draw(page)
        for c, (k, label) in enumerate(cols):
            folder, frames = runs[k]
            n = min(frames, key=lambda q: abs(q["t"] - t))["n"]
            page.paste(Image.open(os.path.join(folder, "f_%04d.png" % n)).convert("RGB").crop(box), (c * (w + 4), 14))
            d.text((c * (w + 4) + 4, 2), label, fill=(255, 255, 255))
        pages.append(page.convert("P", palette=Image.ADAPTIVE, colors=96))
        t += step
    pages[0].save(out, save_all=True, append_images=pages[1:], duration=ms, loop=0, optimize=False)
    print(out, len(pages), "quadros")


if __name__ == "__main__":
    main()
