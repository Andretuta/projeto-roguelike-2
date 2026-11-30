"""Gera o lote 1 de som do Salão (Torre das Horas) por síntese, sem amostras de terceiros.

Dono: [2] Diretor de Áudio. Direção: design/direcao-de-audio.md.
Uso (na raiz do projeto):  python tools/audio/gerar_sons_salao.py
Precisa de numpy, scipy e ffmpeg (com libvorbis) no PATH. Tudo é determinístico (sementes fixas):
rodar de novo gera os mesmos arquivos. Licença dos sons gerados: CC0 (obra do projeto).

Saída:
  assets/audio/sfx/*.wav    efeitos curtos, WAV 44,1 kHz 16 bits mono, pico em -1 dBFS
  assets/audio/amb/*.ogg    laços de ambiente, OGG Vorbis 44,1 kHz
  assets/audio/music/*.ogg  música em laço, OGG Vorbis 44,1 kHz estéreo
  tools/audio/relatorio_lote1.json  duração, pico e RMS de cada arquivo
"""
import json
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.environ.get("AUDIO_OUT", os.path.join(ROOT, "assets", "audio"))  # AUDIO_OUT: pasta de saída alternativa
REPORT = []


# ---------------------------------------------------------------- utilidades
def T(d):
    return np.arange(int(round(d * SR))) / SR


def N(d):
    return int(round(d * SR))


def rng_for(seed):
    return np.random.default_rng(seed)


def filt(x, kind, f, order=2):
    if kind == "bp":
        sos = signal.butter(order, [f[0], min(f[1], SR / 2 * 0.95)], "bandpass", fs=SR, output="sos")
    else:
        sos = signal.butter(order, f, kind, fs=SR, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def fade(y, fin=0.001, fout=0.01):
    y = y.copy()
    a, b = min(N(fin), len(y)), min(N(fout), len(y))
    if a > 0:
        y[:a] *= np.linspace(0, 1, a)
    if b > 0:
        y[-b:] *= np.linspace(1, 0, b)
    return y


def place(buf, snd, at, gain=1.0):
    i = N(at)
    if i >= len(buf):
        return buf
    j = min(len(buf), i + len(snd))
    buf[i:j] += snd[: j - i] * gain
    return buf


def place_st(buf, snd, at, gain=1.0, pan=0.0):
    """buf (n,2); snd mono ou (n,2); pan -1..1 equal-power."""
    if snd.ndim == 1:
        l = np.cos((pan + 1) * np.pi / 4)
        r = np.sin((pan + 1) * np.pi / 4)
        snd = np.stack([snd * l, snd * r], 1) * np.sqrt(2)
    i = N(at)
    j = min(len(buf), i + len(snd))
    if i < len(buf):
        buf[i:j] += snd[: j - i] * gain
    return buf


def svf(x, fc, q=2.0, mode="bp"):
    """Filtro de estado variável com corte variando no tempo (Chamberlin)."""
    fc = np.broadcast_to(np.asarray(fc, float), x.shape)
    f = (2 * np.sin(np.pi * np.minimum(fc, SR / 6.5) / SR)).tolist()
    d = 1.0 / q
    low = band = 0.0
    xs = x.tolist()
    out = [0.0] * len(xs)
    for i, xi in enumerate(xs):
        fi = f[i]
        low += fi * band
        high = xi - low - d * band
        band += fi * high
        out[i] = band if mode == "bp" else (low if mode == "lp" else high)
    return np.array(out)


def modal(dur, partials, rng=None):
    t = T(dur)
    y = np.zeros_like(t)
    for f, a, d in partials:
        if f <= 20 or f > SR * 0.45:
            continue
        ph = rng.uniform(0, 2 * np.pi) if rng is not None else 0.0
        y += a * np.sin(2 * np.pi * f * t + ph) * np.exp(-t / d)
    return y


BAR = [1.0, 2.756, 5.404, 8.933, 13.34]  # barra livre: timbre de peça de metal


def clank(f0, dur, rng, decay=0.12, bright=1.0):
    amps = [1.0, 0.65, 0.4 * bright, 0.25 * bright, 0.12 * bright]
    parts = []
    for r, a in zip(BAR, amps):
        f = f0 * r * rng.uniform(0.985, 1.015)
        parts.append((f, a, decay / (r ** 0.6)))
    y = modal(dur, parts, rng)
    n = filt(rng.standard_normal(N(dur)), "bp", (1500, 9000)) * np.exp(-T(dur) / 0.003) * 0.8
    return fade(y + n, 0.0005, 0.005)


BELL = [(0.5, 0.35, 2.2), (1.0, 1.0, 1.0), (1.19, 0.55, 0.75), (1.5, 0.35, 0.6), (2.0, 0.6, 0.5),
        (2.51, 0.25, 0.35), (2.66, 0.2, 0.3), (3.01, 0.18, 0.25), (4.1, 0.12, 0.18), (5.4, 0.07, 0.12)]


def bell(f0, dur, rng, decay=1.5, bright=1.0, strike=0.3):
    parts = []
    for r, a, dm in BELL:
        amp = a * (bright if r > 2 else 1.0) / 2
        for det in (-0.35, 0.35):
            parts.append((f0 * r + det * (f0 / 300), amp, decay * dm))
    y = modal(dur, parts, rng)
    n = filt(rng.standard_normal(N(dur)), "hp", 2500) * np.exp(-T(dur) / 0.004) * strike
    return fade(y + n, 0.0005, 0.02)


def tick(rng, f=3000, dur=0.06, body=None, gain=1.0):
    t = T(dur)
    y = modal(dur, [(f, 1.0, 0.008), (f * 1.52, 0.6, 0.006), (f * 2.37, 0.35, 0.004), (f * 0.5, 0.3, 0.012)], rng)
    nb = filt(rng.standard_normal(len(t)), "hp", 2000) * np.exp(-t / 0.0015)
    y = y * 0.7 + nb * 0.6
    if body:
        y += modal(dur, [(body, 0.8, 0.015), (body * 1.9, 0.3, 0.01)], rng)
    return fade(y * gain, 0.0002, 0.004)


def thud(dur, f0, f1, decay, click=0.0, rng=None):
    t = T(dur)
    f = f1 + (f0 - f1) * np.exp(-t / 0.03)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / decay)
    if click and rng is not None:
        y += filt(rng.standard_normal(len(t)), "bp", (800, 5000)) * np.exp(-t / 0.002) * click
    return fade(y, 0.0005, 0.005)


