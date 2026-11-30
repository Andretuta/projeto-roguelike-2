#!/usr/bin/env python3
"""montar_previa.py - prévia das engrenagens do Blender (tira, GIF, lado a lado).

Do [2] Artista Técnico (30/11/2026). Lê os quadros de tools/blender/engrenagens.py
(em 2x) e escreve em production/qa/evidence/engrenagens-blender/:
  tiras-1x/<id>_cor_1x.png e <id>_normal_1x.png   todos os quadros do laço, 1x, lado a lado
  G_um-dente_1x.png                               os 12 quadros de um dente da G (1x)
  G_giro_1x.gif / G_giro_2x.gif                   o laço inteiro da G
  trio_giro_1x.gif                                G, M e P engrenando (180 graus da G; fecha sem emenda)
  lado-a-lado.png                                 engrenagem de hoje no jogo (close 2x) x render novo (2x)
  normais.png                                     cor x passe de normais x luz de teste pelas normais
Uso (na raiz do projeto): python tools/blender/montar_previa.py
"""

from __future__ import annotations

import json
import os

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
EVID = os.path.join(ROOT, "production", "qa", "evidence", "engrenagens-blender")
SRC = os.path.join(EVID, "quadros")
WALL = (34, 44, 92, 255)  # azul da parede do Salão (aprox.), só para a prévia


def info(gid: str) -> dict:
    with open(os.path.join(SRC, gid, "info.json"), encoding="utf-8") as f:
        return json.load(f)


def frames(gid: str, kind: str, scale: int = 1) -> list[Image.Image]:
    meta = info(gid)
    out = []
    for k in range(meta["frames"]):
        im = Image.open(os.path.join(SRC, gid, f"{kind}_{k:04d}.png")).convert("RGBA")
        if scale != meta["scale"]:
            w, h = meta["canvas_1x"]
            im = im.resize((w * scale, h * scale), Image.LANCZOS)
        out.append(im)
    return out


def strip(images: list[Image.Image]) -> Image.Image:
    w, h = images[0].size
    out = Image.new("RGBA", (w * len(images), h), (0, 0, 0, 0))
    for i, im in enumerate(images):
        out.paste(im, (i * w, 0))
    return out


def on_wall(im: Image.Image, color=WALL) -> Image.Image:
    bg = Image.new("RGBA", im.size, color)
    bg.alpha_composite(im)
    return bg.convert("RGB")


def save_gif(images: list[Image.Image], path: str, fps: int) -> None:
    rgb = [im.convert("P", palette=Image.ADAPTIVE, colors=255) for im in images]
    rgb[0].save(path, save_all=True, append_images=rgb[1:], duration=int(1000 / fps), loop=0, disposal=1)


