# -*- coding: utf-8 -*-
"""Monta a sequência (folha de 4 colunas) e o GIF da caminhada do Atirador e mede se a cabeça "pula" ao passar de parado
para andando (Programador de Inimigos e Projéteis, 02/12/2026).

Roda da raiz do projeto, sem janela e sem o jogo, sobre a pasta da sonda `tests/playtest/atirador_v6_fotos --andar`:
    python -I tools/atirador_andar_cabeca.py PASTA

PASTA tem `_vazio.png`, `posicoes.json` e `andar_<se|ne>_NN.png` (NN = 00 é o idle parado, 01 a 12 são os quadros do andar,
um por 1/8 s, na velocidade do jogo). O boneco é achado pela diferença (maior canal > 24) para o piso vazio, numa caixa em
volta do pé. A "cabeça" é o topo da silhueta (1% mais alto dos pixels): mede-se a altura do topo acima do pé e o quanto ela
muda de um quadro para o seguinte (em px da foto; ratio = foto / tela do jogo vem de posicoes.json).
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

LIMIAR = 24


def main(pasta: Path) -> None:
    pos = json.loads((pasta / "posicoes.json").read_text(encoding="utf-8"))
    ratio = float(pos["ratio"])
    vazio = np.asarray(Image.open(pasta / "_vazio.png").convert("RGB")).astype(np.int16)
    passo = float(pos.get("passo_s", 0.125))
    saida: dict = {"velocidade_u_por_s": pos.get("velocidade_u_por_s"), "passo_s": passo, "ratio_foto_por_tela": ratio}
    for nome in ("se", "ne"):
        arquivos = sorted(pasta.glob(f"andar_{nome}_[0-9][0-9].png"))
        if not arquivos:
            continue
        imgs = [Image.open(a).convert("RGB") for a in arquivos]
        w, h = imgs[0].size
        colunas = 4
        linhas = (len(imgs) + colunas - 1) // colunas
        folha = Image.new("RGB", (w * colunas, h * linhas), (0, 0, 0))
        for i, im in enumerate(imgs):
            folha.paste(im, ((i % colunas) * w, (i // colunas) * h))
        folha.save(pasta / f"andar_{nome}_sequencia.png")
        imgs.pop(0)  # o GIF é só a caminhada (o 00 é o idle parado)
        imgs[0].save(pasta / f"andar_{nome}.gif", save_all=True, append_images=imgs[1:], duration=int(1000 * passo), loop=0)
        linhas_med = []
        for arq in arquivos:
            chave = arq.stem
            info = pos["estados"][chave]
            x0, y0, rw, rh = info["recorte"]
            pe = (info["pe"][0] * ratio - x0, info["pe"][1] * ratio - y0)
            foto = np.asarray(Image.open(arq).convert("RGB")).astype(np.int16)
            piso = vazio[y0:y0 + rh, x0:x0 + rw]
            dif = np.abs(foto - piso).max(axis=2) > LIMIAR
            caixa = np.zeros_like(dif)
            ya, yb = max(int(pe[1]) - 190, 0), min(int(pe[1]) + 30, dif.shape[0])
            xa, xb = max(int(pe[0]) - 70, 0), min(int(pe[0]) + 90, dif.shape[1])
            caixa[ya:yb, xa:xb] = dif[ya:yb, xa:xb]
            ys, xs = np.nonzero(caixa)
            if len(ys) < 50:
                linhas_med.append({"quadro": chave, "nota": "boneco nao achado"})
                continue
            topo = float(np.percentile(ys, 1))
            pes = float(np.percentile(ys, 99))
            linhas_med.append({
                "quadro": chave, "anim": info["anim"], "indice": info["quadro"],
                "topo_acima_do_pe_px_foto": round(pe[1] - topo, 1),
                "base_abaixo_do_pe_px_foto": round(pes - pe[1], 1),
                "altura_px_foto": round(pes - topo, 1),
                "x_do_centro_menos_pe_px_foto": round(float(np.median(xs)) - pe[0], 1),
            })
        saida[nome] = linhas_med
        topos = [m["topo_acima_do_pe_px_foto"] for m in linhas_med if "topo_acima_do_pe_px_foto" in m]
        if len(topos) > 2:
            saida[nome + "_resumo"] = {
                "idle_topo": topos[0], "andar_topo_min": min(topos[1:]), "andar_topo_max": max(topos[1:]),
                "maior_salto_entre_quadros_seguidos": round(max(abs(b - a) for a, b in zip(topos, topos[1:])), 1),
                "salto_idle_para_primeiro_quadro_do_andar": round(topos[1] - topos[0], 1),
                "px_de_jogo_por_px_de_foto": round(1.0 / ratio, 3),
            }
    (pasta / "andar_cabeca.json").write_text(json.dumps(saida, indent=2, ensure_ascii=False), encoding="utf-8")
    json.dump({k: v for k, v in saida.items() if k.endswith("_resumo")}, sys.stdout, indent=2, ensure_ascii=False)
    print()


if __name__ == "__main__":
    main(Path(sys.argv[1]))
