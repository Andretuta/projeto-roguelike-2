"""Prévia dos sons novos da versão do jam, com os volumes e barramentos de assets/data/audio_events.json:
uma sequência encenada (título, Tique, Hora Parada, Vigia golpe a golpe, queda, sino do final, morte) e a vitrine
de cada arquivo novo, um depois do outro. Só grava arquivos; não toca nada.
Uso (raiz do projeto): python tools/audio/previa_jam.py [pasta-nova-em-production/qa/evidence]
Saída: production/qa/evidence/<pasta>/{previa_jam.ogg, vitrine_jam.ogg, vitrine_jam_ordem.txt}
"""
import json
import os
import sys

import numpy as np
from scipy.ndimage import maximum_filter1d, uniform_filter1d

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import previa_mixagem as P  # noqa: E402

SR, ROOT, dbg = P.SR, P.ROOT, P.dbg
EVID = os.path.join(ROOT, "production", "qa", "evidence", sys.argv[1] if len(sys.argv) > 1 else "audio-jam")
M = json.load(open(os.path.join(ROOT, "assets", "data", "audio_events.json"), encoding="utf-8"))

NOVOS = ["time_stop_", "enemy_tique_", "boss_vigia_", "ui_death_bell", "ui_day_counter", "ui_final_bell", "ui_click", "ui_start"]

# (evento, segundos, índice do arquivo)
LINHA = [
    ("ui_click", 0.3, 0), ("ui_start", 1.0, 0),
    ("enemy_tique_telegraph", 4.0, 0), ("enemy_tique_telegraph", 4.1, 0), ("enemy_tique_strike", 4.45, 0), ("enemy_tique_strike", 4.55, 0),
    ("hero_attack_light", 5.2, 0), ("hero_hit_enemy", 5.27, 0), ("enemy_tique_death", 5.3, 0), ("enemy_tique_death", 5.45, 1),
    ("time_stop_ready", 7.0, 0), ("time_stop_start", 8.0, 0),
    ("time_stop_mark", 9.0, 0), ("time_stop_mark", 9.35, 1), ("time_stop_mark", 9.7, 2), ("time_stop_mark", 10.05, 0),
    ("time_stop_estalo", 11.0, 0), ("time_stop_estalo_pulse", 11.0, 0), ("time_stop_estalo_pulse", 11.05, 0),
    ("time_stop_estalo_pulse", 11.1, 0), ("time_stop_estalo_pulse", 11.15, 0), ("time_stop_end", 12.6, 0),
    ("time_stop_denied", 14.0, 0),
    ("boss_vigia_entrance", 15.5, 0),
    ("boss_vigia_telegraph_sweep", 21.5, 0), ("boss_vigia_sweep", 22.5, 0),
    ("boss_vigia_telegraph_pendulum", 24.5, 0), ("boss_vigia_pendulum", 25.6, 0),
    ("boss_vigia_telegraph_bell", 28.5, 0), ("boss_vigia_bell", 29.7, 0), ("boss_vigia_ring", 29.8, 0),
    ("boss_vigia_phase2", 33.0, 0),
    ("boss_vigia_telegraph_stab", 36.0, 0), ("boss_vigia_telegraph_stab", 36.4, 0), ("boss_vigia_telegraph_stab", 36.8, 0),
    ("boss_vigia_stab", 36.9, 0), ("boss_vigia_stab", 37.3, 0), ("boss_vigia_stab", 37.7, 0),
    ("boss_vigia_fall", 40.0, 0), ("ui_final_bell", 42.5, 0),
    ("ui_death_bell", 51.0, 0), ("ui_day_counter", 54.5, 0),
]


def main():
    os.makedirs(EVID, exist_ok=True)
    L = int(58 * SR)
    b = {k: np.zeros((L, 2)) for k in ("SFX", "Music", "Ambience", "Warnings", "UI")}
    bus = {k: dbg(v["volume_db"]) for k, v in M["buses"].items()}

    def put(name, t, idx):
        e = M["events"][name]
        y = P.load(e["files"][idx % len(e["files"])]) * dbg(e["volume_db"])
        i = int(t * SR)
        j = min(L, i + len(y))
        b[e["bus"]][i:j] += y[: j - i]

    for it in LINHA:
        put(*it)
    e = np.abs(b["SFX"] + b["Warnings"]).max(1)
    k = int(0.25 * SR)
    duck = dbg(-4 * np.clip(uniform_filter1d(maximum_filter1d(e, k), k // 4) / 0.3, 0, 1))[:, None]
    mix = sum(b[n] * bus[n] for n in ("SFX", "Warnings", "UI"))
    # música de fundo só para dar a escala da mistura: a camada base da luta, que o jogo já usa
    base = P.loop_to(P.load(M["music"]["fight"]["layers"]["base"]), L)
    mix = mix + base * bus["Music"] * duck
    P.enc(mix, os.path.join(EVID, "previa_jam.ogg"))

    novos = sorted({f for n, e in M["events"].items() if any(n.startswith(p) for p in NOVOS) for f in e["files"]})
    parts = []
    for f in novos:
        y = P.load(f)
        parts += [y * 0.9, np.zeros((int(SR * 0.5), 2))]
    P.enc(np.concatenate(parts), os.path.join(EVID, "vitrine_jam.ogg"))
    with open(os.path.join(EVID, "vitrine_jam_ordem.txt"), "w", encoding="utf-8") as fh:
        fh.write("Cada som novo, um depois do outro, 0,5 s de silêncio entre eles, no volume do arquivo (sem a mistura):\n")
        fh.write("\n".join(f.replace("res://", "") for f in novos) + "\n")
        fh.write("\nprevia_jam.ogg: 58 s encenados com os volumes do manifesto e a música de luta por baixo. Roteiro:\n")
        for n, t, i in LINHA:
            fh.write("  %5.1f s  %s\n" % (t, n))
    print("ok: previa_jam 58 s;", len(novos), "arquivos na vitrine")


if __name__ == "__main__":
    main()
