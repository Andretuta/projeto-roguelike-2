"""Arquivos de escuta do polimento de 02/12/2026: (1) carta -> luz -> aura, menu e carregamento; (2) impacto, ANTES e
DEPOIS de cada som (antes = arquivos e volumes do manifesto anterior; depois = os atuais). Só grava arquivos.
Uso (raiz do projeto): python -I tools/audio/escuta_polimento.py
Saída: production/qa/evidence/polimento-som/rodada-1/*.ogg|wav, medidas_polimento.json
"""
import json
import os
import sys

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import previa_mixagem as P  # noqa: E402

SR, ROOT, dbg = P.SR, P.ROOT, P.dbg
E = os.path.join(ROOT, "production", "qa", "evidence", "polimento-som", "rodada-1")
os.makedirs(E, exist_ok=True)
NOVO = json.load(open(os.path.join(ROOT, "assets", "data", "audio_events.json"), encoding="utf-8"))
ANTES = json.load(open(os.path.join(ROOT, "assets", "data", "antigo", "audio_events_antes_do_polimento_2026-12-02.json"), encoding="utf-8"))


def ganho(M, ev):
    e = M["events"][ev]
    return e.get("sample_volume_db", e["volume_db"]) + M["buses"][e["bus"]]["volume_db"] + M["buses"]["Master"]["volume_db"]


def som(M, ev, k=0):
    e = M["events"][ev]
    return P.load(e["files"][k % len(e["files"])]) * dbg(ganho(M, ev))


def z(s):
    return np.zeros((int(s * SR), 2))


def junta(partes):
    """partes: lista de (início em s, som); soma tudo."""
    n = max(int(t * SR) + len(y) for t, y in partes)
    out = np.zeros((n, 2))
    for t, y in partes:
        i = int(t * SR)
        out[i:i + len(y)] += y
    return out


def m100(y):
    m = y.mean(1)
    w = int(0.1 * SR)
    c = np.concatenate([[0], np.cumsum(m ** 2)])
    return round(float(10 * np.log10(max(((c[w:] - c[:-w]) / w).max(), 1e-12))), 1)


def pico(y):
    return round(float(20 * np.log10(max(np.abs(y).max(), 1e-9))), 1)


def grava(nome, y, alvo=-3.0):
    g = alvo - pico(y)
    y = y * dbg(g)
    wavfile.write(os.path.join(E, nome + ".wav"), SR, (y * 32767).astype(np.int16))
    P.enc(y * 0.89 / max(np.abs(y).max(), 1e-9), os.path.join(E, nome + ".ogg"))
    return round(g, 1)


# (1) carta, menu, carregamento: a escolha da carta como o jogo deve tocar
cena = []
t = 0.0
rot = []
for k in range(3):
    cena.append((t, som(NOVO, "ui_card_flip", k))); rot.append((t, "ui_card_flip (toque %d)" % (k + 1))); t += 0.15
t += 0.45
cena.append((t, som(NOVO, "ui_card_pick"))); rot.append((t, "ui_card_pick (som que já existia)"))
cena.append((t, som(NOVO, "ui_card_suit_pausa"))); rot.append((t, "ui_card_suit_pausa (já existia, camada do naipe)"))
t += 0.4
cena.append((t, som(NOVO, "ui_card_luz"))); rot.append((t, "ui_card_luz"))
t += 0.5
cena.append((t, som(NOVO, "ui_card_aura"))); rot.append((t, "ui_card_aura"))
cena.append((t, som(NOVO, "ui_card_suit_pausa"))); rot.append((t, "ui_card_suit_pausa (camada do naipe, junto da aura)"))
t += 2.6
for k in range(4):
    cena.append((t, som(NOVO, "ui_menu_move", k))); rot.append((t, "ui_menu_move (toque %d)" % (k + 1))); t += 0.5
