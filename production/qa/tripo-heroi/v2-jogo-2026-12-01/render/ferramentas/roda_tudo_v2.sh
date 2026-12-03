#!/bin/bash
# roda_tudo_v2.sh <pasta_E_de_rascunho>  : render 4x dos 176 quadros -> acabamento -> atlas -> provas (hoje x v2) -> arte_qc
# Todo o pesado vai para a pasta E: informada. Sem janela (Blender -b; so Python).
S=/c/Users/andre/OpenBot/Shared/projeto-roguelike-2
R=production/qa/tripo-heroi/v2-jogo-2026-12-01
E=$1; PY=/c/Users/andre/AppData/Local/Programs/Python/Python313/python.exe
A=idle:12,corrida:10,ataque1:12,ataque2:12,ataque3:16,esquiva:6,morte:20
cd $S
bash $R/render/ferramentas/roda_render_v2.sh $R/malha/heroi_v2b_150k_esqueleto_tex.glb $E/render4x idle,corrida,ataque1,ataque2,ataque3,esquiva,morte se,ne || exit 1
$PY -I $R/render/ferramentas/cabecas_do_info.py $E/render4x/info_e2.json $E/cabecas.json
$PY -I $R/render/ferramentas/pos_e3.py --render $E/render4x --saida $E/pos --anims $A --protege-ciano 0.7 --cabecas $E/cabecas.json > $E/pos.log 2>&1 || exit 2
mkdir -p $E/troca_vazia
$PY -I $R/render/ferramentas/reempacota_e3.py --tiras $E/pos/tiras_grade --troca $E/troca_vazia --anims $A --saida $R/render/atlas || exit 3
O=assets/art/characters/char_heroi_atlas_unico.json
$PY -I $R/render/ferramentas/compara_v2.py --oficial $O --novo $R/render/atlas/char_heroi_atlas_unico.json --info-e2 $E/render4x/info_e2.json --cabecas $E/cabecas.json --saida $R/provas/comp || exit 4
$PY -I $R/render/ferramentas/prova_v2.py $O $R/render/atlas/char_heroi_atlas_unico.json $R/provas || exit 5
$PY -I tools/arte_qc.py $R/render/atlas/char_heroi_atlas_unico.png --saida $R/provas/qc_v2 > $E/arte_qc.log 2>&1
echo TUDO_OK > $E/FIM.txt
