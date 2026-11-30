"""Lote 1b do som do Salão: troca os sons sintetizados por gravações e amostras reais de licença livre (CC0).

Dono: [2] Diretor de Áudio. Direção e regras de perigo: design/direcao-de-audio.md.
Cada som sai com o MESMO nome de arquivo do lote 1, então o manifesto assets/data/audio_events.json
e o código não mudam. O que é do jogo (tempos de anúncio, trava, tonalidade em Ré) continua por código:
as amostras reais entram nas posições e nos tempos que a regra pede.

Uso (na raiz do projeto):
    python tools/audio/montar_lote1b.py            # monta tudo
    python tools/audio/montar_lote1b.py hero ui    # só algumas partes (hero enemies ambience elevator ui)
  Atenção: depois de 30/11/2026 os laços amb_salao_engrenagem_loop e amb_elevador_subida_loop vêm da ElevenLabs
  (tools/audio/montar_elevenlabs.py). Rodar "ambience" ou "elevator" aqui os sobrescreve com a catraca e a caldeira;
  depois, rode montar_elevenlabs.py de novo.

Fontes: as amostras originais usadas ficam em tools/audio/fontes/<pacote>/ (só CC0; a Godot não importa
essa pasta, ela tem .gdignore). Na primeira vez o roteiro copia do diretório de downloads (variável BAIXADOS).
Sem amostra de terceiros que não esteja listada em PACOTES abaixo e em production/CREDITOS.md.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from fractions import Fraction

import numpy as np
from scipy import signal
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_sons_salao as G  # noqa: E402  (ferramentas de mistura do lote 1)

ROOT = G.ROOT
SR = G.SR
N, T = G.N, G.T
FONTES = os.path.join(ROOT, "tools", "audio", "fontes")
BAIXADOS = os.environ.get(
    "BAIXADOS", r"C:\Users\andre\OpenBot\Agents\agent-43effd91-9c5f-4283-9000-a3f4f135cbf3\baixados")

# ------------------------------------------------------------------ pacotes (fonte, autor, link, licença)
CC0 = "CC0 1.0"
PACOTES = {
    "kenney/impact-sounds": ("kenney_impact_sounds", "Impact Sounds 1.0", "Kenney", "https://kenney.nl/assets/impact-sounds", CC0),
    "kenney/rpg-audio": ("kenney_rpg_audio", "RPG Audio", "Kenney", "https://kenney.nl/assets/rpg-audio", CC0),
    "kenney/interface-sounds": ("kenney_interface_sounds", "Interface Sounds", "Kenney", "https://kenney.nl/assets/interface-sounds", CC0),
    "oga/swishes-sound-pack": ("oga_swishes", "Swishes Sound Pack", "artisticdude", "https://opengameart.org/content/swishes-sound-pack", CC0),
    "oga/rpg-sound-pack": ("oga_rpg_sound_pack", "RPG Sound Pack", "artisticdude", "https://opengameart.org/content/rpg-sound-pack", CC0),
    "oga/20-sword-sound-effects-attacks-and-clashes": ("oga_20_sword", "20 Sword Sound Effects (Attacks and Clashes)", "StarNinjas", "https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes", CC0),
    "oga/80-cc0-rpg-sfx": ("oga_80_cc0_rpg_sfx", "80 CC0 RPG SFX", "rubberduck", "https://opengameart.org/content/80-cc0-rpg-sfx", CC0),
    "oga/100-cc0-sfx-2": ("oga_100_cc0_sfx_2", "100 CC0 SFX #2", "rubberduck", "https://opengameart.org/content/100-cc0-sfx-2", CC0),
    "oga/100-cc0-sfx": ("oga_100_cc0_sfx", "100 CC0 SFX", "rubberduck", "https://opengameart.org/content/100-cc0-sfx", CC0),
    "oga/100-cc0-metal-and-wood-sfx": ("oga_100_cc0_metal_wood", "100 CC0 metal and wood SFX", "rubberduck", "https://opengameart.org/content/100-cc0-metal-and-wood-sfx", CC0),
    "oga/mechanical-sounds": ("oga_mechanical_sounds", "Mechanical Sounds", "BMacZero", "https://opengameart.org/content/mechanical-sounds", CC0),
    "oga/ticking-clock": ("oga_ticking_clock", "Ticking clock.", "bart", "https://opengameart.org/content/ticking-clock", CC0),
    "oga/steam-release-sounds": ("oga_steam_release", "Steam release sounds", "bart", "https://opengameart.org/content/steam-release-sounds", CC0),
    "oga/steam-boiler-sound-loop": ("oga_steam_boiler", "Steam boiler sound loop", "bart", "https://opengameart.org/content/steam-boiler-sound-loop", CC0),
    "oga/fire-crackling": ("oga_fire_crackling", "Fire Crackling", "AntumDeluge", "https://opengameart.org/content/fire-crackling", CC0),
    "oga/fireplace-sound-loop": ("oga_fireplace_loop", "Fireplace Sound loop", "PagDev", "https://opengameart.org/content/fireplace-sound-loop", CC0),
    "oga/basic-sound-effects": ("oga_basic_sound_effects", "Basic Sound Effects", "n4", "https://opengameart.org/content/basic-sound-effects", CC0),
}

IMP = "kenney/impact-sounds/x/Audio/"
RPG = "kenney/rpg-audio/x/Audio/"
INT = "kenney/interface-sounds/x/Audio/"
SW = "oga/swishes-sound-pack/swishes_x/swishes/"
RSP = "oga/rpg-sound-pack/rpg_sound_pack_x/RPG Sound Pack/"
SD = "oga/20-sword-sound-effects-attacks-and-clashes/"
R80 = "oga/80-cc0-rpg-sfx/80-CC0-RPG-SFX_0_x/"
R100 = "oga/100-cc0-sfx/100-CC0-SFX_0_x/"
R100B = "oga/100-cc0-sfx-2/sfx_100_v2_x/"
RMW = "oga/100-cc0-metal-and-wood-sfx/100-CC0-wood-metal-SFX_x/"
MEC = "oga/mechanical-sounds/"
TCK = "oga/ticking-clock/"
STM = "oga/steam-release-sounds/steam_hisses_x/"

# apelido -> caminho relativo ao diretório de downloads
A = {
    "swish1": SW + "swish-1.wav", "swish4": SW + "swish-4.wav", "swish5": SW + "swish-5.wav", "swish6": SW + "swish-6.wav",
    "swish7": SW + "swish-7.wav", "swish8": SW + "swish-8.wav", "swish9": SW + "swish-9.wav", "swish12": SW + "swish-12.wav",
    "swish13": SW + "swish-13.wav", "swing": RSP + "battle/swing.wav", "chainmail1": RSP + "inventory/chainmail1.wav",
    "sword3": SD + "sword_-_starninjas_1_x/sword - StarNinjas/sword.3.ogg",
    "sword4": SD + "sword_-_starninjas_1_x/sword - StarNinjas/sword.4.ogg",
    "sword7": SD + "sword_-_starninjas_1_x/sword - StarNinjas/sword.7.ogg",
    "sword8": SD + "sword_-_starninjas_1_x/sword - StarNinjas/sword.8.ogg",
    "clash1": SD + "sword_clash_-_starninjas_0_x/sword_clash.1.ogg", "clash3": SD + "sword_clash_-_starninjas_0_x/sword_clash.3.ogg",
    "clash5": SD + "sword_clash_-_starninjas_0_x/sword_clash.5.ogg", "clash8": SD + "sword_clash_-_starninjas_0_x/sword_clash.8.ogg",
    "metal_med0": IMP + "impactMetal_medium_000.ogg", "metal_med1": IMP + "impactMetal_medium_001.ogg",
    "metal_light0": IMP + "impactMetal_light_000.ogg", "metal_light1": IMP + "impactMetal_light_001.ogg",
    "metal_heavy0": IMP + "impactMetal_heavy_000.ogg", "metal_heavy1": IMP + "impactMetal_heavy_001.ogg",
    "plate_light0": IMP + "impactPlate_light_000.ogg", "plate_light1": IMP + "impactPlate_light_001.ogg",
    "plate_med0": IMP + "impactPlate_medium_000.ogg", "plate_heavy0": IMP + "impactPlate_heavy_000.ogg",
    "plate_heavy1": IMP + "impactPlate_heavy_001.ogg", "kbell_h1": IMP + "impactBell_heavy_001.ogg",
    "kbell_h2": IMP + "impactBell_heavy_002.ogg", "punch_h0": IMP + "impactPunch_heavy_000.ogg",
    "punch_h1": IMP + "impactPunch_heavy_001.ogg", "tin0": IMP + "impactTin_medium_000.ogg", "tin1": IMP + "impactTin_medium_001.ogg",
    "glass_med1": IMP + "impactGlass_medium_001.ogg",
    "cloth3": RPG + "cloth3.ogg", "creak1": RPG + "creak1.ogg", "creak2": RPG + "creak2.ogg", "creak3": RPG + "creak3.ogg",
    "metalclick": RPG + "metalClick.ogg", "metallatch": RPG + "metalLatch.ogg",
    "bookflip1": RPG + "bookFlip1.ogg", "bookflip2": RPG + "bookFlip2.ogg", "bookflip3": RPG + "bookFlip3.ogg",
    "int_tick2": INT + "tick_002.ogg", "int_click3": INT + "click_003.ogg", "int_conf2": INT + "confirmation_002.ogg",
    "int_glass3": INT + "glass_003.ogg", "int_glass5": INT + "glass_005.ogg",
    "chain1": R80 + "chain_01.ogg", "chain2": R80 + "chain_02.ogg", "chain3": R80 + "chain_03.ogg",
    "spring01": R100 + "spring_01.ogg", "spring03": R100 + "spring_03.ogg", "spring04": R100 + "spring_04.ogg",
    "spring07": R100 + "spring_07.ogg", "spring08": R100 + "spring_08.ogg", "spring09": R100 + "spring_09.ogg",
    "gong01": R100 + "gong_01.ogg", "gong02": R100 + "gong_02.ogg", "bell01": R100 + "bell_01.ogg", "bell02": R100 + "bell_02.ogg",
    "glass03": R100 + "glass_03.ogg",
    "air01": R100B + "sfx100v2_air_01.ogg", "air02": R100B + "sfx100v2_air_02.ogg", "ambient03": R100B + "sfx100v2_loop_ambient_03.ogg",
    "machine04": R100B + "sfx100v2_loop_machine_04.ogg",
    "mspring01": RMW + "metal_spring_01.ogg", "mfall01": RMW + "metal_falling_01.ogg", "mfall02": RMW + "metal_falling_02.ogg",
    "mopen01": RMW + "metal_open_01.ogg", "mslam01": RMW + "metal_slam_01.ogg", "mhit03": RMW + "metal_hit_03.ogg",
    "clank1": MEC + "clank1.wav", "lightclunk1": MEC + "lightclunk1.wav", "rattle1": MEC + "rattle1.wav",
    "squeaky1": MEC + "squeakyclick1.wav",
    "tick1": TCK + "ticks_x/ticking clock - tick1.wav", "tick2": TCK + "ticks_x/ticking clock - tick2.wav",
    "tick3": TCK + "ticks_x/ticking clock - tick3.wav", "tick4": TCK + "ticks_x/ticking clock - tick4.wav",
    "ticking_loop": TCK + "ticking_clock.wav",
    "steam2": STM + "steam hisses - Marker #2.wav", "steam4": STM + "steam hisses - Marker #4.wav",
    "generator": "oga/steam-boiler-sound-loop/generator_loop.wav",
    "fire1": "oga/fire-crackling/fire-1_0.ogg", "fireloop": "oga/fireplace-sound-loop/fire.wav",
    "bell3": "oga/basic-sound-effects/bell3_0.mp3", "vib1": "oga/basic-sound-effects/vibrophone1_0.mp3",
}

_CACHE = {}
CUR = []          # apelidos usados pelo som que está sendo montado
USED = {}         # arquivo final -> apelidos


def pack_of(rel):
    for pre, meta in PACOTES.items():
        if rel.startswith(pre):
            return pre, meta
    raise KeyError(rel)


def S(alias):
    """Carrega uma amostra real (mono, 44,1 kHz, float). Copia para tools/audio/fontes na primeira vez."""
    CUR.append(alias)
    if alias in _CACHE:
        return _CACHE[alias].copy()
    rel = A[alias]
    _, meta = pack_of(rel)
    dst = os.path.join(FONTES, meta[0], os.path.basename(rel))
    if not os.path.exists(dst):
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(os.path.join(BAIXADOS, rel.replace("/", os.sep)), dst)
    with tempfile.TemporaryDirectory() as td:
        o = os.path.join(td, "x.wav")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", dst, "-ar", str(SR), "-ac", "1", o], check=True)
        _, y = wavfile.read(o)
    y = y.astype(float) / 32768
    _CACHE[alias] = y
    return y.copy()


# ------------------------------------------------------------------ ferramentas sobre amostras
def trim(y, thr_db=-48.0, tail_thr_db=-60.0, pre=0.001):
    pk = np.max(np.abs(y)) + 1e-12
    idx = np.nonzero(np.abs(y) > pk * 10 ** (thr_db / 20))[0]
    a = max(0, idx[0] - N(pre)) if len(idx) else 0
    idx2 = np.nonzero(np.abs(y) > pk * 10 ** (tail_thr_db / 20))[0]
    b = idx2[-1] + 1 if len(idx2) else len(y)
    return y[a:b]


def norm(y, peak=1.0):
    return y / (np.max(np.abs(y)) + 1e-12) * peak


def pitch(y, semitones):
    """Muda altura e duração juntas (reamostragem), como mudar a velocidade da fita."""
    if abs(semitones) < 1e-6:
        return y
    r = Fraction(2 ** (-semitones / 12)).limit_denominator(1000)
    return signal.resample_poly(y, r.numerator, r.denominator)


def lp(y, f, order=2):
    return G.filt(y, "lp", f, order)


def hp(y, f, order=2):
    return G.filt(y, "hp", f, order)


def seg(y, t0, t1, fin=0.001, fout=0.01):
    return G.fade(y[N(t0):N(t1)], fin, fout)


def rev(y):
    return y[::-1].copy()


def buf(d):
    return np.zeros(N(d))


def mixat(b, y, t, g=1.0):
    return G.place(b, y, t, g)


def onsets(y, n=None, gap=0.03, win=0.06, thr=0.2):
    """Corta os 'cliques' de um som repetitivo (catraca, mola) em amostras individuais."""
    env = np.convolve(np.abs(y), np.ones(N(0.002)) / N(0.002), "same")
    pk, _ = signal.find_peaks(env, height=env.max() * thr, distance=N(gap))
    out = []
    for p in pk:
        a = max(0, p - N(0.004))
        s = G.fade(y[a:a + N(win)], 0.0005, 0.02)
        out.append(norm(s))
    return out[:n] if n else out


def punch(y, dur, thr=0.2, pre=0.002):
    """Recorta a partir do primeiro transiente forte, que fica em 'pre' s do começo: serve para
    cravar um clique (a trava do anúncio) no instante exato da regra de perigo."""
    env = np.convolve(np.abs(y), np.ones(N(0.001)) / N(0.001), "same")
    on = int(np.argmax(env > env.max() * thr))
    a = max(0, on - N(pre))
    return G.fade(y[a:a + N(dur)], 0.0003, 0.03)


def save_sfx(name, y, tail_trim=True):
    G.save_wav(name, y, tail_trim=tail_trim)
    USED[name] = sorted(set(CUR))
    CUR.clear()


def save_loop(name, y, sub, rms_db):
    G.save_ogg(name, y, sub, rms_db=rms_db)
    USED[name] = sorted(set(CUR))
    CUR.clear()


def old_rms():
    p = os.path.join(ROOT, "tools", "audio", "relatorio_lote1.json")
    return {os.path.basename(e["arquivo"]): e["rms_dbfs"] for e in json.load(open(p, encoding="utf-8"))}


# ------------------------------------------------------------------ herói
def hero():
    r = G.rng_for(301)
    leves = [("swish4", 0.0, "sword4"), ("swish5", 1.0, "sword3"), ("swish6", -1.0, "sword7")]
    for i, (sw, st, sd) in enumerate(leves, 1):
        y = buf(0.5)
        mixat(y, hp(pitch(norm(trim(S(sw))), st), 250), 0.0, 1.0)
        raspao = hp(norm(G.fade(trim(S(sd))[:N(0.2)], 0.001, 0.1)), 1500)  # o fio da lâmina, só o começo
        mixat(y, raspao, 0.02, 0.22)
        save_sfx(f"sfx_heroi_golpe_leve_{i:02d}", G.reverb(y, 0.08, 0.7, 3))

    y = buf(0.8)
    mixat(y, pitch(norm(trim(S("swish9"))), -3), 0.0, 1.0)
    mixat(y, pitch(norm(trim(S("swing"))), -5), 0.0, 0.8)
    mixat(y, hp(norm(G.fade(trim(S("sword8"))[:N(0.45)], 0.001, 0.2)), 800), 0.03, 0.3)
    save_sfx("sfx_heroi_golpe_forte", G.reverb(y, 0.1, 0.9, 3))

    combos = [("metal_med0", "plate_light0", "clash5"), ("metal_light1", "plate_med0", "clash3"), ("metal_med1", "plate_light1", "clash8")]
    for i, (m, p, c) in enumerate(combos, 1):
        y = buf(1.0)
        mixat(y, norm(trim(S(m))), 0.0, 1.0)
        mixat(y, lp(norm(trim(S(p))), 3000), 0.0, 0.7)
        mixat(y, G.fade(norm(trim(S(c))[:N(0.5)]), 0.001, 0.2), 0.0, 0.35)
        save_sfx(f"sfx_heroi_acerto_{i:02d}", G.reverb(y, 0.1, 0.9, 4))

    y = buf(1.5)
    mixat(y, norm(trim(S("metal_heavy1"))), 0.0, 1.0)
    mixat(y, norm(trim(S("plate_heavy0"))), 0.0, 0.8)
    mixat(y, pitch(norm(trim(S("punch_h0"))), -5), 0.0, 0.5)
    mixat(y, G.fade(norm(trim(S("kbell_h2"))), 0.001, 0.3), 0.0, 0.25)
    mixat(y, G.fade(norm(trim(S("clash1"))[:N(0.7)]), 0.001, 0.3), 0.0, 0.25)
    save_sfx("sfx_heroi_acerto_pesado", G.reverb(y, 0.15, 1.1, 4))

    # esquiva: tecido + sopro de ar + as faíscas agudas do tempo (a camada "ciano" é por código)
    y = buf(0.7)
    mixat(y, hp(pitch(norm(trim(S("swish1"))), 4), 300), 0.0, 0.9)
    mixat(y, pitch(norm(trim(S("swish7"))), 2), 0.03, 0.7)
    mixat(y, lp(norm(trim(S("cloth3"))), 5000), 0.0, 0.5)
    for k in range(6):
        f = 2400 * (1.17 ** k)
        mixat(y, G.modal(0.12, [(f, 0.12, 0.05), (f * 2.01, 0.04, 0.03)], r), 0.02 + 0.025 * k)
    save_sfx("sfx_heroi_esquiva", G.reverb(y, 0.12, 0.9, 5))

    # dano: pancada de armadura + malha de metal; o relógio que pula são dois tiques reais
    y = buf(0.8)
    mixat(y, norm(trim(S("punch_h1"))), 0.0, 1.0)
    mixat(y, pitch(norm(trim(S("metal_light0"))), -3), 0.0, 0.6)
    mixat(y, norm(trim(S("chainmail1"))[:N(0.5)]), 0.02, 0.5)
    mixat(y, hp(norm(trim(S("tick1"))), 1200), 0.01, 0.6)
    mixat(y, hp(norm(trim(S("tick2"))), 1200), 0.05, 0.5)
    save_sfx("sfx_heroi_dano", G.reverb(y, 0.12, 0.9, 6))

    # morte: tiques reais perdendo o compasso, mola solta, queda de metal, sino grave em Ré
    y = buf(6.0)
    ticks = [S("tick1"), S("tick2"), S("tick3"), S("tick4")]
    t, iv, g, k = 0.0, 0.11, 0.9, 0
    while t < 1.35:
        mixat(y, hp(pitch(norm(trim(ticks[k % 4])), -0.4 * k), 800), t, g)
        t += iv
        iv *= 1.22
        g *= 0.93
        k += 1
    mixat(y, norm(trim(S("mspring01"))), 1.35, 0.6)
    mixat(y, norm(trim(S("mfall02"))), 1.5, 0.4)
    mixat(y, pitch(norm(trim(S("bell3"))), 2.0), 1.95, 0.9)   # bell3 soa em Dó (131 Hz): +2 semitons = Ré
    mixat(y, norm(trim(S("plate_heavy0"))), 1.95, 0.6)
    save_sfx("sfx_heroi_morte", G.reverb(y, 0.3, 1.8, 8))

    # Badalada: sino grave em Ré + gongo + sino pesado + prato + onda de ar descendo
    y = buf(3.5)
    mixat(y, pitch(norm(trim(S("bell3"))), 2.0), 0.0, 0.9)
    mixat(y, norm(trim(S("gong01"))), 0.0, 0.5)
    mixat(y, norm(trim(S("kbell_h1"))), 0.0, 0.5)
    mixat(y, norm(trim(S("plate_heavy1"))), 0.0, 0.8)
    mixat(y, pitch(lp(norm(trim(S("air01"))[:N(0.5)]), 2500), -6), 0.0, 0.4)
    save_sfx("sfx_heroi_badalada", G.reverb(y, 0.2, 1.6, 9))

    y = buf(1.5)
    mixat(y, pitch(norm(trim(S("bell02"))), 2.0), 0.0, 0.9)
    mixat(y, hp(norm(trim(S("tick1"))), 1500), 0.0, 0.4)
    save_sfx("sfx_heroi_badalada_pronta", G.reverb(y, 0.1, 0.8, 9))


# ------------------------------------------------------------------ inimigos
def enemies():
    # Corda-Curta: anúncio de 0,6 s. Catraca real acelerando; a trava (trinco real) cai em 0,45 s.
    cliques = onsets(S("spring01"), gap=0.05) + onsets(S("spring09"), gap=0.05)
    y = buf(0.62)
    t, iv, k = 0.0, 0.07, 0
    while t < 0.43:
        mixat(y, hp(cliques[(k * 5) % len(cliques)], 600), t, 0.45 + 0.5 * t / 0.45)
        t += iv
        iv = max(0.025, iv * 0.85)
        k += 1
    gen = lp(norm(S("generator")[N(1.0):N(1.45)]), 450)
    mixat(y, G.fade(gen, 0.2, 0.02), 0.0, 0.22)
    mixat(y, norm(punch(S("metallatch"), 0.3, 0.25)), 0.45 - 0.002, 1.0)     # a trava: transiente em 0,450 s
    save_sfx("sfx_cordacurta_anuncio", y, tail_trim=False)

    y = buf(0.9)
    mixat(y, norm(trim(S("spring07"))), 0.0, 0.8)
    mixat(y, pitch(norm(trim(S("swish8"))), -2), 0.0, 0.9)
    mixat(y, lp(norm(trim(S("clank1"))), 3000), 0.08, 0.35)
    save_sfx("sfx_cordacurta_golpe", G.reverb(y, 0.1, 0.8, 10))

    y = buf(1.6)
    mixat(y, norm(trim(S("mfall02"))), 0.0, 0.8)
    mixat(y, norm(trim(S("spring09"))), 0.0, 0.5)
    mixat(y, norm(trim(S("metal_heavy0"))), 0.05, 0.8)
    mixat(y, norm(trim(S("chain1"))), 0.15, 0.4)
    mixat(y, norm(trim(S("plate_heavy1"))), 0.1, 0.5)
    save_sfx("sfx_cordacurta_morte", G.reverb(y, 0.15, 1.0, 11))

    # Atirador: anúncio de 0,8 s. Tiques de ponteiro reais acelerando; a trava cai em 0,6 s; pisca até o tiro.
    y = buf(0.8)
    ticks = [S("tick1"), S("tick2"), S("tick3"), S("tick4")]
    t, iv, k = 0.0, 0.1, 0
    while t < 0.58:
        mixat(y, hp(pitch(norm(trim(ticks[k % 4])), 3 if k % 2 == 0 else 0), 900), t, 0.5)
        t += iv
        iv = max(0.045, iv * 0.88)
        k += 1
    mixat(y, norm(punch(S("metalclick"), 0.14, 0.2)), 0.6 - 0.002, 1.6)   # a trava: transiente em 0,600 s
    mixat(y, norm(punch(S("lightclunk1"), 0.16, 0.25)), 0.6 - 0.002, 0.9)   # corpo do clique
    pisca = G.fade(pitch(norm(trim(S("tin0"))), 7)[:N(0.07)], 0.0005, 0.04)
    for tt in (0.61, 0.69, 0.77):  # pisca-pisca agudo antes do tiro
        mixat(y, pisca, tt, 0.22)
    save_sfx("sfx_atirador_anuncio", y, tail_trim=False)

    y = buf(1.0)
    mixat(y, hp(norm(trim(S("swish12"))), 1500), 0.0, 0.7)
    mixat(y, norm(trim(S("tin1"))), 0.0, 0.9)
    mixat(y, pitch(norm(trim(S("spring08"))), -3), 0.0, 0.6)
    mixat(y, norm(trim(S("mhit03"))), 0.0, 0.4)
    save_sfx("sfx_atirador_tiro", G.reverb(y, 0.1, 0.8, 12))

    y = buf(1.3)
    mixat(y, norm(trim(S("glass_med1"))), 0.0, 0.9)
    mixat(y, norm(trim(S("glass03"))), 0.03, 0.6)
    mixat(y, pitch(norm(trim(S("bell01"))), -8), 0.05, 0.35)
    mixat(y, G.fade(norm(trim(S("mfall01"))[:N(0.8)]), 0.001, 0.4), 0.1, 0.4)
    save_sfx("sfx_atirador_morte", G.reverb(y, 0.15, 1.0, 13))

    # aviso de surgimento: sino ao contrário crescendo + sopro; o "tum" cai em 0,8 s
    y = buf(1.4)
    cresce = G.fade(rev(norm(trim(S("gong02"))[:N(0.78)])), 0.05, 0.002)
    mixat(y, cresce, 0.02, 0.6)
    mixat(y, pitch(lp(norm(trim(S("air01"))[:N(0.8)]), 3500), 3), 0.0, 0.4)
    mixat(y, norm(trim(S("plate_heavy1"))), 0.8, 0.9)
    mixat(y, norm(trim(S("mslam01"))), 0.8, 0.4)
    save_sfx("sfx_inimigo_surgimento", G.reverb(y, 0.15, 1.0, 14))

    y = buf(1.0)
    mixat(y, norm(trim(S("plate_light1"))), 0.0, 0.8)
    mixat(y, norm(trim(S("spring04"))), 0.03, 0.5)
    mixat(y, norm(trim(S("creak3"))), 0.05, 0.4)
    mixat(y, norm(trim(S("chain2"))), 0.1, 0.3)
    save_sfx("sfx_inimigo_anuncio_cancelado", G.reverb(y, 0.12, 0.9, 15))


# ------------------------------------------------------------------ ambiente
def ambience():
    ant = old_rms()
    r = G.rng_for(391)

    # base do Salão: caldeira grave ao longe (esquerda e direita defasadas) + eventos distantes com reverb longo
    L, X = N(20.0), N(2.0)
    n = L + X
    gen = np.tile(S("generator"), 2)
    esq = lp(gen[:n], 320)
    dir_ = lp(gen[N(0.7):N(0.7) + n], 320)
    y = np.stack([norm(esq), norm(dir_)], 1) * 0.5
    amb = np.tile(lp(hp(norm(S("ambient03")), 80), 2500), 8)[:n]
    y += amb[:, None] * 0.12
    ev = np.zeros((n, 2))
    pool = ["creak1", "creak2", "chain1", "chain3", "metal_heavy0", "spring01", "mfall01", "clank1"]
    for k in range(8):
        snd = lp(norm(trim(S(pool[k % len(pool)]))), 1400)
        G.place_st(ev, snd, r.uniform(0.5, 18.5), r.uniform(0.15, 0.3), r.uniform(-0.8, 0.8))
    y += G.reverb(ev, 0.7, 2.5, 21, bright=2500)[:n]
    save_loop("amb_salao_base_loop", G.xfade_loop(y, L, X), "amb", ant["amb_salao_base_loop.ogg"])

    # relógio da torre: o laço de tique-taque de 8 s da fonte (bart), com o brilho levantado
    y = hp(norm(S("ticking_loop")), 200)
    save_loop("amb_relogio_tiquetaque_loop", y, "amb", ant["amb_relogio_tiquetaque_loop.ogg"])

    # engrenagem: dentes da catraca real a 16 por segundo + pancada a cada volta (1 s)
    cliques = onsets(S("spring09"), gap=0.04) + onsets(S("spring01"), gap=0.04)
    L = N(4.0)
    y = buf(5.0)
    for k in range(64):
        mixat(y, cliques[k % len(cliques)], k / 16, r.uniform(0.15, 0.3))
    for k in range(4):
        mixat(y, lp(pitch(norm(trim(S("clank1"))), -4), 1500), k * 1.0, 0.6)
    y += lp(np.tile(norm(S("generator")[N(2):N(7)]), 1)[: len(y)], 900) * 0.12
    save_loop("amb_salao_engrenagem_loop", G.wrap_loop(y, L), "amb", ant["amb_salao_engrenagem_loop.ogg"])

    # guincho: lingueta (trinco) a cada 0,5 s, rangidos e corrente
    L = N(4.0)
    y = buf(5.0)
    for k in range(8):
        mixat(y, norm(trim(S("lightclunk1" if k % 2 else "metalclick")))[:N(0.2)], k * 0.5, 0.5)
    mixat(y, norm(trim(S("creak1"))), 0.6, 0.8)
    mixat(y, norm(trim(S("creak2"))), 2.6, 0.6)
    mixat(y, norm(trim(S("chain3"))), 1.9, 0.5)
    mixat(y, norm(trim(S("chain1"))), 3.4, 0.4)
    y = G.reverb(y, 0.15, 1.0, 23)
    save_loop("amb_salao_guincho_loop", G.wrap_loop(y, L), "amb", ant["amb_salao_guincho_loop.ogg"])

    # lanterna: chama mansa (lareira real, abafada)
    fogo = S("fireloop")
    L, X = N(4.0), N(0.5)
    y = lp(fogo[N(5):N(5) + L + X], 1400)
    save_loop("amb_salao_lanterna_loop", G.xfade_loop(y, L, X), "amb", ant["amb_salao_lanterna_loop.ogg"])

    # braseiro: lareira real inteira + estalos do outro registro
    L, X = N(6.0), N(0.5)
    y = fogo[N(20):N(20) + L + X].copy()
    f1 = S("fire1")
    t = 0.3
    while t < 6.2:
        mixat(y, f1[int(r.uniform(0, len(f1) - N(0.3))):][: N(0.25)], t, r.uniform(0.4, 0.9))
        t += r.exponential(1.1)
    save_loop("amb_salao_braseiro_loop", G.xfade_loop(y, L, X), "amb", ant["amb_salao_braseiro_loop.ogg"])

    # vapor nos ralos: jatos de vapor reais
    save_sfx("sfx_salao_vapor_ralo_01", G.reverb(G.fade(norm(trim(S("steam2"))), 0.001, 0.5), 0.15, 1.2, 24))
    save_sfx("sfx_salao_vapor_ralo_02", G.reverb(G.fade(pitch(norm(trim(S("steam4"))), -2), 0.001, 0.5), 0.15, 1.2, 24))

    # pêndulo: sopro grave de passagem + rangidos
    ar = pitch(lp(norm(trim(S("air01"))), 700), -4)
    d = len(ar) / SR
    y = ar * np.sin(np.pi * np.arange(len(ar)) / len(ar)) ** 1.2
    y = np.concatenate([y, np.zeros(N(0.3))])
    mixat(y, norm(trim(S("creak1"))), 0.0, 0.3)
    mixat(y, norm(trim(S("creak2"))), 0.5, 0.25)
    save_sfx("sfx_salao_pendulo_balanco", G.reverb(y, 0.3, 2.0, 25))


# ------------------------------------------------------------------ elevador
def elevator():
    ant = old_rms()
    r = G.rng_for(401)
    y = buf(3.0)
    mixat(y, pitch(norm(trim(S("bell02"))), -2), 0.0, 0.5)
    mixat(y, pitch(norm(trim(S("bell02"))), 3), 0.18, 0.4)
    mixat(y, norm(trim(S("mopen01"))), 0.3, 0.8)
    mixat(y, norm(trim(S("plate_heavy0"))), 0.35, 0.6)
    motor = lp(norm(S("generator")[N(3):N(4.6)]), 450)
    mixat(y, G.fade(motor, 0.6, 0.4), 0.45, 0.5)
    save_sfx("sfx_elevador_ligar", G.reverb(y, 0.2, 1.5, 31))

    # subida: hum de caldeira, vento, juntas dos trilhos (esq/dir) e corrente
    L = N(4.0)
    n = L + N(2.5)
    gen = np.tile(S("generator"), 2)
    y = np.zeros((n, 2))
    y[:, 0] += lp(norm(gen[:n]), 500) * 0.45
    y[:, 1] += lp(norm(gen[N(0.9):N(0.9) + n]), 500) * 0.45
    for c in range(2):
        vento = np.tile(lp(norm(S("air02")), 900), 8)[:n]
        y[:, c] += np.roll(vento, c * N(0.37)) * 0.2
    for k in range(8):
        junta = norm(trim(S("lightclunk1" if k % 2 else "metal_light0")))
        G.place_st(y, junta, k * 0.5, 0.5, -0.35 if k % 2 else 0.35)
    for tt in (0.9, 2.4, 3.3):
        G.place_st(y, norm(trim(S("chain2"))), tt, 0.25, r.uniform(-0.6, 0.6))
    y = G.reverb(y, 0.3, 1.8, 32)
    save_loop("amb_elevador_subida_loop", G.wrap_loop(y, L), "amb", ant["amb_elevador_subida_loop.ogg"])

    y = buf(3.0)
    motor = lp(norm(gen[N(5):N(5.7)]), 450)
    mixat(y, G.fade(motor, 0.01, 0.6), 0.0, 0.5)
    mixat(y, norm(trim(S("mslam01"))), 0.5, 0.9)
    mixat(y, norm(trim(S("plate_heavy0"))), 0.5, 0.6)
    mixat(y, norm(punch(S("metallatch"), 0.3, 0.25)), 0.68, 0.7)
    mixat(y, pitch(norm(trim(S("bell02"))), -3), 0.85, 0.4)
    save_sfx("sfx_elevador_chegada", G.reverb(y, 0.25, 1.6, 33))


# ------------------------------------------------------------------ interface
def ui():
    r = G.rng_for(411)
    y = buf(1.0)
    for k, a in enumerate(["bookflip1", "bookflip2", "bookflip3"]):
        mixat(y, norm(trim(S(a))), 0.08 * k, 0.7)
    mixat(y, hp(norm(trim(S("int_glass3"))), 2500), 0.2, 0.3)
    save_sfx("sfx_ui_cartas_aparecem", G.reverb(y, 0.12, 0.9, 41))

    save_sfx("sfx_ui_carta_foco", norm(trim(S("int_tick2"))) * 0.8)

    y = buf(2.0)
    mixat(y, norm(trim(S("int_click3"))), 0.0, 0.6)
    mixat(y, pitch(norm(trim(S("vib1"))), 13.9)[:N(1.4)], 0.01, 0.7)   # vib1 soa em Dó (262 Hz): +13,9 = Ré 587 Hz
    save_sfx("sfx_ui_carta_escolher", G.reverb(y, 0.15, 1.0, 42))

    # assinaturas dos naipes (direcao-de-audio.md, seção 4)
    y = buf(1.5)
    ticks = [S("tick1"), S("tick2"), S("tick3"), S("tick4")]
    t, iv, k = 0.0, 0.06, 0
    while k < 10:
        mixat(y, hp(pitch(norm(trim(ticks[k % 4])), 0.6 * k), 900), t, 0.7)
        t += iv
        iv *= 0.85
        k += 1
    mixat(y, hp(pitch(norm(trim(S("swish7"))), 6), 500), 0.0, 0.4)
    mixat(y, pitch(norm(trim(S("bell01"))), -8)[:N(0.6)], t, 0.4)
    save_sfx("sfx_ui_carta_naipe_pressa", G.reverb(y, 0.12, 0.9, 43))

    y = buf(2.5)
    for kk, tt in enumerate([0.0, 0.14, 0.32]):
        mixat(y, hp(norm(trim(S(["tick1", "tick2", "tick3"][kk]))), 1000), tt, 0.6 - 0.1 * kk)
    brilho = pitch(norm(trim(S("vib1"))), 19)[:N(1.6)]
    brilho = brilho * (0.85 + 0.15 * np.sin(2 * np.pi * 5 * np.arange(len(brilho)) / SR))
    mixat(y, G.fade(brilho, 0.02, 0.4), 0.45, 0.4)
    mixat(y, hp(norm(trim(S("int_glass5"))), 2500), 0.45, 0.2)
    save_sfx("sfx_ui_carta_naipe_pausa", G.reverb(y, 0.2, 1.4, 44))

    base = pitch(norm(trim(S("vib1"))), 13.9)[:N(0.5)]
    base = G.fade(base, 0.001, 0.2)
    y = buf(1.6)
    for k in range(4):
        b = base if k == 0 else lp(base, 4000 / (k + 0.5))
        mixat(y, b, 0.18 * k, 0.6 ** k)
    save_sfx("sfx_ui_carta_naipe_eco", G.reverb(y, 0.15, 1.0, 45))

    y = buf(1.5)
    mixat(y, pitch(norm(trim(S("bell01"))), -8), 0.0, 0.5)
    mixat(y, pitch(norm(trim(S("bell01"))), -7.7), 0.0, 0.5)
    mixat(y, norm(trim(S("rattle1"))), 0.0, 0.6)
    mixat(y, norm(trim(S("creak2"))), 0.05, 0.4)
    save_sfx("sfx_ui_carta_naipe_ferrugem", G.reverb(y, 0.12, 0.9, 46))

    y = buf(3.0)
    for tt in (0.0, 0.45):
        mixat(y, pitch(norm(trim(S("bell3"))), 9.0)[:N(2.4)], tt, 0.7)     # bell3 em Dó (131 Hz) +9 = Lá (220 Hz)
        mixat(y, norm(trim(S("plate_heavy0"))), tt, 0.5)
    save_sfx("sfx_ui_onda", G.reverb(y, 0.25, 1.8, 47))

    y = buf(4.5)
    vib = trim(S("vib1"))
    for k, nota in enumerate([440.0, 587.33, 698.46, 880.0]):     # Lá Ré Fá Lá
        mixat(y, G.fade(pitch(norm(vib), 12 * np.log2(nota / 261.63))[:N(1.2)], 0.001, 0.4), 0.2 * k, 0.5)
    for nota in (587.33, 739.99, 880.0, 1174.66):                 # acorde de Ré maior
        mixat(y, G.fade(pitch(norm(vib), 12 * np.log2(nota / 261.63))[:N(2.8)], 0.001, 0.8), 0.95, 0.3)
    mixat(y, pitch(norm(trim(S("bell3"))), 2.0), 0.95, 0.5)
    save_sfx("sfx_ui_vitoria", G.reverb(y, 0.25, 1.8, 48))


def main():
    os.makedirs(os.path.join(ROOT, "assets", "audio", "antigo"), exist_ok=True)
    which = sys.argv[1:] or ["hero", "enemies", "ambience", "elevator", "ui"]
    for w in which:
        globals()[w]()
    rep = os.path.join(ROOT, "tools", "audio", "relatorio_lote1b.json")
    old = {}
    if os.path.exists(rep) and sys.argv[1:]:
        old = json.load(open(rep, encoding="utf-8"))
    data = {"fontes_usadas": {**old.get("fontes_usadas", {}), **USED},
            "medidas": sorted([m for m in old.get("medidas", []) if m["arquivo"] not in {x["arquivo"] for x in G.REPORT}] + G.REPORT,
                              key=lambda e: e["arquivo"])}
    json.dump(data, open(rep, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
