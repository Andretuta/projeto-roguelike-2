"""Polimento de 02/12/2026 (pedido do usuário): carta que vira, vira luz e chega no herói como aura; menu e
carregamento; e mais impacto ao bater, matar e apanhar (mais corpo no grave, ataque seco, golpe 3 bem mais pesado).
Só amostras reais CC0 do banco que já temos (as mesmas dos lotes 1b, jam e cartas), camadas por código. Sem IA, sem
gasto, nenhuma amostra nova de fora, nenhum arquivo existente trocado (os sons de impacto novos têm nome novo: v2).

Dono: [2] Diretor de Áudio. Uso (raiz do projeto): python -I tools/audio/montar_polimento.py
Saída: assets/audio/sfx/*.wav, assets/audio/amb/amb_carregando_loop.ogg, tools/audio/relatorio_polimento.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_jam as J  # noqa: E402
from montar_jam import G, L, N, S, buf, cliques, hp, lp, mixat, norm, pitch, punch, rev, save_sfx, swell, trim, tune  # noqa: E402


def cut(y, dur, fin=0.002, fout=0.03):
    return G.fade(y[: N(dur)], fin, fout)


def bell(note_hz, alias="vib1", dur=0.6, fout=0.3):
    return cut(tune(norm(trim(S(alias))), note_hz), dur, 0.001, fout)


def body(alias, st, f, dur, fout=0.2):
    """Corpo grave: amostra real de tambor/pancada mais grave (reamostragem) e filtrada."""
    return cut(lp(pitch(norm(trim(S(alias))), st), f), dur, 0.001, fout)


# ------------------------------------------------------------------ cartas
def cartas():
    # carta virando (3 toques seguidos, cada um num tom: -1, +2, +5 semitons): papel que estala e um tique de madeira
    for i, st in enumerate((-1.0, 2.0, 5.0), 1):
        y = buf(0.25)
        mixat(y, cut(hp(pitch(norm(trim(S("bookflip%d" % i))), st), 500), 0.16, 0.001, 0.08), 0.0, 0.7)
        mixat(y, cut(lp(pitch(norm(trim(S("int_click3"))), st), 3500), 0.05, 0.0005, 0.03), 0.0, 0.45)
        save_sfx(f"sfx_ui_carta_vira_{i:02d}", G.reverb(y, 0.05, 0.3, 120 + i))
    # a carta vira luz e voa para o herói: sopro que sobe, vidro brilhando e três notas subindo (Ré, Lá, Ré)
    y = buf(0.7)
    mixat(y, swell(0.5, 800, 7000), 0.0, 0.5)
    mixat(y, cut(hp(pitch(norm(trim(S("int_glass2"))), 4), 2500), 0.4, 0.002, 0.25), 0.05, 0.3)
    for k, (nota, g) in enumerate([(587.33, 0.35), (880.0, 0.4), (1174.66, 0.5)]):
        mixat(y, bell(nota, dur=0.35, fout=0.2), 0.09 * k, g)
    mixat(y, cut(hp(norm(trim(S("steam4"))), 3500), 0.4, 0.05, 0.2), 0.1, 0.12)
    save_sfx("sfx_ui_carta_luz", cut(G.reverb(y, 0.2, 0.9, 124), 0.65, 0.002, 0.25))
    # a luz chega e a aura sobe: pancada grave e suave (o impacto na chegada), acorde de sinos em Ré e brilho que sobe
    y = buf(1.8)
    mixat(y, body("tom4", 0, 500, 0.45, 0.3), 0.0, 0.45)
    mixat(y, body("kbell_h0", -5, 900, 0.9, 0.5), 0.0, 0.3)
    for nota, g in [(293.66, 0.45), (587.33, 0.55), (880.0, 0.4), (1174.66, 0.35)]:
        mixat(y, bell(nota, dur=1.4, fout=0.9), 0.02, g)
    mixat(y, cut(hp(norm(trim(S("glass_h1"))), 3000), 0.5, 0.001, 0.4), 0.03, 0.2)
    mixat(y, swell(0.6, 1500, 8000, "air01") * 0.5, 0.05, 0.12)
    save_sfx("sfx_ui_carta_aura", cut(G.reverb(y, 0.3, 1.5, 125), 1.6, 0.001, 0.8))


# ------------------------------------------------------------------ menu e carregamento
def menu():
    for i, st in enumerate((0.0, 2.0), 1):
        y = buf(0.15)
        mixat(y, cut(hp(pitch(norm(trim(S("int_click1"))), st), 900), 0.07, 0.0005, 0.04), 0.0, 0.5)
        mixat(y, cut(lp(pitch(norm(trim(S("tick%d" % i))), st), 4000), 0.06, 0.0005, 0.03), 0.0, 0.35)
        save_sfx(f"sfx_ui_menu_move_{i:02d}", G.reverb(y, 0.04, 0.25, 126 + i))
    # carregando: tique-taque baixo e uma catraca de engrenagem a cada segundo (laço de 4 s, sem emenda)
    Lp = N(4.0)
    y = np.zeros(Lp + N(1.5))
    for k in range(8):
        tk = norm(trim(S("tick1" if k % 2 == 0 else "tick2")))
        mixat(y, hp(pitch(tk, 0 if k % 2 == 0 else -3), 700), 0.5 * k, 0.5)
    cl = cliques()
    for s in range(4):
        for j in range(3):
            mixat(y, lp(cl[(s + j) % len(cl)], 2500), s * 1.0 + 0.25 + 0.06 * j, 0.22)
    y = G.reverb(y, 0.12, 0.7, 128)
    y = G.wrap_loop(y, Lp)
    G.save_ogg("amb_carregando_loop", y, "amb", rms_db=-26.0)
    # pronto: a trava e dois sinos curtos (Ré e Lá)
    y = buf(0.9)
    mixat(y, norm(punch(S("metallatch"), 0.15, 0.25)), 0.0, 0.6)
    mixat(y, bell(587.33, dur=0.6, fout=0.35), 0.02, 0.5)
    mixat(y, bell(880.0, dur=0.6, fout=0.4), 0.14, 0.5)
    save_sfx("sfx_ui_carregado", G.reverb(y, 0.15, 0.8, 129))


# ------------------------------------------------------------------ impacto
def impacto():
    # acertos 1 e 2 (3 variações de tom): ataque seco de metal, corpo de tambor grave, um estalo de lâmina
    receitas = [("metal_med0", "plate_light0", "clash5", 3.0, 600), ("metal_light1", "plate_med0", "clash3", 1.0, 650),
                ("metal_med1", "plate_light1", "clash8", 6.0, 600)]
    for i, (m, p, c, st, f) in enumerate(receitas, 1):
        y = buf(0.9)
        mixat(y, norm(punch(S(m), 0.18, 0.25)), 0.0, 1.0)                                  # ataque seco
        mixat(y, lp(norm(punch(S(p), 0.2, 0.25)), 3500), 0.0, 0.5)
        mixat(y, body("tom4", st, f, 0.3, 0.2), 0.0, 0.55)                                # o corpo no grave
        mixat(y, body("punch_h1", st - 2, 1000, 0.22, 0.12), 0.0, 0.45)
        mixat(y, G.fade(hp(norm(trim(S(c)))[: N(0.25)], 1800), 0.001, 0.12), 0.0, 0.25)
        save_sfx(f"sfx_heroi_acerto_v2_{i:02d}", G.reverb(y, 0.06, 0.6, 130 + i))
    # acerto do golpe 3: estrondo grave longo, o metal pesado e o estalo, cauda de sino fosco
    y = buf(1.6)
    mixat(y, norm(punch(S("metal_heavy1"), 0.3, 0.25)), 0.0, 0.9)
    mixat(y, norm(punch(S("plate_heavy0"), 0.3, 0.25)), 0.0, 0.6)
    mixat(y, norm(punch(S("mslam01"), 0.35, 0.25)), 0.0, 0.7)
    mixat(y, body("punch_h0", 3, 600, 0.6, 0.4), 0.0, 0.9)
    mixat(y, body("tom4", -2, 450, 0.7, 0.45), 0.0, 0.8)
    mixat(y, G.fade(hp(norm(trim(S("sword8")))[: N(0.3)], 2000), 0.001, 0.15), 0.0, 0.3)
    mixat(y, body("kbell_h2", -5, 1200, 1.2, 0.8), 0.02, 0.2)
    save_sfx("sfx_heroi_acerto_pesado_v2", G.reverb(y, 0.12, 1.0, 134))
    # golpe 3 no ar (o balanço): mais grave e mais pesado que o leve
    y = buf(0.9)
    mixat(y, pitch(norm(trim(S("swing"))), -7), 0.0, 1.0)
    mixat(y, pitch(norm(trim(S("swish9"))), -6), 0.0, 0.8)
    mixat(y, lp(pitch(norm(trim(S("swish13"))), -9), 700)[: N(0.5)], 0.02, 0.7)
    mixat(y, hp(norm(G.fade(trim(S("sword8"))[: N(0.45)], 0.001, 0.2)), 800), 0.05, 0.3)
    save_sfx("sfx_heroi_golpe_forte_v2", G.reverb(y, 0.08, 0.8, 135))
    # apanhar: pancada de armadura com corpo, malha de metal e o relógio que pula (os dois tiques reais)
    y = buf(1.0)
    mixat(y, norm(punch(S("punch_h1"), 0.3, 0.25)), 0.0, 1.0)
    mixat(y, body("tom4", 0, 500, 0.4, 0.25), 0.0, 0.7)
    mixat(y, body("punch_h0", 3, 700, 0.35, 0.2), 0.0, 0.55)
    mixat(y, pitch(norm(trim(S("metal_light0"))), -3), 0.0, 0.5)
    mixat(y, norm(trim(S("chainmail1")))[: N(0.5)], 0.03, 0.5)
    mixat(y, hp(norm(trim(S("tick1"))), 1200), 0.02, 0.5)
    mixat(y, hp(norm(trim(S("tick2"))), 1200), 0.07, 0.4)
    save_sfx("sfx_heroi_dano_v2", G.reverb(y, 0.1, 0.8, 136))
    # morte do inimigo: a mesma queda de antes e um corpo no grave por baixo
    y = buf(1.6)
    mixat(y, norm(trim(S("mfall02"))), 0.0, 0.8)
    mixat(y, norm(trim(S("spring09"))), 0.0, 0.5)
    mixat(y, norm(trim(S("metal_heavy0"))), 0.05, 0.8)
    mixat(y, norm(trim(S("chain1"))), 0.15, 0.4)
    mixat(y, norm(trim(S("plate_heavy1"))), 0.1, 0.5)
    mixat(y, body("tom4", 1, 600, 0.5, 0.35), 0.02, 0.6)
    mixat(y, body("punch_h0", 4, 800, 0.3, 0.2), 0.02, 0.5)
    save_sfx("sfx_cordacurta_morte_v2", G.reverb(y, 0.15, 1.0, 137))
    y = buf(1.3)
    mixat(y, norm(trim(S("glass_med1"))), 0.0, 0.9)
    mixat(y, norm(trim(S("glass03"))), 0.03, 0.6)
    mixat(y, pitch(norm(trim(S("bell01"))), -8), 0.05, 0.35)
    mixat(y, G.fade(norm(trim(S("mfall01")))[: N(0.8)], 0.001, 0.4), 0.1, 0.4)
    mixat(y, body("tom4", 3, 700, 0.4, 0.3), 0.0, 0.5)
    mixat(y, body("punch_h1", 2, 900, 0.25, 0.2), 0.0, 0.4)
    save_sfx("sfx_atirador_morte_v2", G.reverb(y, 0.15, 1.0, 138))
    for i, (st, ga) in enumerate([(7, "int_glass3"), (10, "int_glass5")], 1):
        y = buf(0.5)
        mixat(y, hp(pitch(norm(trim(S(ga))), st), 1200), 0.0, 0.7)
        mixat(y, hp(pitch(norm(trim(S("spring03"))), 5)[: N(0.2)], 800), 0.02, 0.35)
        mixat(y, body("tom4", 5 + 2 * i, 1000, 0.18, 0.1), 0.0, 0.4)
        save_sfx(f"sfx_tique_morte_v2_{i:02d}", G.reverb(y, 0.1, 0.5, 138 + i))


def main():
    for w in (sys.argv[1:] or ["cartas", "menu", "impacto"]):
        globals()[w]()
    rep = os.path.join(L.ROOT, "tools", "audio", "relatorio_polimento.json")
    json.dump({"fontes_usadas": L.USED, "medidas": sorted(G.REPORT, key=lambda e: e["arquivo"])},
              open(rep, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok:", len(L.USED), "arquivos")


if __name__ == "__main__":
    main()