def main() -> None:
    os.makedirs(os.path.join(EVID, "tiras-1x"), exist_ok=True)
    sets = {}
    for gid in ("G", "M", "P"):
        cor = frames(gid, "cor", 1)
        nor = frames(gid, "normal", 1)
        sets[gid] = cor
        strip(cor).save(os.path.join(EVID, "tiras-1x", f"{gid}_cor_1x.png"))
        strip(nor).save(os.path.join(EVID, "tiras-1x", f"{gid}_normal_1x.png"))
    # Um dente da G (12 quadros) sobre a cor da parede.
    g = info("G")
    per = g["frames_per_tooth"]
    on_wall(strip(sets["G"][:per])).save(os.path.join(EVID, "G_um-dente_1x.png"))
    save_gif([on_wall(im) for im in sets["G"]], os.path.join(EVID, "G_giro_1x.gif"), 12)
    save_gif([on_wall(im) for im in frames("G", "cor", 2)], os.path.join(EVID, "G_giro_2x.gif"), 12)
    # Trio engrenando: posições do mecanismo de 3 engrenagens do kit, refeitas para
    # o passo novo (distância entre eixos = soma dos raios primitivos), no plano da
    # parede e projetadas: x -> (0,7071; 0,3536), y -> (0; 1).
    face = {"G": (-63.0, 0.0), "M": (65.6, 153.2), "P": (136.1, 31.1)}
    proj = {k: (x * 0.7071, x * 0.3536 + y) for k, (x, y) in face.items()}
    canvas = (560, 560)
    origin = (190, 150)
    loop = 72  # 180 graus da G em passos de 2,5 graus; M anda 240 e P 360
    speed = {"G": 2, "M": -2, "P": 2}  # quadros do laço de cada uma por quadro do GIF
    gifs = []
    for t in range(loop):
        im = Image.new("RGBA", canvas, WALL)
        for gid in ("G", "M", "P"):
            meta = info(gid)
            n = meta["frames"]
            idx = (speed[gid] * t) % n
            pic = sets[gid][idx]
            px, py = meta["pivot_1x"]
            x = int(round(origin[0] + proj[gid][0] - px))
            y = int(round(origin[1] + proj[gid][1] - py))
            im.alpha_composite(pic, (x, y))
        gifs.append(im.convert("RGB"))
    save_gif(gifs, os.path.join(EVID, "trio_giro_1x.gif"), 20)
    gifs[0].save(os.path.join(EVID, "trio_quadro0_1x.png"))
    # Lado a lado com a engrenagem de hoje (close do jogo com zoom 2).
    close = os.path.join(ROOT, "production", "qa", "evidence", "salao-ajustes", "engrenagem-close-1.png")
    if os.path.exists(close):
        now = Image.open(close).convert("RGB").crop((585, 200, 855, 600))
        # As fotos do jogo saem em 1280x720 para a tela base de 1920x1080: o close
        # com zoom 2 mostra 1,333 px por px do jogo. O render 2x é reduzido a 2/3.
        new = on_wall(frames("G", "cor", 2)[0])
        new = new.resize((new.width * 2 // 3, new.height * 2 // 3), Image.LANCZOS)
        left, top = (new.width - 270) // 2, (new.height - 400) // 2
        new = new.crop((left, top, left + 270, top + 400))
        side = Image.new("RGB", (270 * 2 + 10, 420), (0, 0, 0))
        side.paste(now, (0, 20))
        side.paste(new, (280, 20))
        d = ImageDraw.Draw(side)
        d.text((4, 4), "hoje no jogo (sprite girando, close 2x)", fill=(255, 255, 0))
        d.text((284, 4), "Blender: toon + contorno (2x)", fill=(255, 255, 0))
        side.save(os.path.join(EVID, "lado-a-lado.png"))
    # Normais: cor, passe de normais e uma luz de teste vinda da direita, só pelas normais.
    c = frames("G", "cor", 1)[0]
    nrm = frames("G", "normal", 1)[0]
    arr = np.asarray(nrm).astype(np.float32) / 255.0
    n = arr[..., :3] * 2.0 - 1.0
    light = np.array([0.7, 0.3, 0.65])
    light /= np.linalg.norm(light)
    lam = np.clip((n * light).sum(-1), 0, 1)
    test = np.zeros_like(arr)
    test[..., :3] = lam[..., None] * np.array([1.0, 0.85, 0.6])
    test[..., 3] = arr[..., 3]
    test_im = Image.fromarray((test * 255).astype(np.uint8), "RGBA")
    sheet = Image.new("RGB", (c.width * 3 + 20, c.height), (0, 0, 0))
    sheet.paste(on_wall(c), (0, 0))
    sheet.paste(on_wall(nrm, (128, 128, 255, 255)), (c.width + 10, 0))
    sheet.paste(on_wall(test_im, (20, 20, 30, 255)), (2 * c.width + 20, 0))
    sheet.save(os.path.join(EVID, "normais.png"))
    print("prévia pronta em", EVID)


if __name__ == "__main__":
    main()
