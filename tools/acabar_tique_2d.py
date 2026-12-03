"""Monta as seis provas do Tique r3, sem escrever nas tiras oficiais.

Uso: python -I -B tools/acabar_tique_2d.py <pasta_de_prova>
"""
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools/heroi_corrida"))
import acabar_tira_2d as acabamento
import arte_qc
from corrida_lib import recorta_fundo

ANIMS = {"idle": 4, "andar": 6, "aviso": 4, "ataque": 6, "dano": 2, "morte": 6}
SOURCE = ROOT / "assets/art/concept/brutos-ilustrador"
PIVO = (128, 224)
TINTA = np.array((11, 12, 22), dtype=np.uint8)
TARGET_H = 52  # chefe, 02/12 15:30: o Diretor de Arte mandou crescer de 40 para ~52 px (lia pequeno demais no jogo)


def shell_mask(rgb, mask):
    c = rgb.astype(np.int16)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    bb = bbox(mask)
    yy = np.arange(mask.shape[0])[:, None]
    body = (yy >= bb[1] + .25 * (bb[3] - bb[1])) & (yy <= bb[1] + .85 * (bb[3] - bb[1]))
    gold = mask & body & (r > 65) & (r > g + 10) & (g > b + 12)
    if not gold.any():
        raise ValueError("Casco nao identificado")
    return gold


def bbox(mask):
    y, x = np.where(mask)
    if not len(x):
        raise ValueError("Figura vazia")
    return [int(x.min()), int(y.min()), int(x.max()) + 1, int(y.max()) + 1]


