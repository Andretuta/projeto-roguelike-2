# roda_tudo_vigia.ps1 - pipeline completa do Vigia 3D (0 creditos, sem janela, sem commit). Uso: roda_tudo_vigia.ps1 [-so_se_trinca]
param([string]$anims="idle:4,andar:6,despertar:6,virada:6,morte:6,brecha:2,aviso_a:4,ataque_a:3,aviso_b:4,ataque_b:6,aviso_c:4,ataque_c:3,aviso_d:4,ataque_d:6", [string]$tag="v1", [string]$glbnome="vigia_rig_v2_oliva_caixa_ferro.glb")
$ErrorActionPreference = "Stop"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$BLENDER = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$VG = "$ROOT\production\qa\tripo-inimigos\vigia"
$F = "$VG\ferramentas"
$GLB = "$ROOT\production\qa\tripo-inimigos\vigia-multivista\$glbnome"
$R4 = "E:\TIMERUSH-rascunhos-inimigos\vigia\render4x_$tag"
$R4T = "E:\TIMERUSH-rascunhos-inimigos\vigia\render4x_${tag}_trinca"
$nomes = ($anims -split ",") | % { ($_ -split ":")[0] }
$lista = $nomes -join ","
& $BLENDER -b --factory-startup --python "$F\render_vigia.py" -- "ferr=$ROOT\tools\blender" "saida=$R4" "glb=$GLB" ss=4 taa=16 "anims=$lista"
& $BLENDER -b --factory-startup --python "$F\render_vigia.py" -- "ferr=$ROOT\tools\blender" "saida=$R4T" "glb=$GLB" ss=4 taa=16 "anims=$lista" dirs=se trinca=1
python -I "$F\teto_cor_vigia.py" $R4 58 72
python -I "$F\teto_cor_vigia.py" $R4T 58 72
python -I "$F\pos_vigia.py" --render $R4 --saida "$VG\render" --anims $anims
python -I "$F\pos_vigia.py" --render $R4T --saida "$VG\render_trinca" --anims $anims --dirs se
python -I "$F\camada_cabeca_vigia.py" "$VG\render\tiras_grade" "$VG\render_trinca\tiras_grade" "$VG\render\atlas\char_vigia_cabeca_f2_atlas_unico" dirs=se
python -I "$ROOT\tools\arte_qc.py" "$VG\render\atlas\char_vigia_atlas_unico.png" --saida "$VG\provas\qc_vigia"
Write-Host "PIPELINE_VIGIA_OK"

