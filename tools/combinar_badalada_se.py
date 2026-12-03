"""Prova da Badalada SE: q1-4 da r2 aprovada e q5-6 do idle SE instalado."""
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parent))
import arte_qc

ROOT = Path(__file__).resolve().parents[1]
OLD = ROOT / "assets/art/characters/prova-2d/badalada-se-r2-r3/char_heroi_especial_se_256.png"
# Chefe, 02/12 15:40 (correção do Diretor de Arte): o idle se é do desenho ANTIGO do herói; q5-q6 vêm do idle s
# (desenho novo) até existir o idle se novo. 2º argumento opcional: a vista do idle (padrão s).
IDLE_VISTA = sys.argv[2] if len(sys.argv) > 2 else "s"
IDLE = ROOT / f"assets/art/characters/char_heroi_idle_{IDLE_VISTA}_256.png"


def frame(sheet, i):
    return sheet.crop((i * 256, 0, (i + 1) * 256, 256)).convert("RGBA")


def contact(frames, factor=2):
    out = Image.new("RGB", (3 * 256 * factor, 2 * 256 * factor), "#273044")
    d = ImageDraw.Draw(out)
    for i, im in enumerate(frames):
        x, y = (i % 3) * 256 * factor, (i // 3) * 256 * factor
        d.line((x, y + 224 * factor, x + 256 * factor, y + 224 * factor), fill="#a14646")
        d.line((x + 128 * factor, y, x + 128 * factor, y + 256 * factor), fill="#58647b")
        scaled = im.resize((256 * factor, 256 * factor), Image.Resampling.NEAREST)
        out.paste(scaled, (x, y), scaled)
        d.text((x + 6, y + 5), f"q{i + 1}: {'r2' if i < 4 else 'idle ' + IDLE_VISTA}", fill="white")
    return out


def run(dest):
    dest.mkdir(parents=True, exist_ok=True)
    (dest / ".gdignore").touch(exist_ok=True)
    a, b = Image.open(OLD).convert("RGBA"), Image.open(IDLE).convert("RGBA")
    frames = [frame(a, i) for i in range(4)]
    for i in (0, 3):
        shifted = Image.new("RGBA", (256, 256))
        shifted.alpha_composite(frame(b, i), (0, -3))
        pixels = np.array(shifted)
        mask = pixels[..., 3] >= 128
        pixels[..., 3] = np.where(mask, 255, 0)
        interior = arte_qc.erode(arte_qc.erode(mask))
        pixels[mask & ~interior, :3] = arte_qc.TINTA
        pixels[~mask] = 0
        frames.append(Image.fromarray(pixels))
    name = "char_heroi_especial_se_256"
    outputs = [dest / f"{name}.png", dest / f"{name}.gif", dest / f"{name}_conferencia_2x.png",
               dest / f"{name}_medidas.json", dest / "fontes.json"]
    if any(f.exists() for f in outputs):
        raise FileExistsError("Prova ja existe; use outra pasta")
    Image.fromarray(np.concatenate([np.asarray(f) for f in frames], axis=1)).save(outputs[0])
    frames[0].save(outputs[1], save_all=True, append_images=frames[1:], duration=83, loop=0, disposal=2)
    contact(frames).save(outputs[2])
    measures = []
    for i, im in enumerate(frames):
        arr = np.asarray(im)
        yy, xx = np.where(arr[..., 3] == 255)
        measures.append({"quadro": i + 1, "fonte": "r2" if i < 4 else "idle SE instalado",
                         "quadro_fonte": i + 1 if i < 4 else (1 if i == 4 else 4),
                         "caixa": [int(xx.min()), int(yy.min()), int(xx.max() + 1), int(yy.max() + 1)],
                         "altura_px": int(yy.max() - yy.min() + 1), "sola_y": int(yy.max()),
                         "alfa_parcial_px": int(((arr[..., 3] > 0) & (arr[..., 3] < 255)).sum())})
    outputs[3].write_text(json.dumps({"pivo": [128, 224], "quadros": measures}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    outputs[4].write_text(json.dumps({"fontes": [
        {"arquivo": str(OLD.relative_to(ROOT)), "sha256": hashlib.sha256(OLD.read_bytes()).hexdigest(), "quadros": [1, 2, 3, 4]},
        {"arquivo": str(IDLE.relative_to(ROOT)), "sha256": hashlib.sha256(IDLE.read_bytes()).hexdigest(), "quadros_fonte": [1, 4], "quadros_saida": [5, 6], "deslocamento_y_px": -3, "alfa": "binario", "contorno": "2px"}],
        "decisao": "Recuperacao q5/q6 usa guarda do idle SE instalado; a r3 desenhada foi reprovada."}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(measures, ensure_ascii=False))


if __name__ == "__main__":
    run(Path(sys.argv[1]))
