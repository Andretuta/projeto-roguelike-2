# roda_tudo_atirador.ps1 - Atirador 3D: pesos -> textura das costas -> render 4x (46 quadros, 2 lados) -> acabamento -> atlas -> medidas.
# Sem janela (Blender -b --factory-startup; Python -I). Rascunho pesado vai para E:\TIMERUSH-rascunhos-anim3d\atirador\.
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$A = "$ROOT\production\qa\tripo-inimigos\atirador"
$F = "$A\ferramentas"
$E = "E:\TIMERUSH-rascunhos-anim3d\atirador"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$SRC = "$ROOT\assets\art\concept\tripo-inimigos\atirador_esqueleto_tripo_v1_meshopt.glb"
$ANIMS = "idle:4,andar:4,aviso:4,ataque:3,dano:2,morte:6"   # quadros de assets/data/actor_sprites.json (atirador_ponteiros)
New-Item -ItemType Directory -Force -Path "$E\tex", "$E\render4x", "$E\pos", "$A\render\atlas" | Out-Null

Write-Host "[1/6] Pesos do casaco e da besta..."
& $BL -b --factory-startup --python "$F\conserta_pesos_atirador.py" -- $SRC "$A\atirador_esqueleto_pesos_v1.glb" "$A\relatorio_pesos.json" > "$E\pesos.log" 2>&1
Write-Host "[2/6] Textura das costas..."
& $BL -b --factory-startup --python "$F\extrai_uv.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$E\tex" > "$E\uv.log" 2>&1
python -I "$F\retextura_costas.py" "$E\tex" "$A\textura_atirador_costas_2048.png" "$A\medidas_textura_costas.json"
& $BL -b --factory-startup --python "$F\aplica_textura.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$A\textura_atirador_costas_2048.png" "$A\atirador_pesos_textura_v1.glb" > "$E\aplica.log" 2>&1
Write-Host "[3/6] Render 4x..."
powershell -NoProfile -File "$F\roda_render_atirador.ps1" -Glb "$A\atirador_pesos_textura_v1.glb" -Saida "$E\render4x" -Extra "pivo_y=228"
Write-Host "[4/6] Acabamento e atlas..."
python -I "$F\pos_atirador.py" --render "$E\render4x" --saida "$E\pos" --anims $ANIMS --nitidez 1.2 > "$E\pos.log" 2>&1
Copy-Item "$E\pos\atlas_recortado\char_atirador_atlas_unico*" "$A\render\atlas\" -Force
Write-Host "[5/6] Medidas de luz..."
python -I "$F\mede_luz.py" "$E\pos\tiras_grade" "$A\medidas_luz.json"
Write-Host "[6/6] arte_qc no atlas..."
python -I "$ROOT\tools\arte_qc.py" "$A\render\atlas\char_atirador_atlas_unico.png"
Write-Host "RODA_TUDO_ATIRADOR_OK"
