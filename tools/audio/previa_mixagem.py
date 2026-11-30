"""Monta, fora do jogo, uma vitrine de todos os sons e uma prévia de 22 s de luta misturada
com os volumes de assets/data/audio_events.json (barramentos, volume_db e um abaixamento simples).
Serve para ouvir a mistura antes de o som estar ligado no jogo. Não toca nada: só grava arquivos.

Uso (na raiz do projeto): python tools/audio/previa_mixagem.py [pasta-em-production/qa/evidence]
Saída: production/qa/evidence/audio-lote1/{vitrine_todos_os_sons.ogg, vitrine_ordem.txt, previa_luta_mixagem.ogg}
"""
import json
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import maximum_filter1d, uniform_filter1d

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EVID = os.path.join(ROOT, "production", "qa", "evidence", sys.argv[1] if len(sys.argv) > 1 else "audio-lote1")


def load(p):
    p = os.path.join(ROOT, p.replace("res://", ""))
    if p.endswith(".ogg"):
        td = tempfile.mkdtemp()
        o = os.path.join(td, "x.wav")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", p, o], check=True)
        p = o
    _, y = wavfile.read(p)
    y = y.astype(float) / 32768
    return y if y.ndim == 2 else np.stack([y, y], 1)


def dbg(d):
    return 10 ** (d / 20)


def enc(y, path):
    td = tempfile.mkdtemp()
    o = os.path.join(td, "x.wav")
    y = y / max(1, np.abs(y).max() / 0.89)
    wavfile.write(o, SR, (y * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", o, "-c:a", "libvorbis", "-q:a", "5", path], check=True)


def loop_to(y, n):
    return np.concatenate([y] * int(np.ceil(n / len(y))))[:n]


def main():
    os.makedirs(EVID, exist_ok=True)
    M = json.load(open(os.path.join(ROOT, "assets", "data", "audio_events.json"), encoding="utf-8"))

    files = sorted(f"assets/audio/{d}/{x}" for d in ("sfx", "amb", "music")
                   for x in os.listdir(os.path.join(ROOT, "assets", "audio", d)) if x.endswith((".wav", ".ogg")))
    parts = []
    for f in files:
        y = load(f)
        if "/music/" in f or "/amb/" in f:
            y = y[: SR * 8] if len(y) > SR * 8 else loop_to(y, SR * 4)
            y[-SR // 4:] *= np.linspace(1, 0, SR // 4)[:, None]
        parts += [y * 0.9, np.zeros((int(SR * 0.4), 2))]
    enc(np.concatenate(parts), os.path.join(EVID, "vitrine_todos_os_sons.ogg"))
    with open(os.path.join(EVID, "vitrine_ordem.txt"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(files) + "\n")

    L = int(22 * SR)
    bus = {k: dbg(v["volume_db"]) for k, v in M["buses"].items()}
    bufs = {k: np.zeros((L, 2)) for k in ("SFX", "Music", "Ambience", "Warnings", "UI")}

    def put(b, y, t, g):
        i = int(t * SR)
        j = min(L, i + len(y))
        bufs[b][i:j] += y[: j - i] * g

    def ev(name, t, idx=0):
        e = M["events"][name]
        put(e["bus"], load(e["files"][idx % len(e["files"])]), t, dbg(e["volume_db"]))

    put("Ambience", loop_to(load(M["events"]["amb_room_base"]["files"][0]), L), 0, dbg(M["events"]["amb_room_base"]["volume_db"]))
    clock = loop_to(load(M["events"]["amb_clock_tick"]["files"][0]), L)
    clock[int(1.5 * SR):] = 0  # a música entra e o relógio do ambiente se cala
    put("Ambience", clock, 0, dbg(M["events"]["amb_clock_tick"]["volume_db"]))
    put("Ambience", loop_to(load(M["events"]["amb_gear"]["files"][0]), L), 0, dbg(M["events"]["amb_gear"]["volume_db"] - 10))
    base = load(M["music"]["fight"]["layers"]["base"])
    tens = load(M["music"]["fight"]["layers"]["tension"])
    t = np.arange(L) / SR
    end = np.clip(1 - (t - 17.0) / 1.5, 0, 1)
    bufs["Music"] += base[:L] * (np.clip(t / 1.5, 0, 1) * end)[:, None] + tens[:L] * (np.clip((t - 4.0) / 2.0, 0, 1) * end)[:, None]

    timeline = [
        ("enemy_cordacurta_telegraph", 2.0), ("hero_dodge", 2.45), ("enemy_cordacurta_strike", 2.6),
        ("hero_attack_light", 3.0, 0), ("hero_hit_enemy", 3.07, 0), ("hero_attack_light", 3.32, 1), ("hero_hit_enemy", 3.39, 1),
        ("hero_attack_heavy", 3.66), ("hero_hit_enemy_heavy", 3.8), ("enemy_cordacurta_death", 3.85),
        ("ui_wave", 5.0), ("enemy_spawn_warning", 5.2), ("enemy_spawn_warning", 5.35),
        ("enemy_atirador_telegraph", 7.0), ("enemy_cordacurta_telegraph", 7.3), ("hero_special", 7.5),
        ("hero_hit_enemy_heavy", 7.62), ("enemy_telegraph_cancelled", 7.65), ("enemy_atirador_shot", 7.8), ("hero_hurt", 8.25),
        ("hero_attack_light", 9.5, 2), ("hero_hit_enemy", 9.57, 2), ("hero_attack_light", 9.82, 0), ("hero_hit_enemy", 9.89, 1),
        ("hero_attack_heavy", 10.16), ("hero_hit_enemy_heavy", 10.3), ("enemy_atirador_death", 10.32),
        ("amb_steam_vent", 11.0), ("hero_special_ready", 11.5),
        ("enemy_atirador_telegraph", 12.5), ("hero_dodge", 13.1), ("enemy_atirador_shot", 13.3),
        ("hero_attack_light", 14.0, 1), ("hero_hit_enemy", 14.07, 0), ("hero_attack_light", 14.32, 2), ("hero_hit_enemy", 14.39, 2),
        ("hero_attack_heavy", 14.66), ("hero_hit_enemy_heavy", 14.8), ("enemy_atirador_death", 14.82),
        ("ui_room_cleared", 17.2),
    ]
    for it in timeline:
        ev(*it)

    # abaixamento aproximado de Music e Ambience pelo SFX (até 4 dB)
    e = np.abs(bufs["SFX"] + bufs["Warnings"]).max(1)  # Warnings vai pelo SFX, então também abaixa a música
    k = int(0.25 * SR)
    d = uniform_filter1d(maximum_filter1d(e, k), k // 4)
    duck = dbg(-4 * np.clip(d / 0.3, 0, 1))[:, None]
    mix = (bufs["SFX"] * bus["SFX"] + bufs["Warnings"] * bus["Warnings"] + bufs["UI"] * bus["UI"]
           + (bufs["Music"] * bus["Music"] + bufs["Ambience"] * bus["Ambience"]) * duck)
    enc(mix, os.path.join(EVID, "previa_luta_mixagem.ogg"))
    print("ok: vitrine", round(len(np.concatenate(parts)) / SR, 1), "s; prévia 22 s")


if __name__ == "__main__":
    main()
