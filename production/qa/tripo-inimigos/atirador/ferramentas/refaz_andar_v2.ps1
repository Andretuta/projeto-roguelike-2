# refaz_andar_v2.ps1 - refaz so o ANDAR (pe no chao por quadro, passada 20% menor) e repete teto de cor, acabamento e atlas.
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$A = "$ROOT\production\qa\tripo-inimigos\atirador"; $F = "$A\ferramentas"
$E = "E:\TIMERUSH-rascunhos-anim3d\atirador"
$R = "$E\render4x_v2"
$ANIMS = "idle:4,andar:4,aviso:4,ataque:3,dano:2,morte:6"
New-Item -ItemType Directory -Force -Path "$E\render_andar_v2", "$R\antigo_andar", "$R\antes_do_teto\antigo_andar" | Out-Null
powershell -NoProfile -File "$F\roda_render_atirador.ps1" -Glb "$A\atirador_pesos_textura_v2.glb" -Saida "$E\render_andar_v2" -Extra "pivo_y=228 anims=andar"
Get-ChildItem "$R\andar_*" | Move-Item -Destination "$R\antigo_andar" -Force
Get-ChildItem "$R\antes_do_teto\andar_*" | Move-Item -Destination "$R\antes_do_teto\antigo_andar" -Force
Copy-Item "$E\render_andar_v2\andar_*" "$R\" -Force
python -I "$F\teto_cor_toon.py" "$R" 58 72 "andar_*_toon.png"
Remove-Item "$E\pos_v2" -Recurse -Force -ErrorAction SilentlyContinue
python -I "$F\pos_atirador.py" --render "$R" --saida "$E\pos_v2" --anims $ANIMS --nitidez 1.2 > "$E\pos_v2.log" 2>&1
python -I "$F\teto_cor_toon.py" "$E\pos_v2\tiras_grade" 58 72 "char_atirador_*_256.png"
python -I "$F\teto_cor_toon.py" "$E\pos_v2\atlas_recortado" 58 72 "char_atirador_atlas_unico.png"
Copy-Item "$E\pos_v2\atlas_recortado\char_atirador_atlas_unico*" "$A\render\atlas\" -Force
python -I "$F\mede_luz.py" "$E\pos_v2\tiras_grade" "$A\medidas_luz_v2.json"
python -I "$ROOT\tools\arte_qc.py" "$A\render\atlas\char_atirador_atlas_unico.png"
Write-Host "ANDAR_V2_OK"
