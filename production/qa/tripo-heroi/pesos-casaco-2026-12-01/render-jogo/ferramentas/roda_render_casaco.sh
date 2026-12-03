#!/bin/bash
# roda_render_casaco.sh <saida> <anims> <dirs> [kv extra...]
# Render 4x do heroi com o GLB de casaco consertado (liga_ossos_casaco ligado), parametros da etapa 5 (ataque1 5b, ataque3 giro_se=5).
# Depois: pos_e3.py --protege-ciano 0.7 --cabecas <json> e reempacota_e3.py (ver NOTA_TROCA_OFICIAL.md).
cd /c/Users/andre/OpenBot/Shared/projeto-roguelike-2
P=production/qa/tripo-heroi/pesos-casaco-2026-12-01
O=$1; A=$2; D=$3; shift 3
M=assets/art/concept/movimento-livre/mixamo
/e/ferramentas/blender-5.2.5-windows-x64/blender.exe -b --factory-startup -P $P/render-jogo/ferramentas/render_casaco_e5.py -- ferr=tools/blender concept=assets/art/concept/tripo-heroi glb=$P/heroi_casaco_consertado_v1_meshopt.glb saida=$O anims=$A dirs=$D ss=4 \
  $(cat $P/render-jogo/ferramentas/parametros_e4.txt | tr '\n' ' ') \
  a1_fonte=1,49.4,49.4,51.3,54,57.2,59.15,59.9,60.4,60.9,61.3,75 a1_idle_w=1,0.5,0,0,0,0,0,0,0.1,0.35,0.65,1 a3_giro_se=5 limpa_pesos=0 \
  "mixamo_fbx=$M/Standing Melee Attack Horizontal.fbx;$M/Stable Sword Inward Slash.fbx;$M/Great Sword Slash - Downward.fbx" mixamo_nomes=STANDING_H,STABLE_IN,GS_DOWN "$@" > $O.log 2>&1
grep -E "Traceback|Error|E4_ERRO" $O.log | head -5
