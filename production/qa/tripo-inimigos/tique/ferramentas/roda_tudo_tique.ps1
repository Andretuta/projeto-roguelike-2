# roda_tudo_tique.ps1 - pipeline do Tique 3D (0 creditos, sem janela, sem commit)
param([string]$anims="idle:4,andar:4,aviso:3,ataque:3,dano:2,morte:5", [string]$tag="v1", [string]$extra="")
$ErrorActionPreference = "Stop"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$BLENDER = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$TQ = "$ROOT\production\qa\tripo-inimigos\tique"
$F = "$TQ\ferramentas"
$GLB = "$ROOT\assets\art\concept\tripo-inimigos\tique_modelo_texto_v1_ajustado7.glb"
$R4 = "E:\TIMERUSH-rascunhos-inimigos\tique\render4x_$tag"
$nomes = ($anims -split ",") | % { ($_ -split ":")[0] }
$lista = $nomes -join ","
$ex = @(); if ($extra -ne "") { $ex = $extra -split ' ' }
& $BLENDER -b --factory-startup --python "$F\render_tique.py" -- "ferr=$ROOT\tools\blender" "saida=$R4" "glb=$GLB" ss=4 taa=16 "anims=$lista" @ex
python -I "$F\teto_cor_tique.py" $R4 58 72
python -I "$F\pos_tique.py" --render $R4 --saida "$TQ\render" --anims $anims
python -I "$ROOT\tools\arte_qc.py" "$TQ\render\atlas\char_tique_atlas_unico.png" --saida "$TQ\provas\qc_tique"
Write-Host "PIPELINE_TIQUE_OK"
