"""Dois arquivos de escuta (lote 1 = 12 eventos de carta/oferta ligados em 02/12; lote 2 = 16 eventos novos de cartas,
combos e inimigos): cada arquivo de som uma vez, em sequência, 0,4 s de silêncio entre eles, no volume do manifesto
(sample_volume_db + barramento + Master, com um ganho comum por arquivo para o pico mais alto ficar em -3 dBFS).
Só grava arquivos. Uso (raiz do projeto): python -I tools/audio/escuta_lotes.py
Saída: production/qa/evidence/sons-cartas/rodada-1/lote{1,2}_escuta.{wav,ogg} e lote{1,2}_ordem.txt
"""
import os
import sys

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import previa_cartas as C  # noqa: E402

LOTES = {
    1: ["ui_card_na_hora", "ui_card_sobe_nivel", "ui_card_troca", "ui_vaga_acende", "card_mao_ligeira_fio",
        "card_passo_duplo_segundo", "card_passo_duplo_carga", "card_badalada_dupla_eco", "card_lamina_corroida_pulso",
        "card_lamina_corroida_pega", "card_badalada_muda_para", "card_badalada_muda_solta"],
    2: ["card_golpe_arrastado", "card_golpe_arrastado_trava", "card_golpe_eco_fantasma", "card_badalada_rapida_faisca",
        "card_badalada_rapida_pronta", "card_badalada_oxidante_anel", "card_instante_perfeito", "card_passo_eco_armar",
        "card_passo_eco_explode", "card_rastro_ferrugem_arrasto", "card_rastro_ferrugem_chiado", "combo_estilhaco",
        "combo_tempo_guardado", "combo_pos_imagem_armar", "combo_pos_imagem_golpe", "combo_friccao_pulso",
        "hero_dodge_close", "enemy_cordacurta_recover", "enemy_atirador_projectile_stick", "boss_vigia_stab_land"],
}
SIL = 0.4

for n, eventos in LOTES.items():
    pecas, linhas, t = [], [], 0.0
    for ev in eventos:
        e = C.M["events"][ev]
        for k, f in enumerate(e["files"]):
            y = C.som(ev, k)
            linhas.append("%6.1f s  %-34s %-44s %.2f s  %+.1f dB de jogo" % (t, ev, os.path.basename(f), len(y) / C.SR, C.ganho_db(ev)))
            pecas += [y, np.zeros((int(SIL * C.SR), 2))]
            t += len(y) / C.SR + SIL
    todo = np.concatenate(pecas)
    gc = -3.0 - C.pico(todo)
    out = todo * C.dbg(gc)
    base = os.path.join(C.EVID, "lote%d_escuta" % n)
    wavfile.write(base + ".wav", C.SR, (out * 32767).astype(np.int16))
    C.P.enc(out * 0.89 / max(np.abs(out).max(), 1e-9), base + ".ogg")
    with open(os.path.join(C.EVID, "lote%d_ordem.txt" % n), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("Lote %d: %d sons, um depois do outro, %.1f s de silêncio entre eles, %.1f s no total.\n" % (n, len(linhas), SIL, t))
        fh.write("Nível de cada som = o do manifesto no jogo; ganho comum do arquivo todo: %+.1f dB.\n" % gc)
        fh.write("Todos de amostras reais CC0 montadas por código; nenhum gerado por IA. Ninguém ouviu ainda.\n\n")
        fh.write("começa   evento                             arquivo                                      duração  nível\n")
        fh.write("\n".join(linhas) + "\n")
    print("lote", n, len(linhas), "sons", round(t, 1), "s")
