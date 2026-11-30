"""Prévia curta dos dois laços da ElevenLabs dentro da mistura (volumes e barramentos de assets/data/audio_events.json):
  0-10 s  subida do elevador: liga, laço de subida, música da subida, chegada;
  10-26 s uma sala com engrenagens: 3 vozes da engrenagem a distâncias diferentes (volume, filtro, tom e posição),
          mais o ambiente do salão, o relógio, o braseiro e um ralo de vapor.
Também grava a comparação antes/depois (catraca e caldeira do lote 1b contra a ElevenLabs).
Uso (raiz do projeto): python tools/audio/previa_elevenlabs.py
Saída: production/qa/evidence/audio-elevenlabs/{previa.ogg, comparacao_antes_depois.ogg}
"""
import json
import os
import sys

import numpy as np
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, resample_poly, sosfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import previa_mixagem as P  # noqa: E402

SR = P.SR
ROOT = P.ROOT
EVID = os.path.join(ROOT, "production", "qa", "evidence", "audio-elevenlabs")
M = json.load(open(os.path.join(ROOT, "assets", "data", "audio_events.json"), encoding="utf-8"))
dbg = P.dbg


def tom(y, frac):
    """Muda o tom (e a duração) por reamostragem, como o pitch_jitter do jogo."""
    from fractions import Fraction
    f = Fraction(1.0 + frac).limit_denominator(100)
    return resample_poly(y, f.denominator, f.numerator, axis=0)


def pos(y, gain, pan, lp_hz=None):
    """Voz posicional: mono -> estéreo com ganho, pan e filtro de distância."""
    m = y.mean(1)
    if lp_hz:
        m = sosfilt(butter(2, lp_hz, "low", fs=SR, output="sos"), m)
    a = (pan + 1) * np.pi / 4
    return np.stack([m * np.cos(a), m * np.sin(a)], 1) * gain


def main():
    L = int(26 * SR)
    b = {k: np.zeros((L, 2)) for k in ("SFX", "Music", "Ambience", "UI")}

    def put(bus, y, t, g=1.0, fade_in=0.0, fade_out=0.0, until=None):
        i = int(t * SR)
        if until is not None:
            y = y[: int((until - t) * SR)]
        y = y.copy()
        if fade_in:
            n = min(len(y), int(fade_in * SR)); y[:n] *= np.linspace(0, 1, n)[:, None]
        if fade_out:
            n = min(len(y), int(fade_out * SR)); y[-n:] *= np.linspace(1, 0, n)[:, None]
        j = min(L, i + len(y))
        b[bus][i:j] += y[: j - i] * g

    def ev(name):
        e = M["events"][name]
        return P.load(e["files"][0]), dbg(e["volume_db"]), e

    # ---- subida do elevador (0-10 s)
    y, g, _ = ev("elevator_power_on"); put("SFX", y, 0.3, g)
    y, g, e = ev("elevator_ascent")
    put("Ambience", P.loop_to(y, int(7.6 * SR)), 1.0, g, e["fade_in_s"], e["fade_out_s"])
    mu = M["music"]["ascent"]
    put("Music", P.loop_to(P.load(mu["file"]), int(8.5 * SR)), 0.9, dbg(mu["volume_db"]), mu["fade_in_s"], mu["fade_out_s"])
    y, g, _ = ev("elevator_arrival"); put("SFX", y, 8.3, g)

    # ---- sala com engrenagens (10-26 s)
    t0 = 10.0
    y, g, e = ev("amb_room_base"); put("Ambience", P.loop_to(y, int(16 * SR)), t0, g, 1.0)
    y, g, e = ev("amb_clock_tick"); put("Ambience", P.loop_to(y, int(16 * SR)), t0, g, 1.0)
    y, g, e = ev("amb_brazier"); put("Ambience", P.loop_to(y, int(16 * SR)), t0, g * dbg(-6), 1.0)
    y, g, e = ev("amb_steam_vent"); put("Ambience", y, t0 + 8.0, g)
    gear, ggain, ge = ev("amb_gear")
    for off, jit, dist, pan, lp in ((0.0, 0.00, 1.0, -0.6, None), (1.1, 0.06, 0.45, 0.7, 3500), (2.2, -0.07, 0.25, 0.1, 1800)):
        v = tom(gear, jit)
        v = np.roll(P.loop_to(v, int(16 * SR) + int(3 * SR)), -int(off * SR), 0)[: int(16 * SR)]
        put("Ambience", pos(v, 1.0, pan, lp), t0, ggain * dist, 1.0)

    # abaixamento aproximado de Music e Ambience pelo SFX, como na prévia da luta
    e = np.abs(b["SFX"]).max(1)
    k = int(0.25 * SR)
    d = uniform_filter1d(maximum_filter1d(e, k), k // 4)
    duck = dbg(-4 * np.clip(d / 0.3, 0, 1))[:, None]
    bus = {n: dbg(M["buses"][n]["volume_db"]) for n in b}
    mix = b["SFX"] * bus["SFX"] + b["UI"] * bus["UI"] + (b["Music"] * bus["Music"] + b["Ambience"] * bus["Ambience"]) * duck
    P.enc(mix, os.path.join(EVID, "previa.ogg"))

    # ---- antes e depois (cada laço 2 vezes = 6 s ou 8 s)
    ant = os.path.join(ROOT, "assets", "audio", "antigo", "amb_lote1b")
    parts = []
    for nome in ("amb_salao_engrenagem_loop", "amb_elevador_subida_loop"):
        antes = P.load(os.path.relpath(os.path.join(ant, nome + ".ogg"), ROOT))
        depois = P.load(f"assets/audio/amb/{nome}.ogg")
        for y in (antes, depois):
            y = P.loop_to(y, int(6 * SR)); y[-SR // 5:] *= np.linspace(1, 0, SR // 5)[:, None]
            parts += [y * 0.9, np.zeros((int(1.0 * SR), 2))]
        parts.append(np.zeros((int(1.0 * SR), 2)))
    P.enc(np.concatenate(parts), os.path.join(EVID, "comparacao_antes_depois.ogg"))
    open(os.path.join(EVID, "comparacao_antes_depois_ordem.txt"), "w", encoding="utf-8").write(
        "Cada trecho dura 6 s, com 1 s de silêncio entre eles.\n"
        "1) engrenagem ANTES (catraca real, lote 1b)   2) engrenagem DEPOIS (ElevenLabs)\n"
        "(uma pausa maior)\n"
        "3) elevador ANTES (caldeira e trilhos, lote 1b)   4) elevador DEPOIS (ElevenLabs)\n")
    print("ok: previa.ogg 26 s e comparacao_antes_depois.ogg")


if __name__ == "__main__":
    main()