def whoosh(rng, dur, f0, f1, q=1.2, peak=0.5, gain=1.0):
    t = T(dur)
    n = rng.standard_normal(len(t))
    fc = f0 * (f1 / f0) ** (t / dur)
    pk = peak * dur
    env = np.where(t < pk, (t / pk) ** 2, np.exp(-(t - pk) / (0.35 * (dur - pk) + 1e-4)))
    return fade(svf(n, fc, q) * env * gain, 0.001, max(0.01, 0.3 * (dur - pk)))


def sweep_sine(dur, f0, f1, decay, harm=(1.0,)):
    t = T(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(a * np.sin(ph * (k + 1)) for k, a in enumerate(harm))
    return fade(y * np.exp(-t / decay), 0.001, 0.01)


def boing(dur, f0, f1, decay, vib_rate=16, vib_depth=0.12):
    t = T(dur)
    f = f1 + (f0 - f1) * np.exp(-t / (dur * 0.4))
    f = f * (1 + vib_depth * np.exp(-t / (dur * 0.3)) * np.sin(2 * np.pi * vib_rate * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)
    return fade(y * np.exp(-t / decay), 0.001, 0.01)


def make_ir(rt, seed, bright=4500, stereo=False):
    rng = rng_for(seed)
    t = T(rt * 1.3)
    chans = []
    for _ in range(2 if stereo else 1):
        n = rng.standard_normal(len(t)) * np.exp(-t * 6.9 / rt)
        n = filt(n, "lp", bright)
        k = N(0.015)
        n[:k] *= np.linspace(0, 1, k)
        chans.append(n / np.sqrt(np.sum(n ** 2)))
    return np.stack(chans, 1) if stereo else chans[0]


def reverb(x, wet=0.2, rt=1.2, seed=7, bright=4500):
    """Mono ou estéreo de entrada; devolve o mesmo nº de canais, com a cauda."""
    if x.ndim == 1:
        ir = make_ir(rt, seed, bright)
        w = signal.fftconvolve(x, ir)
        y = np.zeros(len(w))
        y[: len(x)] += x * (1 - wet * 0.5)
        return y + w * wet
    ir = make_ir(rt, seed, bright, stereo=True)
    wl = signal.fftconvolve(x[:, 0], ir[:, 0])
    wr = signal.fftconvolve(x[:, 1], ir[:, 1])
    y = np.zeros((len(wl), 2))
    y[: len(x)] += x * (1 - wet * 0.5)
    y[:, 0] += wl * wet
    y[:, 1] += wr * wet
    return y


def wrap_loop(y, L):
    """Cauda depois de L soma no começo: laço sem emenda para sons com eventos."""
    out = y[:L].copy()
    tail = y[L:]
    k = min(len(tail), L)
    out[:k] += tail[:k]
    return out


def xfade_loop(y, L, X):
    """Laço contínuo (ruído): y precisa de L+X amostras; o fim emenda no começo."""
    out = y[:L].copy()
    a = np.sqrt(np.linspace(0, 1, X))
    b = np.sqrt(np.linspace(1, 0, X))
    if out.ndim == 2:
        a, b = a[:, None], b[:, None]
    out[:X] = out[:X] * a + y[L:L + X] * b
    return out


def soft_limit(y, ceil=0.89):
    """Leva o pico a ceil (-1 dBFS) com curva tanh; não mexe se já couber."""
    pk = np.max(np.abs(y))
    if pk <= ceil:
        return y
    return np.tanh(y / pk) * ceil / np.tanh(1.0)


def db(x):
    return 20 * np.log10(max(x, 1e-9))


def report(path, y, kind):
    mono = y if y.ndim == 1 else y.mean(1)
    REPORT.append({
        "arquivo": os.path.relpath(path, ROOT).replace("\\", "/"),
        "tipo": kind,
        "duracao_s": round(len(y) / SR, 3),
        "canais": 1 if y.ndim == 1 else y.shape[1],
        "pico_dbfs": round(db(np.max(np.abs(y))), 1),
        "rms_dbfs": round(db(np.sqrt(np.mean(mono ** 2))), 1),
    })


def save_wav(name, y, peak_db=-1.0, tail_trim=True):
    y = np.asarray(y, float)
    if tail_trim:  # corta silêncio final abaixo de -70 dB
        thr = np.max(np.abs(y)) * 10 ** (-58 / 20)
        idx = np.nonzero(np.abs(y if y.ndim == 1 else y.max(1)) > thr)[0]
        if len(idx):
            y = y[: min(len(y), idx[-1] + N(0.01))]
    y = fade(y, 0.0, 0.005)
    y = y / np.max(np.abs(y)) * 10 ** (peak_db / 20)
    path = os.path.join(OUT, "sfx", name + ".wav")
    wavfile.write(path, SR, (y * 32767).astype(np.int16))
    report(path, y, "sfx")
    print("ok", name)


def save_ogg(name, y, sub, rms_db=-20.0, gain=None, q=5):
    """Normaliza pelo RMS (ou aplica 'gain' fixo), limita pico e grava OGG Vorbis."""
    y = np.asarray(y, float)
    mono = y if y.ndim == 1 else y.mean(1)
    if gain is None:
        gain = 10 ** (rms_db / 20) / np.sqrt(np.mean(mono ** 2))
    y = soft_limit(y * gain)
    path = os.path.join(OUT, sub, name + ".ogg")
    with tempfile.TemporaryDirectory() as td:
        tmp = os.path.join(td, "x.wav")
        wavfile.write(tmp, SR, (y * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", tmp,
                        "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    report(path, y, sub)
    print("ok", name)
    return gain


# ---------------------------------------------------------------- herói
def hero():
    for i, (seed, f0, f1) in enumerate([(11, 700, 3200), (12, 650, 3600), (13, 800, 3000)], 1):
        r = rng_for(seed)
        dur = 0.26
        y = whoosh(r, dur, f0, f1, q=1.3, peak=0.45)
        y += whoosh(r, dur, 200, 700, q=0.8, peak=0.4, gain=0.5)
        shing = modal(0.15, [(6200 * r.uniform(.97, 1.03), .08, .05), (8100, .06, .04), (9700, .04, .03)], r)
        place(y, shing, 0.1)
        save_wav(f"sfx_heroi_golpe_leve_{i:02d}", reverb(y, 0.08, 0.8, 3))

    r = rng_for(14)
    y = whoosh(r, 0.45, 350, 2600, q=1.0, peak=0.55)
    y += whoosh(r, 0.45, 1200, 5000, q=2.0, peak=0.6, gain=0.5)
    y += whoosh(r, 0.45, 120, 400, q=0.7, peak=0.5, gain=0.6)
    place(y, modal(0.25, [(5600, .1, .08), (7400, .07, .06), (9300, .05, .04)], r), 0.25)
    save_wav("sfx_heroi_golpe_forte", reverb(y, 0.1, 0.9, 3))

    for i, (seed, f0) in enumerate([(21, 430), (22, 510), (23, 600)], 1):
        r = rng_for(seed)
        dur = 0.35
        y = clank(f0, dur, r, decay=0.12) * 0.7
        y += thud(dur, 140, 60, 0.06) * 0.8
        y += filt(r.standard_normal(N(dur)), "bp", (600, 3000)) * np.exp(-T(dur) / 0.03) * 0.4
        save_wav(f"sfx_heroi_acerto_{i:02d}", reverb(y, 0.1, 0.9, 4))

    r = rng_for(24)
    dur = 0.8
    y = clank(300, dur, r, decay=0.22) * 0.7 + thud(dur, 120, 40, 0.12) * 1.0
    y += filt(r.standard_normal(N(dur)), "bp", (400, 2500)) * np.exp(-T(dur) / 0.05) * 0.4
    for _ in range(5):
        place(y, clank(r.uniform(1800, 3500), 0.1, r, decay=0.03) * r.uniform(.1, .25), r.uniform(.04, .3))
    save_wav("sfx_heroi_acerto_pesado", reverb(y, 0.15, 1.1, 4))

    # esquiva: sopro curto + faíscas de tempo (ciano) subindo
    r = rng_for(31)
    y = whoosh(r, 0.32, 400, 1800, q=0.9, peak=0.35)
    for k in range(6):
        f = 2400 * (1.17 ** k)
        place(y, modal(0.12, [(f, 0.12, 0.05), (f * 2.01, 0.04, 0.03)], r), 0.02 + 0.025 * k)
    place(y, sweep_sine(0.09, 900, 2600, 0.05) * 0.12, 0.0)
    save_wav("sfx_heroi_esquiva", reverb(y, 0.12, 0.9, 5))

    # dano: pancada surda + relógio que pula
    r = rng_for(41)
    dur = 0.5
    y = thud(dur, 160, 55, 0.09) * 1.0
    y += filt(r.standard_normal(N(dur)), "bp", (300, 2000)) * np.exp(-T(dur) / 0.05) * 0.5
    place(y, tick(r, 2600), 0.01, 0.5)
    place(y, tick(r, 2600), 0.04, 0.4)
    place(y, sweep_sine(0.14, 1800, 600, 0.08) * 0.3, 0.05)
    save_wav("sfx_heroi_dano", reverb(y, 0.12, 0.9, 6))

    # morte: tique-taque perdendo corda, mola soltando, sino grave
    r = rng_for(42)
    y = np.zeros(N(4.5))
    t, iv, f, g, k = 0.0, 0.11, 3200, 0.7, 0
    while t < 1.35:
        place(y, tick(r, f if k % 2 == 0 else f * 0.75), t, g)
        t += iv
        iv *= 1.22
        f *= 0.95
        g *= 0.93
        k += 1
    place(y, boing(0.9, 230, 85, 0.45, vib_rate=11, vib_depth=0.2) * 0.35, 1.4)
    tt, iv = 1.4, 0.022
    while tt < 1.95:
        place(y, tick(r, 1400, 0.03) * 0.25, tt)
        tt += iv
        iv *= 1.12
    place(y, bell(146.83, 2.5, r, decay=1.4, bright=0.6) * 0.9, 1.95)
    place(y, thud(0.6, 90, 35, 0.2) * 0.6, 1.95)
    save_wav("sfx_heroi_morte", reverb(y, 0.3, 1.8, 8))

    # Badalada: sino grande em Ré + estrondo + onda que desce
    r = rng_for(51)
    dur = 2.2
    y = bell(146.83, dur, r, decay=1.0, bright=1.1, strike=0.5) * 0.9
    y += thud(dur, 90, 38, 0.25) * 1.1
    place(y, whoosh(r, 0.35, 2200, 300, q=0.8, peak=0.15) * 0.5, 0.0)
    place(y, clank(700, 0.3, r, decay=0.05) * 0.3, 0.0)
    save_wav("sfx_heroi_badalada", reverb(y, 0.2, 1.6, 9))

    r = rng_for(52)
    y = bell(1174.66, 0.7, r, decay=0.25, bright=0.7, strike=0.1)
    place(y, tick(r, 3600) * 0.3, 0.0)
    save_wav("sfx_heroi_badalada_pronta", reverb(y, 0.1, 0.8, 9))


# ---------------------------------------------------------------- inimigos
def lock_clack(r):
    y = tick(r, 900, 0.08, body=420, gain=1.0) + thud(0.08, 220, 110, 0.02) * 0.5
    return y


def enemies():
    # Corda-Curta: anúncio 0,6 s; trava em 0,45 s (0,15 s antes do golpe)
    r = rng_for(61)
    y = np.zeros(N(0.62))
    t, iv, k = 0.0, 0.07, 0
    while t < 0.43:
        f = 1400 + 1200 * (t / 0.45)
        place(y, tick(r, f, 0.04, body=f * 0.35) * (0.45 + 0.5 * t / 0.45), t)
        t += iv
        iv = max(0.025, iv * 0.85)
        k += 1
    hum = sweep_sine(0.45, 150, 320, 10.0, harm=(1.0, 0.5, 0.3)) * 0.12
    hum *= np.linspace(0.2, 1, len(hum))
    place(y, hum, 0.0)
    place(y, lock_clack(r), 0.45)
    hold = sweep_sine(0.15, 320, 330, 10.0, harm=(1.0, 0.4)) * 0.1
    place(y, fade(hold, 0.002, 0.03), 0.46)
    save_wav("sfx_cordacurta_anuncio", y, tail_trim=False)

    r = rng_for(62)
    y = boing(0.4, 300, 200, 0.18, vib_rate=18) * 0.6
    place(y, whoosh(r, 0.15, 900, 2400, q=1.5, peak=0.4) * 0.8, 0.0)
    place(y, clank(800, 0.2, r, decay=0.05) * 0.3, 0.1)
    save_wav("sfx_cordacurta_golpe", reverb(y, 0.1, 0.8, 10))

    r = rng_for(63)
    y = np.zeros(N(1.1))
    place(y, tick(r, 3000, 0.05) * 1.0, 0.0)
    place(y, sweep_sine(0.3, 600, 150, 0.12, harm=(1, .5, .3)) * 0.5, 0.0)
    t, iv, g = 0.06, 0.16, 0.5
    for _ in range(10):
        place(y, clank(r.uniform(1500, 3500), 0.12, r, decay=r.uniform(.02, .06)) * g, t)
        t += iv * r.uniform(0.6, 1.2)
        iv *= 0.8
        g *= 0.82
    place(y, thud(0.3, 120, 50, 0.08) * 0.7, 0.1)
    save_wav("sfx_cordacurta_morte", reverb(y, 0.15, 1.0, 11))

    # Atirador: anúncio 0,8 s; trava em 0,6 s (0,2 s antes do tiro)
    r = rng_for(71)
    y = np.zeros(N(0.8))
    t, iv, k = 0.0, 0.1, 0
    while t < 0.58:
        place(y, tick(r, 2600 if k % 2 == 0 else 2000, 0.04, body=800) * 0.7, t)
        t += iv
        iv = max(0.045, iv * 0.88)
        k += 1
    whine = sweep_sine(0.6, 1200, 2000, 10.0) * 0.14
    whine *= np.linspace(0.3, 1, len(whine))
    place(y, whine, 0.0)
    place(y, lock_clack(r), 0.6)
    tt = T(0.2)
    blink = np.sin(2 * np.pi * 2000 * tt) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 12 * tt))) * 0.12
    place(y, fade(blink, 0.002, 0.02), 0.6)
    save_wav("sfx_atirador_anuncio", y, tail_trim=False)

    r = rng_for(72)
    dur = 0.35
    y = filt(r.standard_normal(N(dur)), "bp", (2000, 9000)) * np.exp(-T(dur) / 0.004) * 0.8
    y += sweep_sine(dur, 3800, 1400, 0.12, harm=(1.0, 0.25)) * 0.5
    y += thud(dur, 200, 90, 0.04) * 0.5
    place(y, whoosh(r, 0.12, 1500, 4000, q=1.5, peak=0.3) * 0.5, 0.0)
    save_wav("sfx_atirador_tiro", reverb(y, 0.1, 0.8, 12))

    # projétil girando: laço de 0,5 s (24 Hz × 0,5 s = 12 voltas)
    r = rng_for(73)
    L, X = N(0.5), N(0.1)
    t = np.arange(L + X) / SR
    am = 0.3 + 0.7 * (0.5 + 0.5 * np.sin(2 * np.pi * 24 * t)) ** 2
    n = filt(r.standard_normal(L + X), "bp", (1300, 2400), 2)
    y = n * am + 0.25 * np.sin(2 * np.pi * 900 * t) * am
    save_ogg("amb_atirador_projetil_loop", xfade_loop(y, L, X), "amb", rms_db=-14)

    r = rng_for(74)
    y = np.zeros(N(1.1))
    crack = filt(r.standard_normal(N(0.04)), "bp", (3000, 10000)) * (r.random(N(0.04)) > 0.9) * 2.0
    place(y, crack, 0.0)
    place(y, filt(r.standard_normal(N(0.05)), "hp", 3000) * np.exp(-T(0.05) / 0.01), 0.0, 0.6)
    t = 0.03
    for k in range(6):
        f = r.uniform(2000, 4500)
        place(y, bell(f, 0.3, r, decay=0.08, bright=0.5, strike=0.1) * (0.5 * 0.8 ** k), t)
        t += r.uniform(0.04, 0.1)
    place(y, thud(0.3, 180, 70, 0.06) * 0.6, 0.25)
    place(y, boing(0.3, 700, 400, 0.1, vib_rate=25) * 0.15, 0.08)
    save_wav("sfx_atirador_morte", reverb(y, 0.15, 1.0, 13))

    # surgimento: aviso de 0,8 s no chão; o "tum" cai em 0,8 s, quando o inimigo aparece
    r = rng_for(81)
    y = np.zeros(N(1.2))
    sw = bell(440, 0.78, r, decay=0.35, bright=0.8)[::-1] * 0.5
    place(y, sw, 0.02)
    place(y, whoosh(r, 0.8, 300, 3000, q=1.0, peak=0.95) * 0.4, 0.0)
    place(y, thud(0.4, 120, 50, 0.08) * 0.9, 0.8)
    place(y, clank(350, 0.3, r, decay=0.08) * 0.5, 0.8)
    save_wav("sfx_inimigo_surgimento", reverb(y, 0.15, 1.0, 14), tail_trim=True)

    r = rng_for(82)
    y = clank(250, 0.5, r, decay=0.1) * 0.6 + thud(0.5, 150, 60, 0.06) * 0.6
    place(y, boing(0.3, 400, 120, 0.15, vib_rate=14) * 0.3, 0.03)
    for k, f in enumerate([2400, 2000, 1700, 1400]):
        place(y, tick(r, f, 0.04) * 0.3, 0.05 + 0.03 * k)
    save_wav("sfx_inimigo_anuncio_cancelado", reverb(y, 0.12, 0.9, 15))


# ---------------------------------------------------------------- ambiente
def ambience():
    # base do Salão: tom de sala, máquinas grandes ao longe (estéreo, 20 s)
    r = rng_for(91)
    L, X = N(20.0), N(2.0)
    n = L + X
    t = np.arange(n) / SR
    y = np.zeros((n, 2))
    for c in range(2):
        b = np.cumsum(r.standard_normal(n))
        b = filt(filt(b, "hp", 25), "lp", 250)
        y[:, c] += b / np.std(b) * 0.5
        air = filt(r.standard_normal(n), "bp", (3000, 8000)) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.07 * t + c))
        y[:, c] += air * 0.04
    rumble = sum(a * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f, a in [(38, .5), (57, .3), (76, .2)])
    rumble *= 0.6 + 0.4 * np.sin(2 * np.pi * 0.1 * t)  # 0,1 Hz cabe 2 vezes em 20 s
    y += rumble[:, None] * 0.35
    ev = np.zeros((n, 2))
    for k in range(7):
        snd = filt(clank(r.uniform(180, 380), 1.0, r, decay=0.25), "lp", 1500)
        place_st(ev, snd, r.uniform(0.5, 18.5), r.uniform(0.15, 0.3), r.uniform(-0.8, 0.8))
    y += reverb(ev, 0.7, 2.5, 21, bright=2500)[:n]
    save_ogg("amb_salao_base_loop", xfade_loop(y, L, X), "amb", rms_db=-24)

    # tique-taque da torre: 1 pulso por segundo
    r = rng_for(92)
    y = np.zeros(N(3.5))
    place(y, tick(r, 1800, 0.12, body=520, gain=1.0), 0.0)
    place(y, tick(r, 1400, 0.12, body=410, gain=0.85), 1.0)
    y = reverb(y, 0.3, 1.4, 22, bright=3500)
    save_ogg("amb_relogio_tiquetaque_loop", wrap_loop(y, N(2.0)), "amb", rms_db=-22)

    # engrenagem (posicional): dentes a 16 por segundo + pancada a cada volta (1 s)
    r = rng_for(93)
    L = N(4.0)
    y = np.zeros(L + N(1.0))
    for k in range(64):
        place(y, tick(r, r.uniform(1900, 2400), 0.03, body=700) * r.uniform(0.15, 0.3), k / 16)
    for k in range(4):
        place(y, filt(clank(180, 0.5, r, decay=0.15), "lp", 1500) * 0.6 + thud(0.5, 100, 50, 0.08) * 0.5, k * 1.0)
    tt = np.arange(len(y)) / SR
    grind = filt(r.standard_normal(len(y)), "bp", (300, 1200)) * (0.7 + 0.3 * np.sin(2 * np.pi * 1.0 * tt))
    y += grind * 0.12
    save_ogg("amb_salao_engrenagem_loop", wrap_loop(y, L), "amb", rms_db=-18)

    # guincho (posicional): lingueta a cada 0,5 s, rangido, corrente
    r = rng_for(94)
    L = N(4.0)
    y = np.zeros(L + N(1.0))
    for k in range(8):
        place(y, tick(r, 1300, 0.06, body=380) * 0.5, k * 0.5)

    def creak(dur, f):
        tt = T(dur)
        rate = f * (1 + 0.15 * np.cumsum(r.standard_normal(len(tt))) / np.sqrt(len(tt)) * 3)
        ph = np.cumsum(rate) / SR
        pulses = (np.mod(ph, 1.0) < 0.08).astype(float)
        res = filt(pulses, "bp", (500, 1600), 2)
        env = np.sin(np.pi * tt / dur) ** 0.7
        return res * env

    place(y, creak(1.0, 62) * 0.8, 0.6)
    place(y, creak(0.8, 55) * 0.6, 2.6)
    tt = 1.9
    while tt < 2.25:
        place(y, tick(r, r.uniform(2500, 4500), 0.03) * r.uniform(0.05, 0.15), tt)
        tt += r.exponential(0.04)
    save_ogg("amb_salao_guincho_loop", wrap_loop(reverb(y, 0.15, 1.0, 23), L), "amb", rms_db=-20)

    # lanterna (posicional): chama mansa
    r = rng_for(95)
    L, X = N(4.0), N(0.5)
    n = L + X
    fl = filt(r.standard_normal(n), "lp", 6)
    fl = 0.7 + 0.3 * fl / np.max(np.abs(fl))
    y = filt(r.standard_normal(n), "lp", 1200) * fl + filt(r.standard_normal(n), "bp", (2000, 5000)) * 0.05
    save_ogg("amb_salao_lanterna_loop", xfade_loop(y, L, X), "amb", rms_db=-28)

    # braseiro (posicional): fogo e estalos
    r = rng_for(96)
    L = N(6.0)
    n = L + N(0.6)
    fl = filt(r.standard_normal(n), "lp", 4)
    fl = 0.6 + 0.4 * fl / np.max(np.abs(fl))
    b = np.cumsum(r.standard_normal(n))
    b = filt(filt(b, "hp", 40), "lp", 800)
    y = b / np.std(b) * 0.3 * fl + filt(r.standard_normal(n), "bp", (200, 2000)) * 0.3 * fl
    tt = 0.0
    while tt < 6.0:
        pop = filt(r.standard_normal(N(0.006)), "bp", (1000, 6000)) * np.exp(-T(0.006) / 0.0012)
        place(y, pop * r.uniform(0.5, 3.0), tt)
        tt += r.exponential(1 / 7)
    y = xfade_loop(y, L, N(0.5))
    save_ogg("amb_salao_braseiro_loop", y, "amb", rms_db=-24)

    # vapor nos ralos: dois jatos
    for i, (seed, dur) in enumerate([(97, 1.6), (98, 2.2)], 1):
        r = rng_for(seed)
        t = T(dur)
        env = np.minimum(t / 0.04, 1) * np.exp(-t / (dur * 0.45))
        y = filt(filt(r.standard_normal(len(t)), "hp", 1500), "bp", (2000, 9000)) * env
        gur = filt(r.standard_normal(N(0.25)), "bp", (150, 500)) * (0.5 + 0.5 * np.sin(2 * np.pi * 30 * T(0.25)))
        place(y, gur * np.exp(-T(0.25) / 0.08) * 1.5, 0.0)
        y = fade(y, 0.001, dur * 0.35)
        save_wav(f"sfx_salao_vapor_ralo_{i:02d}", reverb(y, 0.15, 1.2, 24))

    # pêndulo no vão: um balanço (tocar a cada meia oscilação)
    r = rng_for(99)
    dur = 1.6
    t = T(dur)
    fc = 150 + 450 * np.sin(np.pi * t / dur) ** 2
    y = svf(r.standard_normal(len(t)), fc, q=2.0, mode="lp") * np.sin(np.pi * t / dur) ** 1.5
    cr = filt((np.mod(np.cumsum(np.full(N(0.25), 70.0)) / SR, 1) < 0.1).astype(float), "bp", (400, 1400))
    place(y, cr * np.sin(np.pi * T(0.25) / 0.25) * 0.4, 0.0)
    save_wav("sfx_salao_pendulo_balanco", reverb(y, 0.3, 2.0, 25))


