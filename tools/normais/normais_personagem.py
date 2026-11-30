#!/usr/bin/env python3
"""normais_personagem.py - mapa de normais de tiras de personagem, sem janela.

Do [2] Artista Tecnico (30/11/2026). Dois caminhos, para comparar:

  sobel    nosso: volume pela distancia ate a borda da figura (forma de
           "almofada") mais o relevo da propria pintura (luz da arte e linhas
           de tinta como sulcos), derivado com Sobel. Por quadro: um quadro nao
           vaza no vizinho.
  laigter  roda o Laigter 1.14 com --no-gui (processo escondido, tempo limite)
           e copia o resultado.

E um terceiro comando, "previa", que acende as duas versoes com a mesma luz
(quente de cima a direita, ambiente azul) para escolher a melhor.

Saida: <tira>_n_<px>.png ao lado da tira (ou em --saida), RGB em convencao
OpenGL (R = x para a direita, G = y para CIMA, B = z para a camera). O
actor_sprite.gdshader decodifica assim. Fundo transparente vira (128,128,255).

Uso (na raiz do projeto):
  python tools/normais/normais_personagem.py sobel  assets/art/characters/char_heroi_*_256.png --saida <pasta>
  python tools/normais/normais_personagem.py laigter assets/art/characters/char_heroi_*_256.png --saida <pasta>
  python tools/normais/normais_personagem.py previa <tira.png> <normal_a.png> <normal_b.png> <saida.png>
"""

from __future__ import annotations

import argparse
import glob
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

LAIGTER = r"E:\ferramentas\laigter\laigter-windows\laigter.exe"

# Parametros do caminho sobel (escolhidos olhando a previa; ver o relatorio).
BEVEL_PX = 10.0       # ate onde a borda arredonda (px da arte de 256)
BEVEL_GAIN = 1.0      # forca do volume de borda
DETAIL_GAIN = 0.55    # forca do relevo da pintura
INK_GROOVE = 0.35     # tinta (escuro) afunda
STRENGTH = 2.2        # inclinacao final


def _frame_size(path: str) -> int:
    name = Path(path).stem
    try:
        return int(name.rsplit("_", 1)[-1])
    except ValueError:
        return Image.open(path).height


def sobel_frame(rgba: np.ndarray) -> np.ndarray:
    alpha = rgba[..., 3] / 255.0
    inside = alpha > 0.5
    # Volume: distancia ate a borda, com perfil de cupula (sqrt), saturado.
    dist = ndimage.distance_transform_edt(inside)
    t = np.clip(dist / BEVEL_PX, 0.0, 1.0)
    dome = np.sqrt(1.0 - (1.0 - t) ** 2)
    # Relevo da pintura: a luz pintada sobe, a tinta afunda.
    lum = (0.299 * rgba[..., 0] + 0.587 * rgba[..., 1] + 0.114 * rgba[..., 2]) / 255.0
    lum_soft = ndimage.gaussian_filter(lum, 1.2)
    ink = np.clip((0.22 - lum) / 0.22, 0.0, 1.0)
    detail = lum_soft - INK_GROOVE * ndimage.gaussian_filter(ink, 0.8)
    height = BEVEL_GAIN * dome + DETAIL_GAIN * detail * dome
    height = ndimage.gaussian_filter(height * inside, 0.9)
    dx = ndimage.sobel(height, axis=1) / 8.0
    dy = ndimage.sobel(height, axis=0) / 8.0
    nx = -dx * STRENGTH * 8.0
    ny = dy * STRENGTH * 8.0   # imagem desce em y; OpenGL sobe
    nz = np.ones_like(nx)
    length = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / length, ny / length, nz / length], axis=-1)
    n[~(alpha > 0.02)] = (0.0, 0.0, 1.0)
    return n


def encode(n: np.ndarray) -> Image.Image:
    rgb = np.clip((n * 0.5 + 0.5) * 255.0 + 0.5, 0, 255).astype(np.uint8)
    return Image.fromarray(rgb, "RGB")


