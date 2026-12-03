"""Monta a tira de corrida de uma vista (10 quadros de 256 px) a partir da folha bruta, quadro a quadro.

Uso: python -I -X utf8 fazer_tira.py <vista> <pasta de saída>
A receita de cada vista está em RECEITAS: a folha, a escala, e por quadro a altura do quadril
sobre o chão (px da folha bruta), o fator de altura das pernas e o tipo (apoio ou ar).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import corrida_lib as cl

act, arte_conserta, arte_qc = cl.act, cl.arte_conserta, cl.arte_qc
Q = cl.QUADRO

RECEITAS = {
    # Perfil (L). Passo A = q0..q4, passo B = q5..q9: contato, meio do apoio, saída, ar, ar.
    # "quadril": altura da fivela sobre o chão, em px da folha bruta, que eu quero em cada quadro
    # (as duas linhas da folha vieram com pernas de tamanhos diferentes: 175 e 190; igualo em ~183).
    "l": {
        "folha": "l_r3", "escala": 0.424, "fivela_x": 129.0, "ordem": list(range(10)),
        "quadril": [184, 180, 182, 195, 201, 184, 180, 182, 192, 196],
        "pernas": [None, None, None, 1.046, 1.0, None, None, None, 0.956, 0.956],
        "apoio": [True, True, True, False, False, True, True, True, False, False],
    },
    # Frente (S) e costas (norte): PROVISÓRIAS. A folha bruta não é um ciclo limpo de 2 passos, então
    # o registro é pelo corpo: a fivela fica parada (x 128, y fixo) e as pernas ficam como o desenho.
    "s": {"folha": "s_r3", "escala": 0.41, "fivela_x": 128.0, "fivela_y": 149.0, "ordem": list(range(10))},
    "norte": {"folha": "n_r1", "escala": 0.41, "fivela_x": 128.0, "fivela_y": 139.0, "ordem": list(range(10)),
              "fivela": {0: (181.0, 193.0)}},
}


def quadro_rgba(rgb, q, margem=6):
    x0, y0, x1, y1 = q["caixa"]
    x0, y0 = max(0, x0 - margem), max(0, y0 - margem)
    x1, y1 = min(rgb.shape[1], x1 + margem), min(rgb.shape[0], y1 + margem)
    m = q["mascara"][y0:y1, x0:x1]
    a = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
    a[..., :3][m] = rgb[y0:y1, x0:x1][m]
    a[..., 3][m] = 255
    return a, (x0, y0)


def estica_pernas(a, corte_y, fator):
    """Estica ou encolhe na vertical só o que fica abaixo da linha do cinto (corte_y)."""
    if abs(fator - 1.0) < 1e-4:
        return a
    cima, baixo = a[:corte_y], a[corte_y:]
    nova = max(1, int(round(baixo.shape[0] * fator)))
    baixo2 = np.array(Image.fromarray(baixo).resize((baixo.shape[1], nova), Image.Resampling.LANCZOS))
    return np.concatenate([cima, baixo2], axis=0)


def registra(a, ancora, destino, escala):
    """Reamostra para o quadro de 256 px com a âncora (px do recorte) caindo em destino (px do quadro)."""
    folga = 420
    alto, largo = a.shape[:2]
    tela = np.zeros((alto + 2 * folga, largo + 2 * folga, 4), np.uint8)
    tela[folga:folga + alto, folga:folga + largo] = a
    bx0 = ancora[0] + folga - destino[0] / escala
    by0 = ancora[1] + folga - destino[1] / escala
    caixa = (bx0, by0, bx0 + Q / escala, by0 + Q / escala)
    return np.array(Image.fromarray(tela).resize((Q, Q), Image.Resampling.LANCZOS, box=caixa))


def tinta_e_contorno(arr):
    """O mesmo acabamento de tools/acabar_tira_2d.py (acabamento_final), depois do registro."""
    arr = arr.copy()
    mascara = arr[..., 3] >= 128
    r, g, b = np.moveaxis(arr[..., :3].astype(np.int16), -1, 0)
    ciano = mascara & (g > 100) & (b > 115) & (g - r > 45) & (b - r > 45)
    mascara |= ndimage.binary_dilation(ciano, iterations=2)
    arr[mascara, 3] = 255
    arr = arte_conserta.tinta(arr)
    interno = arte_qc.erode(arte_qc.erode(mascara))
    arr[mascara & ~interno, :3] = arte_qc.TINTA
    arr[~mascara] = 0
    return arr


def solas(quadro):
    """As botas do quadro pronto: (sola_x - pivô x, sola_y, área), da mais baixa para a mais alta."""
    m = quadro[..., 3] == 255
    bt = ndimage.binary_closing(cl.bota(quadro[..., :3]) & m, structure=np.ones((3, 3), bool))
    bt &= np.arange(Q)[:, None] > 175
    rot, n = ndimage.label(bt, structure=np.ones((3, 3)))
    saida = []
    for k in range(1, n + 1):
        peca = rot == k
        if peca.sum() < 45:
            continue
        ys, xs = np.where(peca)
        fundo = int(ys.max())
        sola = xs[ys >= fundo - 1]
        # A sola de tinta fica abaixo do couro: desce pela coluna até acabar a figura.
        col = int(round(sola.mean()))
        y = fundo
        while y + 1 < Q and m[y + 1, col]:
            y += 1
        saida.append({"x": round(float(sola.mean()) - cl.PIVO[0], 1), "x0": int(xs.min()) - cl.PIVO[0], "x1": int(xs.max()) - cl.PIVO[0],
                      "y": y, "area": int(peca.sum())})
    saida.sort(key=lambda s: -s["y"])
    return saida


def main():
    vista, pasta = sys.argv[1], Path(sys.argv[2])
    rec = RECEITAS[vista]
    pasta.mkdir(parents=True, exist_ok=True)
    rgb, figura, quadros = cl.carrega(rec["folha"])
    s = rec["escala"]
    linhas = {}
    for q in quadros:
        linhas.setdefault(q["linha"], []).append(q["base"])
    chao = {li: float(np.median(sorted(v)[-3:])) for li, v in linhas.items()}
    prontos, medidas = [], []
    for i, origem in enumerate(rec["ordem"]):
        q = quadros[origem]
        a, (x0, y0) = quadro_rgba(rgb, q)
        fivela = rec.get("fivela", {}).get(origem, q["fivela"])
        fx, fy = fivela[0] - x0, fivela[1] - y0
        corte = int(round(fy))
        if "fivela_y" in rec:
            bruto = registra(a, (fx + 0.5, fy + 0.5), (rec["fivela_x"] + 0.5, rec["fivela_y"] + 0.5), s)
            prontos.append(tinta_e_contorno(bruto))
            medidas.append({"quadro": i, "da_folha": origem, "fator_pernas": 1.0, "quadril_px": 0.0, "apoio": True})
            continue
        if rec["apoio"][i]:
            fator = rec["quadril"][i] / (q["base"] - q["fivela"][1])
        else:
            fator = rec["pernas"][i]
        a2 = estica_pernas(a, corte, fator)
        # Âncora: a fivela. Vai para x = fivela_x e y = sola - quadril * escala.
        destino = (rec["fivela_x"] + rec.get("dx", [0] * 10)[i], cl.SOLA_Y - rec["quadril"][i] * s)
        bruto = registra(a2, (fx + 0.5, fy), (destino[0] + 0.5, destino[1]), s)
        pronto = tinta_e_contorno(bruto)
        prontos.append(pronto)
        medidas.append({"quadro": i, "da_folha": origem, "fator_pernas": round(float(fator), 4), "quadril_px": round(rec["quadril"][i] * s, 1),
                        "apoio": rec["apoio"][i]})
    prontos, ajuste = act.ajustar_traco(prontos)
    for m, quadro in zip(medidas, prontos):
        ys, xs = np.where(quadro[..., 3] == 255)
        m.update({"topo": int(ys.min()), "base": int(ys.max()), "x0": int(xs.min()), "x1": int(xs.max()), "solas": solas(quadro)})
    tira = np.concatenate(prontos, axis=1)
    nome = f"char_heroi_corrida_{vista}_256"
    Image.fromarray(tira).save(pasta / f"{nome}.png")
    (pasta / f"{nome}_medidas.json").write_text(json.dumps({"vista": vista, "folha": rec["folha"], "escala": s, "ajuste_traco": ajuste,
                                                             "quadros": medidas}, indent=1, ensure_ascii=False), encoding="utf-8")
    # Folha de conferência 2x: pivô, linha da sola, e a sola de apoio marcada.
    f = 2
    folha = Image.new("RGB", (Q * 5 * f, Q * 2 * f), "#273044")
    d = ImageDraw.Draw(folha)
    for i, quadro in enumerate(prontos):
        ox, oy = (i % 5) * Q * f, (i // 5) * Q * f
        im = Image.fromarray(quadro).resize((Q * f, Q * f), Image.Resampling.NEAREST)
        d.line((ox, oy + cl.SOLA_Y * f + f, ox + Q * f, oy + cl.SOLA_Y * f + f), fill="#b03030")
        d.line((ox + cl.PIVO[0] * f, oy, ox + cl.PIVO[0] * f, oy + Q * f), fill="#55607a")
        folha.paste(im, (ox, oy), im)
        for sola in medidas[i]["solas"][:1]:
            x = ox + (sola["x"] + cl.PIVO[0]) * f
            d.line((x, oy + sola["y"] * f + 6, x, oy + sola["y"] * f + 22), fill="#ffe14a", width=2)
        d.text((ox + 6, oy + 6), f"q{i}", fill="#ffffff")
    folha.save(pasta / f"{nome}_conferencia_2x.png")
    for m in medidas:
        print("q%d topo %d base %d x %d..%d pernas %.3f quadril %.1f | solas %s" % (
            m["quadro"], m["topo"], m["base"], m["x0"], m["x1"], m["fator_pernas"], m["quadril_px"],
            " ".join("(x%+.1f y%d a%d)" % (s_["x"], s_["y"], s_["area"]) for s_ in m["solas"])))
    print("ajuste", ajuste)


if __name__ == "__main__":
    main()