# ---------------------------------------------------------------- elevador
def motor(dur, f0, f1, rng):
    t = T(dur)
    f = f0 + (f1 - f0) * np.clip(t / max(dur, 1e-3), 0, 1)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(ph * k) / k for k in range(1, 13))
    return filt(y, "lp", 1500)


def elevator():
    r = rng_for(101)
    y = np.zeros(N(1.7))
    place(y, bell(880, 0.6, r, decay=0.3, bright=0.6) * 0.5, 0.0)
    place(y, bell(1174.66, 0.6, r, decay=0.3, bright=0.6) * 0.5, 0.18)
    place(y, clank(220, 0.5, r, decay=0.12) * 0.7 + thud(0.5, 110, 45, 0.1), 0.35)
    m = motor(1.2, 30, 60, r)
    m *= np.linspace(0, 1, len(m)) ** 1.5
    place(y, fade(m, 0.01, 0.15) * 0.25, 0.45)
    save_wav("sfx_elevador_ligar", reverb(y, 0.2, 1.5, 31))

    # subida: motor, vento no poço, trilhos, corrente (estéreo, 4 s)
    L = N(4.0)
    n = L + N(2.5)
    t = np.arange(n) / SR
    y = np.zeros((n, 2))
    f = 60 * (1 + 0.01 * np.sin(2 * np.pi * 0.5 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    hum = filt(sum(np.sin(ph * k) / k for k in range(1, 10)), "lp", 1200)
    y += hum[:, None] * 0.25
    for c in range(2):
        w = filt(r.standard_normal(n), "lp", 700) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.25 * t + c * 2))
        y[:, c] += w * 0.5
    for k in range(8):
        for d, p in [(0.0, -0.3), (0.06, 0.3)]:
            place_st(y, tick(r, 900, 0.08, body=300) * 0.6 + thud(0.08, 160, 80, 0.02) * 0.4, k * 0.5 + d, 1.0, p)
    tt = 0.0
    while tt < 4.0:
        place_st(y, tick(r, r.uniform(2500, 5000), 0.02), tt, r.uniform(0.03, 0.08), r.uniform(-0.7, 0.7))
        tt += r.exponential(1 / 25)
    y = reverb(y, 0.3, 1.8, 32)
    y = wrap_loop(y, L)
    save_ogg("amb_elevador_subida_loop", y, "amb", rms_db=-18)

    r = rng_for(102)
    y = np.zeros(N(2.0))
    tt = T(0.5)
    sq = np.sin(2 * np.pi * np.cumsum(1450 + 40 * r.standard_normal(len(tt)).cumsum() / 200) / SR)
    place(y, fade(sq * np.sin(np.pi * tt / 0.5) * 0.2, 0.01, 0.05), 0.0)
    m = motor(0.5, 60, 25, r) * np.linspace(1, 0, N(0.5))
    place(y, m * 0.25, 0.0)
    place(y, thud(0.6, 90, 35, 0.2) * 1.0 + clank(160, 0.6, r, decay=0.15) * 0.5, 0.5)
    place(y, tick(r, 1100, 0.08, body=350) * 0.6, 0.65)
    place(y, bell(1174.66, 0.8, r, decay=0.35, bright=0.6) * 0.45, 0.8)
    save_wav("sfx_elevador_chegada", reverb(y, 0.25, 1.6, 33))


