# render_guia_tique.ps1 - folhas-guia de POSE do Tique 3D em cinza (Blender sem janela, rascunho no E:, 0 creditos, nada do jogo e alterado)
# uso: powershell -NoProfile -File render_guia_tique.ps1 [-Spec idle:4,andar:6,aviso:4,ataque:6,dano:2,morte:6]
param([string]$Spec = "idle:4,andar:6,aviso:4,ataque:6,dano:2,morte:6")
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$TQ = "$ROOT\production\qa\tripo-inimigos\tique"
$GLB = "$ROOT\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb"
$R4 = "E:\TIMERUSH-rascunhos-inimigos\tique\guia_r1"
$nomes = (($Spec -split ",") | % { ($_ -split ":")[0] }) -join ","
& "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe" -b --factory-startup --python "$TQ\ferramentas\render_tique.py" -- "ferr=$ROOT\tools\blender" "saida=$R4" "glb=$GLB" ss=2 taa=8 q=512 largura=232 pivo_y=368 "anims=$nomes" dirs=se guia=1 "spec=$Spec"
python -I "$TQ\guias-2d\guia_cinza_tique.py" $R4 "$TQ\guias-2d" $Spec dir=se
