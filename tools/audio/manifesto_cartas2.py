"""Põe no manifesto (assets/data/audio_events.json) os 15 eventos das 7 cartas novas e dos 4 combos, com o volume
calculado para ficar abaixo do som base da ação (golpe, esquiva ou Badalada). Roda uma vez; recusa se já estiver lá.
Uso (raiz do projeto): python -I tools/audio/manifesto_cartas2.py
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import previa_cartas as C  # noqa: E402  (carrega o manifesto e as medidas)

P = os.path.join(C.ROOT, "assets", "data", "audio_events.json")
BASE = {"golpe": -20.3, "esq": -22.3, "esp": -20.7}   # m100 (dBFS) do golpe, da esquiva e da Badalada do herói, a nível de jogo
SFX = "res://assets/audio/sfx/"
# nome: (arquivos, base, quanto abaixo da base em dB, extras, sinal, nota)
EV = {
    "card_golpe_arrastado": (["sfx_carta_golpe_arrastado_01", "sfx_carta_golpe_arrastado_02"], "golpe", 4,
        {"max_voices": 2}, "pendente: cada golpe do combo com Golpe Arrastado (hero.attack_started com a carta)",
        "Pausa: corte grave e arrastado e um tique seco."),
    "card_golpe_arrastado_trava": (["sfx_carta_golpe_arrastado_trava"], "golpe", 3, {"max_voices": 1},
        "pendente: o 3º golpe do combo com Golpe Arrastado (o tranco); toca no lugar do card_golpe_arrastado",
        "Pausa: o mesmo corte e um tranco de relógio no fim."),
    "card_golpe_eco_fantasma": (["sfx_carta_golpe_eco_fantasma"], "golpe", 5, {"max_voices": 2, "cooldown_s": 0.1},
        "pendente: o corte fantasma de Golpe em Eco, 0,6 s depois do golpe", "Eco: corte oco com eco metálico, abaixo do corte normal."),
    "card_badalada_rapida_faisca": (["sfx_carta_badalada_rapida_faisca_01", "sfx_carta_badalada_rapida_faisca_02",
        "sfx_carta_badalada_rapida_faisca_03"], "golpe", 5, {"max_voices": 2, "cooldown_s": 0.05, "pick": "por_progresso"},
        "pendente: cada acerto de ataque que enche a barra da Badalada Rápida; arquivo 1 com a barra até 1/3, 2 até 2/3, 3 depois",
        "Pressa: toque curto de bronze e catraca, mais agudo perto de encher (3 alturas, nesta ordem)."),
    "card_badalada_rapida_pronta": (["sfx_carta_badalada_rapida_pronta"], "esp", 6, {"max_voices": 1},
        "pendente: a barra da Badalada Rápida zerou a recarga", "Pressa: trava e sino brilhante, curto."),
    "card_badalada_oxidante_anel": (["sfx_carta_badalada_oxidante_anel"], "esp", 4, {"max_voices": 1},
        "pendente: a Badalada com Badalada Oxidante, no lugar do brilho do sino (não soma ao hero_special)",
        "Ferrugem: sino abafado e rouco com estalos úmidos de metal."),
    "card_instante_perfeito": (["sfx_carta_instante_perfeito"], "esq", 3, {"max_voices": 1, "cooldown_s": 0.2},
        "pendente: a esquiva atravessa um golpe (Instante Perfeito); o mergulho de filtro está dentro do próprio som, nenhum filtro no barramento",
        "Pausa: pêndulo que trava e afunda em 0,2 s."),
    "card_passo_eco_armar": (["sfx_carta_passo_eco_armar"], "esq", 5, {"max_voices": 1},
        "pendente: início da esquiva com Passo em Eco", "Eco: zumbido curto subindo."),
    "card_passo_eco_explode": (["sfx_carta_passo_eco_explode"], "esq", 3, {"max_voices": 2, "cooldown_s": 0.1},
        "pendente: a explosão do Passo em Eco, 0,4 s depois", "Eco: estalo oco."),
    "card_rastro_ferrugem_arrasto": (["sfx_carta_rastro_ferrugem_arrasto"], "esq", 5, {"max_voices": 1},
        "pendente: a esquiva com Rastro de Ferrugem deixa o rastro", "Ferrugem: arrasto metálico áspero de 0,3 s."),
    "card_rastro_ferrugem_chiado": (["sfx_carta_rastro_ferrugem_chiado"], "esq", 10,
        {"max_voices": 1, "cooldown_s": 0.5, "positional": True},
        "pendente: alguém pisa no rastro de ferrugem (no máximo 1 a cada 0,5 s)", "Ferrugem: chiado baixo."),
    "combo_estilhaco": (["sfx_combo_estilhaco"], "golpe", 3, {"max_voices": 2, "cooldown_s": 0.1},
        "pendente: o combo Estilhaço consome as pilhas de ferrugem", "Pausa+Ferrugem: vidro e metal quebrando juntos, seco."),
    "combo_tempo_guardado": (["sfx_combo_tempo_guardado"], "esp", 5, {"max_voices": 1},
        "pendente: o inimigo Parado acaba e o dano guardado volta (Tempo Guardado)", "Pausa+Eco: mola segurada que dispara num estalo duplo."),
    "combo_pos_imagem_armar": (["sfx_combo_pos_imagem_armar"], "esq", 6, {"max_voices": 1},
        "pendente: a esquiva arma a Pós-imagem", "Pressa+Eco: zumbido agudo curto."),
    "combo_pos_imagem_golpe": (["sfx_combo_pos_imagem_golpe"], "golpe", 4, {"max_voices": 2, "cooldown_s": 0.1},
        "pendente: o corte fantasma de 0,35 s da Pós-imagem", "Pressa+Eco: duplo golpe cortante."),
    "combo_friccao_pulso": (["sfx_combo_friccao_pulso"], "golpe", 7,
        {"max_voices": 3, "cooldown_s": 0.08, "positional": True, "max_distance_px": 1000},
        "pendente: pulso acelerado (0,33 s) da Fricção; no lugar do card_lamina_corroida_pulso", "Pressa+Ferrugem: engrenagem raspando, mais curto que o pulso."),
}


def main():
    s = open(P, "rb").read().decode("utf-8")
    if "card_golpe_arrastado" in s:
        sys.exit("já está no manifesto")
    out = []
    medidas = {}
    for nome, (arqs, base, abaixo, extra, sinal, nota) in EV.items():
        raw = max(C.m100(C.P.load(SFX + a + ".wav")) for a in arqs)
        alvo = BASE[base] - abaixo                       # m100 desejado já no nível do jogo
        # nível do jogo = arquivo + sample_volume_db + barramento SFX (0) + Master (-3)
        sv = round((alvo - raw + 3.0) * 2) / 2
        vol = sv + 3.0
        medidas[nome] = {"m100_arquivo": round(raw, 1), "sample_volume_db": sv, "m100_no_jogo": round(raw + sv - 3.0, 1),
                         "abaixo_da_base_db": round(raw + sv - 3.0 - BASE[base], 1), "base": base}
        L = ["    \"%s\": {" % nome, "      \"files\": [", ",\n".join('        "%s%s.wav"' % (SFX, a) for a in arqs), "      ],",
             '      "bus": "SFX",', '      "volume_db": %.1f,' % vol, '      "playback": "sample",', '      "sample_volume_db": %.1f,' % sv]
        for k, v in extra.items():
            L.append('      "%s": %s,' % (k, json.dumps(v)))
        if "positional" not in extra:
            L.append('      "positional": false,')
        L += ['      "signal": %s,' % json.dumps(sinal, ensure_ascii=False), '      "priority": 1,', '      "_note": %s' % json.dumps(nota, ensure_ascii=False), "    }"]
        out.append("\n".join(L))
    marca = '    }\n  },\n  "music": {'
    assert s.count(marca) == 1
    s = s.replace(marca, "    },\n" + ",\n".join(out) + "\n  },\n  \"music\": {")
    json.loads(s)
    open(P, "wb").write(s.encode("utf-8"))
    json.dump(medidas, open(os.path.join(C.ROOT, "tools", "audio", "medidas_cartas2_manifesto.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("ok:", len(out), "eventos")
    for k, v in medidas.items():
        print(k, v)


main()
