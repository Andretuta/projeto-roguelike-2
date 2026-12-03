"""Troca a folga dos efeitos em amostra no manifesto (assets/data/audio_events.json), sem tocar no resto.

  python tools/audio/folga_amostra.py artefato   # +3 dB do analisador era artefato: SFX e UI -3, Warnings 0 (estado de 01/12/2026)
  python tools/audio/folga_amostra.py real       # +3 dB eram reais (mono): SFX e UI -6, Warnings -3
  python tools/audio/folga_amostra.py            # só mostra o estado atual

Muda headroom_db e recalcula sample_volume_db de cada evento 'sample' (= volume_db + folga; o termo do
barramento é 0). Depois rode tests/smoke/audio_check.gd.
"""
import json
import re
import sys

P = "assets/data/audio_events.json"
MODOS = {
    "artefato": {"SFX": -3.0, "Warnings": 0.0, "UI": -3.0},
    "real": {"SFX": -6.0, "Warnings": -3.0, "UI": -6.0},
}


def main():
    s = open(P, "rb").read().decode("utf-8")
    crlf = "\r\n" in s
    s = s.replace("\r\n", "\n")
    d = json.loads(s)
    atual = {k: v for k, v in d["web_audio"]["headroom_db"].items() if not k.startswith("_")}
    if len(sys.argv) < 2:
        print("folga atual:", atual, "->", [m for m, v in MODOS.items() if v == atual] or ["outro"])
        return
    novo = MODOS[sys.argv[1]]
    for name, e in d["events"].items():
        if e.get("playback") != "sample":
            continue
        i = s.index('\n    "%s": {' % name)
        m = re.compile(r'"sample_volume_db": (-?[0-9.]+),').search(s, i)
        s = s[:m.start()] + '"sample_volume_db": %.1f,' % (e["volume_db"] + novo[e["bus"]]) + s[m.end():]
    for bus, v in novo.items():
        s, n = re.subn(r'("headroom_db": \{.*?"%s": )-?[0-9.]+' % bus, lambda m: m.group(1) + "%.1f" % v, s, count=1, flags=re.S)
        assert n == 1, bus
    json.loads(s)
    if crlf:
        s = s.replace("\n", "\r\n")
    open(P, "wb").write(s.encode("utf-8"))
    print("folga posta em", sys.argv[1], novo, "- rode o audio_check")


main()
