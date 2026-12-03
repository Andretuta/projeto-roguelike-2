# -*- coding: utf-8 -*-
"""Troca de cor em lote das pecas do kit torre01 para os niveis 1 e 2 (copias em production/qa/arte-qc/niveis/nN/).
Roda da raiz do projeto: python -I tools/niveis_lote.py. Nao toca em assets/. So recolore o que tem pedra azulada suficiente."""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

RAIZ = r"C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import arte_qc  # noqa: E402
import niveis_paleta as np_  # noqa: E402

ENV = os.path.join(RAIZ, "assets", "art", "environment")
SAIDA = os.path.join(RAIZ, "production", "qa", "arte-qc", "niveis")

# (arquivo sem .png, alvo): alvo = nome da cor do nivel ("piso", "parede", "apoio") ou tupla (L, C, h)
PECAS = [
    ("env_torre01_parede_alta_a_tile_1152x1152", "parede"),
    ("env_torre01_parede_alta_b_tile_1152x1152", "parede"),
    ("env_torre01_parede_lisa_tile_1152x256", "parede"),
    ("env_torre01_parede_rodape_512x46", "parede"),
    ("env_torre01_parede_friso_512x40", "parede"),
    ("env_torre01_parede_pilastra_alta_260x1152", "parede"),
    ("env_torre01_parede_pilastra_tile_84x978", "parede"),
    ("env_torre01_parede_janela_alta_moldura_320x588", "parede"),
    ("env_torre01_parede_janela_alta_320x588", "parede"),
    ("env_torre01_parede_porta_264x338", "parede"),
    ("env_torre01_parede_portao_elevador_416x398", "parede"),
    ("env_torre01_parede_placa_124x230", "parede"),
    ("env_torre01_parede_estandarte_150x272", "parede"),
    ("env_torre01_parede_mecanismo_a_256", "parede"),
    ("env_torre01_parede_mecanismo_b_256", "parede"),
    ("env_torre01_massa_tile_512", "parede"),
    ("env_torre01_tampo_blocos_tile_1024x96", "parede"),
    ("env_torre01_parede_frente_arcos_tile_768x448", "parede"),
    ("env_torre01_quina_128x488", "parede"),
    ("env_pilar_torre01_192x448", "parede"),
    ("env_torre01_piso_tile_1024", "piso"),
    ("env_torre01_piso_b_tile_1024", "piso"),
    ("env_torre01_piso_c_tile_1024", "piso"),
    ("env_torre01_piso_laje_tile_1024", "piso"),
    ("env_torre01_piso_chapa_tile_1024", "piso"),
    ("env_torre01_piso_madeira_tile_1024", "piso"),
    ("env_torre01_teto_viga_tile_1024x256", "parede"),
    ("env_torre01_decal_medalhao_640", "piso"),
    ("env_torre01_decal_elevador_512", "piso"),
    ("env_torre01_decal_ralo_a_128", "piso"),
    ("env_caixote_torre01_106x118", "parede"),
    ("env_contrapeso_torre01_94x120", "parede"),
    ("env_poco_pendulo_512x1536", "parede"),
    ("env_poco_trilho_tile_64x192", "parede"),
    ("env_torre01_lateral_ferro_512x32", "parede"),
]
# vista da janela (o ceu muda com a hora): alvos proprios
VISTA = "env_torre01_vista_tile_512"
# pecas que o arte_qc reprova com a cor cheia do nivel (vermelho de perigo no cenario): croma menor so nelas
EXCECAO = {(2, "env_torre01_parede_portao_elevador_416x398"): (30.0, 9.0, 62.0)}
VISTA_ALVO = {1: (36.0, 9.0, 232.0), 2: (62.0, 22.0, 82.0)}


def pedra_pct(caminho):
    a = np.asarray(Image.open(caminho).convert("RGBA"))
    vis = a[..., 3] > 128
    if vis.sum() == 0:
        return 0.0
    L = arte_qc.lab(a[..., :3].reshape(-1, 3)).reshape(a.shape[:2] + (3,))
    return float(((L[..., 2] < 4.0) & vis).sum() / vis.sum())


def lote(nivel):
    d = np_.NIVEIS[nivel]
    pasta = os.path.join(SAIDA, "n%d" % nivel)
    os.makedirs(pasta, exist_ok=True)
    rel = []
    for nome, alvo in PECAS + [(VISTA, "vista")]:
        src = os.path.join(ENV, nome + ".png")
        if not os.path.exists(src):
            rel.append(dict(arquivo=nome, feito=False, motivo="nao existe"))
            continue
        pct = pedra_pct(src)
        if pct < 0.30:
            rel.append(dict(arquivo=nome, feito=False, motivo="pouca pedra azulada (%.0f%%): fica como esta" % (100 * pct)))
            continue
        a = VISTA_ALVO[nivel] if alvo == "vista" else EXCECAO.get((nivel, nome), d[alvo])
        r = np_.recolore(src, a, protege_latao=(alvo != "vista"))
        Image.fromarray(r, "RGBA").save(os.path.join(pasta, nome + ".png"))
        rel.append(dict(arquivo=nome, feito=True, alvo=alvo, alvo_lch=list(map(float, a)), pedra_pct=round(100 * pct)))
    json.dump(rel, open(os.path.join(pasta, "relatorio_recolore.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return rel


if __name__ == "__main__":
    for n in (1, 2):
        r = lote(n)
        print("nivel", n, "feitas", sum(1 for x in r if x["feito"]), "de", len(r))
        for x in r:
            if not x["feito"]:
                print("  fica:", x["arquivo"], "-", x["motivo"])
