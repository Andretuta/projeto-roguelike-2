"""Acaba as seis tiras SE do Vigia em pasta de prova; nao instala no jogo.

python -I -B tools/acabar_vigia_2d.py <pasta_de_prova>
"""
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools/heroi_corrida"))
import acabar_tira_2d as ac
import arte_conserta
import arte_qc
from corrida_lib import recorta_fundo

SRC = ROOT / "assets/art/concept/brutos-ilustrador"
ANIMS = {"idle": ("idle_se_r2", [0, 1, 2, 3]),
         "andar": ("andar_se_r2", list(range(6))),
         "aviso": ("aviso_se_r1", [0, 1, 2, 3]),
         "golpe_a": ("golpe_a_se_r1", list(range(6))),
         "dano": ("dano_se_r1", [0, "dano_q2_se_r2"]),
         "morte": ("morte_se_r1", [0, 1, 2, 3, 5, 5])}
SIZE = 512
PIVOT = (256, 468)  # o pivô do bloco vigia em actor_sprites.json (chefe, 02/12: era 448)


def bbox(mask):
    y, x = np.where(mask)
    if not len(x):
        raise ValueError("Recorte vazio")
    return (int(x.min()), int(y.min()), int(x.max()) + 1, int(y.max()) + 1)


def extract(rgb, index):
    x0, y0 = (index % 3) * 512, (index // 3) * 512
    # A grade cinza ocupa as bordas das celulas; 8 px internos bastam.
    cell = rgb[y0 + 8:y0 + 504, x0 + 8:x0 + 504]
    mask, _ = recorta_fundo(cell)
    return cell, mask


def render(rgb, mask, scale):
    bb = bbox(mask)
    center = (bb[0] + bb[2] - 1) / 2
    bottom = bb[3] - 1
    raw = np.zeros((*mask.shape, 4), np.uint8)
    raw[..., :3][mask] = rgb[mask]
    raw[..., 3][mask] = 255
    dx = center + .5 - (PIVOT[0] + .5) / scale
    dy = bottom + .5 - (PIVOT[1] + .5) / scale
    image = Image.fromarray(raw).transform((SIZE, SIZE), Image.Transform.AFFINE,
                                            (1/scale, 0, dx, 0, 1/scale, dy), Image.Resampling.BICUBIC)
    arr = np.array(image)
    m = arr[..., 3] >= 128
    arr[..., 3] = np.where(m, 255, 0)
    # Teto de luz para casco, mostrador e chave; nao desloca matiz.
    lum = arte_qc.lab(arr[..., :3])[..., 0]
    cap = float(arte_qc.lab1((185, 178, 160))[0])
    hot = m & (lum > cap)
    arr[..., :3][hot] = np.clip(arr[..., :3][hot].astype(float) * ((cap - .5) / lum[hot])[:, None], 0, 255).astype(np.uint8)
    inner = arte_qc.erode(arte_qc.erode(m))
    arr[m & ~inner, :3] = arte_qc.TINTA
    arr[~m] = 0
    # Chefe, 02/12: a folha vem com traço preto de ~4 px; o padrão do jogo é tinta #0B0C16 e contorno de 2 px.
    arr = arte_conserta.tinta(arr)
    arr = arte_conserta.afina_contorno(arr, 4, 2)
    return arr


VERMELHO_PERIGO = (229, 56, 59)  # #E5383B


def ponteiros_vermelhos(frame):
    """Chefe, 02/12 (pedido do Diretor de Arte): no aviso, só os ponteiros do mostrador ficam vermelhos.
    O mostrador é a maior mancha creme do boneco; os ponteiros são o traço escuro dentro dele, longe da borda
    (os tracinhos das horas ficam na borda e não mudam). Devolve quantos px pintou."""
    from scipy import ndimage
    c = frame[..., :3].astype(np.int16)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    opaco = frame[..., 3] == 255
    creme = opaco & (r > 150) & (g > 115) & (b > 70) & (r - b > 35) & (r - g < 60)
    # os ponteiros cortam o creme em pedaços: junta com 3 px de folga antes de escolher a maior mancha
    junto = ndimage.binary_dilation(creme, iterations=3)
    rot, n = ndimage.label(junto, structure=np.ones((3, 3)))
    if not n:
        return 0
    areas = ndimage.sum(creme, rot, index=np.arange(1, n + 1))
    disco = ndimage.binary_erosion(ndimage.binary_fill_holes(rot == 1 + int(np.argmax(areas))), iterations=3)
    fundo = ndimage.distance_transform_edt(disco)
    raio = float(fundo.max())
    # escuro em relação ao creme do próprio mostrador (o ponteiro fino sai acastanhado, não preto)
    claro = float(np.median(c[disco & creme].max(-1)))
    escuro = opaco & (c.max(-1) < 0.72 * claro) & (fundo >= 0.26 * raio)
    # só o traço escuro ligado ao eixo dos ponteiros (o meio do mostrador); os tracinhos das horas ficam de fora
    pecas, k = ndimage.label(escuro, structure=np.ones((3, 3)))
    meio = fundo >= 0.70 * raio
    ligadas = np.unique(pecas[meio & escuro])
    alvo = np.isin(pecas, ligadas[ligadas > 0])
    frame[alvo, :3] = VERMELHO_PERIGO
    return int(alvo.sum())


def contact(frames, sources):
    cols = min(3, len(frames)); rows = (len(frames) + cols - 1) // cols
    out = Image.new("RGB", (cols * SIZE, rows * SIZE), "#273044")
    d = ImageDraw.Draw(out)
    for i, frame in enumerate(frames):
        x, y = (i % cols) * SIZE, (i // cols) * SIZE
        d.line((x, y + PIVOT[1], x + SIZE, y + PIVOT[1]), fill="#a44545")
        d.line((x + PIVOT[0], y, x + PIVOT[0], y + SIZE), fill="#56647c")
        im = Image.fromarray(frame)
        out.paste(im, (x, y), im)
        d.text((x + 6, y + 6), f"q{i+1} {sources[i]}", fill="white")
    return out


def run(dest):
    dest.mkdir(parents=True, exist_ok=True)
    (dest / ".gdignore").touch(exist_ok=True)
    report = {}
    idle_scale = 1.0
    for anim, (stem, indices) in ANIMS.items():
        source = SRC / f"char_vigia_{stem}.png"
        sheet = np.array(Image.open(source).convert("RGB"))
        selected = []
        for i in indices:
            if isinstance(i, int):
                rgb, mask = extract(sheet, i)
                src = source
                source_frame = i + 1
            else:
                src = SRC / f"char_vigia_{i}.png"
                rgb = np.array(Image.open(src).convert("RGB"))
                mask, _ = recorta_fundo(rgb)
                source_frame = 1
            selected.append((rgb, mask, src, source_frame))
        heights = [bbox(mask)[3] - bbox(mask)[1] for _, mask, _, _ in selected]
        scales = [300 / float(np.median(heights[:2] if anim == "morte" else heights))] * len(indices)
        if anim == "idle":
            idle_scale = scales[0]
        if anim == "dano":
            # Chefe, 02/12: as duas fontes têm tamanhos diferentes (célula de 512 e imagem solta de 1254); a mediana
            # das duas encolhia o boneco para 186 px. O q1 usa a escala do idle (mesma grade) e o q2 fica com a
            # altura do idle em pé.
            scales[0] = idle_scale
            scales[1] = 300.0 / heights[1]
        frames = [render(rgb, mask, scale) for (rgb, mask, _, _), scale in zip(selected, scales)]
        # Chefe, 02/12: a nitidez pode devolver preto puro ao traço, e tirar o preto puro baixa um pouco a
        # nitidez; as duas contas se repetem até as duas regras passarem juntas (no máximo 4 voltas).
        sharpening = []
        for _ in range(4):
            frames, metodo = ac.ajustar_traco(frames)
            sharpening.append(metodo)
            mudou = 0
            for f in frames:
                puro = (f[..., 3] == 255) & (f[..., :3].max(-1) < 14)
                f[puro, :3] = arte_qc.TINTA
                mudou += int(puro.sum())
            if metodo == "original" and mudou == 0:
                break
        sharpening = " > ".join(sharpening)
        vermelho = [0] * len(frames)
        if anim == "aviso":
            for q in (2, 3):
                vermelho[q] = ponteiros_vermelhos(frames[q])
        name = f"char_vigia_{anim}_se_512"
        files = [dest / f"{name}.png", dest / f"{name}.gif", dest / f"{name}_conferencia_1x.png",
                 dest / f"{name}_conferencia_2x.png", dest / f"{name}_medidas.json"]
        if any(f.exists() for f in files):
            raise FileExistsError(f"Ja existe {name}: use outra pasta")
        Image.fromarray(np.concatenate(frames, axis=1)).save(files[0])
        ims = [Image.fromarray(f) for f in frames]
        ims[0].save(files[1], save_all=True, append_images=ims[1:], duration=100, disposal=2, loop=0)
        sheet1 = contact(frames, [f"{src.name} q{q}" for _, _, src, q in selected])
        sheet1.save(files[2]); sheet1.resize((sheet1.width * 2, sheet1.height * 2), Image.Resampling.NEAREST).save(files[3])
        rows = []
        for i, ((rgb, mask, src, q), frame) in enumerate(zip(selected, frames)):
            bb = bbox(frame[..., 3] == 255)
            rows.append({"quadro": i+1, "fonte": str(src.relative_to(ROOT)), "fonte_quadro": q,
                         "sha256_fonte": hashlib.sha256(src.read_bytes()).hexdigest(),
                         "escala": round(scales[i], 6), "caixa": bb,
                         "altura_px": bb[3] - bb[1], "sola_y": bb[3] - 1,
                         "margem_px": min(bb[0], bb[1], SIZE - bb[2], SIZE - bb[3]),
                         "alfa_parcial_px": int(((frame[...,3] > 0) & (frame[...,3] < 255)).sum())})
        meta = {"animacao": anim, "quadros": len(frames), "pivo": PIVOT, "altura_em_pe_alvo_px": 300,
                "ajuste_nitidez": sharpening, "impacto_q": 4 if anim == "golpe_a" else None, "ponteiros_vermelhos_px": vermelho,
                "quadros_detalhe": rows}
        files[4].write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        report[anim] = {"alturas": [r["altura_px"] for r in rows], "sola_y": [r["sola_y"] for r in rows]}
    (dest / "fontes.json").write_text(json.dumps({"fontes": report, "golpe_a_impacto_q": 4,
        "morte": "q5 e q6 repetem o quadro final da fonte (q6), preservando pausa"}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False))


if __name__ == "__main__":
    run(Path(sys.argv[1]))
