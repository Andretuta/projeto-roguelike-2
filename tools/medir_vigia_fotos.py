# -*- coding: utf-8 -*-
"""Mede as fotos da sonda do Vigia 3D (tests/playtest/vigia_3d_fotos) e escreve medidas.json na pasta
(Programador de Inimigos e Projeteis, 02/12/2026).

Roda da raiz do projeto, sem janela e sem o jogo:
    python -I tools/medir_vigia_fotos.py production/qa/evidence/vigia-3d-no-jogo/rodada-1

Usa as funcoes de tools/medir_boneco_piso.py (boneco achado pela diferenca para o piso vazio, L* do boneco e do piso que ele cobre,
vermelho de perigo R>=140, R-G>=70, R-B>=70). Saida por foto e por direcao (se, sw, nw, ne):
  - tamanho do Vigia na foto (px, 1% a 99% dos pixels), em px de arte (foto / foto_px_por_px_de_arte) e em U do chao no eixo x da tela;
  - L* do boneco (mediana e quartil mais escuro) e do piso que ele cobre; dL = diferenca;
  - vermelho na tela (px);
  - alcance horizontal do desenho nos quadros de golpe: de que ponto do pe ate onde chegam os pixels do boneco, para o lado
    para onde ele mira (se e ne para a direita da foto, sw e nw para a esquerda), em U do chao: no chao, um ponto a r U do pe na direcao
    (1,0) ou (0,-1) cai r x 45,2548 px do mundo para a direita do pe (Iso.AXIS_PX), entao alcance_U = dx_foto / (foto_px_por_px_de_arte x 45,2548).
"""

from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

AXIS_X = 45.2548


def carregar_ferramenta(raiz: Path):
    spec = importlib.util.spec_from_file_location("medir_boneco_piso", raiz / "tools" / "medir_boneco_piso.py")
    modulo = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(modulo)
    return modulo


def alcance(mod, foto, vazio, pe, caixa, escala, lado_direito: bool) -> dict:
    cheia, _ = mod.mascara(foto, vazio, pe, caixa)
    ys, xs = np.nonzero(cheia)
    if len(xs) < 50:
        return {}
    if lado_direito:
        ponta = float(np.percentile(xs, 99.5))
        dx = ponta - pe[0]
    else:
        ponta = float(np.percentile(xs, 0.5))
        dx = pe[0] - ponta
    topo = float(np.percentile(ys, 0.5))
    return {"dx_foto_px": round(dx, 1), "alcance_U": round(dx / (escala * AXIS_X), 2),
            "altura_topo_acima_do_pe_foto_px": round(pe[1] - topo, 1)}


def main(pasta: Path) -> None:
    raiz = Path(__file__).resolve().parent.parent
    mod = carregar_ferramenta(raiz)
    pos = json.loads((pasta / "posicoes.json").read_text(encoding="utf-8"))
    escala = float(pos["foto_px_por_px_de_arte"])
    vazio = mod.abrir(pasta, "_vazio.png")
    vazio2 = mod.abrir(pasta, "_vazio2.png")
    ruido = np.abs(vazio - vazio2).max(axis=2)
    saida = {"foto": pos["foto"], "ratio": pos["ratio"], "foto_px_por_px_de_arte": escala,
             "ruido_piso_vazio": {"maior_dif": int(ruido.max()), "px_acima_do_limiar": int((ruido > mod.LIMIAR).sum())},
             "estados": {}}
    caixa_fileira = (205, 345, 40)
    caixa_par = (215, 330, 40)
    for estado, lista in pos["estados"].items():
        arq = pasta / f"{estado}.png"
        if not arq.exists() or estado.startswith("heroi_") or estado.startswith("chao_"):
            continue
        foto = mod.abrir(pasta, f"{estado}.png")
        caixa = caixa_par if estado.startswith("comparacao") else caixa_fileira
        linhas = []
        for item in lista:
            m = mod.medir_boneco(foto, vazio, tuple(item["pe"]), caixa, True)
            m.update({"nome": item["nome"], "quem": item["quem"], "lado": item["lado"], "anim": item["anim"],
                      "quadro": item["quadro"], "pisca": item.get("pisca", False)})
            if "largura_px" in m:
                m["largura_px_de_arte"] = round(m["largura_px"] / escala)
                m["altura_px_de_arte"] = round(m["altura_px"] / escala)
            if estado.startswith("ataque") or estado == "parado" or estado.startswith("aviso") and not estado.endswith("_sem_pisca"):
                direita = item["nome"] in ("se", "ne", "3d", "hoje")
                m["alcance"] = alcance(mod, foto, vazio, tuple(item["pe"]), caixa, escala, direita)
            linhas.append(m)
        saida["estados"][estado] = linhas
    (pasta / "medidas.json").write_text(json.dumps(saida, indent=2, ensure_ascii=False), encoding="utf-8")
    # Resumo na tela.
    for estado, linhas in saida["estados"].items():
        for m in linhas:
            if m.get("nome") not in ("se", "ne", "3d", "hoje"):
                continue
            print(f"{estado:24s} {m['nome']:4s} {m['anim']:9s} q{m['quadro']} {m.get('largura_px', '?')}x{m.get('altura_px', '?')} "
                  f"L {m.get('L_boneco', '?')} piso {m.get('L_piso_atras', '?')} dL {m.get('dL', '?')} p25 {m.get('L_boneco_p25', '?')} "
                  f"verm {m.get('vermelho_px', '?')} alcance {m.get('alcance', {}).get('alcance_U', '-')}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
