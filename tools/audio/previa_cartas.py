"""Arquivo de escuta dos 12 sons de carta/oferta ligados em 02/12/2026, com os volumes do manifesto, e as medidas de
volume contra os golpes do herói. Só grava arquivos; não abre programa nem toca nada.

Uso (raiz do projeto): python tools/audio/previa_cartas.py [pasta em production/qa/evidence/sons-cartas/rodada-1]
Saída: sons_das_cartas_escuta.wav (+ .ogg), cartas_sobre_golpe.wav, medidas_cartas.json, LEIA_ME.md (parte automática).

Nível de cada som = volume do manifesto como o jogo usa em amostra: sample_volume_db + volume do barramento
(SFX 0, UI -4) + Master (-3). Um único ganho comum no arquivo inteiro leva o som mais forte da lista a -3 dBFS de pico
(para ouvir sem estourar); a diferença entre os sons é a do jogo.
"""
import json
import os
import sys

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import previa_mixagem as P  # noqa: E402

SR, ROOT, dbg = P.SR, P.ROOT, P.dbg
EVID = os.path.join(ROOT, "production", "qa", "evidence", "sons-cartas", sys.argv[1] if len(sys.argv) > 1 else "rodada-1")
M = json.load(open(os.path.join(ROOT, "assets", "data", "audio_events.json"), encoding="utf-8"))

TELA = ["ui_card_na_hora", "ui_card_sobe_nivel", "ui_card_troca", "ui_vaga_acende"]
CARTA = ["card_mao_ligeira_fio", "card_passo_duplo_segundo", "card_passo_duplo_carga", "card_badalada_dupla_eco",
         "card_lamina_corroida_pulso", "card_lamina_corroida_pega", "card_badalada_muda_para", "card_badalada_muda_solta"]
GOLPE = [("hero_attack_light", i) for i in range(3)]      # o golpe do herói: o corte + o acerto no inimigo
SILENCIO = 0.8


def ganho_db(nome):
    e = M["events"][nome]
    return e.get("sample_volume_db", e["volume_db"]) + M["buses"][e["bus"]]["volume_db"] + M["buses"]["Master"]["volume_db"]


def som(nome, idx):
    e = M["events"][nome]
    return P.load(e["files"][idx % len(e["files"])]) * dbg(ganho_db(nome))


def pico(y):
    return 20 * np.log10(max(np.abs(y).max(), 1e-9))


def m100(y):
    """Volume mais alto em janela de 100 ms (RMS dos dois canais, dBFS), passo de 10 ms. Não é LUFS."""
    m = y.mean(axis=1) if y.ndim == 2 else y
    n, h = int(0.1 * SR), int(0.01 * SR)
    if len(m) < n:
        m = np.pad(m, (0, n - len(m)))
    c = np.concatenate([[0], np.cumsum(m ** 2)])
    r = (c[n::h] - c[:len(c) - n:h][: len(c[n::h])]) / n
    return 10 * np.log10(max(r.max(), 1e-12))


def golpe(i):
    """Um golpe do herói: o corte (hero_attack_light) e, 70 ms depois, o acerto (hero_hit_enemy)."""
    a = som("hero_attack_light", i)
    h = som("hero_hit_enemy", i)
    y = np.zeros((max(len(a), int(0.07 * SR) + len(h)), 2))
    y[: len(a)] += a
    y[int(0.07 * SR): int(0.07 * SR) + len(h)] += h
    return y


