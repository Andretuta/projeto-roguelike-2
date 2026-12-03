#!/bin/bash
C=/e/TIMERUSH-rascunhos-at/cartas-vfx/projeto-copia
L=/e/TIMERUSH-rascunhos-at/cartas-vfx/logs4
mkdir -p $L
cd $C
roda() {  # cena versao driver extra
  timeout 300 python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 --rendering-driver $3 res://tests/playtest/cartas_vfx/cartas_jogo.tscn -- --room=casa_pesos_1 --sem-salvar --cena=$1 $4 --shots=res://fotos_cartas/$1_$2_$3 > $L/$1_$2_$3.log 2>&1
  echo "$1 $2 $3 $(grep -E 'cartas_vfx\] fim|run_hidden:' $L/$1_$2_$3.log | tr '\n' ' ')"
}
for drv in opengl3 opengl3_angle; do
  for cena in mao passo dupla lamina muda; do roda $cena sem $drv --carta=nenhuma; roda $cena com $drv ""; done
  roda aviso sem $drv --carta=nenhuma; roda aviso com $drv ""
  roda oferta com $drv ""
done
echo FIM_CARTAS2
