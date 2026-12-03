#!/usr/bin/env python3
import glob
import hashlib
import os
import struct
from PIL import Image

ROOT = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"

def bin_chunk(fn):
    d = open(os.path.join(ROOT, "assets/art/concept/tripo-heroi", fn), "rb").read()
    jlen = struct.unpack_from("<I", d, 12)[0]
    off = 20 + jlen
    blen = struct.unpack_from("<I", d, off)[0]
    return d[off + 8:off + 8 + blen]

bs = bin_chunk("heroi_capa_golpe_slash_tripo_v1_clip.glb")
bc = bin_chunk("heroi_capa_golpe_chop_tripo_v1_clip.glb")
print("SLASH_VS_CHOP_BIN:", len(bs), len(bc), "IDENTICAL=", bs == bc)

print("=== TRIPO GLB HASHES ===")
for p in sorted(glob.glob(os.path.join(ROOT, "assets/art/concept/tripo-heroi/*.glb"))):
    h = hashlib.sha256(open(p, "rb").read()).hexdigest()[:16]
    print(f"{os.path.basename(p):46s} {os.path.getsize(p):9d} sha256={h}")

print("\n=== R4 HERO FILES (ATUAL NO JOGO) ===")
pngs = sorted(glob.glob(os.path.join(ROOT, "assets/art/characters/char_heroi_*.png")))
tot_png = tot_ctex = tot_vram = tot_frames = 0
for p in pngs:
    sz = os.path.getsize(p)
    w, h = Image.open(p).size
    vram = w * h * 4
    tot_png += sz
    tot_vram += vram
    if "_n_" not in os.path.basename(p):
        tot_frames += (w // 256) * (h // 256)
    imp = p + ".import"
    ctex_sz = 0
    if os.path.exists(imp):
        for line in open(imp, encoding="utf-8"):
            if line.startswith("path") and "res://" in line:
                rel = line.split('"')[1].replace("res://", "")
                cp = os.path.join(ROOT, rel)
                if os.path.exists(cp):
                    ctex_sz += os.path.getsize(cp)
    tot_ctex += ctex_sz
    print(f"{os.path.basename(p):42s} {w:4d}x{h:<3d} png={sz/1024:6.1f}KB ctex={ctex_sz/1024:6.1f}KB vram={vram/1048576:5.2f}MB")

print(f"\nTOTAL R4 ({len(pngs)} arquivos, {tot_frames} quadros cor): "
      f"png={tot_png/1048576:.2f}MB ctex={tot_ctex/1048576:.2f}MB vram={tot_vram/1048576:.2f}MB")
