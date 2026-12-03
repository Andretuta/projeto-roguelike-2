# roda_tudo_atirador_v5.ps1 - rodada de cor v5 do Atirador (ferro #4A4F5C + latao #8A6A2A) + andar com altura estavel. Sem janela. Rascunho no E:.
# v6 (03/12): padroes novos = costas mais claras (resto_g/ganho/tons, piso de L so no ne, nitidez so no ne), azul limitado, andar 16 graus.
# Parametros: -Saida (pasta do atlas), -Tex (k=v da retextura), -Tag (nome da rodada)
param([string]$Tag = "v5", [string]$Saida = "", [string]$TexArgs = "resto_g=1.0 ganho=0.80 tons=0.85,1.0,1.0 crease_back_deg=25", [string]$Extra = "pivo_y=228", [string]$Anims = "idle:4,andar:4,aviso:4,ataque:3,dano:2,morte:6", [double]$PisoNe = 30, [double]$NitidezNe = 1.2)
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$A = "$ROOT\production\qa\tripo-inimigos\atirador"
$F = "$A\ferramentas"
$E = "E:\TIMERUSH-rascunhos-anim3d\atirador"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$ANIMS = $Anims
$ANIMS_R = (($Anims -split "," | ForEach-Object { ($_ -split ":")[0] }) -join ",")
if ($Saida -eq "") { $Saida = "$E\atlas_$Tag" }
New-Item -ItemType Directory -Force -Path "$E\tex2", "$E\render4x_$Tag", "$E\pos_$Tag", $Saida | Out-Null
Write-Host "[1/6] Textura $Tag..."
python -I "$F\retextura_v5.py" "$E\tex2" "$E\$Tag\tex_$Tag.png" "$E\$Tag\rel_$Tag.json" @($TexArgs -split ' ' | Where-Object { $_ })
& $BL -b --factory-startup --python "$F\aplica_textura.py" -- "$A\atirador_esqueleto_pesos_v1.glb" "$E\$Tag\tex_$Tag.png" "$E\$Tag\atirador_$Tag.glb" > "$E\$Tag\aplica.log" 2>&1
Write-Host "[2/6] Render 4x..."
powershell -NoProfile -File "$F\roda_render_atirador.ps1" -Glb "$E\$Tag\atirador_$Tag.glb" -Saida "$E\render4x_$Tag" -Extra "$Extra anims=$ANIMS_R"
Write-Host "[3/6] Teto de cor no render..."
python -I "$F\teto_cor_toon.py" "$E\render4x_$Tag" 58 72
Write-Host "[4/6] Acabamento, teto nas tiras e no atlas..."
python -I "$F\pos_atirador.py" --render "$E\render4x_$Tag" --saida "$E\pos_$Tag" --anims $ANIMS --nitidez 1.2 --piso-ne $PisoNe --nitidez-ne $NitidezNe > "$E\pos_$Tag.log" 2>&1
python -I "$F\teto_cor_toon.py" "$E\pos_$Tag\tiras_grade" 58 72 "char_atirador_*_256.png"
python -I "$F\teto_cor_toon.py" "$E\pos_$Tag\atlas_recortado" 58 72 "char_atirador_atlas_unico.png"
python -I "$F\limita_azul.py" "$E\pos_$Tag\tiras_grade" "char_atirador_*_256.png"
python -I "$F\limita_azul.py" "$E\pos_$Tag\atlas_recortado" "char_atirador_atlas_unico.png"
Copy-Item "$E\pos_$Tag\atlas_recortado\char_atirador_atlas_unico*" "$Saida\" -Force
Write-Host "[5/6] Medidas de luz..."
python -I "$F\mede_luz.py" "$E\pos_$Tag\tiras_grade" "$E\luz_$Tag.json"
Write-Host "[6/6] arte_qc no atlas..."
python -I "$ROOT\tools\arte_qc.py" "$Saida\char_atirador_atlas_unico.png"
Write-Host "RODA_TUDO_${Tag}_OK"
