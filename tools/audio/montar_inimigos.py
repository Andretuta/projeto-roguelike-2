"""Quatro sons que faltavam em design/inimigos-tiros.md (§4): corda do Corda-Curta soltando, ponteiro do Atirador
cravando no pilar, lâmina da Estocada do Vigia cravando (um por círculo) e a "esquiva no tempo certo" do herói.
Amostras CC0 já baixadas, montadas por código. Sem IA, sem gasto, nenhum arquivo existente trocado.

Dono: [2] Diretor de Áudio. Uso (raiz do projeto): python tools/audio/montar_inimigos.py
Saída: assets/audio/sfx/sfx_*.wav novos e tools/audio/relatorio_inimigos.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_jam as J  # noqa: E402
from montar_jam import G, L, N, S, buf, cliques, hp, lp, mixat, norm, pitch, punch, save_sfx, trim, tune  # noqa: E402


def cut(y, dur, fin=0.002, fout=0.03):
    return G.fade(y[: N(dur)], fin, fout)


def main():
    cl = cliques()

    # Corda-Curta, na brecha: a corda solta devagar (cliques de catraca que espaçam e perdem tom, chiado e rangido)
    y = buf(1.0)
    t, iv = 0.0, 0.05
    for k in range(7):
        mixat(y, lp(pitch(cl[k % len(cl)], -0.6 * k), 4000 - 350 * k), t, 0.55 - 0.05 * k)
        t += iv
        iv *= 1.35
    mixat(y, cut(hp(lp(norm(trim(S("steam2"))), 4000), 800), 0.5, 0.02, 0.3), 0.05, 0.25)
    mixat(y, cut(pitch(norm(trim(S("creak1"))), -4), 0.45, 0.002, 0.25), 0.1, 0.35)
    save_sfx("sfx_cordacurta_solta", cut(G.reverb(y, 0.1, 0.6, 90), 0.9, 0.002, 0.3))

    # Atirador: o ponteiro crava no pilar (pancada seca de pedra e uma vibração de metal) e cai no chão
    y = buf(1.4)
    mixat(y, norm(punch(S("stones3"), 0.2, 0.25)), 0.0, 0.7)
    mixat(y, pitch(norm(punch(S("mhit03"), 0.25, 0.25)), -2), 0.0, 0.5)
    mixat(y, cut(hp(norm(trim(S("mspring01"))), 900), 0.3, 0.001, 0.2), 0.02, 0.35)      # o ponteiro vibrando
    mixat(y, pitch(norm(trim(S("metal_light1"))), -2), 0.55, 0.4)                          # cai no chão
    mixat(y, hp(pitch(norm(trim(S("metal_light0"))), 3), 800), 0.68, 0.2)
    save_sfx("sfx_atirador_ponteiro_crava", cut(G.reverb(y, 0.1, 0.6, 91), 1.1, 0.002, 0.3))

    # Vigia, Estocada: a lâmina crava no chão (um por círculo; curto, grave, com anel de metal)
    y = buf(0.7)
    mixat(y, lp(pitch(norm(punch(S("punch_h0"), 0.2, 0.25)), -7), 900), 0.0, 0.8)
    mixat(y, norm(punch(S("mslam01"), 0.2, 0.25)), 0.0, 0.5)
    mixat(y, cut(hp(tune(norm(trim(S("kbell_h3"))), 440.0), 300), 0.45, 0.001, 0.3), 0.0, 0.3)
    save_sfx("sfx_vigia_estocada_crava", cut(G.reverb(y, 0.12, 0.6, 92), 0.55, 0.001, 0.2))

    # Herói, esquiva no tempo certo: o golpe passa rente (sopro agudo), um tique de vidro e um instante de silêncio
    y = buf(0.5)
    mixat(y, cut(hp(pitch(norm(trim(S("swish13"))), 6), 1800), 0.18, 0.001, 0.1), 0.0, 0.5)
    mixat(y, hp(pitch(norm(trim(S("int_glass3"))), 5), 2500), 0.03, 0.55)
    mixat(y, bell := cut(tune(norm(trim(S("vib1"))), 1760.0), 0.25, 0.001, 0.15), 0.03, 0.3)
    mixat(y, hp(norm(trim(S("tick1"))), 1500), 0.0, 0.4)
    save_sfx("sfx_heroi_esquiva_certa", cut(G.reverb(y, 0.08, 0.5, 93), 0.35, 0.001, 0.12))

    rep = os.path.join(L.ROOT, "tools", "audio", "relatorio_inimigos.json")
    json.dump({"fontes_usadas": L.USED, "medidas": sorted(G.REPORT, key=lambda e: e["arquivo"])},
              open(rep, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok:", len(L.USED), "arquivos")


if __name__ == "__main__":
    main()
