"""Mede o recuo de uma mesma sola entre quadros consecutivos de apoio.

Uso: python -I tools/medir_passada_2d.py tira.png marcacao.json saida.json
A marcação tem "direcao_tela" [x,y] (avanço do ator), "alvo_px_quadro",
"tolerancia_px", e "apoios": lista de {"pe": "direito", "quadros": [...]}.
Use quadros a partir de 1. Cada apoio é um trecho contínuo do mesmo pé.
Cada quadro tem "quadro" e, opcionalmente, "sola" [x,y] já medida ou
"intervalo_x" [mínimo,máximo] inclusivo para limitar a leitura do alfa.
"quadros_voo" só deve listar quadros confirmados; o resto fica sem classificação.
"""
import argparse
import hashlib
import json
import math
import statistics
from pathlib import Path

import numpy as np
from PIL import Image


def sola(quadro, anotacao):
    if "sola" in anotacao:
        x, y = anotacao["sola"]
        if not (0 <= x < quadro.shape[1] and 0 <= y < quadro.shape[0]):
            raise ValueError("Sola anotada fora do quadro")
        return float(x), float(y)
    ys, xs = np.where(quadro >= 128)
    if "intervalo_x" in anotacao:
        x0, x1 = anotacao["intervalo_x"]
        selecao = (xs >= x0) & (xs <= x1)
        xs, ys = xs[selecao], ys[selecao]
    if not ys.size:
        raise ValueError("Sem pixels opacos na região anotada")
    base = int(ys.max())
    return float(np.median(xs[ys >= base - 3])), base


def medir(tira, marcacao):
    with Image.open(tira) as imagem:
        w, h = imagem.size
        if not h or w % h:
            raise ValueError("A tira deve conter quadros quadrados em uma fileira")
        alfa = np.asarray(imagem.convert("RGBA"))[..., 3]
    n = w // h
    vx, vy = marcacao["direcao_tela"]
    norma = math.hypot(vx, vy)
    if not norma:
        raise ValueError("A direção de avanço precisa ser diferente de zero")
    ux, uy = vx / norma, vy / norma
    alvo = float(marcacao["alvo_px_quadro"])
    tol = float(marcacao.get("tolerancia_px", 3))
    if alvo <= 0 or tol < 0:
        raise ValueError("Alvo deve ser positivo e tolerância não pode ser negativa")

    apoios, transicoes, vistos = [], [], set()
    for trecho in marcacao["apoios"]:
        pontos = []
        for anotacao in trecho["quadros"]:
            q = anotacao["quadro"]
            if not 1 <= q <= n or (trecho["pe"], q) in vistos:
                raise ValueError(f"Quadro fora da tira ou pé duplicado: {q}")
            vistos.add((trecho["pe"], q))
            x, y = sola(alfa[:, (q - 1) * h:q * h], anotacao)
            pontos.append({"quadro": q, "sola": [x, y]})
        if not pontos:
            raise ValueError("Trecho sem quadros")
        deltas = []
        for a, b in zip(pontos, pontos[1:]):
            if b["quadro"] != a["quadro"] % n + 1:
                raise ValueError("Anote apoios descontínuos em trechos separados")
            dx = b["sola"][0] - a["sola"][0]
            dy = b["sola"][1] - a["sola"][1]
            recuo = -(dx * ux + dy * uy)
            item = {"de": a["quadro"], "para": b["quadro"], "delta_xy_px": [round(dx, 3), round(dy, 3)],
                    "recuo_px": round(recuo, 3), "desvio_lateral_px": round(-dx * uy + dy * ux, 3),
                    "dentro_alvo": recuo > 0 and abs(recuo - alvo) <= tol}
            deltas.append(item)
            transicoes.append(item)
        apoios.append({"pe": trecho["pe"], "quadros": pontos, "transicoes": deltas})

    contatos = {q for _, q in vistos}
    voo = set(marcacao.get("quadros_voo", []))
    todos = set(range(1, n + 1))
    if voo & contatos or not voo <= todos:
        raise ValueError("Quadros de voo inválidos ou contraditórios com contato")
    recuos = [t["recuo_px"] for t in transicoes]
    estimativa = round(statistics.mean(recuos) * n, 3) if recuos else None
    pes_com_medida = {a["pe"] for a in apoios if a["transicoes"]}
    suficientes = len(pes_com_medida) >= 2 and not (todos - contatos - voo)
    passa = suficientes and all(t["dentro_alvo"] for t in transicoes)
    return {
        "tira": tira.name, "sha256": hashlib.sha256(tira.read_bytes()).hexdigest(),
        "quadros": n, "direcao_tela": [round(ux, 6), round(uy, 6)],
        "alvo_recuo_px_quadro": alvo, "tolerancia_px": tol, "alvo_passada_px": round(alvo * n, 3),
        "passada_px": estimativa if passa else None,
        "passada_px_extrapolada_sem_validacao": estimativa,
        "criterio_recuo": "passa" if passa else ("reprova" if any(not t["dentro_alvo"] for t in transicoes) else "inconclusivo"),
        "quadros_voo": sorted(voo), "quadros_sem_classificacao": sorted(todos - contatos - voo),
        "apoios": apoios, "nota": marcacao.get("nota"),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("tira", type=Path)
    parser.add_argument("marcacao", type=Path)
    parser.add_argument("saida", type=Path)
    args = parser.parse_args()
    marcacao = json.loads(args.marcacao.read_text(encoding="utf-8-sig"))
    resultado = medir(args.tira, marcacao)
    with args.saida.open("x", encoding="utf-8") as f:
        json.dump(resultado, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(args.saida, resultado["criterio_recuo"], resultado["passada_px_extrapolada_sem_validacao"])


if __name__ == "__main__":
    main()
