# roda_tudo_atirador_v4_alt_quente.ps1 - ALTERNATIVA mais quente do ferro da frente (base #5C5658, sombra #4A4448, luz #6B7285 so nas bordas).
# Igual ao v3, mas o atlas vai para render\atlas_alt_ferro_mais_quente\ (NAO mexe em render\atlas\). Sem janela. Rascunho no E:.
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$A = "$ROOT\production\qa\tripo-inimigos\atirador"
$F = "$A\ferramentas"
$E = "E:\TIMERUSH-rascunhos-anim3d\atirador"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$ANIMS = "idle:4,andar:4,aviso:4,ataque:3,dano:2,morte:6"
$SAIDA = "$A\render\atlas_alt_ferro_mais_quente"
New-Item -ItemType Directory -Force -Path "$E\tex2", "$E\render4x_v4", "$E\pos_v4", $SAIDA | Out-Null
Write-Host "[1/6] Textura v4..."
& $BL -b --factory-startup --python "$F\extrai_uv2.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$E\tex2" > "$E\uv4.log" 2>&1
python -I "$F\retextura_v2.py" "$E\tex2" "$A\textura_atirador_v4_2048.png" "$A\medidas_textura_v4.json" f_base=#5C5658 f_sombra=#4A4448 luz_de=0.8
& $BL -b --factory-startup --python "$F\aplica_textura.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$A\textura_atirador_v4_2048.png" "$A\atirador_pesos_textura_v4.glb" > "$E\aplica4.log" 2>&1
Write-Host "[2/6] Render 4x..."
powershell -NoProfile -File "$F\roda_render_atirador.ps1" -Glb "$A\atirador_pesos_textura_v4.glb" -Saida "$E\render4x_v4" -Extra "pivo_y=228"
Write-Host "[3/6] Teto de cor no render..."
python -I "$F\teto_cor_toon.py" "$E\render4x_v4" 58 72
Write-Host "[4/6] Acabamento, teto nas tiras e no atlas..."
python -I "$F\pos_atirador.py" --render "$E\render4x_v4" --saida "$E\pos_v4" --anims $ANIMS --nitidez 1.2 > "$E\pos_v4.log" 2>&1
python -I "$F\teto_cor_toon.py" "$E\pos_v4\tiras_grade" 58 72 "char_atirador_*_256.png"
python -I "$F\teto_cor_toon.py" "$E\pos_v4\atlas_recortado" 58 72 "char_atirador_atlas_unico.png"
Copy-Item "$E\pos_v4\atlas_recortado\char_atirador_atlas_unico*" "$SAIDA\" -Force
Write-Host "[5/6] Medidas de luz..."
python -I "$F\mede_luz.py" "$E\pos_v4\tiras_grade" "$A\medidas_luz_v4.json"
Write-Host "[6/6] arte_qc no atlas..."
python -I "$ROOT\tools\arte_qc.py" "$SAIDA\char_atirador_atlas_unico.png"
Write-Host "RODA_TUDO_V4_OK"