# ---------------------------------------------------------------- interface
def ui():
    r = rng_for(111)
    y = np.zeros(N(0.7))
    for k in range(3):
        place(y, whoosh(r, 0.09, 1500, 5000, q=0.8, peak=0.3), 0.08 * k, 0.6)
    for k in range(5):
        place(y, modal(0.2, [(r.uniform(4000, 7000), 0.08, 0.06)], r), 0.2 + 0.06 * k)
    save_wav("sfx_ui_cartas_aparecem", reverb(y, 0.12, 0.9, 41))

    r = rng_for(112)
    save_wav("sfx_ui_carta_foco", tick(r, 3600, 0.05) * 0.6)

    r = rng_for(113)
    y = np.zeros(N(1.0))
    place(y, tick(r, 1800, 0.06, body=600) * 0.6, 0.0)
    place(y, bell(587.33, 0.9, r, decay=0.35, bright=0.6) * 0.7, 0.01)
    save_wav("sfx_ui_carta_escolher", reverb(y, 0.15, 1.0, 42))

    # camada de naipe: toca junto com sfx_ui_carta_escolher
    r = rng_for(121)  # Pressa: tique acelerando e subindo
    y = np.zeros(N(0.7))
    t, iv, f = 0.0, 0.06, 1800
    for _ in range(10):
        place(y, tick(r, f, 0.04) * 0.5, t)
        t += iv
        iv *= 0.85
        f *= 1.09
    place(y, whoosh(r, 0.35, 800, 5000, q=1.2, peak=0.85) * 0.4, 0.0)
    place(y, bell(1174.66, 0.4, r, decay=0.15, bright=0.8) * 0.4, t)
    save_wav("sfx_ui_carta_naipe_pressa", reverb(y, 0.12, 0.9, 43))

    r = rng_for(122)  # Pausa: o tique para e fica um brilho suspenso
    y = np.zeros(N(1.3))
    for k, tt in enumerate([0.0, 0.14, 0.32]):
        place(y, tick(r, 2600, 0.05) * (0.5 - 0.1 * k), tt)
    tt = T(0.8)
    env = np.minimum(tt / 0.05, 1) * np.where(tt > 0.7, (0.8 - tt) / 0.1, 1)
    sh = sum(np.sin(2 * np.pi * f * tt) for f in (2637, 3520, 4186)) * env * (0.8 + 0.2 * np.sin(2 * np.pi * 5 * tt))
    place(y, sh * 0.08, 0.45)
    place(y, bell(880, 0.6, r, decay=0.25, bright=0.4) * 0.3, 0.45)
    save_wav("sfx_ui_carta_naipe_pausa", reverb(y, 0.2, 1.4, 44))

    r = rng_for(123)  # Eco: o mesmo toque volta, mais baixo e mais escuro
    base = bell(587.33, 0.5, r, decay=0.18, bright=0.7)
    y = np.zeros(N(1.3))
    for k in range(4):
        b = base if k == 0 else filt(base, "lp", 4000 / (k + 0.5))
        place(y, b * 0.6 ** k, 0.18 * k)
    save_wav("sfx_ui_carta_naipe_eco", reverb(y, 0.15, 1.0, 45))

    r = rng_for(124)  # Ferrugem: toque desafinado com chiado áspero
    y = bell(587.33, 1.0, r, decay=0.3, bright=0.5) * 0.4 + bell(601, 1.0, r, decay=0.3, bright=0.5) * 0.4
    tt = 0.02
    while tt < 0.6:
        pop = filt(r.standard_normal(N(0.004)), "bp", (1000, 4000))
        place(y, pop * r.uniform(0.2, 0.8) * (1 - tt / 0.6), tt)
        tt += r.exponential(1 / 60)
    t = T(0.6)
    rasp = filt((np.mod(np.cumsum(np.full(len(t), 45.0)) / SR, 1) < 0.15).astype(float), "bp", (250, 900))
    place(y, rasp * np.sin(np.pi * t / 0.6) * 0.5, 0.05)
    save_wav("sfx_ui_carta_naipe_ferrugem", reverb(y, 0.12, 0.9, 46))

    r = rng_for(131)  # nova onda: duas badaladas em Lá
    y = np.zeros(N(2.2))
    for tt in (0.0, 0.45):
        place(y, bell(220, 1.6, r, decay=0.6, bright=0.8) * 0.6, tt)
        place(y, thud(0.4, 100, 45, 0.08) * 0.4, tt)
    save_wav("sfx_ui_onda", reverb(y, 0.25, 1.8, 47))

    r = rng_for(132)  # sala vencida: arpejo de sinos em Ré menor que termina em Ré maior
    y = np.zeros(N(3.5))
    for k, m in enumerate([69, 74, 77, 81]):
        place(y, bell(440 * 2 ** ((m - 69) / 12), 1.0, r, decay=0.35, bright=0.6) * 0.45, 0.2 * k)
    for m in (74, 78, 81, 86):
        place(y, bell(440 * 2 ** ((m - 69) / 12), 2.4, r, decay=0.9, bright=0.5) * 0.3, 0.95)
    place(y, bell(146.83, 2.4, r, decay=1.0, bright=0.5) * 0.5, 0.95)
    save_wav("sfx_ui_vitoria", reverb(y, 0.25, 1.8, 48))


