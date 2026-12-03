"""Acaba a corrida norte r2 em prova, mantendo pernas e passada desenhadas."""
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corrida_lib as cl
import fazer_tira as ft

ROOT = cl.PROJ
SRC = ROOT / "assets/art/concept/brutos-ilustrador/char_heroi_corrida_n_r2.png"
Q = 256
SCALE = .41


def run(dest):
    dest.mkdir(parents=True, exist_ok=True)
    (dest / ".gdignore").touch(exist_ok=True)
    rgb, _, qs = cl.carrega("n_r2")
    if len(qs) != 10:
        raise ValueError("Esperados 10 quadros")
    frames = []
    leg_factors = []
    for i, q in enumerate(qs):
        a, (x0, y0) = ft.quadro_rgba(rgb, q)
        fx, fy = q["fivela"]
        if i in (0, 1, 2, 5, 6, 7):
            factor = (224 - 139) / (SCALE * (q["base"] - fy))
            a = ft.estica_pernas(a, int(round(fy - y0)), factor)
        else:
            factor = 1.0
        leg_factors.append(round(float(factor), 4))
        rendered = ft.registra(a, (fx - x0 + .5, fy - y0 + .5), (128.5, 139.5), SCALE)
        frames.append(ft.tinta_e_contorno(rendered))
    frames, adjustment = cl.act.ajustar_traco(frames)
    name = "char_heroi_corrida_norte_256"
    paths = [dest / f"{name}.png", dest / f"{name}_medidas.json", dest / f"{name}_conferencia_2x.png", dest / f"{name}.gif"]
    if any(p.exists() for p in paths):
        raise FileExistsError("Prova existente; use outra pasta")
    Image.fromarray(np.concatenate(frames, axis=1)).save(paths[0])
    rows = []
    contact = Image.new("RGB", (5 * Q * 2, 2 * Q * 2), "#273044")
    draw = ImageDraw.Draw(contact)
    for i, (q, arr) in enumerate(zip(qs, frames)):
        y, x = np.where(arr[..., 3] == 255)
        soles = ft.solas(arr)
        rows.append({"quadro": i, "caixa_bruta": q["caixa"], "topo": int(y.min()), "base": int(y.max()),
                     "cabeca_x_bruta": round(q["cabeca_x"], 1), "fivela_bruta": [round(float(v), 1) for v in q["fivela"]],
                     "solas": soles, "apoio_previsto": i in (0, 1, 2, 5, 6, 7),
                     "apoio_confirmado": None, "fator_perna": leg_factors[i]})
        ox, oy = (i % 5) * Q * 2, (i // 5) * Q * 2
        draw.line((ox, oy + 224 * 2, ox + Q * 2, oy + 224 * 2), fill="#ad4747")
        draw.line((ox + 128 * 2, oy, ox + 128 * 2, oy + Q * 2), fill="#58647b")
        im = Image.fromarray(arr).resize((Q * 2, Q * 2), Image.Resampling.NEAREST)
        contact.paste(im, (ox, oy), im)
        draw.text((ox + 7, oy + 7), f"q{i}", fill="white")
    paths[1].write_text(json.dumps({"vista": "norte", "fonte": str(SRC.relative_to(ROOT)),
                              "sha256_fonte": hashlib.sha256(SRC.read_bytes()).hexdigest(),
                              "escala_fixa": SCALE, "ancora_fivela": [128, 139], "ajuste_traco": adjustment,
                              "pivo": [128, 224], "passada_px": None,
                              "nota_passada": "Programador mede na sonda do jogo apos visto; nenhuma perna foi esticada.",
                              "quadros": rows}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    contact.save(paths[2])
    images = [Image.fromarray(f) for f in frames]
    images[0].save(paths[3], save_all=True, append_images=images[1:], duration=50, disposal=2, loop=0)
    print(json.dumps({"topos": [r["topo"] for r in rows], "bases": [r["base"] for r in rows],
                      "solas": [r["solas"] for r in rows]}, ensure_ascii=False))


if __name__ == "__main__":
    run(Path(sys.argv[1]))
