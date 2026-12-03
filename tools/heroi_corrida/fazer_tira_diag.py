"""Corrida do herói nas DIAGONAIS (se = 3/4 de frente, ne = 3/4 de costas), 10 quadros de 256 px.
Chefe, 02/12/2026. Uso: python -I -X utf8 fazer_tira_diag.py <se|ne> <pasta de saída>

Além do que o fazer_tira.py faz (fivela parada em x, pernas igualadas entre as duas linhas da folha,
sola de apoio na linha do chão), aqui as pernas são INCLINADAS para o chão isométrico: o desenho
bruto vem com o pé de apoio recuando só para o lado (em x), mas na diagonal o herói anda 2 px para
o lado a cada 1 px para baixo (ou para cima, na ne). Então, abaixo do cinto, cada coluna é esticada
ou encolhida na vertical de modo que, no nível da sola, um ponto a dx px da fivela desça (se) ou
suba (ne) dx/2. O pé da frente fica mais baixo na tela e o de trás mais alto, como numa vista 3/4
de verdade, e o pé de apoio passa a recuar na direção contrária à do movimento: é o que tira o
deslize de lado. Do cinto para cima nada muda.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, "C:/Users/andre/OpenBot/Shared/projeto-roguelike-2/tools/heroi_corrida")
import fazer_tira as ft

cl = ft.cl
Q = cl.QUADRO
T, F = True, False

RECEITAS = {
    # Folha se_r4: cada linha é um passo (a 2ª repete a 1ª com pernas ~5% mais longas). Na folha, o
    # quadro 4 (e o 9) já é o pé tocando à frente; por isso a ordem começa nele: contato, peso,
    # meio, saída, ar | contato, peso, meio, saída, ar.
    "se": {
        "folha": "se_r4", "escala": 0.465, "fivela_x": 128.0, "k": 0.5,
        "ordem": [4, 5, 6, 7, 8, 9, 0, 1, 2, 3],
        "quadril": [160, 154, 153, 155, 163, 160, 154, 153, 155, 163],
        "pernas": [None, None, None, None, 0.97, None, None, None, None, 1.03],
        "apoio": [T, T, T, T, F, T, T, T, T, F],
    },
    # Folha ne_r2 (costas 3/4): não é um ciclo em ordem, mas tem as poses de UM passo. Em ordem do pé de
    # apoio (da frente para trás): q0 contato, q9 peso, q6 meio (a outra perna passa por trás), q7 saída,
    # q4 no ar. O mesmo passo vale duas vezes (como na se). O desenho veio com o passo curto demais
    # (pé de apoio só de +26 a -33 px da fivela; a se tem de +83 a -55), então as pernas são ABERTAS
    # para os lados antes de inclinar: ver abre_pernas.
    "ne": {
        "folha": "ne_r2", "escala": 0.455, "fivela_x": 128.0, "k": -0.5,
        "ordem": [0, 9, 6, 7, 4, 0, 9, 6, 7, 4],
        "quadril": [160, 154, 153, 155, 163, 160, 154, 153, 155, 163],
        "pernas": [None, None, None, None, 1.0, None, None, None, None, 1.0],
        "apoio": [T, T, T, T, F, T, T, T, T, F],
        # "inteiro": quadros da folha em que as duas botas estão juntas demais para dividir; as duas pernas
        # andam de lado juntas, pelo tanto da bota de apoio (a mais baixa).
        "abre": {"ganho": 1.8, "soma": 10.0, "inteiro": [9]},
    },
}


EMENDA_PX = 4.0


def abre_pernas(a, corte_y, fx, botas, ganho, soma):
    """Abre o passo: cada perna anda de lado, inteira, até a sola ficar em ganho*dx + soma (dx = distância
    da sola à fivela). A coxa inclina do cinto até o joelho; do joelho para baixo a perna vai inteira, sem
    deformar a bota. Com duas botas, a figura é dividida por uma reta que sai do quadril e passa no meio
    das duas: cada lado segue a sua bota, e onde as pernas estão coladas a emenda estica.
    botas = [(sola_x, meio_y)] em px do recorte. Devolve a imagem e a folga somada à esquerda."""
    alto, largo = a.shape[:2]
    ys = np.where(a[..., 3].any(axis=1))[0]
    perna = float(ys.max() - corte_y)
    if not botas or perna <= 1:
        return a, 0
    botas = sorted(botas)[:1] + sorted(botas)[-1:] if len(botas) > 1 else list(botas)
    desloc = [(ganho - 1.0) * (b[0] - fx) + soma for b in botas]
    folga = int(np.ceil(max(abs(d) for d in desloc))) + 4
    xs = np.arange(largo, dtype=np.float32)
    xs_out = np.arange(largo + 2 * folga, dtype=np.float32) - folga
    pm = a.astype(np.float32)
    pm[..., :3] *= pm[..., 3:4] / 255.0
    saida = np.zeros((alto, largo + 2 * folga, 4), np.float32)
    saida[:corte_y, folga:folga + largo] = pm[:corte_y]
    joelho = 0.42 * perna
    if len(botas) == 2:
        # o meio fica entre as beiradas de dentro das duas botas (não entre os centros)
        meio_x = (botas[0][3] + botas[1][2]) / 2.0
        meio_y = min(botas[0][1], botas[1][1])
    for y in range(corte_y, alto):
        if not pm[y, :, 3].any():
            continue
        t = min(1.0, (y - corte_y) / joelho)
        if len(botas) == 2:
            # reta do quadril (fx, corte_y) ao meio das botas
            corte_x = fx + (meio_x - fx) * min(1.0, (y - corte_y) / max(1.0, meio_y - corte_y))
            d = np.where(xs < corte_x, desloc[0], desloc[1])
        else:
            d = np.full(largo, desloc[0], np.float32)
        novo_x = np.maximum.accumulate(xs + t * d + np.arange(largo) * 1e-4)
        origem = np.interp(xs_out, novo_x, xs, left=-1.0, right=-1.0)
        dentro = origem >= 0
        if len(botas) == 2:
            # a emenda entre as pernas só estica EMENDA_PX de cada lado; o resto do vão fica vazio (o V das pernas)
            esq = np.floor(corte_x) + t * desloc[0]
            dire = np.floor(corte_x) + 1.0 + t * desloc[1]
            # ...menos onde a reta passa por dentro do casaco (os dois lados claros): aí o pano estica inteiro
            i = int(np.clip(np.floor(corte_x), 1, largo - 3))
            claro = [pm[y, j, 3] > 200 and pm[y, j, :3].sum() > 520 for j in (i - 1, i, i + 1, i + 2)]
            if not all(claro):
                dentro &= ~((xs_out > esq + EMENDA_PX) & (xs_out < dire - EMENDA_PX))
        for c in range(4):
            saida[y, dentro, c] = np.interp(origem[dentro], xs, pm[y, :, c])
    alfa = saida[..., 3:4]
    cor = np.where(alfa > 0.5, saida[..., :3] * 255.0 / np.maximum(alfa, 0.5), 0.0)
    return np.concatenate([np.clip(cor, 0, 255), np.clip(alfa, 0, 255)], axis=2).astype(np.uint8), folga


def inclina_pernas(a, corte_y, fx, k):
    """Abaixo do cinto, estica cada coluna na vertical: no nível da sola, dx px ao lado da fivela = k*dx px para baixo."""
    alto, largo = a.shape[:2]
    ys = np.where(a[..., 3].any(axis=1))[0]
    perna = float(ys.max() - corte_y)
    if perna <= 1 or abs(k) < 1e-6:
        return a
    ganho = 1.0 + k * (np.arange(largo) - fx) / perna
    ganho = np.clip(ganho, 0.45, 1.75)
    baixo = a[corte_y:].astype(np.float32)
    baixo[..., :3] *= baixo[..., 3:4] / 255.0  # pré-multiplica para não vazar cor do fundo
    n = baixo.shape[0]
    novo_n = int(np.ceil(n * float(ganho.max()))) + 2
    saida = np.zeros((novo_n, largo, 4), np.float32)
    linhas = np.arange(novo_n, dtype=np.float32)
    for x in range(largo):
        if not baixo[:, x, 3].any():
            continue
        origem = linhas / ganho[x]
        dentro = origem <= n - 1
        for c in range(4):
            saida[dentro, x, c] = np.interp(origem[dentro], np.arange(n), baixo[:, x, c])
    alfa = saida[..., 3:4]
    cor = np.where(alfa > 0.5, saida[..., :3] * 255.0 / np.maximum(alfa, 0.5), 0.0)
    baixo2 = np.concatenate([np.clip(cor, 0, 255), np.clip(alfa, 0, 255)], axis=2).astype(np.uint8)
    return np.concatenate([a[:corte_y], baixo2], axis=0)


def main():
    vista, pasta = sys.argv[1], Path(sys.argv[2])
    rec = RECEITAS[vista]
    pasta.mkdir(parents=True, exist_ok=True)
    rgb, figura, quadros = cl.carrega(rec["folha"])
    s, k = rec["escala"], rec["k"]
    eixo = np.array([2.0, 2.0 * k]) / np.hypot(2.0, 2.0 * k)
    prontos, medidas = [], []
    for i, origem in enumerate(rec["ordem"]):
        q = quadros[origem]
        a, (x0, y0) = ft.quadro_rgba(rgb, q)
        fivela = rec.get("fivela", {}).get(origem, q["fivela"])
        fx, fy = fivela[0] - x0, fivela[1] - y0
        corte = int(round(fy))
        if rec["apoio"][i]:
            fator = rec["quadril"][i] / (q["base"] - fivela[1])
        else:
            fator = rec["pernas"][i]
        a2 = ft.estica_pernas(a, corte, fator)
        if "abre" in rec:
            # botas do quadro (sem as luvas, que ficam logo abaixo do cinto), em px do recorte já esticado
            botas = []
            for bt in q["botas"]:
                if bt["sola_y"] - fivela[1] < 0.4 * (q["base"] - fivela[1]):
                    continue
                # a altura acompanha o esticão vertical das pernas (fator)
                botas.append((bt["sola_x"] - x0, corte + (bt["y0"] - y0 - corte) * fator, bt["x0"] - x0, bt["x1"] - x0))
            if origem in rec["abre"].get("inteiro", []):
                botas = botas[:1]  # q["botas"] vem da mais baixa para a mais alta
            a2, folga = abre_pernas(a2, corte, fx, botas, rec["abre"]["ganho"], rec["abre"]["soma"])
            fx += folga
        a3 = inclina_pernas(a2, corte, fx, k)
        destino = (rec["fivela_x"], cl.SOLA_Y - rec["quadril"][i] * s)
        bruto = ft.registra(a3, (fx + 0.5, fy), (destino[0] + 0.5, destino[1]), s)
        prontos.append(ft.tinta_e_contorno(bruto))
        medidas.append({"quadro": i, "da_folha": origem, "fator_pernas": round(float(fator), 4),
                        "quadril_px": round(rec["quadril"][i] * s, 1), "apoio": rec["apoio"][i]})
    prontos, ajuste = ft.act.ajustar_traco(prontos)
    for m, quadro in zip(medidas, prontos):
        ys, xs = np.where(quadro[..., 3] == 255)
        sl = ft.solas(quadro)
        for b in sl:
            d = np.array([b["x"], b["y"] - cl.SOLA_Y], float)
            b["no_eixo"] = round(float(d @ eixo), 1)
            b["de_lado"] = round(float(d @ np.array([-eixo[1], eixo[0]])), 1)
        # a sola de apoio primeiro: a que está mais perto da linha do chão (de lado ~ 0), não a mais baixa na tela
        sl.sort(key=lambda b: abs(b["de_lado"]))
        m.update({"topo": int(ys.min()), "base": int(ys.max()), "x0": int(xs.min()), "x1": int(xs.max()), "solas": sl})
    tira = np.concatenate(prontos, axis=1)
    nome = f"char_heroi_corrida_{vista}_256"
    Image.fromarray(tira).save(pasta / f"{nome}.png")
    (pasta / f"{nome}_medidas.json").write_text(json.dumps(
        {"vista": vista, "folha": rec["folha"], "escala": s, "inclinacao_k": k, "eixo": [round(float(v), 4) for v in eixo],
         "ajuste_traco": ajuste, "quadros": medidas}, indent=1, ensure_ascii=False), encoding="utf-8")
    f = 2
    folha = Image.new("RGB", (Q * 5 * f, Q * 2 * f), "#273044")
    d = ImageDraw.Draw(folha)
    for i, quadro in enumerate(prontos):
        ox, oy = (i % 5) * Q * f, (i // 5) * Q * f
        im = Image.fromarray(quadro).resize((Q * f, Q * f), Image.Resampling.NEAREST)
        # linha do chão isométrico que passa pelo pivô, na direção do movimento
        px, py = ox + cl.PIVO[0] * f, oy + cl.SOLA_Y * f
        d.line((px - 110 * f, py - 110 * f * k, px + 110 * f, py + 110 * f * k), fill="#b03030")
        d.line((px, oy, px, oy + Q * f), fill="#55607a")
        folha.paste(im, (ox, oy), im)
        for sola in medidas[i]["solas"][:1]:
            x = ox + (sola["x"] + cl.PIVO[0]) * f
            d.line((x, oy + sola["y"] * f + 6, x, oy + sola["y"] * f + 22), fill="#ffe14a", width=2)
        d.text((ox + 6, oy + 6), f"q{i}" + (" apoio" if rec["apoio"][i] else " ar"), fill="#ffffff")
    folha.save(pasta / f"{nome}_conferencia_2x.png")
    for m in medidas:
        print("q%d topo %d base %d x %d..%d pernas %.3f quadril %.1f %s | solas %s" % (
            m["quadro"], m["topo"], m["base"], m["x0"], m["x1"], m["fator_pernas"], m["quadril_px"], "apoio" if m["apoio"] else "ar",
            " ".join("(x%+.1f y%d eixo%+.1f lado%+.1f a%d)" % (s_["x"], s_["y"], s_["no_eixo"], s_["de_lado"], s_["area"]) for s_ in m["solas"])))
    print("ajuste", ajuste)


if __name__ == "__main__":
    main()
