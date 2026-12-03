# -*- coding: utf-8 -*-
"""Folhas e números do virote saindo da ponta da besta (Programador de Inimigos e Projéteis, 02/12/2026). Roda da raiz do projeto:

    python -I tools/montar_virote_ponta.py production/qa/evidence/atirador-3d-no-jogo/rodada-6

Lê antes/ e depois/ (tests/playtest/atirador_virote_ponta_fotos) e escreve na pasta:
  virote_antes_x_depois_<direção>_3x.png   duas linhas (antes em cima, depois embaixo) x 7 instantes (0 a 200 ms), recorte 3x
  virote_cabeca_a_ponta.json               distância da cabeça do virote à ponta da besta, por direção e instante (px de tela a 1x)
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TEMPOS = [0, 20, 40, 60, 80, 120, 200]


def fonte(tamanho: int):
    try:
        return ImageFont.truetype("C:/Windows/Fonts/arial.ttf", tamanho)
    except OSError:
        return ImageFont.load_default(size=tamanho)


def main(pasta: Path) -> None:
    dados = {m: json.loads((pasta / m / "posicoes.json").read_text(encoding="utf-8")) for m in ("antes", "depois")}
    resumo: dict = {}
    for nome in ("se", "sw", "nw", "ne"):
        linhas = []
        resumo[nome] = {}
        for modo in ("antes", "depois"):
            tiles = []
            for ms in TEMPOS:
                img = Image.open(pasta / modo / f"{nome}_t{ms:03d}.png").convert("RGB")
                reg = next(q for q in dados[modo]["quadros"] if q["nome"] == nome and abs(q["t"] * 1000 - ms) < 1)
                d = ImageDraw.Draw(img)
                # ponta da besta (ciano) e cabeça do virote (amarelo), no recorte 3x
                ox, oy = reg["recorte"][0], reg["recorte"][1]
                for chave, cor in (("ponta_da_besta", (0, 255, 255)), ("virote_cabeca", (255, 255, 0))):
                    x = (reg[chave][0] - ox) * 3
                    y = (reg[chave][1] - oy) * 3
                    d.ellipse((x - 5, y - 5, x + 5, y + 5), outline=cor, width=2)
                d.rectangle((0, 0, 330, 28), fill=(0, 0, 0))
                d.text((6, 4), f"{modo} {nome} t={ms} ms  cabeça-ponta {reg['cabeca_a_ponta_px']:.1f} px", fill=(255, 255, 255), font=fonte(18))
                tiles.append(img)
                resumo[nome].setdefault(modo, {})[str(ms)] = round(reg["cabeca_a_ponta_px"], 1)
            linhas.append(tiles)
        w, h = linhas[0][0].size
        folha = Image.new("RGB", (len(TEMPOS) * (w + 4) + 4, 2 * (h + 4) + 4), (20, 20, 24))
        for r, tiles in enumerate(linhas):
            for c, t in enumerate(tiles):
                folha.paste(t, (4 + c * (w + 4), 4 + r * (h + 4)))
        folha.save(pasta / f"virote_antes_x_depois_{nome}_3x.png")
        # Zoom na ponta da besta: instantes 0, 20, 60, 120 ms, antes (em cima) e depois (embaixo); o recorte 3x já está em torno do boneco
        sel = [0, 20, 60, 120]
        zs = []
        for r in range(2):
            for ms in sel:
                t = linhas[r][TEMPOS.index(ms)]
                zs.append(t)
        zw, zh = zs[0].size
        zoom = Image.new("RGB", (len(sel) * (zw + 4) + 4, 2 * (zh + 4) + 4), (20, 20, 24))
        for i, t in enumerate(zs):
            zoom.paste(t, (4 + (i % len(sel)) * (zw + 4), 4 + (i // len(sel)) * (zh + 4)))
        zoom.save(pasta / f"virote_zoom_{nome}_0_20_60_120ms.png")
        # Close-up a 6x da ponta (0, 20, 60 ms), antes em cima e depois embaixo
        fechados = []
        for modo in ("antes", "depois"):
            for ms in (0, 20, 60):
                img = Image.open(pasta / modo / f"{nome}_t{ms:03d}.png").convert("RGB")
                reg = next(q for q in dados[modo]["quadros"] if q["nome"] == nome and abs(q["t"] * 1000 - ms) < 1)
                cx = (reg["ponta_da_besta"][0] - reg["recorte"][0]) * 3
                cy = (reg["ponta_da_besta"][1] - reg["recorte"][1]) * 3
                caixa = (int(cx - 110), int(cy - 80), int(cx + 110), int(cy + 80))
                pedaco = img.crop(caixa).resize((660, 480), Image.NEAREST)
                d = ImageDraw.Draw(pedaco)
                d.rectangle((0, 0, 330, 28), fill=(0, 0, 0))
                d.text((6, 4), f"{modo} {nome} t={ms} ms (6x)", fill=(255, 255, 255), font=fonte(18))
                fechados.append(pedaco)
        sheet = Image.new("RGB", (3 * 664 + 4, 2 * 484 + 4), (20, 20, 24))
        for i, t in enumerate(fechados):
            sheet.paste(t, (4 + (i % 3) * 664, 4 + (i // 3) * 484))
        sheet.save(pasta / f"virote_ponta_6x_{nome}.png")
    (pasta / "virote_cabeca_a_ponta.json").write_text(json.dumps(resumo, indent=1, ensure_ascii=False), encoding="utf-8")
    for nome, v in resumo.items():
        print(nome, "antes", v["antes"], "depois", v["depois"])


if __name__ == "__main__":
    main(Path(sys.argv[1]))
