# -*- coding: utf-8 -*-
"""Monta as folhas do golpe 1 do herói a partir dos recortes de tests/playtest/heroi_g5_golpe1_inteiro_fotos
(Programador de Inimigos e Projéteis, 02/12/2026). Roda da raiz do projeto, sem janela e sem o jogo:

    python -I tools/montar_heroi_golpe1.py production/qa/evidence/heroi-golpe1-inteiro/rodada-1 [--so=3-S,2-SE]

Lê quadros_hoje/ (o jogo como está) e quadros_novo/ (o atlas completo do Animador 3D) e escreve na mesma pasta:
  01_mosaico_8_direcoes_q0_q2_q3_q6_q11_{novo,hoje}.png   8 direções x 5 quadros, tamanho real (1x)
  02_sequencia_<direção>_hoje_x_novo.png                  os 12 quadros, hoje à esquerda e novo à direita (S, SE, L, NE, N)
  03_antes_x_depois_q0_q2_q3_q6_q11.png                   8 direções, cada quadro com hoje | novo lado a lado (1x)
  04_q6_3x_8_direcoes_{novo,hoje}[_com_area_de_dano].png  o quadro q6 a 3x, com a seta da mira (e o setor de dano, magenta)
  05_lamina_medida_q6.png                                 a lâmina que a medida achou (magenta), o guarda (verde) e a ponta (amarelo)
  06_escala_idle_corrida_x_golpe.png                      o herói parado, andando e nos quadros do golpe, no mesmo pé, 2x
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ORDEM = ["1-L", "2-SE", "3-S", "4-SO", "5-O", "6-NO", "7-N", "8-NE"]
NOME = {"1-L": "L", "2-SE": "SE", "3-S": "S", "4-SO": "SO", "5-O": "O", "6-NO": "NO", "7-N": "N", "8-NE": "NE"}
FASE = lambda q: "preparo" if q <= 2 else ("ativo" if q <= 6 else "recuperação")
PE = (240, 270)  # o pé no recorte de 480x420
def _fonte(tamanho: int):
    for caminho in ("C:/Windows/Fonts/arial.ttf", "C:/Windows/Fonts/segoeui.ttf"):
        try:
            return ImageFont.truetype(caminho, tamanho)
        except OSError:
            continue
    return ImageFont.load_default(size=tamanho)


FONTE = _fonte(15)
FONTE_G = _fonte(22)


def abrir(pasta: Path, modo: str, direcao: str, q: int | str, extra: str = "") -> Image.Image:
    return Image.open(pasta / f"quadros_{modo}" / f"{direcao}_q{q}{extra}.png").convert("RGB")


def regiao(img: Image.Image, x0: int, y0: int, x1: int, y1: int) -> Image.Image:
    return img.crop((x0, y0, x1, y1))


def rotulo(img: Image.Image, texto: str, fonte=FONTE) -> Image.Image:
    d = ImageDraw.Draw(img)
    largura = int(d.textlength(texto, font=fonte)) + 10
    d.rectangle((0, 0, largura, int(fonte.size) + 8), fill=(0, 0, 0))
    d.text((5, 3), texto, fill=(255, 255, 255), font=fonte)
    return img


def grade(tiles: list[Image.Image], colunas: int, vao: int = 4, fundo=(20, 20, 24)) -> Image.Image:
    w, h = tiles[0].size
    linhas = (len(tiles) + colunas - 1) // colunas
    folha = Image.new("RGB", (colunas * (w + vao) + vao, linhas * (h + vao) + vao), fundo)
    for i, t in enumerate(tiles):
        folha.paste(t, (vao + (i % colunas) * (w + vao), vao + (i // colunas) * (h + vao)))
    return folha


def main(pasta: Path, so: list[str]) -> None:
    raiz = Path(__file__).resolve().parent.parent
    dirs = [d for d in ORDEM if not so or d in so]
    # 01 mosaico, 8 direções x 5 quadros, 1x
    qs = [0, 2, 3, 6, 11]
    for modo in ("novo", "hoje"):
        tiles = []
        for d in dirs:
            for q in qs:
                t = regiao(abrir(pasta, modo, d, q), 40, 20, 440, 400)
                tiles.append(rotulo(t, f"{NOME[d]} q{q} {FASE(q)}"))
        grade(tiles, len(qs)).save(pasta / f"01_mosaico_8_direcoes_q0_q2_q3_q6_q11_{modo}.png")
    # 02 sequências
    for d in [x for x in ("3-S", "2-SE", "1-L", "8-NE", "7-N") if x in dirs]:
        blocos = []
        for modo in ("hoje", "novo"):
            tiles = [rotulo(regiao(abrir(pasta, modo, d, q), 90, 50, 390, 350), f"{modo} {NOME[d]} q{q} {FASE(q)}") for q in range(12)]
            blocos.append(grade(tiles, 4))
        folha = Image.new("RGB", (blocos[0].width * 2 + 12, blocos[0].height), (90, 90, 100))
        folha.paste(blocos[0], (0, 0))
        folha.paste(blocos[1], (blocos[0].width + 12, 0))
        folha.save(pasta / f"02_sequencia_{d}_hoje_x_novo.png")
    # 03 antes x depois
    tiles = []
    for d in dirs:
        for q in qs:
            a = rotulo(regiao(abrir(pasta, "hoje", d, q), 90, 50, 390, 350), f"hoje {NOME[d]} q{q}")
            b = rotulo(regiao(abrir(pasta, "novo", d, q), 90, 50, 390, 350), f"novo {NOME[d]} q{q}")
            par = Image.new("RGB", (a.width * 2 + 4, a.height), (230, 230, 80))
            par.paste(a, (0, 0))
            par.paste(b, (a.width + 4, 0))
            tiles.append(par)
    grade(tiles, len(qs), vao=8).save(pasta / "03_antes_x_depois_q0_q2_q3_q6_q11.png")
    # 04 q6 a 3x
    for modo in ("novo", "hoje"):
        for extra, nome in (("", ""), ("_area", "_com_area_de_dano")):
            tiles = []
            for d in dirs:
                t = regiao(abrir(pasta, modo, d, 6, extra), 80, 70, 400, 340).resize((960, 810), Image.LANCZOS)
                tiles.append(rotulo(t, f"{modo} {NOME[d]} q6 (ativo, último)" + (" + setor de dano 1,6 U" if extra else ""), FONTE_G))
            grade(tiles, 4, vao=6).save(pasta / f"04_q6_3x_8_direcoes_{modo}{nome}.png")
    # 07 e 08: S e SE, os quadros q4..q7 a 1x (em cima) e q5, q6, q7 a 3x (embaixo)
    for d in [x for x in ("3-S", "2-SE") if x in dirs]:
        for modo in ("novo", "hoje"):
            um = [rotulo(regiao(abrir(pasta, modo, d, q), 100, 60, 380, 330), f"{modo} {NOME[d]} q{q} 1x") for q in (4, 5, 6, 7)]
            tres = [rotulo(regiao(abrir(pasta, modo, d, q), 130, 80, 350, 300).resize((660, 660), Image.LANCZOS), f"{modo} {NOME[d]} q{q} 3x") for q in (5, 6, 7)]
            linha1 = grade(um, 4)
            linha3 = grade(tres, 3)
            folha = Image.new("RGB", (max(linha1.width, linha3.width), linha1.height + linha3.height + 6), (20, 20, 24))
            folha.paste(linha1, (0, 0))
            folha.paste(linha3, (0, linha1.height + 6))
            folha.save(pasta / f"07_{NOME[d]}_q4_q7_1x_e_3x_{modo}.png")
    # 05 e 06 a partir do atlas (lâmina achada e escala)
    spec = importlib.util.spec_from_file_location("medir", raiz / "tools" / "medir_heroi_golpe1.py")
    medir = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(medir)
    novo = medir.Atlas(raiz / "production/qa/tripo-heroi/g5-inteiro/atlas/char_heroipreparo_atlas_unico")
    if "--atlas-pasta" in sys.argv:
        novo = medir.Atlas(Path(sys.argv[sys.argv.index("--atlas-pasta") + 1]) / "char_heroipreparo_atlas_unico")
    heroi = medir.Atlas(raiz / "assets/art/characters/char_heroi_atlas_unico")
    prep = medir.Atlas(raiz / "assets/art/characters/char_heroipreparo_atlas_unico")

    def desenhar(f: np.ndarray, marcar: bool) -> Image.Image:
        fundo = np.full((256, 256, 3), (58, 58, 70), np.uint8)
        a = f[..., 3] > 200
        fundo[a] = f[a][:, :3]
        if marcar:
            lam = medir.lamina(f)
            if lam:
                fundo[lam["mask"]] = (255, 0, 255)
                gx, gy = map(int, lam["guarda"])
                px, py = map(int, lam["ponta"])
                fundo[max(gy - 2, 0):gy + 3, max(gx - 2, 0):gx + 3] = (0, 255, 0)
                fundo[max(py - 2, 0):py + 3, max(px - 2, 0):px + 3] = (255, 255, 0)
        return Image.fromarray(fundo)

    tiles = []
    for lado in ("s", "se", "e", "ne", "norte"):
        for nome, atlas in (("novo", novo),):
            tiles.append(rotulo(desenhar(atlas.frame("ataque1", lado, 6, False), True).resize((512, 512), Image.NEAREST), f"novo {lado} q6", FONTE_G))
    velho = Path(sys.argv[sys.argv.index("--atlas-pasta") + 1]) if "--atlas-pasta" in sys.argv else raiz / "production/qa/tripo-heroi/g5-inteiro/atlas"
    velho = velho / "antigo" / "char_heroipreparo_atlas_unico_antes_do_conserto_S_SE"
    if Path(str(velho) + ".json").exists():
        antes = medir.Atlas(velho)
        for lado in ("s", "se"):
            tiles.append(rotulo(desenhar(antes.frame("ataque1", lado, 6, False), True).resize((512, 512), Image.NEAREST), f"ANTES do conserto {lado} q6", FONTE_G))
    for lado in ("se", "ne"):
        tiles.append(rotulo(desenhar(heroi.frame("ataque1", lado, 6, False), True).resize((512, 512), Image.NEAREST), f"hoje (oficial) {lado} q6", FONTE_G))
    grade(tiles, 4, vao=6).save(pasta / "05_lamina_medida_q6.png")

    refs = [("idle se q0", heroi.frame("idle", "se", 0, False)), ("idle ne q0", heroi.frame("idle", "ne", 0, False)),
            ("corrida se q2", heroi.frame("corrida", "se", 2, False)), ("corrida ne q2", heroi.frame("corrida", "ne", 2, False))]
    for lado in ("s", "se", "e", "ne", "norte"):
        refs.append((f"novo {lado} q0", novo.frame("ataque1", lado, 0, False)))
        refs.append((f"novo {lado} q11", novo.frame("ataque1", lado, 11, False)))
    tiles = []
    for nome, f in refs:
        t = Image.new("RGB", (256, 256), (58, 58, 70))
        d = ImageDraw.Draw(t)
        d.line((0, 224, 255, 224), fill=(255, 220, 0), width=1)   # o chão (pé = y 224)
        a = f[..., 3] > 200
        arr = np.array(t)
        arr[a] = f[a][:, :3]
        t = Image.fromarray(arr)
        ys, xs = np.nonzero(a)
        d = ImageDraw.Draw(t)
        d.line((0, int(ys.min()), 255, int(ys.min())), fill=(0, 255, 255), width=1)  # o topo
        tiles.append(rotulo(t.resize((384, 384), Image.NEAREST), f"{nome}: topo {224 - int(ys.min())} px acima do pé", FONTE))
    grade(tiles, 7, vao=4).save(pasta / "06_escala_idle_corrida_x_golpe.png")
    print("folhas escritas em", pasta)


if __name__ == "__main__":
    so = []
    for arg in sys.argv[2:]:
        if arg.startswith("--so="):
            so = arg[5:].split(",")
    main(Path(sys.argv[1]), so)