cena.append((t, som(NOVO, "ui_click"))); rot.append((t, "ui_click (já existia)")); t += 1.5
loop = P.load("assets/audio/amb/amb_carregando_loop.ogg") * dbg(NOVO["events"]["ui_loading_loop"]["volume_db"] + NOVO["buses"]["UI"]["volume_db"] + NOVO["buses"]["Master"]["volume_db"])
cena.append((t, np.concatenate([loop, loop]))); rot.append((t, "ui_loading_loop (o laço de 4 s tocado 2 vezes)")); t += 8.0
cena.append((t, som(NOVO, "ui_loading_done"))); rot.append((t, "ui_loading_done")); t += 1.2
y1 = junta(cena)
g1 = grava("polimento_cartas_menu", y1)

# (2) impacto antes/depois
PARES = [("hero_hit_enemy", 0, "acerto dos golpes 1 e 2, variação 1"), ("hero_hit_enemy", 1, "variação 2"), ("hero_hit_enemy", 2, "variação 3"),
         ("hero_hit_enemy_heavy", 0, "acerto do golpe 3"), ("hero_attack_heavy", 0, "balanço do golpe 3 (no ar)"),
         ("hero_hurt", 0, "o herói apanha"), ("enemy_cordacurta_death", 0, "morte do Corda-Curta"),
         ("enemy_atirador_death", 0, "morte do Atirador"), ("enemy_tique_death", 0, "morte do Tique")]
partes, t, txt, med = [], 0.0, [], {}
for ev, k, rotulo in PARES:
    a, d = som(ANTES, ev, k), som(NOVO, ev, k)
    partes += [(t, a)]
    txt.append("%6.1f s  ANTES   %-24s %s" % (t, ev, rotulo))
    t += len(a) / SR + 0.5
    partes += [(t, d)]
    txt.append("%6.1f s  DEPOIS  %-24s %s" % (t, ev, rotulo))
    t += len(d) / SR + 1.1
    med["%s[%d]" % (ev, k)] = {"antes_m100": m100(a), "depois_m100": m100(d), "antes_pico": pico(a), "depois_pico": pico(d),
                                "antes": os.path.basename(ANTES["events"][ev]["files"][k % len(ANTES["events"][ev]["files"])]),
                                "depois": os.path.basename(NOVO["events"][ev]["files"][k % len(NOVO["events"][ev]["files"])])}
y2 = junta(partes)
g2 = grava("polimento_impacto_antes_depois", y2)
# os 3 golpes do combo em sequência, como no jogo: golpe 1, golpe 2, golpe 3 (balanço + acerto), antes e depois
def combo(M):
    p, t0 = [], 0.0
    for i, (att, hit) in enumerate([("hero_attack_light", "hero_hit_enemy"), ("hero_attack_light", "hero_hit_enemy"), ("hero_attack_heavy", "hero_hit_enemy_heavy")]):
        p += [(t0, som(M, att, i)), (t0 + 0.07, som(M, hit, i))]
        t0 += 0.45 if i < 2 else 0
    return junta(p)
ca, cd = combo(ANTES), combo(NOVO)
y3 = np.concatenate([ca, z(1.2), cd])
g3 = grava("polimento_combo_antes_depois", y3)
json.dump({"ganho_comum_db": {"cartas_menu": g1, "impacto": g2, "combo": g3}, "impacto": med,
           "combo_m100": {"antes": m100(ca), "depois": m100(cd)}, "combo_pico": {"antes": pico(ca), "depois": pico(cd)}},
          open(os.path.join(E, "medidas_polimento.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
with open(os.path.join(E, "ordem_cartas_menu.txt"), "w", encoding="utf-8", newline="\n") as f:
    f.write("polimento_cartas_menu (%.1f s), volumes do manifesto:\n" % (len(y1) / SR) + "\n".join("%6.2f s  %s" % x for x in rot) + "\n")
with open(os.path.join(E, "ordem_impacto.txt"), "w", encoding="utf-8", newline="\n") as f:
    f.write("polimento_impacto_antes_depois (%.1f s): cada par = antes, 0,5 s, depois, 1,1 s.\n" % (len(y2) / SR) + "\n".join(txt) + "\n")
    f.write("\npolimento_combo_antes_depois (%.1f s): golpe 1, golpe 2 e golpe 3 (balanço + acerto), ANTES; 1,2 s; os mesmos DEPOIS.\n" % (len(y3) / SR))
print("ok", g1, g2, g3)
