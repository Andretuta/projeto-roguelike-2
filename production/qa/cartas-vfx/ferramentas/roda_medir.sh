#!/bin/bash
C=/e/TIMERUSH-rascunhos-at/cartas-vfx/projeto-copia
L=/e/TIMERUSH-rascunhos-at/cartas-vfx/logs_medir
mkdir -p $L; cd $C
for drv in opengl3 opengl3_angle; do for cena in mao passo dupla lamina muda aviso; do for v in sem com; do
  extra=""; [ $v = sem ] && extra=--carta=nenhuma
  timeout 300 python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 --rendering-driver $drv res://tests/playtest/cartas_vfx/cartas_jogo.tscn -- --room=casa_pesos_1 --sem-salvar --cena=$cena $extra --medir --shots=res://medir_cartas/${cena}_${v}_$drv > $L/${cena}_${v}_$drv.log 2>&1
  echo "$cena $v $drv $(grep -E 'cartas_vfx\] fim|run_hidden:' $L/${cena}_${v}_$drv.log | tr '\n' ' ')"
done; done; done
echo FIM_MEDIR