def main():
    os.makedirs(EVID, exist_ok=True)
    ordem = TELA + CARTA
    pecas, t, linhas, medidas = [], 0.0, [], {}
    for nome in ordem:
        for rep in (0, 1):
            y = som(nome, rep)
            linhas.append((nome, rep + 1, t, len(y) / SR, M["events"][nome]["files"][rep % len(M["events"][nome]["files"])]))
            pecas += [y, np.zeros((int(SILENCIO * SR), 2))]
            t += len(y) / SR + SILENCIO
        medidas[nome] = {"ganho_db": ganho_db(nome), "arquivos": []}
        for k, f in enumerate(M["events"][nome]["files"]):
            y = som(nome, k)
            medidas[nome]["arquivos"].append({"arquivo": f.replace("res://", ""), "pico_dbfs": round(pico(y), 1),
                                              "m100_dbfs": round(m100(y), 1), "duracao_s": round(len(y) / SR, 2)})
    todo = np.concatenate(pecas)
    gc = -3.0 - pico(todo)
    out = todo * dbg(gc)
    wavfile.write(os.path.join(EVID, "sons_das_cartas_escuta.wav"), SR, (out * 32767).astype(np.int16))
    P.enc(out * 0.89 / max(np.abs(out).max(), 1e-9) * dbg(-0.0), os.path.join(EVID, "sons_das_cartas_escuta.ogg"))

    # referência: o golpe do herói (corte + acerto) e o golpe com cada som de carta de ação em cima
    ref = [golpe(i) for i in range(3)]
    medidas["_golpe_do_heroi"] = [{"m100_dbfs": round(m100(g), 1), "pico_dbfs": round(pico(g), 1)} for g in ref]
    for outro in ("hero_special", "hero_dodge", "hero_hurt"):
        y = som(outro, 0)
        medidas["_" + outro] = {"m100_dbfs": round(m100(y), 1), "pico_dbfs": round(pico(y), 1)}
    g_ref = max(m100(g) for g in ref)
    # o som base que cada carta acompanha: golpe (corte + acerto), esquiva ou Badalada
    BASE = {"card_passo_duplo_segundo": "hero_dodge", "card_passo_duplo_carga": "hero_dodge",
            "card_badalada_dupla_eco": "hero_special", "card_badalada_muda_para": "hero_special",
            "card_badalada_muda_solta": "hero_special"}
    pecas, linhas2 = [], []
    t2 = 0.0
    for nome in CARTA:
        base_ev = BASE.get(nome, "golpe")
        g = golpe(0) if base_ev == "golpe" else som(base_ev, 0)
        ref_m = g_ref if base_ev == "golpe" else m100(g)
        c = som(nome, 0)
        if nome == "card_badalada_dupla_eco":      # o eco cai 0,8 s depois da Badalada: compara com o que ainda soa nessa hora
            ref_m = m100(g[int(0.8 * SR): int(1.4 * SR)])
            c = np.concatenate([np.zeros((int(0.8 * SR), 2)), c])
        n = max(len(g), len(c))
        y = np.zeros((n, 2))
        y[: len(g)] += g
        y[: len(c)] += c
        pecas += [g, np.zeros((int(0.5 * SR), 2)), y, np.zeros((int(SILENCIO * SR), 2))]
        linhas2.append((nome, t2, t2 + (len(g) / SR + 0.5), base_ev))
        t2 += (len(g) + len(y)) / SR + 0.5 + SILENCIO
        medidas[nome]["som_base"] = base_ev
        medidas[nome]["base_m100_dbfs"] = round(ref_m, 1)
        medidas[nome]["delta_m100_vs_base_db"] = [round(a["m100_dbfs"] - ref_m, 1) for a in medidas[nome]["arquivos"]]
        medidas[nome]["janela_base"] = "0,8 a 1,4 s da Badalada" if nome == "card_badalada_dupla_eco" else "o golpe todo"
    todo2 = np.concatenate(pecas)
    wavfile.write(os.path.join(EVID, "cartas_sobre_golpe.wav"), SR, (todo2 * dbg(-3.0 - pico(todo2)) * 32767).astype(np.int16))
    json.dump({"ganho_comum_arquivo_db": round(gc, 1), "referencia_golpe_m100_dbfs": round(g_ref, 1), "eventos": medidas},
              open(os.path.join(EVID, "medidas_cartas.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    with open(os.path.join(EVID, "_ordem.txt"), "w", encoding="utf-8") as fh:
        fh.write("sons_das_cartas_escuta (%.1f s)\n" % (t,))
        for nome, rep, ini, dur, f in linhas:
            fh.write("%s|%d|%.1f|%.2f|%s\n" % (nome, rep, ini, dur, os.path.basename(f)))
        fh.write("cartas_sobre_golpe (%.1f s)\n" % (t2,))
        for nome, a, b, base_ev in linhas2:
            fh.write("%s|%.1f|%.1f\n" % (nome, a, b))
    print("ok: %.1f s e %.1f s; ganho comum %.1f dB; golpe m100 %.1f dBFS" % (t, t2, gc, g_ref))


if __name__ == "__main__":
    main()
