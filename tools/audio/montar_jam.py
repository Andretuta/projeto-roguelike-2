"""Sons novos da versão do jam (TIMERUSH, nível 1): Hora Parada, Tique, o Vigia, sino de morte e do final, contador do
dia, título. Tudo de amostras reais CC0 (as mesmas fontes do lote 1b, mais o que sobrou nos pacotes já baixados),
montadas por código no tempo que a regra de perigo pede. Sem gasto, sem IA.

Dono: [2] Diretor de Áudio. Mesmos recursos do lote 1b (montar_lote1b.py): ele fornece as amostras (S), as
ferramentas (trim, norm, pitch, punch, onsets...) e a cópia das fontes usadas para tools/audio/fontes/.
Uso (raiz do projeto): python tools/audio/montar_jam.py [hora_parada tique vigia historia]
Saída: assets/audio/sfx/*.wav novos (nenhum arquivo existente é trocado) e tools/audio/relatorio_jam.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_lote1b as L  # noqa: E402
from montar_lote1b import G, S, buf, hp, lp, mixat, norm, onsets, pitch, punch, rev, save_sfx, trim  # noqa: E402

IMP, RPG, INT, R100, R100B, RMW, R80 = L.IMP, L.RPG, L.INT, L.R100, L.R100B, L.RMW, L.R80
L.A.update({
    "glass_h0": IMP + "impactGlass_heavy_000.ogg", "glass_h1": IMP + "impactGlass_heavy_001.ogg",
    "glass_h4": IMP + "impactGlass_heavy_004.ogg", "glass_l1": IMP + "impactGlass_light_001.ogg",
    "kbell_h0": IMP + "impactBell_heavy_000.ogg", "kbell_h3": IMP + "impactBell_heavy_003.ogg",
    "int_glass1": INT + "glass_001.ogg", "int_glass2": INT + "glass_002.ogg", "int_glass4": INT + "glass_004.ogg",
    "int_sel6": INT + "select_006.ogg", "knife2": RPG + "knifeSlice2.ogg", "knife1": RPG + "knifeSlice.ogg",
    "bell03": R100 + "bell_03.ogg", "g2_05": R100B + "sfx100v2_glass_05.ogg", "g2_02": R100B + "sfx100v2_glass_02.ogg",
    "crack3": RMW + "wood_cracking_03.ogg", "crack2": RMW + "wood_cracking_02.ogg", "crack4": RMW + "wood_cracking_04.ogg",
    "stones3": R80 + "stones_03.ogg", "tom4": "oga/basic-sound-effects/tom4_0.mp3",
    "int_bong1": INT + "bong_001.ogg", "int_click1": INT + "click_001.ogg",
})
SR = G.SR
N = G.N


def f0(y, lo=80, hi=2500):
    """Frequência do parcial mais forte no começo do som (para afinar sinos por reamostragem)."""
    n = min(len(y), N(0.8))
    sp = np.abs(np.fft.rfft(y[:n] * np.hanning(n), 1 << 17))
    fr = np.fft.rfftfreq(1 << 17, 1 / SR)
    m = (fr > lo) & (fr < hi)
    return float(fr[m][np.argmax(sp[m])])


def tune(y, target_hz):
    return pitch(y, 12 * np.log2(target_hz / f0(y)))


def telegrafo(dur, lock_t, tick, tick_st, n, g0, lock, lock_st, lock_dur, hum=None, tick_gain=(0.35, 0.8)):
    """Aviso de perigo: tiques que aceleram e terminam no clique da trava em lock_t (regra de perigo).
    O último tique cai 0,05 s antes da trava; os intervalos encolhem."""
    y = buf(dur + 0.4)
    span = lock_t - 0.05
    lo, hi = 0.3, 0.99           # razão entre intervalos que fecha em 'span'
    for _ in range(60):
        r = (lo + hi) / 2
        tot = sum(g0 * r ** k for k in range(n - 1))
        lo, hi = (r, hi) if tot < span else (lo, r)
    times = [0.0]
    for k in range(n - 1):
        times.append(times[-1] + g0 * r ** k)
    sc = span / times[-1]
    times = [x * sc for x in times]
    tk = pitch(norm(trim(S(tick))), tick_st)
    for k, tt in enumerate(times):
        mixat(y, tk, tt, tick_gain[0] + (tick_gain[1] - tick_gain[0]) * k / max(1, n - 1))
    mixat(y, norm(punch(pitch(S(lock), lock_st), lock_dur, 0.25)), lock_t - 0.002, 1.0)
    if hum is not None:
        h, gain = hum
        mixat(y, G.fade(h[: N(dur)], 0.05, 0.08), 0.0, gain)
    return y[: N(dur + 0.08)]


def swell(dur, lo_hz, hi_hz, alias="air02"):
    """Sopro filtrado que cresce, com o filtro subindo."""
    base = np.tile(norm(S(alias)), 4)[: N(dur)]
    parts = np.array_split(base, 8)
    out = np.concatenate([lp(p, lo_hz + (hi_hz - lo_hz) * i / 7) for i, p in enumerate(parts)])
    return out * np.linspace(0.05, 1, len(out)) ** 2


def ramp(y, a=0.2):
    return y * np.linspace(a, 1, len(y))


def cliques():
    return onsets(S("spring09"), gap=0.04) + onsets(S("spring01"), gap=0.04)


def hora_parada():
    # ligar: o tempo trava (sino ao contrário cresce, pancada surda, um tique seco e silêncio)
    y = buf(1.8)
    sino = norm(trim(S("kbell_h3")))
    mixat(y, ramp(lp(rev(tune(sino, 440.0)[: N(0.6)]), 3500), 0.2), 0.0, 0.55)
    mixat(y, lp(pitch(norm(trim(S("punch_h0"))), -9), 700), 0.6, 1.0)
    mixat(y, pitch(norm(trim(S("metal_heavy1"))), -4), 0.6, 0.45)
    mixat(y, hp(norm(trim(S("tick4"))), 600), 0.78, 0.5)
    save_sfx("sfx_hora_parada_ligar", G.reverb(y, 0.3, 1.8, 61))

    # marcas: três cristais curtos em Ré, Fá, Lá (cada golpe parado deixa uma Marca)
    for i, (st, nota, gl) in enumerate([(0, 1174.66, "int_glass3"), (3, 1396.91, "int_glass5"), (7, 1760.0, "int_glass2")], 1):
        y = buf(0.4)
        mixat(y, hp(pitch(norm(trim(S(gl))), st), 1500), 0.0, 0.7)
        mixat(y, G.fade(tune(norm(trim(S("vib1"))), nota)[: N(0.3)], 0.001, 0.15), 0.0, 0.35)
        save_sfx(f"sfx_hora_parada_marca_{i:02d}", G.reverb(y, 0.15, 0.7, 62 + i))

    # pulso do Estalo: um raio por inimigo marcado (0,05 s entre eles)
    y = buf(0.3)
    mixat(y, hp(norm(trim(S("knife2"))), 2500)[: N(0.2)], 0.0, 0.8)
    mixat(y, pitch(norm(trim(S("int_glass5"))), 5), 0.01, 0.5)
    mixat(y, hp(norm(trim(S("mspring01")))[: N(0.18)], 1200), 0.03, 0.35)
    save_sfx("sfx_hora_parada_estalo_pulso", G.reverb(y, 0.12, 0.6, 66))

    # Estalo final: o dano guardado solta (vidro estilhaça, sino, clarão)
    y = buf(2.0)
    mixat(y, ramp(hp(rev(norm(trim(S("int_glass4")))[: N(0.4)]), 1000), 0.1), 0.0, 0.5)
    mixat(y, norm(trim(S("glass_h0"))), 0.4, 1.0)
    mixat(y, pitch(norm(trim(S("glass_h4"))), -3), 0.41, 0.8)
    mixat(y, tune(norm(trim(S("kbell_h1"))), 587.33), 0.4, 0.7)
    mixat(y, hp(norm(trim(S("knife2"))), 1500), 0.38, 0.5)
    mixat(y, lp(pitch(norm(trim(S("punch_h1"))), -8), 500), 0.4, 0.6)
    save_sfx("sfx_hora_parada_estalo", G.reverb(y, 0.3, 1.5, 67))

    # o tempo volta (acabou o tempo, ou depois do Estalo): mola solta e os tiques de novo
    y = buf(1.0)
    mixat(y, hp(norm(trim(S("mspring01")))[: N(0.5)], 300), 0.0, 0.5)
    for k, tt in enumerate((0.12, 0.24, 0.40, 0.62)):
        mixat(y, norm(trim(S("tick%d" % (1 + k % 2)))), tt, 0.5 + 0.1 * k)
    save_sfx("sfx_hora_parada_fim", G.reverb(y, 0.2, 0.9, 68))

    # Corda cheia (a Hora Parada pode ligar): catraca que aperta e um sino claro
    y = buf(1.3)
    cl = cliques()
    t = 0.0
    for k in range(9):
        mixat(y, cl[k % len(cl)], t, 0.2 + 0.05 * k)
        t += 0.085 * (0.88 ** k)
    mixat(y, norm(punch(S("metallatch"), 0.25, 0.25)), 0.55, 0.8)
    mixat(y, G.fade(tune(norm(trim(S("vib1"))), 880.0)[: N(0.9)], 0.001, 0.5), 0.58, 0.5)
    save_sfx("sfx_hora_parada_pronta", G.reverb(y, 0.25, 1.2, 69))

    # negada (Corda incompleta): baque surdo, sem sino
    y = buf(0.4)
    mixat(y, lp(pitch(norm(trim(S("lightclunk1"))), -3), 1300), 0.0, 1.0)
    mixat(y, lp(pitch(norm(trim(S("tin0"))), -6), 900), 0.02, 0.4)
    save_sfx("sfx_hora_parada_negada", G.reverb(y, 0.1, 0.5, 70))


def tique():
    # aviso de 0,5 s (design/versao-jam-dados.md; o esboço dizia 0,45 s); a trava em 0,375 s (75%, como o Corda-Curta e o Atirador)
    y = telegrafo(0.5, 0.375, "tick2", 7, 5, 0.085, "metalclick", 5, 0.12, tick_gain=(0.25, 0.6))
    save_sfx("sfx_tique_anuncio", G.reverb(y, 0.05, 0.4, 71))
    y = buf(0.3)
    mixat(y, hp(pitch(norm(trim(S("tin1"))), 6), 1200)[: N(0.12)], 0.0, 0.8)
    mixat(y, hp(norm(trim(S("squeaky1"))), 1500)[: N(0.1)], 0.01, 0.5)
    save_sfx("sfx_tique_mordida", G.reverb(y, 0.05, 0.4, 72))
    for i, (st, ga) in enumerate([(7, "int_glass3"), (10, "int_glass5")], 1):
        y = buf(0.4)
        mixat(y, hp(pitch(norm(trim(S(ga))), st), 1200), 0.0, 0.7)
        mixat(y, hp(pitch(norm(trim(S("spring03"))), 5)[: N(0.2)], 800), 0.02, 0.35)
        save_sfx(f"sfx_tique_morte_{i:02d}", G.reverb(y, 0.1, 0.5, 73 + i))


def vigia():
    def hum(d, f):
        return lp(norm(S("generator")[N(1):N(6)]), f)[: N(d)]

    # A. Varredura: aviso 1,0 s, trava nos últimos 0,25 s -> trava em 0,75 s
    y = telegrafo(1.0, 0.75, "tick3", -5, 7, 0.18, "metallatch", -4, 0.3, hum=(hum(1.0, 400), 0.12))
    save_sfx("sfx_vigia_anuncio_varredura", G.reverb(y, 0.15, 1.0, 81))
    # B. Pêndulo: aviso 1,1 s, trava nos últimos 0,3 s -> 0,80 s (o ranger do eixo por baixo)
    y = telegrafo(1.1, 0.80, "tick3", -7, 6, 0.22, "metallatch", -6, 0.3,
                  hum=(lp(pitch(norm(S("creak2")), -4), 600)[: N(1.1)], 0.35))
    save_sfx("sfx_vigia_anuncio_pendulo", G.reverb(y, 0.15, 1.0, 82))
    # C. Badalada: aviso 1,2 s (a cabeça incha, o círculo pulsa) -> trava em 0,90 s; sino ao contrário por baixo
    y = telegrafo(1.2, 0.90, "tick3", -9, 6, 0.24, "metallatch", -7, 0.3,
                  hum=(lp(rev(tune(norm(trim(S("kbell_h1"))), 146.83)[: N(1.2)]), 900), 0.5))
    save_sfx("sfx_vigia_anuncio_badalada", G.reverb(y, 0.2, 1.4, 83))
    # D. Estocada: aviso de 0,9 s por círculo (5 em fila), trava 0,25 s antes de bater -> 0,65 s; leve, são 5 de cada vez
    y = telegrafo(0.9, 0.65, "tick2", -2, 5, 0.17, "metalclick", -3, 0.15, tick_gain=(0.2, 0.5))
    save_sfx("sfx_vigia_anuncio_estocada", G.reverb(y, 0.08, 0.6, 84))

    # golpes
    y = buf(0.9)
    mixat(y, lp(pitch(norm(trim(S("swish12"))), -5), 5000), 0.0, 1.0)
    mixat(y, pitch(norm(trim(S("mhit03"))), -5), 0.08, 0.5)
    save_sfx("sfx_vigia_golpe_varredura", G.reverb(y, 0.2, 1.0, 85))
    y = buf(2.0)       # ida em 0,0 e volta em 0,9 s (a ida e a volta do pêndulo ficam a 0,9 s)
    for t, g in ((0.0, 1.0), (0.9, 0.7)):
        mixat(y, lp(pitch(norm(trim(S("swish1"))), -8), 2200), t, g)
        mixat(y, lp(pitch(norm(trim(S("creak1"))), -4), 1500)[: N(0.5)], t + 0.05, 0.5 * g)
        mixat(y, lp(pitch(norm(trim(S("tom4"))), -3), 500), t + 0.35, 0.45 * g)
    save_sfx("sfx_vigia_golpe_pendulo", G.reverb(y, 0.2, 1.0, 86))
    y = buf(0.5)
    mixat(y, hp(norm(trim(S("knife2"))), 1500)[: N(0.25)], 0.0, 0.9)
    mixat(y, pitch(norm(trim(S("metal_light1"))), -3), 0.05, 0.6)
    save_sfx("sfx_vigia_golpe_estocada", G.reverb(y, 0.1, 0.6, 87))

    # a Badalada em si: a cabeça bate (gong grave e sino pesado em Ré)
    y = buf(3.2)
    mixat(y, tune(norm(trim(S("gong02"))), 73.42), 0.0, 0.8)
    mixat(y, tune(norm(trim(S("kbell_h1"))), 146.83), 0.0, 1.0)
    mixat(y, tune(norm(trim(S("kbell_h0"))), 293.66), 0.0, 0.5)
    mixat(y, lp(pitch(norm(trim(S("punch_h1"))), -9), 400), 0.0, 0.6)
    save_sfx("sfx_vigia_badalada", G.reverb(y, 0.3, 2.2, 88))

    # o anel que sai do corpo a 7 U/s até 18 U (uns 2,6 s): sopro que sobe de grave a brilho, com um brilho de sino
    d = 2.8
    y = swell(d, 250, 5000) * 0.9
    y *= np.exp(-np.linspace(0, 1, len(y)) * 1.2) * np.minimum(1, np.linspace(0, 1, len(y)) * 12)
    brilho = tune(norm(trim(S("kbell_h3"))), 587.33)
    b2 = buf(d)
    for t in (0.0, 0.7, 1.4, 2.1):
        mixat(b2, brilho, t, 0.25)
    y = y + lp(b2, 4000)
    save_sfx("sfx_vigia_anel", G.reverb(y, 0.3, 1.8, 90))

    # virada de fase: o vidro trinca, ele se encolhe e as engrenagens rangem (2,0 s sem agir)
    y = buf(2.6)
    for t, a, g in ((0.0, "crack3", 1.0), (0.45, "crack2", 0.8), (0.95, "crack4", 0.9), (1.5, "crack3", 0.7)):
        mixat(y, hp(pitch(norm(trim(S(a))), 3), 1800), t, g)
        mixat(y, pitch(norm(trim(S("int_glass1"))), -2), t + 0.01, 0.35 * g)
    mixat(y, lp(pitch(norm(S("creak3")), -5), 900)[: N(1.8)], 0.1, 0.6)
    mixat(y, lp(pitch(norm(S("rattle1")), -7), 1400)[: N(1.6)], 0.3, 0.4)
    mixat(y, lp(pitch(norm(trim(S("punch_h1"))), -8), 450), 0.0, 0.5)
    save_sfx("sfx_vigia_fase2", G.reverb(y, 0.25, 1.4, 91))

    # a queda: o vidro estilhaça, o corpo de metal desaba, as engrenagens rolam pelo chão
    y = buf(4.0)
    for t, a, g in ((0.0, "glass_h1", 1.0), (0.06, "glass_h0", 0.9), (0.14, "g2_05", 0.8), (0.35, "g2_02", 0.6), (0.6, "int_glass4", 0.4)):
        mixat(y, norm(trim(S(a))), t, g)
    mixat(y, pitch(norm(trim(S("metal_heavy0"))), -6), 0.1, 0.8)
    mixat(y, pitch(norm(trim(S("plate_heavy1"))), -5), 0.22, 0.8)
    mixat(y, pitch(norm(trim(S("mfall01"))), -3)[: N(1.6)], 0.3, 0.6)
    mixat(y, lp(pitch(norm(trim(S("punch_h1"))), -10), 350), 0.05, 0.9)
    mixat(y, pitch(norm(trim(S("mslam01"))), -4), 1.4, 0.6)
    for t, st, g in ((0.8, -5, 0.5), (1.5, -3, 0.35), (2.1, 0, 0.25), (2.7, 2, 0.15)):
        mixat(y, hp(pitch(norm(S("rattle1")), st), 400)[: N(0.7)], t, g)
    save_sfx("sfx_vigia_queda", G.reverb(y, 0.3, 2.2, 92))

    # entrada do Vigia (letreiro "O Vigia da Quarta Hora"): quatro batidas graves, uma por hora
    y = buf(5.0)
    grave = tune(norm(trim(S("kbell_h1"))), 146.83)
    for k in range(4):
        mixat(y, grave, 0.75 * k, 0.6 + 0.13 * k)
        mixat(y, tune(norm(trim(S("gong02"))), 73.42), 0.75 * k, 0.3 + 0.1 * k)
    save_sfx("sfx_vigia_entrada", G.reverb(y, 0.35, 2.4, 93))


def historia():
    # sino de morte: um toque grave e abafado, depois um "tac" seco (o relógio da torre parou)
    y = buf(3.6)
    mixat(y, lp(tune(norm(S("bell3")), 146.83), 1600), 0.0, 1.0)
    mixat(y, lp(tune(norm(trim(S("kbell_h1"))), 110.0), 900), 0.0, 0.5)
    mixat(y, hp(norm(trim(S("tick1"))), 500), 2.7, 0.5)
    save_sfx("sfx_ui_sino_morte", G.reverb(y, 0.3, 2.2, 101))

    # sino do final: uma batida clara em Ré, de timbre das doze, com cauda longa
    y = buf(6.0)
    mixat(y, tune(norm(S("bell3")), 293.66), 0.0, 1.0)
    mixat(y, tune(norm(trim(S("gong01"))), 73.42), 0.0, 0.5)
    mixat(y, tune(norm(trim(S("kbell_h0"))), 587.33), 0.0, 0.35)
    save_sfx("sfx_ui_sino_final", G.reverb(y, 0.35, 3.0, 102))

    # contador do dia: o número gira (catraca desacelerando) e para num clique
    y = buf(0.8)
    cl = cliques()
    t = 0.0
    for k in range(7):
        mixat(y, cl[k % len(cl)], t, 0.55 - 0.04 * k)
        t += 0.045 * (1.18 ** k)
    mixat(y, norm(punch(S("metallatch"), 0.25, 0.25)), t + 0.03, 0.9)
    save_sfx("sfx_ui_dia_contador", G.reverb(y, 0.12, 0.6, 103))

    # clique de botão (título, mudo, volume)
    y = buf(0.2)
    mixat(y, hp(norm(punch(S("int_click1"), 0.1, 0.3)), 700), 0.0, 1.0)
    mixat(y, lp(norm(punch(S("metalclick"), 0.08, 0.3)), 3500), 0.0, 0.35)
    save_sfx("sfx_ui_clique", G.reverb(y, 0.05, 0.3, 104))

    # "Clique para começar": corda que aperta, trava e um sino claro (também destrava o som no navegador)
    y = buf(2.2)
    t = 0.0
    for k in range(10):
        mixat(y, cl[k % len(cl)], t, 0.25 + 0.04 * k)
        t += 0.07 * (0.9 ** k)
    mixat(y, norm(punch(S("metallatch"), 0.3, 0.25)), 0.58, 1.0)
    mixat(y, G.fade(tune(norm(trim(S("vib1"))), 587.33)[: N(1.5)], 0.001, 0.8), 0.6, 0.5)
    mixat(y, G.fade(tune(norm(trim(S("vib1"))), 880.0)[: N(1.5)], 0.001, 0.8), 0.78, 0.4)
    save_sfx("sfx_ui_comecar", G.reverb(y, 0.3, 1.6, 105))


def main():
    for w in (sys.argv[1:] or ["hora_parada", "tique", "vigia", "historia"]):
        globals()[w]()
    rep = os.path.join(L.ROOT, "tools", "audio", "relatorio_jam.json")
    json.dump({"fontes_usadas": L.USED, "medidas": sorted(G.REPORT, key=lambda e: e["arquivo"])},
              open(rep, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
