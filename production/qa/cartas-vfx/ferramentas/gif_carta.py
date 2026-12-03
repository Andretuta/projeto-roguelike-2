#!/usr/bin/env python3
"""gif_carta.py - GIF "sem carta x com carta" a partir de duas rodadas de cartas_jogo.gd ([2] Artista Técnico, 01/12/2026).

Cada rodada é uma pasta com f_NNNN.png (recorte do herói, 640x400, 1x), h_NNNN.png (vagas do HUD) e cartas_jogo.json
(com o tempo de jogo de cada quadro). Reamostra as duas a 25 quadros por segundo de JOGO (1x) pelo tempo, põe lado a lado
(esquerda sem carta, direita com carta) e as vagas do HUD embaixo. Escreve também o .json das medidas de quadro.

  python -I gif_carta.py --sem <pasta> --com <pasta> --saida <gif> [--titulo "Mão Ligeira"] [--medidas <json>]
"""
import argparse
import json
import os
import statistics

from PIL import Image, ImageDraw

FPS = 25


def carrega(pasta):
    meta = json.load(open(os.path.join(pasta, "cartas_jogo.json"), encoding="utf-8"))
    return meta, meta["quadros_lista"]


def medidas(meta, quadros):
    pm = [q["process_ms"] for q in quadros if q.get("process_ms") is not None]
    custo = None
    if quadros and "cardfx_usec" in quadros[-1] and "quadro_jogo" in quadros[-1]:
        dq = max(quadros[-1]["quadro_jogo"] - quadros[0]["quadro_jogo"], 1)
        custo = round((quadros[-1]["cardfx_usec"] - quadros[0]["cardfx_usec"]) / dq, 1)
    dc = [q["draw_calls"] for q in quadros]
    return {"quadros": len(quadros), "cardfx_us_por_quadro": custo,
            "nota_process_ms": "inclui a leitura da imagem e o PNG da captura; não é o custo do jogo", "process_ms_medio": round(statistics.mean(pm), 2) if pm else None,
            "process_ms_max": round(max(pm), 2) if pm else None,
            "draw_calls_medio": round(statistics.mean(dc), 1), "draw_calls_max": max(dc),
            "memoria_texturas_mb": meta["memoria_texturas_mb"], "memoria_video_mb": meta["memoria_video_mb"]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sem", required=True)
    ap.add_argument("--com", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--titulo", default="")
    ap.add_argument("--medidas")
    a = ap.parse_args()
    ms, qs = carrega(a.sem)
    mc, qc = carrega(a.com)
    fim = min(qs[-1]["t"], qc[-1]["t"])
    ticks = int(fim * FPS)
    # recorte menor em volta do herói (no f_ ele fica em x 300, y 250) e as vagas do HUD
    CX, CY, W, HEROI_H, HUD_W, HUD_H = 90, 70, 440, 300, 300, 150
    out = []

    def perto(qs, t):
        return min(qs, key=lambda q: abs(q["t"] - t))["n"]

    for k in range(ticks + 1):
        t = k / FPS
        im = Image.new("RGB", (W * 2 + 6, 28 + HEROI_H + HUD_H), (14, 16, 28))
        d = ImageDraw.Draw(im)
        for col, (pasta, qq, nome) in enumerate([(a.sem, qs, "SEM CARTA"), (a.com, qc, "COM CARTA: " + a.titulo)]):
            n = perto(qq, t)
            x0 = col * (W + 6)
            d.text((x0 + 8, 8), "%s   t=%.2fs   1x" % (nome, t), fill=(244, 234, 213))
            f = Image.open(os.path.join(pasta, "f_%04d.png" % n)).convert("RGB").crop((CX, CY, CX + W, CY + HEROI_H))
            im.paste(f, (x0, 28))
            h = Image.open(os.path.join(pasta, "h_%04d.png" % n)).convert("RGB").crop((0, 10, HUD_W, 10 + HUD_H))
            im.paste(h, (x0, 28 + HEROI_H))
        out.append(im)
    # uma paleta só para o GIF todo (montada de 3 quadros): quadros vizinhos ficam iguais onde nada muda
    # mais faixas com as cores dos naipes misturadas ao fundo (o efeito é fino e sumia da paleta)
    amostra = Image.new("RGB", (out[0].width, out[0].height * 4))
    for i, k in enumerate((0, len(out) // 2, len(out) - 1)):
        amostra.paste(out[k], (0, out[0].height * i))
    d = ImageDraw.Draw(amostra)
    fundo = (22, 34, 48)
    cores = [(255, 159, 28), (63, 224, 232), (155, 107, 255), (95, 191, 122), (159, 224, 177), (196, 166, 255), (244, 234, 213)]
    y = out[0].height * 3
    for j, c in enumerate(cores):
        for s_ in range(10):
            k = (s_ + 1) / 10
            mix = tuple(int(c[q] * k + fundo[q] * (1 - k)) for q in range(3))
            d.rectangle((s_ * 40, y + j * 40, s_ * 40 + 39, y + j * 40 + 39), fill=mix)
    paleta = amostra.quantize(colors=192, method=Image.Quantize.MEDIANCUT)
    out = [q.quantize(palette=paleta, dither=Image.Dither.NONE) for q in out]
    os.makedirs(os.path.dirname(os.path.abspath(a.saida)), exist_ok=True)
    out[0].save(a.saida, save_all=True, append_images=out[1:], duration=int(1000 / FPS), loop=0, optimize=True)
    res = {"gif": os.path.basename(a.saida), "fps_de_jogo": FPS, "duracao_s": round(fim, 2), "sem_carta": medidas(ms, qs),
           "com_carta": medidas(mc, qc), "carta": mc.get("carta"), "cena": mc.get("cena"), "nivel": mc.get("nivel")}
    if a.medidas:
        json.dump(res, open(a.medidas, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print(json.dumps(res, ensure_ascii=False))


if __name__ == "__main__":
    main()
