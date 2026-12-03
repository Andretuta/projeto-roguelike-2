#!/bin/bash
# gera os 3 chaos (Blender -b) e passa para cor+normal; saida em E:/TIMERUSH-rascunhos-ambiente/pos3
cd /c/Users/andre/OpenBot/Shared/projeto-roguelike-2
F=production/qa/ambiente-3d/prova3/ferramentas
B=/e/ferramentas/blender-5.2.5-windows-x64/blender.exe
R=E:/TIMERUSH-rascunhos-ambiente
for pair in "chao:laje:2048" "chao_b:b:1024" "chao_c:c:1024"; do
  IFS=: read v n t <<< "$pair"
  timeout 900 $B -b --factory-startup --python "$PWD/$F/ambiente3d.py" -- peca=$v saida=$R/render3 escala=2 fontes="$PWD/assets/art/concept/ambiente-3d/fontes" 2>&1 | grep "AMB3D_OK\|Error\|Traceback"
  python -I $F/pos_ambiente3d.py --passes $R/render3/$v --saida $R/pos3/piso_${n}_$t.png --normal $R/pos3/piso_${n}_n_$t.png --alvo assets/art/environment/n1/env_torre01_piso_${n}_tile_1024.png --relatorio $R/pos3/$v.json > /dev/null
done
echo feito
