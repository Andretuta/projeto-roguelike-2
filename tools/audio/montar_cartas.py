"""Sons das 5 cartas do jam e da tela de oferta (12/2026). Mesmas amostras reais CC0 do lote 1b e do jam, montadas
por código. Sem gasto, sem IA, sem arquivo existente trocado.

Linguagem por naipe (design/direcao-de-audio.md, seção 11):
  Pressa (laranja, rápido)   catraca/mola e fio de ar agudo
  Pausa  (ciano, tempo)      tiques que param, vidro e sino abafado
  Eco    (roxo, repetição)   o sino da Badalada de novo, mais fino, com vibrato e cauda
  Ferrugem (verde, ranhura)  rangido, grão e metal fosco

Dono: [2] Diretor de Áudio. Uso (raiz do projeto): python tools/audio/montar_cartas.py [efeitos oferta]
Saída: assets/audio/sfx/sfx_carta_*.wav e sfx_ui_carta_*.wav novos, tools/audio/relatorio_cartas.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_jam as J  # noqa: E402
from montar_jam import G, L, N, S, buf, cliques, hp, lp, mixat, norm, pitch, punch, rev, save_sfx, trim, tune  # noqa: E402


def cut(y, dur, fin=0.002, fout=0.03):
    """Primeiros 'dur' segundos com entrada e saída suaves."""
    return G.fade(y[: N(dur)], fin, fout)


def bell(note_hz, alias="vib1", dur=0.9, fout=0.5):
    return cut(tune(norm(trim(S(alias))), note_hz), dur, 0.001, fout)


def efeitos():
    cl = cliques()

    # Mão Ligeira (Pressa): um fio de ar agudo e um fiozinho de metal em cada golpe, com a catraca por baixo
    for i, (sw, mt, c) in enumerate([("swish7", "metal_light1", 0), ("swish9", "metal_light0", 1)], 1):
        y = buf(0.3)
        mixat(y, cut(hp(pitch(norm(trim(S(sw))), 8), 2500), 0.16, 0.002, 0.08), 0.0, 0.7)
        mixat(y, cut(hp(pitch(norm(trim(S(mt))), 7), 3000), 0.15, 0.001, 0.09), 0.02, 0.35)
        mixat(y, cl[c % len(cl)], 0.0, 0.4)
        save_sfx(f"sfx_carta_mao_ligeira_fio_{i:02d}", G.reverb(y, 0.06, 0.4, 70 + i))

    # Passo Duplo (Pressa): a segunda esquiva, um sopro e a sombra dele logo atrás, com dois cliques de mola
    y = buf(0.5)
    mixat(y, cut(hp(pitch(norm(trim(S("swish12"))), 5), 600), 0.3, 0.002, 0.15), 0.0, 0.7)
    mixat(y, cut(hp(pitch(norm(trim(S("swish12"))), 8), 900), 0.26, 0.002, 0.15), 0.07, 0.45)
    mixat(y, cl[2 % len(cl)], 0.0, 0.5)
    mixat(y, cl[3 % len(cl)], 0.07, 0.4)
    save_sfx("sfx_carta_passo_duplo_segundo", G.reverb(y, 0.1, 0.6, 73))

    # Passo Duplo: uma carga de esquiva voltou (trava de metal e um tom curto em Ré)
    y = buf(0.5)
    mixat(y, norm(punch(S("metallatch"), 0.15, 0.25)), 0.0, 0.6)
    mixat(y, bell(1174.66, dur=0.35, fout=0.2), 0.02, 0.35)
    mixat(y, hp(norm(trim(S("tick1"))), 1500), 0.0, 0.3)
    save_sfx("sfx_carta_passo_duplo_carga", G.reverb(y, 0.08, 0.5, 74))

    # Badalada Dupla (Eco): o mesmo sino em Ré, fino, abafado na entrada, com vibrato e cauda longa
    y = buf(3.0)
    corpo = lp(pitch(norm(trim(S("bell3"))), 2.0), 2600)
    mixat(y, G.fade(corpo, 0.03, 0.8), 0.0, 0.8)
    mixat(y, lp(corpo, 1500), 0.33, 0.28)                       # a sombra do eco
    brilho = bell(587.33, dur=1.8, fout=0.9)
    brilho = brilho * (0.85 + 0.15 * np.sin(2 * np.pi * 5 * np.arange(len(brilho)) / G.SR))
    mixat(y, brilho, 0.02, 0.45)
    mixat(y, bell(1174.66, dur=1.2, fout=0.7), 0.02, 0.18)
    # 12/2026: a cauda de 4,2 s cobria a leitura do golpe (o eco cai 0,8 s depois da Badalada, que dura 3,5 s): 2,0 s, saída em 0,7 s
    save_sfx("sfx_carta_badalada_dupla_eco", cut(G.reverb(y, 0.3, 1.3, 75), 2.0, 0.001, 0.7))

    # Lâmina Corroída (Ferrugem): a cada pulso, um rangido curto, grão e um tique de metal fosco (3 variações)
    for i, (cr, rt) in enumerate([("creak1", 0.0), ("creak2", 0.0), ("creak3", 0.0)], 1):
        y = buf(0.3)
        mixat(y, cut(hp(pitch(norm(trim(S(cr))), -3 - i), 400), 0.2, 0.002, 0.1), 0.0, 0.5)
        mixat(y, cut(lp(norm(trim(S("rattle1"))), 3500), 0.12, 0.001, 0.07), 0.0, 0.55)
        mixat(y, lp(pitch(norm(trim(S("metal_light0"))), -5 - i), 2500), 0.01, 0.4)
        save_sfx(f"sfx_carta_lamina_corroida_pulso_{i:02d}", G.reverb(y, 0.06, 0.4, 76 + i))

    # Lâmina Corroída: a ferrugem pega (raspão longo, chiado ácido e corrente)
    y = buf(0.7)
    mixat(y, cut(pitch(norm(trim(S("creak3"))), -2), 0.4, 0.002, 0.2), 0.0, 0.6)
    mixat(y, cut(hp(norm(trim(S("steam2"))), 3000), 0.3, 0.01, 0.15), 0.02, 0.3)
    mixat(y, cut(norm(trim(S("chain1"))), 0.25, 0.002, 0.12), 0.05, 0.3)
    save_sfx("sfx_carta_lamina_corroida_pega", G.reverb(y, 0.1, 0.6, 80))

    # Badalada Muda (Pausa): o inimigo para (pancada abafada, vidro de gelo, três tiques que perdem o passo e param)
    y = buf(1.4)
    mixat(y, rev(lp(tune(norm(trim(S("kbell_h0"))), 587.33), 3000)[: N(0.25)]) * np.linspace(0.2, 1, N(0.25)), 0.0, 0.35)
    mixat(y, lp(pitch(norm(trim(S("punch_h0"))), -9), 700), 0.25, 0.7)
    mixat(y, hp(pitch(norm(trim(S("int_glass5"))), 3), 2000), 0.25, 0.45)
    mixat(y, cut(lp(tune(norm(trim(S("kbell_h0"))), 587.33), 1600), 0.35, 0.002, 0.2), 0.26, 0.4)
    for k, tt in enumerate((0.30, 0.46, 0.70)):
        mixat(y, lp(norm(trim(S("tick%d" % (1 + k)))), 2500), tt, 0.5 - 0.1 * k)
    # 12/2026: a encomenda pede batida de sino seca, abafada na hora, sem cauda: 0,9 s
    save_sfx("sfx_carta_badalada_muda_para", cut(G.reverb(y, 0.12, 0.5, 81), 0.9, 0.001, 0.25))

    # Badalada Muda: o inimigo volta a andar (mola solta e dois tiques)
    y = buf(0.7)
    mixat(y, cut(hp(norm(trim(S("mspring01"))), 300), 0.3, 0.002, 0.15), 0.0, 0.5)
    for k, tt in enumerate((0.12, 0.24)):
        mixat(y, hp(norm(trim(S("tick%d" % (1 + k)))), 900), tt, 0.5)
    mixat(y, hp(pitch(norm(trim(S("int_glass3"))), 3), 2500), 0.26, 0.25)
    save_sfx("sfx_carta_badalada_muda_solta", G.reverb(y, 0.12, 0.7, 82))


def oferta():
    # a carta sobe de nível: três sinos subindo em Ré, Fá, Lá e um brilho de vidro no último
    y = buf(1.6)
    for k, (nota, g) in enumerate([(587.33, 0.6), (698.46, 0.7), (880.0, 0.9)]):
        mixat(y, bell(nota, dur=0.9, fout=0.5), 0.11 * k, g)
    mixat(y, hp(norm(trim(S("int_glass2"))), 2500), 0.22, 0.3)
    mixat(y, cut(tune(norm(trim(S("kbell_h1"))), 880.0), 1.0, 0.001, 0.6), 0.22, 0.35)
    save_sfx("sfx_ui_carta_sobe_nivel", G.reverb(y, 0.2, 1.2, 83))

    # "Na hora": dois tiques de relógio, a trava e um acorde brilhante de sinos (Ré, Lá, Ré alto)
    y = buf(2.2)
    mixat(y, hp(norm(trim(S("tick1"))), 1200), 0.0, 0.7)
    mixat(y, hp(pitch(norm(trim(S("tick2"))), -3), 1000), 0.14, 0.7)
    mixat(y, norm(punch(S("metallatch"), 0.2, 0.25)), 0.28, 0.5)
    for nota, g in [(587.33, 0.7), (880.0, 0.5), (1174.66, 0.5)]:
        mixat(y, cut(tune(norm(trim(S("kbell_h0"))), nota), 1.4, 0.001, 0.8), 0.3, g)
    mixat(y, hp(norm(trim(S("glass_h1"))), 3000), 0.3, 0.3)
    mixat(y, bell(1760.0, dur=1.0, fout=0.6), 0.34, 0.25)
    save_sfx("sfx_ui_carta_na_hora", G.reverb(y, 0.25, 1.6, 84))

    # troca de carta: folha que desliza e dois cliques
    y = buf(0.8)
    mixat(y, cut(norm(trim(S("bookflip2"))), 0.4, 0.002, 0.15), 0.0, 0.6)
    mixat(y, cut(norm(trim(S("chainmail1"))), 0.3, 0.002, 0.15), 0.02, 0.3)
    mixat(y, norm(trim(S("int_click3"))), 0.2, 0.5)
    mixat(y, pitch(norm(trim(S("int_click3"))), -3), 0.33, 0.5)
    save_sfx("sfx_ui_carta_troca", G.reverb(y, 0.08, 0.5, 85))

    # a vaga acende no HUD: trava e um 'ting' curto (duas alturas: Lá e Ré)
    for i, nota in enumerate((880.0, 1174.66), 1):
        y = buf(0.5)
        mixat(y, norm(punch(S("metalclick"), 0.12, 0.25)), 0.0, 0.5)
        mixat(y, bell(nota, dur=0.4, fout=0.25), 0.01, 0.5)
        mixat(y, hp(norm(trim(S("int_glass3"))), 2500), 0.01, 0.25)
        save_sfx(f"sfx_ui_vaga_acende_{i:02d}", G.reverb(y, 0.1, 0.6, 85 + i))


def main():
    for w in (sys.argv[1:] or ["efeitos", "oferta"]):
        globals()[w]()
    rep = os.path.join(L.ROOT, "tools", "audio", "relatorio_cartas.json")
    json.dump({"fontes_usadas": L.USED, "medidas": sorted(G.REPORT, key=lambda e: e["arquivo"])},
              open(rep, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok:", len(L.USED), "arquivos")


if __name__ == "__main__":
    main()
