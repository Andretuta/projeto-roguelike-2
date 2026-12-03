"""Parado (idle) do herói nas vistas de frente (s), de lado (l) e de costas (norte): 6 quadros de 256 px.
Chefe, 02/12/2026 (no lugar do Acabador de Sprites, que ficou sem limite).
Uso: python -I -X utf8 fazer_parado.py <s|l|norte> <pasta de saída>

No parado os pés não saem do lugar: cada quadro é registrado pelos PÉS (meio das duas botas no eixo do
pivô, ponto mais baixo na linha do chão) com a mesma escala; só o tronco e a cabeça respiram.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fazer_tira as ft

cl = ft.cl
Q = cl.QUADRO
BASE_Y = 226  # a linha mais baixa do parado que já está no jogo (idle se/ne)

RECEITAS = {
    # escala = 142 px de altura no quadro mais baixo da respiração
    "s": {"folha": "idle_s_r2", "escala": 0.334, "calca": (1.08, 1.06, 0.88)},
    "l": {"folha": "idle_l_r2", "escala": 0.3455},
    "norte": {"folha": "idle_n_r1", "escala": 0.350},
    # 3/4 no desenho novo (Ilustrador 2D do Herói, 02/12 16:50): entram no lugar do parado se/ne antigo
    "se": {"folha": "idle_se_r3", "escala": 0.325},
    "ne": {"folha": "idle_ne_r1", "escala": 0.3455},
    # Golpe 1 no desenho novo (02/12 17:00): pés plantados como no parado, então vale o mesmo registro pelos pés.
    # "anim" troca o nome da animação; "vista" o da vista; sem "escala", o quadro "ref" fica com "alvo_px" de altura.
    "ataque1_se": {"anim": "ataque1", "vista": "se", "folha": "ataque1_se_r3", "ref": 0, "alvo_px": 142.0},
    "ataque1_ne": {"anim": "ataque1", "vista": "ne", "folha": "ataque1_ne_r2", "ref": 0, "alvo_px": 142.0},
    # Golpe 2 ne no desenho novo (02/12 17:20). A folha ataque2_se_r2 foi recusada (a adaga fica atrás dele).
    "ataque2_ne": {"anim": "ataque2", "vista": "ne", "folha": "ataque2_ne_r2", "ref": 0, "alvo_px": 142.0},
    # Golpe 2 se (folha r3, a adaga termina à frente) e golpe 3 se/ne (folhas r2), desenho novo, 02/12 17:30.
    "ataque2_se": {"anim": "ataque2", "vista": "se", "folha": "ataque2_se_r3", "ref": 0, "alvo_px": 142.0},
    "ataque3_se": {"anim": "ataque3", "vista": "se", "folha": "ataque3_se_r2", "ref": 0, "alvo_px": 142.0},
    "ataque3_ne": {"anim": "ataque3", "vista": "ne", "folha": "ataque3_ne_r2", "ref": 0, "alvo_px": 142.0},
    # Esquiva (rolamento) no desenho novo, 02/12 17:40. Os pés saem do chão: "registro": "centro" põe o meio do
    # corpo (centro da silhueta) no eixo do pivô e o ponto mais baixo na linha do chão. A escala sai do quadro em pé (5).
    "esquiva_se": {"anim": "esquiva", "vista": "se", "folha": "esquiva_se_r2", "ref": 5, "alvo_px": 142.0, "registro": "centro"},
    "esquiva_ne": {"anim": "esquiva", "vista": "ne", "folha": "esquiva_ne_r2", "ref": 5, "alvo_px": 142.0, "registro": "centro"},
    # Badalada ne no desenho novo (folha r3: a adaga fica sempre na mão direita), 02/12 17:50.
    "especial_ne": {"anim": "especial", "vista": "ne", "folha": "especial_ne_r3", "ref": 0, "alvo_px": 142.0},
    # Levar dano no desenho novo, 02/12 17:50. "quadros" escolhe quais quadros da folha vão para a tira: a guarda do
    # começo e a do fim ficam de fora (o parado já faz esse papel); 4 quadros a 16 qps = os mesmos 0,25 s de antes.
    "dano_se": {"anim": "dano", "vista": "se", "folha": "dano_se_r2", "ref": 0, "alvo_px": 142.0, "quadros": [1, 2, 3, 4]},
    "dano_ne": {"anim": "dano", "vista": "ne", "folha": "dano_ne_r2", "ref": 0, "alvo_px": 142.0, "quadros": [1, 2, 3, 4]},
}


def carrega(nome):
    rgb = np.array(Image.open(cl.BRUTOS / f"char_heroi_{nome}.png").convert("RGB"))
    figura, _ = cl.recorta_fundo(rgb)
    quadros = cl.celulas(figura, 2, 3)
    for q in quadros:
        q.update(cl.mede(rgb, q))
    return rgb, quadros


def main():
    vista, pasta = sys.argv[1], Path(sys.argv[2])
    rec = RECEITAS[vista]
    vista = rec.get("vista", vista)
    anim = rec.get("anim", "idle")
    pasta.mkdir(parents=True, exist_ok=True)
    rgb, quadros = carrega(rec["folha"])
    assert len(quadros) == 6, len(quadros)
    if "escala" in rec:
        s = rec["escala"]
    else:
        ref = quadros[rec["ref"]]
        s = round(rec["alvo_px"] / float(ref["base"] - ref["topo"]), 4)
    prontos, medidas = [], []
    for i, q in enumerate(quadros):
        a, (x0, y0) = ft.quadro_rgba(rgb, q)
        if rec.get("registro") == "centro":
            pes_x = float(np.where(a[..., 3] > 127)[1].mean()) + x0
        else:
            botas = sorted(q["botas"], key=lambda b: -b["sola_y"])[:2]  # as duas mais baixas são as botas (as outras, luvas)
            pes_x = float(np.mean([b["sola_x"] for b in botas]))
        bruto = ft.registra(a, (pes_x - x0 + 0.5, q["base"] - y0 + 0.5), (cl.PIVO[0] + 0.5, BASE_Y + 0.5), s)
        pronto = ft.tinta_e_contorno(bruto)
        if "calca" in rec:
            c = pronto[..., :3].astype(np.int16)
            r_, g_, b_ = c[..., 0], c[..., 1], c[..., 2]
            calca = (pronto[..., 3] == 255) & (b_ > r_ + 10) & (b_ > g_) & (b_ > 60) & (b_ < 170) & (r_ < 110)
            calca[:150] = False
            c[calca] = np.clip(c[calca] * np.array(rec["calca"]), 0, 255)
            pronto[..., :3] = c.astype(np.uint8)
        prontos.append(pronto)
        medidas.append({"quadro": i, "pes_x_folha": round(pes_x, 1), "base_folha": int(q["base"])})
    if "quadros" in rec:
        prontos = [prontos[i] for i in rec["quadros"]]
        medidas = [medidas[i] for i in rec["quadros"]]
    prontos, ajuste = ft.act.ajustar_traco(prontos)
    for m, quadro in zip(medidas, prontos):
        ys, xs = np.where(quadro[..., 3] == 255)
        m.update({"topo": int(ys.min()), "base": int(ys.max()), "x0": int(xs.min()), "x1": int(xs.max()), "solas": ft.solas(quadro)})
    nome = f"char_heroi_{anim}_{vista}_256"
    Image.fromarray(np.concatenate(prontos, axis=1)).save(pasta / f"{nome}.png")
    (pasta / f"{nome}_medidas.json").write_text(json.dumps(
        {"vista": vista, "folha": rec["folha"], "escala": s, "ajuste_traco": ajuste, "quadros": medidas}, indent=1, ensure_ascii=False),
        encoding="utf-8")
    f = 2
    folha = Image.new("RGB", (Q * len(prontos) * f, Q * f), "#273044")
    d = ImageDraw.Draw(folha)
    for i, quadro in enumerate(prontos):
        ox = i * Q * f
        im = Image.fromarray(quadro).resize((Q * f, Q * f), Image.Resampling.NEAREST)
        d.line((ox, BASE_Y * f, ox + Q * f, BASE_Y * f), fill="#b03030")
        d.line((ox + cl.PIVO[0] * f, 0, ox + cl.PIVO[0] * f, Q * f), fill="#55607a")
        folha.paste(im, (ox, 0), im)
    folha.save(pasta / f"{nome}_conferencia_2x.png")
    for m in medidas:
        print("q%d topo %d base %d x %d..%d | solas %s" % (m["quadro"], m["topo"], m["base"], m["x0"], m["x1"],
              " ".join("(x%+.1f y%d)" % (b["x"], b["y"]) for b in m["solas"])))
    print("ajuste", ajuste)


if __name__ == "__main__":
    main()
