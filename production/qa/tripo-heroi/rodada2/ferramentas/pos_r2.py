"""pos_r2.py <entrada_4x.png...> --saida <png> [--contorno 1]
Reduz quadros de 1024 para 256 (media 4x4 com alfa pre-multiplicado, alfa duro em
0,5) e monta uma tira na ordem dada. Com --contorno 1, o contorno de fora fica
exato em 2 px #0B0C16 (1 px fora + 1 px dentro da silhueta); as linhas de dentro
sao as do casco invertido, do proprio render. --contorno fora: so o anel de
fora (o de dentro e o proprio casco)."""
import sys
import numpy as np
from PIL import Image
args = sys.argv[1:]
saida = args[args.index("--saida") + 1]
modo = args[args.index("--contorno") + 1] if "--contorno" in args else "0"
contorno = modo in ("1", "fora")
ents = [a for a in args if a.endswith(".png") and a != saida]
TINTA = np.array([11, 12, 22], np.float32)
PISO = float(args[args.index("--piso") + 1]) if "--piso" in args else 27.0


def reduz(caminho):
    a = np.asarray(Image.open(caminho).convert("RGBA"), np.float32) / 255.0
    h, w = a.shape[:2]
    pm = a[..., :3] * a[..., 3:4]
    pm = pm.reshape(h // 4, 4, w // 4, 4, 3).mean((1, 3))
    al = a[..., 3].reshape(h // 4, 4, w // 4, 4).mean((1, 3))
    rgb = np.where(al[..., None] > 1e-4, pm / np.maximum(al[..., None], 1e-4), 0)
    dura = al >= 0.5
    # tinta do casco (cor ~#0B0C16 no 4x): o pixel 1x e tinta se metade do bloco for
    tinta4 = (np.abs(a[..., :3] * 255.0 - TINTA).max(-1) < 12) & (a[..., 3] > 0.5)
    tinta = tinta4.reshape(h // 4, 4, w // 4, 4).mean((1, 3)) >= 0.5
    rgb = np.clip(rgb * 255.0, 0, 255)
    # piso de luz (L* PISO) nas cores que nao sao tinta: pano escuro nao vira contorno
    lin = np.where(rgb / 255.0 <= 0.04045, rgb / 255.0 / 12.92, ((rgb / 255.0 + 0.055) / 1.055) ** 2.4)
    Y = lin @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    Yt = ((PISO + 16.0) / 116.0) ** 3
    k = np.where((Y < Yt) & ~tinta, Yt / np.maximum(Y, 1e-4), 1.0)
    lin = np.where((Y < 1e-4)[..., None] & ~tinta[..., None], Yt, lin * k[..., None])
    lin = np.clip(lin, 0, 1)
    rgb = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055) * 255.0
    if "--sem_snap" not in args:
        rgb[tinta] = TINTA
    out = np.zeros((h // 4, w // 4, 4), np.float32)
    out[..., :3] = rgb
    out[..., 3] = dura * 255.0
    if contorno:
        m = dura
        viz = np.zeros_like(m)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            viz |= np.roll(np.roll(m, dy, 0), dx, 1)
        fora = viz & ~m
        dentro_borda = np.zeros_like(m)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            dentro_borda |= ~np.roll(np.roll(m, dy, 0), dx, 1)
        dentro_borda &= m
        for sel in ((fora, dentro_borda) if modo == "1" else (fora,)):
            out[sel, :3] = TINTA
            out[sel, 3] = 255.0
    return out.astype(np.uint8)


quadros = [reduz(c) for c in ents]
Image.fromarray(np.concatenate(quadros, 1), "RGBA").save(saida)
print("ok", saida, len(quadros))
