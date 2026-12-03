#!/bin/bash
# roda_render_v2.sh <glb> <saida> <anims> <dirs> [kv extra...]
# Render 4x do heroi v2 (escala de ossos 1.0, v2=1: sem crista de mecha nem clareamento de costas da v1),
# mesmos parametros da etapa 5 (ataque1 5b, ataque3 giro_se=5). Boneco = 150k tri, esqueleto Tripo, textura retocada.
cd /c/Users/andre/OpenBot/Shared/projeto-roguelike-2
P=production/qa/tripo-heroi/v2-jogo-2026-12-01
G=$1; O=$2; A=$3; D=$4; shift 4
M=assets/art/concept/movimento-livre/mixamo
/e/ferramentas/blender-5.2.5-windows-x64/blender.exe -b --factory-startup -P $P/render/ferramentas/render_v2_e5.py -- ferr=tools/blender concept=assets/art/concept/tripo-heroi glb=$G saida=$O anims=$A dirs=$D ss=4 \
  v2=1 rest_braco=26 limpa_pesos=0 cabeca=1 tronco=1 perna=1 braco=1 mao=1 pe=1 \
  $(cat $P/render/ferramentas/parametros_e4.txt | tr '\n' ' ') \
  a1_fonte=1,49.4,49.4,51.3,54,57.2,59.15,59.9,60.4,60.9,61.3,75 a1_idle_w=1,0.5,0,0,0,0,0,0,0.1,0.35,0.65,1 a3_giro_se=5 \
  "mixamo_fbx=$M/Standing Melee Attack Horizontal.fbx;$M/Stable Sword Inward Slash.fbx;$M/Great Sword Slash - Downward.fbx" mixamo_nomes=STANDING_H,STABLE_IN,GS_DOWN "$@" > $O.log 2>&1
grep -E "Traceback|Error|E4_ERRO" $O.log | head -5; grep -A8 Traceback $O.log | head -14
