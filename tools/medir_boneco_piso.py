# -*- coding: utf-8 -*-
"""Mede, nas fotos das sondas de boneco 3D (tests/playtest/atirador_v5_fotos, tique_3d_fotos), a luz do boneco e a do piso
que ele cobre, o tamanho dele na tela e o vermelho que aparece (Programador de Inimigos e Projeteis, 02/12/2026).

Roda da raiz do projeto, sem janela e sem o jogo:
    python -I tools/medir_boneco_piso.py poses PASTA --caixa 75,175,25 [--vermelho]
    python -I tools/medir_boneco_piso.py piso PASTA [PASTA ...]
    python -I tools/medir_boneco_piso.py andar PASTA

PASTA tem as fotos da sonda: _vazio.png e _vazio2.png (o piso sem bonecos), uma foto por estado e posicoes.json (onde
ficam os pes de cada boneco na foto, em pixels da foto). Como achar o boneco: a diferenca (maior canal, > LIMIAR) entre a
foto do estado e o piso vazio, dentro de uma caixa em volta do pe (--caixa meia_largura,acima,abaixo, em px da foto).
"Piso atras do boneco" = a mediana de L* do piso vazio nos MESMOS pixels que o boneco cobre. L* e o CIE L* (0 a 100)
do sRGB. O ruido da sonda (luz e poeira que se mexem) e medido entre _vazio e _vazio2 e escrito na saida.
Vermelho (--vermelho): pixel do boneco com R >= 140, R-G >= 70 e R-B >= 70 (o vermelho de perigo E5383B depois da luz).
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

LIMIAR = 24
TAMANHO_FOLHA = 1


def l_estrela(rgb: np.ndarray) -> np.ndarray:
    """CIE L* (0 a 100) de pixels sRGB 0..255 (forma (n, 3))."""
    c = rgb.astype(np.float64) / 255.0
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    y = 0.2126 * lin[:, 0] + 0.7152 * lin[:, 1] + 0.0722 * lin[:, 2]
    f = np.where(y > 216.0 / 24389.0, np.cbrt(y), (24389.0 / 27.0 * y + 16.0) / 116.0)
    return 116.0 * f - 16.0


def abrir(pasta: Path, nome: str) -> np.ndarray:
    return np.asarray(Image.open(pasta / nome).convert("RGB")).astype(np.int16)


def mascara(foto: np.ndarray, vazio: np.ndarray, pe: tuple[float, float], caixa: tuple[int, int, int]):
    """(mascara booleana da foto inteira, retangulo) do boneco com o pe em `pe`."""
    meia, acima, abaixo = caixa
    x0 = max(int(pe[0]) - meia, 0)
    x1 = min(int(pe[0]) + meia, foto.shape[1])
    y0 = max(int(pe[1]) - acima, 0)
    y1 = min(int(pe[1]) + abaixo, foto.shape[0])
    dif = np.abs(foto - vazio).max(axis=2)
    cheia = np.zeros(dif.shape, dtype=bool)
    cheia[y0:y1, x0:x1] = dif[y0:y1, x0:x1] > LIMIAR
    return cheia, (x0, y0, x1, y1)


def medir_boneco(foto, vazio, pe, caixa, vermelho: bool) -> dict:
    cheia, (x0, y0, x1, y1) = mascara(foto, vazio, pe, caixa)
    n = int(cheia.sum())
    if n < 20:
        return {"pixels": n, "nota": "boneco nao achado"}
    pix = foto[cheia]
    chao = vazio[cheia]
    ys, xs = np.nonzero(cheia)
    saida = {
        "pixels": n,
        # Extremos robustos (1% a 99% dos pixels do boneco): o ruido solto do piso nao alarga a caixa.
        "largura_px": int(np.percentile(xs, 99) - np.percentile(xs, 1) + 1),
        "altura_px": int(np.percentile(ys, 99) - np.percentile(ys, 1) + 1),
        "L_boneco": round(float(np.median(l_estrela(pix))), 1),
        "L_piso_atras": round(float(np.median(l_estrela(chao))), 1),
    }
    saida["dL"] = round(saida["L_boneco"] - saida["L_piso_atras"], 1)
    # Os 25% mais escuros do boneco contra o piso (o corpo, sem o brilho do contorno): para ver se ele some.
    ele = l_estrela(pix)
    saida["L_boneco_p25"] = round(float(np.percentile(ele, 25)), 1)
    if vermelho:
        r, g, b = pix[:, 0], pix[:, 1], pix[:, 2]
        saida["vermelho_px"] = int(((r >= 140) & (r - g >= 70) & (r - b >= 70)).sum())
    return saida


def cmd_poses(pasta: Path, caixa, vermelho: bool) -> dict:
    pos = json.loads((pasta / "posicoes.json").read_text(encoding="utf-8"))
    vazio = abrir(pasta, "_vazio.png")
    vazio2 = abrir(pasta, "_vazio2.png")
    ruido = np.abs(vazio - vazio2).max(axis=2)
    saida = {"ruido_piso_vazio": {"maior_dif": int(ruido.max()), "px_acima_do_limiar": int((ruido > LIMIAR).sum()),
                                  "limiar": LIMIAR}, "estados": {}}
    for estado, lista in pos["estados"].items():
        arq = pasta / f"{estado}.png"
        if not arq.exists() or not isinstance(lista, list):
            continue
        foto = abrir(pasta, f"{estado}.png")
        linhas = []
        for item in lista:
            m = medir_boneco(foto, vazio, tuple(item["pe"]), caixa, vermelho)
            m.update({"nome": item["nome"], "quem": item["quem"], "lado": item.get("lado"), "quadro": item.get("quadro")})
            linhas.append(m)
        saida["estados"][estado] = linhas
    return saida


def cmd_piso(pastas: list[Path]) -> dict:
    """Mediana de L* do piso vazio na area em volta da fileira de bonecos (do herois para a esquerda e em volta)."""
    saida = {}
    for pasta in pastas:
        pos = json.loads((pasta / "posicoes.json").read_text(encoding="utf-8"))
        vazio = abrir(pasta, "_vazio.png")
        hx, hy = pos["heroi"]
        x0, x1 = max(int(hx) - 400, 0), min(int(hx) + 40, vazio.shape[1])
        y0, y1 = max(int(hy) - 290, 0), min(int(hy) + 290, vazio.shape[0])
        area = vazio[y0:y1, x0:x1].reshape(-1, 3)
        ele = l_estrela(area)
        saida[pos.get("sala", pasta.name)] = {"L_mediana": round(float(np.median(ele)), 1), "L_p10": round(float(np.percentile(ele, 10)), 1),
                                             "L_p90": round(float(np.percentile(ele, 90)), 1), "ancora": pos.get("ancora")}
    return saida


def cmd_andar(pasta: Path) -> dict:
    """Monta a sequencia da caminhada: uma imagem com os quadros em linha (v4 e v5 vem juntos em cada recorte) e um GIF."""
    pos = json.loads((pasta / "posicoes.json").read_text(encoding="utf-8"))
    saida = {"velocidade_u_por_s": pos.get("velocidade_u_por_s"), "passo_s": pos.get("passo_s")}
    for nome in ("se", "ne"):
        quadros = sorted(pasta.glob(f"andar_{nome}_[0-9][0-9].png"))
        if not quadros:
            continue
        imgs = [Image.open(q).convert("RGB") for q in quadros]
        w, h = imgs[0].size
        colunas = 4
        linhas = (len(imgs) + colunas - 1) // colunas
        folha = Image.new("RGB", (w * colunas, h * linhas), (0, 0, 0))
        for i, im in enumerate(imgs):
            folha.paste(im, ((i % colunas) * w, (i // colunas) * h))
        folha.save(pasta / f"andar_{nome}_sequencia.png")
        imgs[0].save(pasta / f"andar_{nome}.gif", save_all=True, append_images=imgs[1:], duration=int(1000 * (pos.get("passo_s") or 0.125)), loop=0)
        # Deslocamento do pe na tela entre quadros seguidos (px da foto), v4 e v5.
        desl = []
        for i in range(1, len(imgs)):
            a = pos["estados"][f"andar_{nome}_{i - 1:02d}"]["pes"]
            b = pos["estados"][f"andar_{nome}_{i:02d}"]["pes"]
            desl.append([round(float(np.hypot(b[k][0] - a[k][0], b[k][1] - a[k][1])), 1) for k in range(2)])
        saida[nome] = {"quadros": len(imgs), "deslocamento_px_por_quadro_v4_v5": desl[0] if desl else None}
    return saida


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("poses")
    p.add_argument("pasta", type=Path)
    p.add_argument("--caixa", default="75,175,25")
    p.add_argument("--vermelho", action="store_true")
    p.add_argument("--saida", type=Path)
    q = sub.add_parser("piso")
    q.add_argument("pastas", type=Path, nargs="+")
    r = sub.add_parser("andar")
    r.add_argument("pasta", type=Path)
    a = ap.parse_args()
    if a.cmd == "poses":
        caixa = tuple(int(v) for v in a.caixa.split(","))
        res = cmd_poses(a.pasta, caixa, a.vermelho)
        if a.saida:
            a.saida.write_text(json.dumps(res, indent=2, ensure_ascii=False), encoding="utf-8")
    elif a.cmd == "piso":
        res = cmd_piso(a.pastas)
    else:
        res = cmd_andar(a.pasta)
    json.dump(res, sys.stdout, indent=2, ensure_ascii=False)
    print()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
