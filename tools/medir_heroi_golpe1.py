# -*- coding: utf-8 -*-
"""Mede o golpe 1 do herói (ataque1, q0..q11) no atlas completo do Animador 3D e no jogo de hoje, e monta as folhas
(Programador de Inimigos e Projéteis, 02/12/2026). Roda da raiz do projeto, sem janela e sem o jogo:

    python -I tools/medir_heroi_golpe1.py production/qa/evidence/heroi-golpe1-inteiro/rodada-1 [--atlas-pasta production/qa/tripo-heroi/g5-inteiro/atlas]

Lê quadros_hoje/ e quadros_novo/ (recortes de heroi_g5_golpe1_inteiro_fotos) e os dois posicoes.json; os números saem dos quadros
do ATLAS que o jogo mostrou em cada foto (a vista, o espelho e a origem estão no posicoes.json), não dos pixels da foto, porque a
mancha do golpe e a seta atrapalham a medida. Como a escala do herói na tela é 1,000 px por px de arte, px de arte = px de tela.

Mede, por direção (L, SE, S, SO, O, NO, N, NE):
  - a lâmina: ela é o único branco puro (R,G,B >= 240) ligado ao guarda dourado da espada; o comprimento é do centro do guarda à
    ponta mais longe (px), o ângulo na tela (graus; 0 = direita, + = para cima) e a diferença para a linha da mira;
  - a lâmina em % da de L, no q6;
  - o salto do corpo (centro dos pixels do corpo, sem a lâmina) entre quadros seguidos, em px, e o salto nas emendas
    preparo -> ativo (q2 -> q3) e ativo -> recuperação (q6 -> q7) contra o passo médio dos quadros vizinhos;
  - o alcance do desenho contra o alcance do dano: a ponta da lâmina na tela, projetada na mira, contra o alcance de 1,6 U
    (alcance_1_6U_na_mira_px do posicoes.json), a partir do pé.
Escreve medidas.json na pasta.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

DIRS = ["1-L", "2-SE", "3-S", "4-SO", "5-O", "6-NO", "7-N", "8-NE"]
AIM_DEG = {"1-L": 0.0, "2-SE": -45.0, "3-S": -90.0, "4-SO": -135.0, "5-O": 180.0, "6-NO": 135.0, "7-N": 90.0, "8-NE": 45.0}
PIVOT = (128, 224)


class Atlas:
    def __init__(self, base: Path):
        self.data = json.loads(Path(str(base) + ".json").read_text(encoding="utf-8"))
        self.img = np.array(Image.open(str(base) + ".png").convert("RGBA"))

    def frame(self, anim: str, side: str, q: int, flip: bool) -> np.ndarray | None:
        lista = self.data["animations"].get(anim, {}).get(side)
        if not lista or q >= len(lista):
            return None
        r = lista[q]
        f = np.zeros((256, 256, 4), np.uint8)
        f[r["oy"]:r["oy"] + r["h"], r["ox"]:r["ox"] + r["w"]] = self.img[r["y"]:r["y"] + r["h"], r["x"]:r["x"] + r["w"]]
        if flip:
            f = f[:, ::-1].copy()
        return f


def lamina(f: np.ndarray) -> dict:
    """A lâmina = o grupo branco mais comprido e fino (o cabelo branco é largo, a fivela do cinto é ouro mas não é branca). As duas pontas
    do grupo, pelo eixo principal: a do guarda é a que tem ouro (guarda da espada) por perto; a outra é a ponta."""
    a = f[..., 3] > 200
    r, g, b = (f[..., i].astype(int) for i in range(3))
    branco = a & (r >= 240) & (g >= 240) & (b >= 240)
    ciano = a & (r < 190) & (g >= 190) & (b >= 200)
    ouro = a & (r > 170) & (g > 110) & (b < 100) & (r - b > 110)
    if branco.sum() < 10:
        return {}
    forma = branco | ciano
    # o cabelo branco é largo (> 11 px) e a lâmina é fina (<= 9 px): tira os blocos largos e um anel em volta deles
    grosso = ndimage.distance_transform_edt(ndimage.binary_closing(forma, iterations=1)) > 5.5
    forma = forma & ~ndimage.binary_dilation(grosso, iterations=4)
    branco = branco & forma
    ciano = ciano & forma
    cola = ndimage.binary_dilation(forma, iterations=1)
    rotulos, n = ndimage.label(cola)
    melhor, nota = 0, 0.0
    for i in range(1, n + 1):
        ys, xs = np.nonzero((rotulos == i) & branco)
        if len(xs) < 25:
            continue
        pts = np.stack([xs, ys], 1).astype(float)
        vals = np.linalg.eigvalsh(np.cov((pts - pts.mean(0)).T))
        alongamento = float(np.sqrt(vals[1] / max(vals[0], 0.5)))
        if alongamento * len(xs) > nota:
            melhor, nota = i, alongamento * len(xs)
    if not melhor:
        return {}
    mask = (rotulos == melhor) & (branco | ciano)
    ys, xs = np.nonzero(mask)
    pts = np.stack([xs, ys], 1).astype(float)
    centro = pts.mean(0)
    vals, vecs = np.linalg.eigh(np.cov((pts - centro).T))
    eixo = vecs[:, 1]
    t = (pts - centro) @ eixo
    lo, hi = np.percentile(t, 1.5), np.percentile(t, 98.5)
    ponta_a = centro + eixo * lo
    ponta_b = centro + eixo * hi
    gy, gx = np.nonzero(ouro)
    if len(gx) == 0:
        return {}
    peso_a = np.sum(np.hypot(gx - ponta_a[0], gy - ponta_a[1]) < 12)
    peso_b = np.sum(np.hypot(gx - ponta_b[0], gy - ponta_b[1]) < 12)
    guarda, ponta = (ponta_a, ponta_b) if peso_a >= peso_b else (ponta_b, ponta_a)
    dx, dy = ponta[0] - guarda[0], guarda[1] - ponta[1]  # y da tela cresce para baixo
    return {"mask": mask, "guarda": (float(guarda[0]), float(guarda[1])), "ponta": (float(ponta[0]), float(ponta[1])),
            "comprimento_px": float(math.hypot(dx, dy)), "angulo_graus": float(math.degrees(math.atan2(dy, dx))), "pixels": int(mask.sum())}


def corpo_centro(f: np.ndarray, lam: dict) -> tuple[float, float, float]:
    """Centro do CORPO: casaco bege, calça azul-marinho e botas marrons (sem a lâmina, o guarda, o cabelo e a luva), igual em todos os quadros."""
    a = f[..., 3] > 200
    r, g, b = (f[..., i].astype(int) for i in range(3))
    casaco = (r > 190) & (g > 160) & (b > 120) & (b < 215) & (r - b > 25)
    calca = (b > r + 25) & (b < 140) & (r < 70)
    bota = (r > 80) & (r < 175) & (g > 50) & (g < 125) & (b > 25) & (b < 90) & (r - b > 40)
    corpo = a & (casaco | calca | bota)
    ys, xs = np.nonzero(corpo)
    if len(xs) < 20:
        ys, xs = np.nonzero(a)
    return float(xs.mean()), float(ys.mean()), float(np.nonzero(a)[0].max())


def dif_angulo(a: float, b: float) -> float:
    return (a - b + 180.0) % 360.0 - 180.0


def topo_pe(f: np.ndarray) -> dict:
    a = f[..., 3] > 200
    ys, xs = np.nonzero(a)
    return {"topo_acima_do_pe": int(PIVOT[1] - ys.min()), "altura_bbox": int(ys.max() - ys.min() + 1),
            "largura_bbox": int(xs.max() - xs.min() + 1), "pe_abaixo_do_pivo": int(ys.max() - PIVOT[1])}


def escala(oficial_heroi: Atlas, oficial_preparo: Atlas, novo: Atlas) -> dict:
    """Mesma escala do herói? O topo (cabelo) acima do pé nos quadros em guarda: idle e corrida oficiais contra o q0 do golpe."""
    saida: dict = {}
    for nome, atlas, anim, lado, q in (("idle_se_q0", oficial_heroi, "idle", "se", 0), ("idle_ne_q0", oficial_heroi, "idle", "ne", 0),
                                       ("corrida_se_q0", oficial_heroi, "corrida", "se", 0), ("corrida_se_q2", oficial_heroi, "corrida", "se", 2),
                                       ("corrida_ne_q0", oficial_heroi, "corrida", "ne", 0),
                                       ("ataque1_oficial_se_q6", oficial_heroi, "ataque1", "se", 6)):
        f = atlas.frame(anim, lado, q, False)
        if f is not None:
            saida[nome] = topo_pe(f)
    for lado in ("s", "se", "e", "ne", "norte"):
        for q in (0, 1, 2, 3, 6, 11):
            f = novo.frame("ataque1", lado, q, False)
            if f is not None:
                saida[f"novo_{lado}_q{q}"] = topo_pe(f)
        f = oficial_preparo.frame("ataque1", lado, 0, False)
        if f is not None:
            saida[f"hoje_preparo_{lado}_q0"] = topo_pe(f)
    return saida


def main(pasta: Path, atlas_novo: Path) -> None:
    raiz = Path(__file__).resolve().parent.parent
    oficial_preparo = Atlas(raiz / "assets/art/characters/char_heroipreparo_atlas_unico")
    oficial_heroi = Atlas(raiz / "assets/art/characters/char_heroi_atlas_unico")
    novo = Atlas(atlas_novo / "char_heroipreparo_atlas_unico")
    saida: dict = {"modos": {}}
    for modo, prep in (("hoje", oficial_preparo), ("novo", novo)):
        pos = json.loads((pasta / f"quadros_{modo}" / "posicoes.json").read_text(encoding="utf-8"))
        por_dir: dict = {}
        for rec in pos["quadros"]:
            d, q = rec["direcao"], rec["q"]
            fonte = prep if rec["atlas_de_preparo"] else oficial_heroi
            f = fonte.frame("ataque1", rec["lado"], q, rec["espelho"])
            if f is None:
                continue
            lam = lamina(f) if 3 <= q <= 7 else {}  # fora do ativo a lâmina fica sombreada (não é branco puro) e o cabelo branco atrapalha
            cx, cy, pe_y = corpo_centro(f, lam)
            item = {"q": q, "lado": rec["lado"], "espelho": rec["espelho"], "do_atlas_de_preparo": rec["atlas_de_preparo"],
                    "corpo_x": round(cx, 1), "corpo_y": round(cy, 1), "pe_y": round(pe_y, 1),
                    "alcance_1_6U_na_mira_px": round(rec["alcance_1_6U_na_mira_px"], 1)}
            if lam and modo == "hoje" and rec["lado"] == "ne" and not rec["atlas_de_preparo"]:
                # no ataque1 oficial da vista ne a lâmina sai de trás do cabelo e a medida automática pega o cabelo junto: não vale
                item["lamina_nao_confiavel"] = True
                lam = {}
            if lam:
                ang = lam["angulo_graus"]
                item.update({"lamina_px": round(lam["comprimento_px"], 1), "lamina_angulo": round(ang, 1),
                             "lamina_dif_mira": round(dif_angulo(ang, AIM_DEG[d]), 1), "lamina_pixels": lam["pixels"]})
                # a ponta na tela contra o pé, projetada na mira (na tela)
                mira = np.array(rec["mira_na_tela"])
                ponta_rel = np.array([lam["ponta"][0] - PIVOT[0], lam["ponta"][1] - PIVOT[1]])
                item["ponta_na_mira_px"] = round(float(ponta_rel @ mira), 1)
            por_dir.setdefault(d, []).append(item)
        saida["modos"][modo] = por_dir
    # giro da lâmina entre quadros seguidos do ativo (q3..q7), em graus: um quadro que gira muito mais que os vizinhos é um pulo
    for modo, por_dir in saida["modos"].items():
        for d, itens in por_dir.items():
            itens.sort(key=lambda i: i["q"])
            for a, b in zip(itens, itens[1:]):
                if "lamina_angulo" in a and "lamina_angulo" in b:
                    b["lamina_giro_desde_anterior"] = round(abs(dif_angulo(b["lamina_angulo"], a["lamina_angulo"])), 1)
    # saltos do corpo e a lâmina em % de L
    for modo, por_dir in saida["modos"].items():
        for d, itens in por_dir.items():
            itens.sort(key=lambda i: i["q"])
            for a, b in zip(itens, itens[1:]):
                b["salto_desde_anterior_px"] = round(math.hypot(b["corpo_x"] - a["corpo_x"], b["corpo_y"] - a["corpo_y"]), 1)
        base = {i["q"]: i for i in por_dir.get("1-L", [])}
        for d, itens in por_dir.items():
            for i in itens:
                if "lamina_px" in i and i["q"] in base and "lamina_px" in base[i["q"]]:
                    i["lamina_pct_de_L"] = round(100.0 * i["lamina_px"] / base[i["q"]]["lamina_px"])
    saida["escala"] = escala(oficial_heroi, oficial_preparo, novo)
    velho = atlas_novo / "antigo" / "char_heroipreparo_atlas_unico_antes_do_conserto_S_SE"
    if Path(str(velho) + ".json").exists():
        antes = Atlas(velho)
        saida["antes_do_conserto_S_SE"] = {}
        for lado in ("s", "se", "e"):
            linhas = {}
            for q in range(3, 8):
                lam = lamina(antes.frame("ataque1", lado, q, False))
                if lam:
                    linhas[f"q{q}"] = {"lamina_px": round(lam["comprimento_px"], 1), "angulo": round(lam["angulo_graus"], 1)}
            saida["antes_do_conserto_S_SE"][lado] = linhas
    (pasta / "medidas.json").write_text(json.dumps(saida, indent=1, ensure_ascii=False), encoding="utf-8")
    for modo, por_dir in saida["modos"].items():
        print(f"== {modo}")
        for d in DIRS:
            itens = {i["q"]: i for i in por_dir.get(d, [])}
            q6 = itens.get(6, {})
            seam = lambda q: itens.get(q, {}).get("salto_desde_anterior_px", "-")
            print(f"{d:5s} q6 lado={q6.get('lado')}{'*' if q6.get('espelho') else ''} lamina={q6.get('lamina_px', '-')}px ({q6.get('lamina_pct_de_L', '-')}% de L) "
                  f"ang={q6.get('lamina_angulo', '-')} dif={q6.get('lamina_dif_mira', '-')} | saltos q2={seam(2)} q3={seam(3)} q4={seam(4)} q6={seam(6)} q7={seam(7)} q8={seam(8)}")


if __name__ == "__main__":
    pasta = Path(sys.argv[1])
    atlas = Path("production/qa/tripo-heroi/g5-inteiro/atlas")
    if "--atlas-pasta" in sys.argv:
        atlas = Path(sys.argv[sys.argv.index("--atlas-pasta") + 1])
    main(pasta, atlas)
