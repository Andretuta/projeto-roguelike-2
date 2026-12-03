#!/usr/bin/env python3
"""instalar_na_copia.py - poe as pecas da prova 3 na COPIA do projeto (nunca no oficial) para fotografar.

  python -I instalar_na_copia.py --copia E:/TIMERUSH-rascunhos-ambiente/projeto-copia --pecas <pasta com as pecas>

Cada peca vai para assets/art/environment/n1/ da copia (ou a raiz, para o peso). O arquivo de hoje que sai do caminho
e movido para <copia>/../originais_copia/ (a copia nao e o oficial, mas nada e apagado). Cor com o .import do arquivo
de hoje (compressao do projeto); normal sem .import (a Godot cria um sem perda)."""
import argparse
import os
import shutil

ap = argparse.ArgumentParser()
ap.add_argument("--copia", required=True)
ap.add_argument("--pecas", required=True)
a = ap.parse_args()
env = os.path.join(a.copia, "assets", "art", "environment")
orig = os.path.join(os.path.dirname(os.path.abspath(a.copia)), "originais_copia")
os.makedirs(orig, exist_ok=True)

# arquivo da prova -> (pasta de destino dentro de environment, arquivo antigo a retirar se mudou tamanho)
MAPA = {
    "env_torre01_piso_laje_tile_1024.png": ("n1", "env_torre01_piso_laje_tile_2048.png"),
    "env_torre01_piso_b_tile_1024.png": ("n1", None),
    "env_torre01_piso_c_tile_1024.png": ("n1", None),
    "env_n1_mostrador_iv_2048.png": ("", None),
    "env_pilar_torre01_192x448.png": ("n1", None),
    "env_n1_peso_grande_224x239.png": ("", None),
}
for nome in sorted(os.listdir(a.pecas)):
    if not nome.endswith(".png"):
        continue
    cor = nome.replace("_n_", "_") if "_n_" in nome else nome
    if cor not in MAPA:
        print("ignorado", nome)
        continue
    sub, antigo = MAPA[cor]
    pasta = os.path.join(env, sub)
    if antigo:
        for base_ant in (antigo, antigo.replace("_tile_", "_tile_n_") if "_tile_" in antigo else None):
            if not base_ant:
                continue
            for suf in ("", ".import"):
                p = os.path.join(pasta, base_ant + suf)
                if os.path.exists(p):
                    shutil.move(p, os.path.join(orig, base_ant + suf))
    # se existir o .import original de hoje em originais_copia (para cor, nao normal), restaura para manter compressao lossy
    if "_n_" not in nome:
        imp_dest = os.path.join(pasta, nome + ".import")
        imp_orig = os.path.join(orig, nome + ".import")
        if not os.path.exists(imp_dest) and os.path.exists(imp_orig):
            shutil.copy2(imp_orig, imp_dest)
        elif not os.path.exists(imp_dest) and nome == "env_n1_mostrador_iv_2048.png":
            # usa o .import do piso_laje como modelo de compressao lossy WebP 0.7 (regra do orcamento para cor de cenario)
            modelo = os.path.join(env, "n1", "env_torre01_piso_laje_tile_1024.png.import")
            if os.path.exists(modelo):
                txt = open(modelo, encoding="utf-8").read()
                linhas = [l for l in txt.splitlines() if not l.startswith(("uid=", "path=", "dest_files="))]
                txt = "\n".join(linhas).replace("n1/env_torre01_piso_laje_tile_1024.png", nome) + "\n"
                open(imp_dest, "w", encoding="utf-8").write(txt)
    dest = os.path.join(pasta, nome)
    if os.path.exists(dest) and not os.path.exists(os.path.join(orig, nome)):
        shutil.copy2(dest, os.path.join(orig, nome))
    shutil.copy2(os.path.join(a.pecas, nome), dest)
    print("instalado", dest)
