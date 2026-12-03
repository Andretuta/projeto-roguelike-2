"""Sons das 7 cartas novas e dos 4 combos (design/cartas-pacote-2.md §4; design/direcao-de-audio.md, seção 11.2).
Mesmas amostras reais CC0 já baixadas, montadas por código. Sem gasto, sem IA, nenhum arquivo existente trocado.

Linguagem por naipe (igual à seção 11): Pressa = catraca/mola e fio de ar agudo; Pausa = tiques que param, vidro e
sino abafado; Eco = o sino da Badalada de novo, mais fino, com vibrato e cauda; Ferrugem = rangido, grão, metal fosco.
Tudo é camada curta POR CIMA do som base da ação; nenhum som aqui passa de 1,2 s.

Dono: [2] Diretor de Áudio. Uso (raiz do projeto): python tools/audio/montar_cartas2.py
Saída: assets/audio/sfx/sfx_carta_*.wav e sfx_combo_*.wav novos, tools/audio/relatorio_cartas2.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_jam as J  # noqa: E402
from montar_jam import G, L, N, S, buf, cliques, hp, lp, mixat, norm, pitch, punch, rev, save_sfx, trim, tune  # noqa: E402


def cut(y, dur, fin=0.002, fout=0.03):
    return G.fade(y[: N(dur)], fin, fout)


def bell(note_hz, alias="vib1", dur=0.6, fout=0.3):
    return cut(tune(norm(trim(S(alias))), note_hz), dur, 0.001, fout)


def decay(y, dur, a=1.0, b=0.2):
    y = y[: N(dur)]
    return y * np.linspace(a, b, len(y))


def vib(y, hz=6.0, depth=0.15):
    return y * (1 - depth + depth * np.sin(2 * np.pi * hz * np.arange(len(y)) / G.SR))


def dive(y, hi=6000, lo=300):
    """Filtro passa-baixa que desce ao longo do som (o 'mergulho' do Instante Perfeito, dentro do próprio som)."""
    parts = np.array_split(y, 8)
    return np.concatenate([lp(p, hi - (hi - lo) * i / 7) for i, p in enumerate(parts)])


def golpe_arrastado():
    # Pausa, ataque: corte grave e arrastado + um tique seco; o 3º golpe termina num tranco de relógio
    for i, (kn, st) in enumerate([("knife2", -5), ("knife1", -7)], 1):
        y = buf(0.5)
        mixat(y, cut(lp(pitch(norm(trim(S(kn))), st), 2500), 0.32, 0.004, 0.18), 0.0, 0.6)
        mixat(y, decay(lp(pitch(norm(trim(S("swish4"))), -5), 1800), 0.3), 0.02, 0.35)
        mixat(y, hp(norm(trim(S("tick%d" % i))), 1200), 0.2 + 0.03 * i, 0.4)
        save_sfx(f"sfx_carta_golpe_arrastado_{i:02d}", G.reverb(y, 0.07, 0.4, 100 + i))
    y = buf(0.7)
    mixat(y, cut(lp(pitch(norm(trim(S("knife2"))), -6), 2200), 0.3, 0.004, 0.15), 0.0, 0.5)
    mixat(y, norm(punch(S("metallatch"), 0.18, 0.25)), 0.26, 0.7)                   # o tranco
    mixat(y, lp(pitch(norm(trim(S("kbell_h0"))), -8), 900)[: N(0.3)], 0.26, 0.35)
    mixat(y, hp(norm(trim(S("tick1"))), 1200), 0.16, 0.4)
    save_sfx("sfx_carta_golpe_arrastado_trava", G.reverb(y, 0.1, 0.5, 103))


def golpe_eco():
    # Eco, ataque: o corte fantasma, oco, com um eco metálico curto atrás (mais baixo que o corte normal)
    y = buf(0.8)
    mixat(y, cut(lp(pitch(norm(trim(S("swish5"))), -3), 3500), 0.3, 0.003, 0.15), 0.0, 0.5)
    mixat(y, cut(hp(lp(norm(trim(S("sword3"))), 2500), 300), 0.3, 0.003, 0.2), 0.0, 0.3)
    mixat(y, cut(lp(tune(norm(trim(S("kbell_h1"))), 880.0), 1800), 0.5, 0.002, 0.3), 0.05, 0.22)
    mixat(y, cut(lp(norm(trim(S("swish5"))), 1200), 0.25, 0.003, 0.15), 0.14, 0.2)       # a sombra do corte
    save_sfx("sfx_carta_golpe_eco_fantasma", cut(G.reverb(y, 0.2, 1.0, 104), 0.7, 0.002, 0.3))


def badalada_rapida():
    # Pressa, especial: faísca curta de bronze/catraca a cada acerto, mais aguda perto de encher a barra (3 alturas)
    for i, (nota, st) in enumerate([(880.0, -2), (1174.66, 0), (1568.0, 3)], 1):
        y = buf(0.4)
        mixat(y, bell(nota, dur=0.25, fout=0.15), 0.0, 0.5)
        mixat(y, hp(pitch(norm(trim(S("spring07"))), st), 1500)[: N(0.15)], 0.0, 0.35)
        mixat(y, cliques()[(i + 1) % len(cliques())], 0.0, 0.3)
        save_sfx(f"sfx_carta_badalada_rapida_faisca_{i:02d}", G.reverb(y, 0.05, 0.3, 104 + i))
    # a recarga zerou: a Badalada está pronta (trava e sino brilhante em Ré alto, curto)
    y = buf(0.8)
    mixat(y, norm(punch(S("metallatch"), 0.15, 0.25)), 0.0, 0.5)
    mixat(y, bell(1174.66, dur=0.6, fout=0.35), 0.01, 0.5)
    mixat(y, bell(1760.0, dur=0.45, fout=0.3), 0.04, 0.3)
    mixat(y, hp(norm(trim(S("glass_l1"))), 3000), 0.02, 0.2)
    save_sfx("sfx_carta_badalada_rapida_pronta", G.reverb(y, 0.1, 0.6, 108))


def badalada_oxidante():
    # Ferrugem, especial: sino abafado e rouco (no lugar do brilho) e estalos úmidos de metal
    y = buf(2.0)
    corpo = lp(pitch(norm(trim(S("bell3"))), -1.0), 1400)
    mixat(y, G.fade(corpo, 0.01, 0.9), 0.0, 0.55)
    mixat(y, cut(hp(pitch(norm(trim(S("creak2"))), -4), 300), 0.8, 0.01, 0.4), 0.0, 0.35)
    mixat(y, cut(lp(norm(trim(S("rattle1"))), 2500), 0.35, 0.002, 0.2), 0.1, 0.3)
    for tt, st in ((0.35, -3), (0.55, -6), (0.9, -4)):
        mixat(y, lp(pitch(norm(trim(S("metal_light0"))), st), 2200), tt, 0.25)
    save_sfx("sfx_carta_badalada_oxidante_anel", cut(G.reverb(y, 0.2, 1.1, 109), 1.6, 0.002, 0.6))


def instante_perfeito():
    # Pausa, esquiva: o pêndulo trava e tudo afunda num filtro grave de 0,2 s, tudo dentro do próprio som
    # (nenhum filtro no barramento: o aviso de perigo não é tocado)
    y = buf(0.7)
    corpo = decay(dive(norm(trim(S("kbell_h0"))), 5000, 250), 0.4, 1, 0.3)
    mixat(y, corpo, 0.0, 0.5)
    mixat(y, hp(norm(trim(S("tick1"))), 1200), 0.0, 0.5)
    mixat(y, hp(norm(trim(S("tick2"))), 900), 0.1, 0.4)
    mixat(y, norm(punch(S("metallatch"), 0.15, 0.25)), 0.2, 0.55)
    mixat(y, dive(cut(hp(norm(trim(S("swish13"))), 600), 0.3, 0.003, 0.2), 4000, 200), 0.02, 0.35)
    save_sfx("sfx_carta_instante_perfeito", cut(G.reverb(y, 0.12, 0.6, 110), 0.6, 0.001, 0.3))


def passo_eco():
    # Eco, esquiva: um zumbido curto subindo ao armar e um estalo oco 0,4 s depois
    y = buf(0.6)
    z = np.tile(norm(trim(S("generator"))), 2)[: N(0.4)]
    parts = np.array_split(z, 6)
    z = np.concatenate([lp(p, 600 + 700 * k) for k, p in enumerate(parts)]) * np.linspace(0.2, 1, N(0.4))
    mixat(y, G.fade(vib(z, 12, 0.2), 0.01, 0.08), 0.0, 0.35)
    mixat(y, bell(1174.66, dur=0.3, fout=0.2), 0.0, 0.18)
    save_sfx("sfx_carta_passo_eco_armar", cut(G.reverb(y, 0.1, 0.5, 111), 0.5, 0.002, 0.12))
    y = buf(0.7)
    mixat(y, lp(pitch(norm(punch(S("punch_h1"), 0.15, 0.25)), -4), 1800), 0.0, 0.6)
    mixat(y, cut(lp(tune(norm(trim(S("kbell_h2"))), 587.33), 2200), 0.5, 0.001, 0.3), 0.0, 0.3)
    mixat(y, hp(norm(trim(S("g2_02")))[: N(0.2)], 2500), 0.01, 0.25)
    save_sfx("sfx_carta_passo_eco_explode", cut(G.reverb(y, 0.15, 0.9, 112), 0.6, 0.001, 0.3))


def rastro_ferrugem():
    # Ferrugem, esquiva: arrasto metálico áspero ao deixar o rastro; chiado baixo quando alguém pisa
    y = buf(0.5)
    mixat(y, cut(hp(pitch(norm(trim(S("creak3"))), -5), 250), 0.3, 0.003, 0.15), 0.0, 0.5)
    mixat(y, cut(lp(norm(trim(S("chain2"))), 3500), 0.3, 0.002, 0.15), 0.02, 0.35)
    mixat(y, cut(hp(norm(trim(S("steam4"))), 1500), 0.28, 0.01, 0.15), 0.0, 0.2)
    save_sfx("sfx_carta_rastro_ferrugem_arrasto", G.reverb(y, 0.06, 0.4, 113))
    y = buf(0.5)
    mixat(y, cut(hp(lp(norm(trim(S("steam2"))), 5000), 1200), 0.35, 0.02, 0.2), 0.0, 0.4)
    mixat(y, cut(lp(norm(trim(S("rattle1"))), 3000), 0.15, 0.002, 0.1), 0.05, 0.25)
    save_sfx("sfx_carta_rastro_ferrugem_chiado", cut(G.reverb(y, 0.05, 0.3, 114), 0.4, 0.002, 0.15))


def combos():
    # Estilhaço (Pausa+Ferrugem): vidro e metal quebrando juntos, seco
    y = buf(0.8)
    mixat(y, hp(norm(punch(S("glass_h1"), 0.2, 0.25)), 1200), 0.0, 0.6)
    mixat(y, hp(pitch(norm(trim(S("int_glass4"))), 2), 2500), 0.02, 0.4)
    mixat(y, norm(punch(S("metal_med0"), 0.2, 0.25)), 0.0, 0.5)
    mixat(y, cut(lp(norm(trim(S("rattle1"))), 3500), 0.2, 0.002, 0.1), 0.08, 0.3)
    save_sfx("sfx_combo_estilhaco", cut(G.reverb(y, 0.08, 0.5, 115), 0.5, 0.001, 0.2))
    # Tempo Guardado (Pausa+Eco): uma mola segurada que dispara num estalo duplo reverberado
    y = buf(1.2)
    mola = cut(hp(norm(trim(S("mspring01"))), 400), 0.4, 0.01, 0.05)
    mixat(y, mola * np.linspace(0.3, 1, len(mola)), 0.0, 0.5)
    for tt, g in ((0.4, 0.7), (0.5, 0.55)):
        mixat(y, norm(punch(S("metalclick"), 0.12, 0.25)), tt, g)
        mixat(y, bell(880.0, dur=0.5, fout=0.3), tt, 0.25)
    save_sfx("sfx_combo_tempo_guardado", cut(G.reverb(y, 0.25, 1.2, 116), 1.1, 0.002, 0.5))
    # Pós-imagem (Pressa+Eco): zumbido agudo ao armar; depois um golpe cortante duplo (corte e sombra)
    y = buf(0.5)
    z = np.tile(norm(trim(S("generator"))), 2)[: N(0.3)]
    z = hp(z, 1500) * np.linspace(0.3, 1, len(z))
    mixat(y, G.fade(vib(z, 14, 0.25), 0.01, 0.08), 0.0, 0.3)
    mixat(y, bell(1760.0, dur=0.25, fout=0.15), 0.0, 0.12)
    save_sfx("sfx_combo_pos_imagem_armar", cut(G.reverb(y, 0.08, 0.4, 117), 0.4, 0.002, 0.12))
    y = buf(0.6)
    mixat(y, cut(hp(pitch(norm(trim(S("swish13"))), 4), 1200), 0.2, 0.002, 0.1), 0.0, 0.55)
    mixat(y, cut(hp(pitch(norm(trim(S("knife1"))), 3), 1500), 0.2, 0.002, 0.1), 0.02, 0.4)
    mixat(y, cut(lp(pitch(norm(trim(S("swish13"))), 2), 3000), 0.2, 0.002, 0.12), 0.1, 0.3)
    mixat(y, bell(1174.66, dur=0.35, fout=0.2), 0.1, 0.15)
    save_sfx("sfx_combo_pos_imagem_golpe", cut(G.reverb(y, 0.12, 0.6, 118), 0.5, 0.002, 0.2))
    # Fricção (Pressa+Ferrugem): engrenagem raspando em rotação alta (zzzz-tique), mais curta que o pulso comum
    y = buf(0.4)
    mixat(y, cut(hp(pitch(norm(trim(S("chain1"))), 5), 600), 0.2, 0.002, 0.08), 0.0, 0.4)
    mixat(y, cut(hp(pitch(norm(trim(S("rattle1"))), 6), 2000), 0.18, 0.002, 0.08), 0.0, 0.35)
    mixat(y, lp(pitch(norm(trim(S("metal_light0"))), 2), 3500)[: N(0.1)], 0.19, 0.4)
    mixat(y, hp(norm(trim(S("tick3"))), 1500), 0.2, 0.35)
    save_sfx("sfx_combo_friccao_pulso", G.reverb(y, 0.04, 0.3, 119))


def main():
    for f in (golpe_arrastado, golpe_eco, badalada_rapida, badalada_oxidante, instante_perfeito, passo_eco,
              rastro_ferrugem, combos):
        f()
    rep = os.path.join(L.ROOT, "tools", "audio", "relatorio_cartas2.json")
    json.dump({"fontes_usadas": L.USED, "medidas": sorted(G.REPORT, key=lambda e: e["arquivo"])},
              open(rep, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok:", len(L.USED), "arquivos")


if __name__ == "__main__":
    main()
