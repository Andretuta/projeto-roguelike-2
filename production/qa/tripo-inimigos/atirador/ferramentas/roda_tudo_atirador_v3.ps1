# roda_tudo_atirador_v3.ps1 - ferro quente na frente (base #565560, sombra #484650, luz #6B7285 so nas bordas), pedido do Diretor de Arte (01/12/2026).
# Igual ao v2 (pose de mira, costas, mostrador, teto de cor, andar, morte); so muda a textura da frente. Sem janela. Rascunho no E:.
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$A = "$ROOT\production\qa\tripo-inimigos\atirador"
$F = "$A\ferramentas"
$E = "E:\TIMERUSH-rascunhos-anim3d\atirador"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$ANIMS = "idle:4,andar:4,aviso:4,ataque:3,dano:2,morte:6"
New-Item -ItemType Directory -Force -Path "$E\tex2", "$E\render4x_v3", "$E\pos_v3", "$A\render\atlas" | Out-Null
Write-Host "[1/6] Textura v3..."
& $BL -b --factory-startup --python "$F\extrai_uv2.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$E\tex2" > "$E\uv3.log" 2>&1
python -I "$F\retextura_v2.py" "$E\tex2" "$A\textura_atirador_v3_2048.png" "$A\medidas_textura_v3.json" f_base=#565560 f_sombra=#484650 luz_de=0.8
& $BL -b --factory-startup --python "$F\aplica_textura.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$A\textura_atirador_v3_2048.png" "$A\atirador_pesos_textura_v3.glb" > "$E\aplica3.log" 2>&1
Write-Host "[2/6] Render 4x..."
powershell -NoProfile -File "$F\roda_render_atirador.ps1" -Glb "$A\atirador_pesos_textura_v3.glb" -Saida "$E\render4x_v3" -Extra "pivo_y=228"
Write-Host "[3/6] Teto de cor no render..."
python -I "$F\teto_cor_toon.py" "$E\render4x_v3" 58 72
Write-Host "[4/6] Acabamento, teto nas tiras e no atlas, atlas..."
python -I "$F\pos_atirador.py" --render "$E\render4x_v3" --saida "$E\pos_v3" --anims $ANIMS --nitidez 1.2 > "$E\pos_v3.log" 2>&1
python -I "$F\teto_cor_toon.py" "$E\pos_v3\tiras_grade" 58 72 "char_atirador_*_256.png"
python -I "$F\teto_cor_toon.py" "$E\pos_v3\atlas_recortado" 58 72 "char_atirador_atlas_unico.png"
Copy-Item "$E\pos_v3\atlas_recortado\char_atirador_atlas_unico*" "$A\render\atlas\" -Force
Write-Host "[5/6] Medidas de luz..."
python -I "$F\mede_luz.py" "$E\pos_v3\tiras_grade" "$A\medidas_luz_v3.json"
Write-Host "[6/6] arte_qc no atlas..."
python -I "$ROOT\tools\arte_qc.py" "$A\render\atlas\char_atirador_atlas_unico.png"
Write-Host "RODA_TUDO_V3_OK"
