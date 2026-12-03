"""Folha lado a lado dos efeitos livres: codigo x kenney x pvfx no mesmo instante ([2] Artista Técnico, 02/12/2026).

Uso: python -I tools/vfx_livres/compara.py <prefixo> <saida.png> <t1,t2,...> [zoom] [x0,y0,x1,y1]
  <prefixo>: as pastas <prefixo>_codigo, <prefixo>_kenney, <prefixo>_pvfx (rodadas de tests/playtest/vfx_livres)
  tempos em segundos de jogo; em cada linha, um recorte de cada fonte (o quadro mais perto do tempo)
  zoom padrão 2 (vizinho mais próximo); recorte padrão 100,70,540,340 dentro do 640x400 gravado
"""
import json
import os
import sys

from PIL import Image, ImageDraw


def main():
    prefix, out, times = sys.argv[1], sys.argv[2], [float(t) for t in sys.argv[3].split(",")]
    zoom = int(sys.argv[4]) if len(sys.argv) > 4 else 2
    box = tuple(int(v) for v in sys.argv[5].split(",")) if len(sys.argv) > 5 else (100, 70, 540, 340)
    cols = [("codigo", "o de antes (código)"), ("kenney", "Kenney (partículas HD)"), ("pvfx", "PVFX (pixel)")]
    runs = {}
    for key, _ in cols:
        folder = "%s_%s" % (prefix, key)
        info = json.load(open(os.path.join(folder, "vfx_livres.json"), encoding="utf-8"))
        runs[key] = (folder, info["quadros_lista"])
    w, h = (box[2] - box[0]) * zoom, (box[3] - box[1]) * zoom
    sheet = Image.new("RGB", (w * len(cols) + 6 * (len(cols) - 1), (h + 16) * len(times)), (40, 40, 40))
    draw = ImageDraw.Draw(sheet)
    for r, t in enumerate(times):
        for c, (key, label) in enumerate(cols):
            folder, frames = runs[key]
            n = min(frames, key=lambda q: abs(q["t"] - t))["n"]
            im = Image.open(os.path.join(folder, "f_%04d.png" % n)).convert("RGB").crop(box)
            im = im.resize((w, h), Image.NEAREST)
            x, y = c * (w + 6), r * (h + 16)
            sheet.paste(im, (x, y + 16))
            draw.text((x + 4, y + 2), "%s   t=%.2f s" % (label, t), fill=(255, 255, 255))
    sheet.save(out)
    print(out, sheet.size)


if __name__ == "__main__":
    main()
