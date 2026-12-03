#!/bin/bash
# fotos.sh <rodada> <driver> [modo]   ex: fotos.sh r2 opengl3 casa|arena
R=$1; DRV=${2:-opengl3}; MODO=${3:-casa}
if [ "$MODO" = arena ]; then ARGS="--modo=arena --room=mostrador_iv --seed=42"; else ARGS="--room=casa_pesos_1 --seed=42"; fi
for d in hoje:projeto-hoje 3d:projeto-copia; do IFS=: read n pr <<< "$d"
  cd /e/TIMERUSH-rascunhos-ambiente/$pr && python -I tools/run_hidden.py --timeout 280 -- --windowed --resolution 1280x720 --rendering-driver $DRV res://harness/sala3d_jogo.tscn -- --shots=E:/TIMERUSH-rascunhos-ambiente/fotos/${R}_${MODO}_${DRV}_$n $ARGS 2>&1 | grep "sala3d\|run_hidden\|ERROR\|RECUSADO"
done