def decode(path: str) -> np.ndarray:
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.float32) / 255.0
    n = rgb * 2.0 - 1.0
    return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-4)


def out_name(strip: str, folder: str | None) -> str:
    stem = Path(strip).stem
    head, px = stem.rsplit("_", 1)
    name = f"{head}_n_{px}.png"
    return os.path.join(folder or str(Path(strip).parent), name)


def cmd_sobel(strips: list[str], folder: str | None) -> None:
    for strip in strips:
        rgba = np.asarray(Image.open(strip).convert("RGBA")).astype(np.float32)
        px = _frame_size(strip)
        out = np.zeros(rgba.shape[:2] + (3,), np.float32)
        for x in range(0, rgba.shape[1], px):
            out[:, x:x + px] = sobel_frame(rgba[:, x:x + px])
        target = out_name(strip, folder)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        encode(out).save(target)
        print("sobel", target)


def cmd_laigter(strips: list[str], folder: str | None) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, "in")
        dst = os.path.join(tmp, "out")
        os.makedirs(src)
        os.makedirs(dst)
        for strip in strips:
            shutil.copy(strip, src)
        info = subprocess.STARTUPINFO()
        info.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        info.wShowWindow = 0  # SW_HIDE
        proc = subprocess.Popen([LAIGTER, "--no-gui", "-d", src, "-n", "-l", dst, "--flatten"],
                                startupinfo=info, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                creationflags=subprocess.CREATE_NO_WINDOW)
        try:
            proc.communicate(timeout=180)
        except subprocess.TimeoutExpired:
            proc.kill()
            sys.exit("laigter: tempo esgotado, processo morto")
        for strip in strips:
            made = os.path.join(dst, Path(strip).stem + "_n.png")
            if not os.path.exists(made):
                print("laigter: sem saida para", strip)
                continue
            target = out_name(strip, folder)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copy(made, target)
            print("laigter", target)


def light(rgba: np.ndarray, n: np.ndarray, warm=(1.0, 0.78, 0.48), ambient=(0.55, 0.62, 0.95),
          to_light=(0.55, 0.45, 0.70)) -> np.ndarray:
    l = np.asarray(to_light, np.float32)
    l = l / np.linalg.norm(l)
    lam = np.clip((n * l).sum(-1), 0.0, 1.0)[..., None]
    base = rgba[..., :3] / 255.0
    lit = base * (np.asarray(ambient) + np.asarray(warm) * lam * 0.9)
    return np.clip(lit, 0.0, 1.0)


def cmd_previa(strip: str, normals: list[str], target: str) -> None:
    rgba = np.asarray(Image.open(strip).convert("RGBA")).astype(np.float32)
    px = _frame_size(strip)
    rgba = rgba[:, :px * 2]
    bg = np.array([0.16, 0.19, 0.35])
    rows = [rgba[..., :3] / 255.0]
    for path in normals:
        n = decode(path)[:, :px * 2]
        rows.append(light(rgba, n))
        rows.append(n * 0.5 + 0.5)
    a = (rgba[..., 3:4] / 255.0)
    tiles = []
    for i, row in enumerate(rows):
        if i > 0 and i % 2 == 0:
            tiles.append(row)  # mapa cru, sem fundo
        else:
            tiles.append(row * a + bg * (1.0 - a))
    sheet = np.concatenate(tiles, axis=1)
    img = Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGB")
    img = img.resize((img.width * 2, img.height * 2), Image.LANCZOS)
    img.save(target)
    print("previa", target)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("cmd", choices=["sobel", "laigter", "previa"])
    parser.add_argument("files", nargs="+")
    parser.add_argument("--saida", default=None)
    args = parser.parse_args()
    files: list[str] = []
    for item in args.files:
        files.extend(sorted(glob.glob(item)) or [item])
    files = [f for f in files if "_n_" not in Path(f).name]
    if args.cmd == "sobel":
        cmd_sobel(files, args.saida)
    elif args.cmd == "laigter":
        cmd_laigter(files, args.saida)
    else:
        cmd_previa(args.files[0], args.files[1:-1], args.files[-1])


if __name__ == "__main__":
    main()
