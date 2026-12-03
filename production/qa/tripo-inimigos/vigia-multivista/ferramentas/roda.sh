#!/bin/bash
# uso: roda.sh <nome>   (monta GLB com mesh_new.npz + tex_new.png, fotos 6 lados e zooms)
N=$1
B="/e/ferramentas/blender-5.2.5-windows-x64/blender.exe"
G=/c/Users/andre/OpenBot/Shared/projeto-roguelike-2/assets/art/concept/tripo-inimigos/vigia_modelo_tripo_multivista_v1_meshopt.glb
T=/c/Users/andre/OpenBot/Shared/projeto-roguelike-2/production/qa/tripo-heroi/v2-modelo-2026-12-01/ferramentas
cd /e/TIMERUSH-rascunhos-anim3d/vigia_mv
$B -b --factory-startup --python monta.py -- $G mesh_new.npz ${2:-tex_new.png} $N.glb 2>&1 | grep -E "MONTA|rror"
$B -b --factory-startup --python $T/fotos_modelo.py -- $N.glb f_$N $N 2>&1 | grep -E "rror"
python $T/folha.py f_$N $N
$B -b --factory-startup --python foto_cam.py -- $N.glb z_$N head_f:1,0,0.15:0,0,0.38:0.4 head_34:0.7,0.7,0.25:0,0,0.35:0.5 head_b:-1,-0.3,0.2:0,0,0.38:0.4 blades:0.6,0.7,0.2:0,0.28,-0.2:0.45 pend:0.6,-0.7,0.2:0,-0.4,-0.25:0.45 2>&1 | grep -E "rror"