def prepare_cell(rgb, i):
    cell = rgb[(i // 3) * 512:(i // 3 + 1) * 512, (i % 3) * 512:(i % 3 + 1) * 512]
    mask, _ = recorta_fundo(cell)
    if i == 0:
        # Pontos soltos: o recorte aceita apenas componentes ligadas ao corpo.
        labels, n = ndimage.label(mask, structure=np.ones((3, 3), bool))
        if n:
            areas = np.bincount(labels.ravel())
            areas[0] = 0
            mask &= labels == areas.argmax()
    bb = bbox(mask)
    sh = bbox(shell_mask(cell, mask))
    return cell, mask, bb, sh


def render(cell, mask, bb, scale):
    # Corpo centralizado; para idle/andar o ponto inferior de contato vai ao pivo.
    cx = (bb[0] + bb[2] - 1) / 2
    by = bb[3] - 1
    rgba = np.zeros((*cell.shape[:2], 4), dtype=np.uint8)
    rgba[..., :3][mask] = cell[mask]
    rgba[..., 3][mask] = 255
    out = np.array(acabamento.renderizar(Image.fromarray(rgba), (cx, by), PIVO, scale))
    m = out[..., 3] >= 128
    out[..., 3] = np.where(m, 255, 0).astype(np.uint8)
    # Limite conservador de luz: L* <= L* de #B9B2A0; preserva olhos vermelhos.
    rgb = out[..., :3].astype(np.float32)
    L = arte_qc.lab(rgb.astype(np.uint8))[..., 0]
    teto = float(arte_qc.lab1((185, 178, 160))[0])
    hot = m & (L > teto)
    if hot.any():
        rgb[hot] *= np.clip((teto - 1) / L[hot], .0, 1)[:, None]
    # Ouro proibido literal. Um leve escurecimento tira o excesso do brilho da chave.
    banned = m & np.all(out[..., :3] == (242, 201, 76), axis=2)
    rgb[banned] *= .9
    out[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
    inner = arte_qc.erode(arte_qc.erode(m))
    out[m & ~inner, :3] = TINTA
    out[~m] = 0
    return out


def warning_eyes(frames):
    """Acende os dois olhos pequenos sem aumentar a silhueta do aviso."""
    spans = {
        1: ((133, 135, 212, 214), (139, 141, 211, 213)),
        2: ((131, 134, 212, 215), (138, 140, 209, 211)),
        3: ((131, 134, 209, 212), (138, 140, 207, 209)),
    }
    for i, pairs in spans.items():
        frame = frames[i]
        for x0, x1, y0, y1 in pairs:
            if not np.all(frame[y0:y1, x0:x1, 3] == 255):
                raise ValueError(f"Olho do aviso q{i + 1} fora da figura")
            frame[y0:y1, x0:x1, :3] = (229, 56, 59)


def run(outdir):
    outdir.mkdir(parents=True, exist_ok=True)
    (outdir / ".gdignore").touch(exist_ok=True)
    rows = []
    for anim, count in ANIMS.items():
        src = SOURCE / f"char_tique_{anim}_se_r3.png"
        data = src.read_bytes()
        raw = np.asarray(Image.open(src).convert("RGB"))
        cells = [prepare_cell(raw, i) for i in range(count)]
        heights = [bb[3] - bb[1] for _, _, bb, _ in cells]
        shell_heights = [sh[3] - sh[1] for _, _, _, sh in cells]
        shell_widths = [sh[2] - sh[0] for _, _, _, sh in cells]
        shell_ref = float(np.median(shell_widths[:2] if anim == "morte" else shell_widths))
        frames, before, frame_rows = [], [], []
        for i, (cell, mask, bb, sh) in enumerate(cells):
            base = TARGET_H / float(np.median(heights))
            scale = base * shell_ref / shell_widths[i] if anim != "morte" else base
            frame = render(cell, mask, bb, scale)
            frames.append(frame)
            # O antes usa o RGB bruto apenas na regiao do recorte, na mesma escala.
            whole = np.concatenate([cell, np.full((512, 512, 1), 255, np.uint8)], axis=2)
            before.append(acabamento.renderizar(Image.fromarray(whole), ((bb[0]+bb[2]-1)/2, bb[3]-1), PIVO, scale))
            frame_rows.append({"quadro": i + 1, "caixa_bruto": bb, "altura_bruto_px": heights[i],
                               "casco_bruto_altura_px": shell_heights[i], "casco_bruto_largura_px": shell_widths[i],
                               "escala": round(scale, 6)})
        frames, adjustment = acabamento.ajustar_traco(frames)
        if anim == "aviso":
            warning_eyes(frames)
        for row, frame in zip(frame_rows, frames):
            fbb = bbox(frame[..., 3] == 255)
            sb = bbox(shell_mask(frame[..., :3], frame[..., 3] == 255))
            row.update({"altura_final_px": fbb[3] - fbb[1], "casco_final_px": sb[3] - sb[1],
                        "casco_final_largura_px": sb[2] - sb[0], "linha_contato_y": fbb[3] - 1,
                        "margem_px": min(fbb[0], fbb[1], 256-fbb[2], 256-fbb[3])})
        stem = f"char_tique_{anim}_se_256"
        strip = outdir / f"{stem}.png"
        outputs = [strip, outdir / f"{stem}.gif", outdir / f"{stem}_antes_depois_1x.png",
                   outdir / f"{stem}_antes_depois_3x.png", outdir / f"{stem}_medidas.json"]
        if any(p.exists() for p in outputs):
            raise FileExistsError(f"Prova ja existe: {stem}; use outra pasta")
        Image.fromarray(np.concatenate(frames, axis=1)).save(strip)
        for factor in (1, 3):
            acabamento.prova(before, frames, PIVO, factor).save(outdir / f"{stem}_antes_depois_{factor}x.png")
        ims = [Image.fromarray(frame) for frame in frames]
        ims[0].save(outdir / f"{stem}.gif", save_all=True, append_images=ims[1:], duration=100, loop=0, disposal=2)
        m = {"fonte": str(src.relative_to(ROOT)), "sha256_fonte": hashlib.sha256(data).hexdigest(),
             "tira": strip.name, "pivo": PIVO, "alvo_altura_px": TARGET_H, "ajuste_nitidez": adjustment,
             "variacao_casco_px": max(x["casco_final_px"] for x in frame_rows) - min(x["casco_final_px"] for x in frame_rows),
             "quadros": frame_rows}
        if anim == "andar":
            m["passada_px"] = None
            m["passada_observacao"] = "A folha nao identifica inequivocamente os trios de patas apoiados; a linha inferior mede contato, nao distancia percorrida."
        (outdir / f"{stem}_medidas.json").write_text(json.dumps(m, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        rows.append({"animacao": anim, "quadros": count, "variacao_casco_px": m["variacao_casco_px"],
                     "alturas_px": [x["altura_final_px"] for x in frame_rows],
                     "contatos_y": [x["linha_contato_y"] for x in frame_rows]})
    (outdir / "resumo.json").write_text(json.dumps(rows, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(rows, ensure_ascii=False))


if __name__ == "__main__":
    run(Path(sys.argv[1]))
