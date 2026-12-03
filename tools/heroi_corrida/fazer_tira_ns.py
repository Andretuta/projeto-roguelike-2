"""Corrida do herói RETO PARA BAIXO (s = de frente) e RETO PARA CIMA (norte = de costas), 10 quadros de 256 px.
Chefe, 02/12/2026 (no lugar do Acabador de Sprites, que ficou sem limite).
Uso: python -I -X utf8 fazer_tira_ns.py <s|norte> <pasta de saída>

O problema destas duas vistas: o herói anda na vertical da tela, então o pé de apoio precisa recuar na
VERTICAL (para cima na tela quando ele desce, para baixo quando ele sobe). As folhas brutas vêm com a sola
de apoio sempre na mesma altura, e por isso o pé patinava. Aqui a fivela fica parada e as pernas (do cinto
para baixo) são esticadas ou encolhidas quadro a quadro para a sola de apoio cair na altura pedida em
"sola" (px acima/abaixo da linha do chão): na vista de frente o pé toca mais BAIXO na tela (está mais
perto de quem olha) e sai mais ALTO; de costas é o contrário. É o que a projeção do jogo faria de verdade.
Nos quadros do ar as pernas ficam no tamanho médio e o corpo sobe "ar_sobe" px.
O pé de apoio também não pode andar de LADO durante o apoio: "alvo_x" (px da folha, a partir da fivela) é
onde a sola de apoio fica em todos os quadros do passo; as pernas vão inteiras para lá (a coxa inclina),
com a mesma função abre_pernas da ferramenta das diagonais.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fazer_tira as ft
import fazer_tira_diag as fd

cl = ft.cl
Q = cl.QUADRO
T, F = True, False

RECEITAS = {
    # Folha s_r5. A folha apoia sempre a mesma perna (a da esquerda da tela), menos no quadro 2; então os
    # dois passos usam essa perna e o quadro do ar (3 da folha, a outra perna vindo para a frente) vale nos
    # dois. Em cada passo os quadros vão da perna mais comprida no desenho (pé perto) à mais curta (pé longe).
    # Folha s_r4 (troca pedida pelo Diretor de Arte em 02/12 15:10: a s_r5 tem a espada comprida com guarda, a
    # s_r4 tem a adaga curta de cristal das outras vistas). Como na s_r5, a folha apoia quase sempre a mesma
    # perna; o quadro 2 (a outra perna vindo para a frente) é o do ar nos dois passos. Em cada passo os quadros
    # vão da perna mais comprida no desenho (pé perto) à mais curta (pé longe): 6, 3, 1, 4 e 8, 0, 5, 9.
    "s": {
        "folha": "s_r4", "escala": 0.416, "fivela_x": 128.0, "fivela_y": 148.0, "eixo": [0, 1],
        "ordem": [6, 3, 1, 4, 2, 8, 0, 5, 9, 2],
        "sola": [11, 4, -4, -11, None, 11, 4, -4, -11, None],
        "apoio": [T, T, T, T, F, T, T, T, T, F], "ar_sobe": 3.0,
        "alvo_x": [-11, -11, -11, -11, None, -11, -11, -11, -11, None],
        # o quadro 8 da folha veio com a fivela preta: recebe a fivela do quadro vizinho (disco de 7 px)
        "fivela_de": {5: 6},
    },
    # A receita anterior (no jogo de 14:40 a 15:30 de 02/12), guardada: folha s_r5.
    "s_r5": {
        "vista": "s",
        "folha": "s_r5", "escala": 0.45, "fivela_x": 128.0, "fivela_y": 155.0, "eixo": [0, 1],
        "ordem": [0, 7, 1, 4, 3, 5, 6, 8, 9, 3],
        "sola": [11, 4, -4, -11, None, 11, 4, -4, -11, None],
        "apoio": [T, T, T, T, F, T, T, T, T, F], "ar_sobe": 3.0,
        "alvo_x": [-11, -11, -11, -11, None, -11, -11, -11, -11, None],
        "calca": (1.08, 1.06, 0.88),
    },
    # Folha n_r2. Na folha as pernas trocam a cada 2 ou 3 quadros (4 passos em 10 quadros), então os quadros
    # foram reagrupados pela perna que apoia: passo da perna direita = 9, 5, 6, 1 da folha e o 0 saindo do chão;
    # passo da esquerda = 2, 4, 3, 7 e o 8 no ar. As pernas alternam de verdade.
    "norte": {
        "folha": "n_r2", "escala": 0.41, "fivela_x": 128.0, "fivela_y": 142.0, "eixo": [0, -1],
        "ordem": [9, 5, 6, 1, 0, 2, 4, 3, 7, 8],
        "sola": [-11, -4, 4, 11, None, -11, -4, 4, 11, None],
        "apoio": [T, T, T, T, F, T, T, T, T, F], "ar_sobe": 3.0,
        "alvo_x": [12, 12, 12, 12, None, -12, -12, -12, -12, None],
    },
}


def main():
    vista, pasta = sys.argv[1], Path(sys.argv[2])
    rec = RECEITAS[vista]
    vista = rec.get("vista", vista)
    pasta.mkdir(parents=True, exist_ok=True)
    rgb, figura, quadros = cl.carrega(rec["folha"])
    s = rec["escala"]
    eixo = np.array(rec["eixo"], float)
    perna_meia = (cl.SOLA_Y - rec["fivela_y"]) / s  # perna no meio do apoio, em px da folha
    # nos quadros do ar, o mesmo esticão médio dos quadros de apoio (para a perna não mudar de tamanho de repente)
    fatores_apoio = []
    for i, origem in enumerate(rec["ordem"]):
        q = quadros[origem]
        if rec["apoio"][i]:
            fatores_apoio.append(perna_meia / (q["base"] - q["fivela"][1]))
    fator_ar = float(np.mean(fatores_apoio))
    prontos, medidas = [], []
    for i, origem in enumerate(rec["ordem"]):
        q = quadros[origem]
        a, (x0, y0) = ft.quadro_rgba(rgb, q)
        fivela = rec.get("fivela", {}).get(origem, q["fivela"])
        fx, fy = fivela[0] - x0, fivela[1] - y0
        corte = int(round(fy))
        if rec["apoio"][i]:
            alvo = (cl.SOLA_Y + rec["sola"][i] - rec["fivela_y"]) / s
            fator = alvo / (q["base"] - fivela[1])
            destino_y = rec["fivela_y"]
        else:
            fator = fator_ar
            destino_y = rec["fivela_y"] - rec["ar_sobe"]
        a2 = ft.estica_pernas(a, corte, fator)
        alvo_x = rec.get("alvo_x", [None] * 10)[i]
        de_lado = 0.0
        if alvo_x is not None:
            # a bota de apoio é a mais baixa do quadro (q["botas"] já vem assim); as pernas vão inteiras de lado
            bt = [b for b in q["botas"] if b["sola_y"] - fivela[1] > 0.4 * (q["base"] - fivela[1])][0]
            de_lado = alvo_x - (bt["sola_x"] - fivela[0])
            a2, folga = fd.abre_pernas(a2, corte, fx, [(bt["sola_x"] - x0, 0.0, bt["x0"] - x0, bt["x1"] - x0)], 1.0, de_lado)
            fx += folga
        bruto = ft.registra(a2, (fx + 0.5, fy), (rec["fivela_x"] + 0.5, destino_y), s)
        pronto = ft.tinta_e_contorno(bruto)
        if "calca" in rec:
            # a folha veio com a calça mais azul que nas outras vistas: puxa para o azul-ardósia delas
            c = pronto[..., :3].astype(np.int16)
            r_, g_, b_ = c[..., 0], c[..., 1], c[..., 2]
            calca = (pronto[..., 3] == 255) & (b_ > r_ + 10) & (b_ > g_) & (b_ > 60) & (b_ < 170) & (r_ < 110)
            calca[:150] = False
            kr, kg, kb = rec["calca"]
            c[calca] = np.clip(c[calca] * np.array([kr, kg, kb]), 0, 255)
            pronto[..., :3] = c.astype(np.uint8)
        prontos.append(pronto)
        medidas.append({"quadro": i, "da_folha": origem, "fator_pernas": round(float(fator), 4),
                        "pernas_de_lado_px_folha": round(float(de_lado), 1), "apoio": rec["apoio"][i]})
    for destino, origem_q in rec.get("fivela_de", {}).items():
        yy, xx = np.mgrid[0:Q, 0:Q]
        disco = np.hypot(xx - rec["fivela_x"], yy - rec["fivela_y"]) <= 7.0
        prontos[destino][disco] = prontos[origem_q][disco]
    prontos, ajuste = ft.act.ajustar_traco(prontos)
    for m, quadro in zip(medidas, prontos):
        ys, xs = np.where(quadro[..., 3] == 255)
        sl = ft.solas(quadro)
        for b in sl:
            d = np.array([b["x"], b["y"] - cl.SOLA_Y], float)
            b["no_eixo"] = round(float(d @ eixo), 1)
            b["de_lado"] = round(float(d @ np.array([-eixo[1], eixo[0]])), 1)
        m.update({"topo": int(ys.min()), "base": int(ys.max()), "x0": int(xs.min()), "x1": int(xs.max()), "solas": sl})
    tira = np.concatenate(prontos, axis=1)
    nome = f"char_heroi_corrida_{vista}_256"
    Image.fromarray(tira).save(pasta / f"{nome}.png")
    (pasta / f"{nome}_medidas.json").write_text(json.dumps(
        {"vista": vista, "folha": rec["folha"], "escala": s, "eixo": rec["eixo"], "sola_pedida": rec["sola"],
         "ajuste_traco": ajuste, "quadros": medidas}, indent=1, ensure_ascii=False), encoding="utf-8")
    f = 2
    folha = Image.new("RGB", (Q * 5 * f, Q * 2 * f), "#273044")
    d = ImageDraw.Draw(folha)
    for i, quadro in enumerate(prontos):
        ox, oy = (i % 5) * Q * f, (i // 5) * Q * f
        im = Image.fromarray(quadro).resize((Q * f, Q * f), Image.Resampling.NEAREST)
        d.line((ox, oy + cl.SOLA_Y * f, ox + Q * f, oy + cl.SOLA_Y * f), fill="#b03030")
        d.line((ox + cl.PIVO[0] * f, oy, ox + cl.PIVO[0] * f, oy + Q * f), fill="#55607a")
        folha.paste(im, (ox, oy), im)
        d.text((ox + 6, oy + 6), f"q{i}" + (" apoio %+d" % rec["sola"][i] if rec["apoio"][i] else " ar"), fill="#ffffff")
    folha.save(pasta / f"{nome}_conferencia_2x.png")
    for m in medidas:
        print("q%d (folha q%d) topo %d base %d pernas %.3f %s | solas %s" % (
            m["quadro"], m["da_folha"], m["topo"], m["base"], m["fator_pernas"], "apoio" if m["apoio"] else "ar",
            " ".join("(x%+.1f y%d eixo%+.1f)" % (s_["x"], s_["y"], s_["no_eixo"]) for s_ in m["solas"])))
    print("ajuste", ajuste)


if __name__ == "__main__":
    main()
