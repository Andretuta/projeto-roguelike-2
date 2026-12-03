"""FORA DO JOGO desde 01/12/2026 (decisão do chefe: termos de uso comercial da ElevenLabs). Não rode para a versão do jam:
ele sobrescreve os laços CC0 do lote 1b. Guardado só como registro.

Troca os dois laços da engrenagem e do elevador pelos gerados na ElevenLabs (Sound Effects v3).
Escolhidos: engrenagem_laco_b e elevador_laco_a (motivo em production/CREDITOS.md).

O que faz, só nestes dois arquivos (mesmos nomes do lote 1b, para o manifesto não mudar de evento):
  1. guarda a versão de catraca/caldeira do lote 1b em assets/audio/antigo/amb_lote1b/;
  2. copia as 4 tentativas originais (mp3) para tools/audio/fontes/elevenlabs/;
  3. achata o volume com um compressor lento que dá a volta no laço (a emenda não muda), tira o grave
     abaixo de 30 Hz, normaliza o nível e limita o pico a -1 dBFS;
  4. grava OGG Vorbis (q5), 44,1 kHz, 3,000 s. A engrenagem sai em mono (toca posicional); o elevador em estéreo.
Não toca nada mais. Uso (na raiz do projeto): python tools/audio/montar_elevenlabs.py
Depois: Godot --headless --path . --import
"""
import json
import os
import shutil
import subprocess
import tempfile

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EVID = os.path.join(ROOT, "production", "qa", "evidence", "audio-elevenlabs")
FONTE = os.path.join(ROOT, "tools", "audio", "fontes", "elevenlabs")
AMB = os.path.join(ROOT, "assets", "audio", "amb")
ANTIGO = os.path.join(ROOT, "assets", "audio", "antigo", "amb_lote1b")

# (origem escolhida, destino, mono, quanto achatar (0..1), RMS alvo em dBFS)
ITENS = [
    ("engrenagem_laco_b", "amb_salao_engrenagem_loop", True, 0.25, -20.5),
    ("elevador_laco_a", "amb_elevador_subida_loop", False, 0.65, -18.0),
]


def ler(mp3):
    with tempfile.TemporaryDirectory() as td:
        w = os.path.join(td, "x.wav")
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", mp3, "-ar", str(SR), w], check=True)
        _, y = wavfile.read(w)
    y = y.astype(float) / 32768
    return y if y.ndim == 2 else np.stack([y, y], 1)


def achatar(y, k, win=0.12, ganho_max_db=12.0):
    """Compressor lento circular: o ganho em volta do fim e do começo é contínuo, então a emenda do laço fica."""
    m = np.sqrt(uniform_filter1d(y.mean(1) ** 2, int(win * SR), mode="wrap"))
    ref = np.sqrt(np.mean(y.mean(1) ** 2))
    g = np.clip((ref / np.maximum(m, 1e-5)) ** k, 10 ** (-6 / 20), 10 ** (ganho_max_db / 20))
    g = uniform_filter1d(g, int(0.03 * SR), mode="wrap")
    return y * g[:, None]


def limitar(y, teto=0.8):
    """Limitador de antecipação (2 ms) que também dá a volta no laço; devolve o sinal e a maior redução em dB."""
    pico = np.abs(y).max(1)
    g = np.minimum(1.0, teto / np.maximum(pico, 1e-9))
    j = int(0.002 * SR)
    g = uniform_filter1d(minimum_filter1d(g, 2 * j + 1, mode="wrap"), 2 * j + 1, mode="wrap")
    out = y * g[:, None]
    # a suavização pode deixar passar uns picos mínimos: corte de segurança
    return np.clip(out, -teto, teto), -20 * np.log10(g.min())


def main():
    os.makedirs(FONTE, exist_ok=True)
    os.makedirs(ANTIGO, exist_ok=True)
    for n in ("engrenagem_laco_a", "engrenagem_laco_b", "elevador_laco_a", "elevador_laco_b"):
        shutil.copy2(os.path.join(EVID, n + ".mp3"), os.path.join(FONTE, n + ".mp3"))
    open(os.path.join(FONTE, ".gdignore"), "a").close()
    rel = {}
    for src, dst, mono, k, rms_db in ITENS:
        alvo = os.path.join(AMB, dst + ".ogg")
        guardado = os.path.join(ANTIGO, dst + ".ogg")
        if not os.path.exists(guardado):
            shutil.copy2(alvo, guardado)  # a versão de catraca/caldeira, só na primeira vez
        y = ler(os.path.join(FONTE, src + ".mp3"))
        n0 = len(y)
        sos = butter(2, 30, "high", fs=SR, output="sos")
        # o filtro tem transiente no começo: filtra 2 voltas e fica com a segunda, para a emenda continuar
        y2 = np.concatenate([y, y])
        y = np.stack([sosfilt(sos, y2[:, c]) for c in (0, 1)], 1)[n0:]
        if mono:
            y = np.repeat(y.mean(1, keepdims=True), 2, 1)
        y = achatar(y, k)
        y *= 10 ** (rms_db / 20) / np.sqrt(np.mean(y.mean(1) ** 2))
        antes = np.abs(y).max()
        y, reducao = limitar(y)
        saida = y[:, :1] if mono else y
        with tempfile.TemporaryDirectory() as td:
            w = os.path.join(td, "x.wav")
            wavfile.write(w, SR, (saida * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", w, "-c:a", "libvorbis",
                            "-q:a", "5", alvo], check=True)
        rel[dst] = {"origem": src + ".mp3", "mono": mono, "achatar_k": k, "rms_alvo_dbfs": rms_db,
                    "pico_antes_do_limitador_dbfs": round(20 * np.log10(antes), 1),
                    "maior_reducao_do_limitador_db": round(float(reducao), 1)}
        print("ok", dst, "pico antes", rel[dst]["pico_antes_do_limitador_dbfs"], "dBFS; maior redução", rel[dst]["maior_reducao_do_limitador_db"], "dB")
    with open(os.path.join(ROOT, "tools", "audio", "relatorio_elevenlabs.json"), "w", encoding="utf-8") as fh:
        json.dump(rel, fh, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
