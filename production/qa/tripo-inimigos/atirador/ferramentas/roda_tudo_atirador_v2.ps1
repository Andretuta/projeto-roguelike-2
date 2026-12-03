# roda_tudo_atirador_v2.ps1 - rodada do Diretor de Arte (01/12/2026): pose de mira nova, costas/mostrador/ferro novos, teto de cor, andar, morte.
# Sem janela (Blender -b --factory-startup; Python -I). Rascunho pesado no E:. Parte do GLB de pesos ja consertado (atirador_esqueleto_pesos_v1.glb).
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$A = "$ROOT\production\qa\tripo-inimigos\atirador"
$F = "$A\ferramentas"
$E = "E:\TIMERUSH-rascunhos-anim3d\atirador"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$ANIMS = "idle:4,andar:4,aviso:4,ataque:3,dano:2,morte:6"
New-Item -ItemType Directory -Force -Path "$E\tex2", "$E\render4x_v2", "$E\pos_v2", "$A\render\atlas" | Out-Null
Write-Host "[1/6] Textura v2 (costas, mostrador, ferro da frente)..."
& $BL -b --factory-startup --python "$F\extrai_uv2.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$E\tex2" > "$E\uv2.log" 2>&1
python -I "$F\retextura_v2.py" "$E\tex2" "$A\textura_atirador_v2_2048.png" "$A\medidas_textura_v2.json"
& $BL -b --factory-startup --python "$F\aplica_textura.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$A\textura_atirador_v2_2048.png" "$A\atirador_pesos_textura_v2.glb" > "$E\aplica2.log" 2>&1
Write-Host "[2/6] Render 4x..."
powershell -NoProfile -File "$F\roda_render_atirador.ps1" -Glb "$A\atirador_pesos_textura_v2.glb" -Saida "$E\render4x_v2" -Extra "pivo_y=228"
Write-Host "[3/6] Teto de cor (latao <= #A8803A, geral <= #B9B2A0)..."
python -I "$F\teto_cor_toon.py" "$E\render4x_v2" 58 72
Write-Host "[4/6] Acabamento e atlas..."
python -I "$F\pos_atirador.py" --render "$E\render4x_v2" --saida "$E\pos_v2" --anims $ANIMS --nitidez 1.2 > "$E\pos_v2.log" 2>&1
Copy-Item "$E\pos_v2\atlas_recortado\char_atirador_atlas_unico*" "$A\render\atlas\" -Force
Write-Host "[5/6] Medidas de luz..."
python -I "$F\mede_luz.py" "$E\pos_v2\tiras_grade" "$A\medidas_luz_v2.json"
Write-Host "[6/6] arte_qc no atlas..."
python -I "$ROOT\tools\arte_qc.py" "$A\render\atlas\char_atirador_atlas_unico.png"
Write-Host "RODA_TUDO_V2_OK"
