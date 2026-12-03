"""Mede cada quadro das folhas brutas e grava uma folha de conferência (figura recortada + marcas)."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corrida_lib as cl

saida = Path(sys.argv[1])
for nome in sys.argv[2:]:
    rgb, figura, quadros = cl.carrega(nome)
    conf = np.full(rgb.shape, (39, 48, 68), np.uint8)
    conf[figura] = rgb[figura]
    im = Image.fromarray(conf)
    d = ImageDraw.Draw(im)
    print("==", nome)
    for i, q in enumerate(quadros):
        x0, y0, x1, y1 = q["caixa"]
        fx, fy = q.get("fivela", (0, 0))
        d.ellipse((fx - 5, fy - 5, fx + 5, fy + 5), outline=(255, 0, 255), width=2)
        d.line((q["cabeca_x"], y0, q["cabeca_x"], y0 + 30), fill=(0, 255, 0), width=2)
        d.line((q["tronco_x"], fy - 40, q["tronco_x"], fy - 10), fill=(0, 200, 255), width=2)
        for b in q["botas"]:
            d.rectangle((b["x0"], b["y0"], b["x1"], b["sola_y"]), outline=(255, 255, 0))
            d.line((b["sola_x"] - 12, b["sola_y"] + 3, b["sola_x"] + 12, b["sola_y"] + 3), fill=(255, 60, 60), width=3)
        botas = " ".join("(x%.0f y%d a%d)" % (b["sola_x"] - fx, b["sola_y"], b["area"]) for b in q["botas"])
        print("q%d caixa %s topo %d base %d alt %d | fivela (%.0f,%.0f) a%d | cabeca dx %.0f larg %d | tronco dx %.0f | botas(dx da fivela) %s" % (
            i, q["caixa"], y0, y1 - 1, y1 - y0, fx, fy, q.get("fivela_area", 0), q["cabeca_x"] - fx, q["cabeca_larg"], q["tronco_x"] - fx, botas))
    im.save(saida / f"conf_{nome}.png")