# ---------------------------------------------------------------- música
def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


_cache = {}


def pluck(m, dur=0.9, bright=1.0):
    key = ("pl", m, dur, bright)
    if key not in _cache:
        f = hz(m)
        t = T(dur)
        y = np.zeros_like(t)
        for k in range(1, 14):
            if f * k > 16000:
                break
            y += (1 / k) * (bright ** (k / 4)) * np.sin(2 * np.pi * f * k * t * (1 + 0.0004 * k * k)) * np.exp(-t / (0.5 / k ** 0.7))
        _cache[key] = fade(y, 0.001, 0.05)
    return _cache[key]


def saw_note(m, dur, cutoff=900, detune=(0.0,)):
    key = ("saw", m, dur, cutoff, detune)
    if key not in _cache:
        t = T(dur)
        y = np.zeros_like(t)
        for d in detune:
            f = hz(m) * 2 ** (d / 1200)
            for k in range(1, 40):
                if f * k > 8000:
                    break
                y += np.sin(2 * np.pi * f * k * t + k) / k
        _cache[key] = filt(y / len(detune), "lp", cutoff)
    return _cache[key]


def music():
    bpm = 120
    beat = 60 / bpm
    bars = 16
    L = N(bars * 4 * beat)  # 32 s
    tail = N(4.0)
    n = L + tail
    r = rng_for(201)
    base = np.zeros((n, 2))
    tens = np.zeros((n, 2))

    prog = [(38, [62, 65, 69]), (34, [58, 62, 65]), (31, [55, 58, 62]), (33, [57, 61, 64])]  # Rém Sib Solm Lá
    tick_hi = tick(r, 2900, 0.06, body=900)
    tock_lo = tick(r, 2100, 0.06, body=650)
    kick = thud(0.4, 120, 42, 0.12, click=0.3, rng=r)
    snare = filt(r.standard_normal(N(0.25)), "bp", (1000, 5000)) * np.exp(-T(0.25) / 0.06) * 0.7 + clank(520, 0.25, r, decay=0.06) * 0.5
    hat = tick(r, 5200, 0.03) * 0.5

    for bar in range(bars):
        root, chord = prog[(bar // 2) % 4]
        t0 = bar * 4 * beat
        # pad de cordas, 2 compassos
        if bar % 2 == 0:
            pad = sum(saw_note(m - 12, 8 * beat + 1.0, 1400, (-8.0, 0.0, 7.0)) for m in chord)
            env = np.minimum(T(8 * beat + 1.0) / 0.8, 1) * np.minimum((8 * beat + 1.0 - T(8 * beat + 1.0)) / 1.0, 1)
            place_st(base, pad * env * 0.10, t0, 1.0, -0.3)
            place_st(base, pad * env * 0.10, t0 + 0.012, 1.0, 0.3)
        for e in range(8):  # colcheias
            te = t0 + e * beat / 2
            # tique-taque: o pulso do relógio
            place_st(base, tick_hi if e % 2 == 0 else tock_lo, te, 0.22, -0.25 if e % 2 == 0 else 0.25)
            # baixo pulsando
            m = root + (12 if e == 7 else 0)
            acc = 1.0 if e % 2 == 0 else 0.7
            bn = saw_note(m, beat / 2 * 0.95, 700)
            place_st(base, fade(bn, 0.003, 0.03) * 0.30 * acc, te, 1.0, 0.0)
        # sino no começo de cada frase de 8 compassos
        if bar % 8 == 0:
            place_st(base, bell(hz(root + 12), 4.0, r, decay=1.5, bright=0.7) * 0.35, t0, 1.0, 0.0)

        # ---- camada de tensão
        for b4 in range(4):
            tb = t0 + b4 * beat
            if b4 in (0, 2):
                place_st(tens, kick, tb, 0.7, 0.0)
            else:
                place_st(tens, snare, tb, 0.35, 0.1)
            for s in range(4):
                place_st(tens, hat, tb + s * beat / 4, 0.10 if s % 2 else 0.05, 0.4)
        arp = [chord[0], chord[1], chord[2], chord[0] + 12, chord[2], chord[1]] * 3
        for s in range(16):
            mm = arp[s] + (12 if bar >= 8 and s % 4 == 3 else 0)
            place_st(tens, pluck(mm, 0.6, 0.9), t0 + s * beat / 4, 0.07, -0.5 + (s % 4) * 0.33)
    melody = [[69, None, 74, 77], [76, 74, None, 69], [70, None, 74, 77], [79, 77, 74, None],
              [67, 70, 74, 79], [77, None, 74, 70], [69, 73, 76, 81], [79, None, 76, 73]]
    for i, bar_notes in enumerate(melody):
        for b4, m in enumerate(bar_notes):
            if m is not None:
                place_st(tens, pluck(m, 1.2, 1.0), (8 + i) * 4 * beat + b4 * beat, 0.16, 0.15)

    base = reverb(base, 0.22, 1.8, 61)
    tens = reverb(tens, 0.22, 1.8, 62)
    base = wrap_loop(base, L)
    tens = wrap_loop(tens, L)
    full = base + tens
    g = 10 ** (-16 / 20) / np.sqrt(np.mean(full.mean(1) ** 2))
    save_ogg("mus_luta_salao_base_loop", base, "music", gain=g)
    save_ogg("mus_luta_salao_tensao_loop", tens, "music", gain=g)
    save_ogg("mus_luta_salao_completa_loop", full, "music", gain=g)

    # ---- subida: 8 s (4 compassos), glissando de Shepard subindo sem fim + arpejo que sobe
    Ls = N(8.0)
    ns = Ls + N(4.0)
    t = np.arange(ns) / SR
    sub = np.zeros((ns, 2))
    P = 8.0
    for k in range(7):
        pos = (k + t / P) % 7  # oitava 0..7
        f = 36.71 * 2 ** pos  # a partir de Ré1
        ph = 2 * np.pi * np.cumsum(f) / SR
        g_ = np.exp(-0.5 * ((pos - 3.5) / 1.1) ** 2)
        sub += (np.sin(ph) * g_)[:, None] * 0.12
    drone = saw_note(38, 12.0, 500)[:ns]
    sub[: len(drone)] += drone[:, None] * 0.12
    steps = [[62, 65, 69, 74], [64, 67, 70, 76], [65, 69, 72, 77], [69, 73, 76, 81]]
    for bar in range(4):
        t0 = bar * 2.0
        for s in range(16):
            m = steps[bar][s % 4] + (12 if s >= 8 else 0)
            place_st(sub, pluck(m, 0.5, 0.9), t0 + s * 0.125, 0.09, -0.4 + (s % 4) * 0.27)
        for e in range(4):
            place_st(sub, tick_hi if e % 2 == 0 else tock_lo, t0 + e * 0.5, 0.2, 0.0)
            place_st(sub, kick, t0 + e * 0.5, 0.35 if e % 2 == 0 else 0.2, 0.0)
    sub = reverb(sub, 0.25, 2.0, 63)
    save_ogg("mus_subida_loop", wrap_loop(sub, Ls), "music", rms_db=-17)


def main():
    for d in ("sfx", "amb", "music"):
        os.makedirs(os.path.join(OUT, d), exist_ok=True)
    which = sys.argv[1:] or ["hero", "enemies", "ambience", "elevator", "ui", "music"]
    for w in which:
        globals()[w]()
    rep = os.environ.get("AUDIO_REPORT", os.path.join(os.path.dirname(os.path.abspath(__file__)), "relatorio_lote1.json"))
    old = []
    if os.path.exists(rep) and sys.argv[1:]:
        old = [e for e in json.load(open(rep, encoding="utf-8")) if e["arquivo"] not in {x["arquivo"] for x in REPORT}]
    with open(rep, "w", encoding="utf-8") as fh:
        json.dump(sorted(old + REPORT, key=lambda e: e["arquivo"]), fh, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
