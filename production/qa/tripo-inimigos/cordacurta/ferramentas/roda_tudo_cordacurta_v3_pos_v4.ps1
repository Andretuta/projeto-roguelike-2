# roda_tudo_cordacurta.ps1 - reproduz a pipeline completa do Corda-Curta 3D (0 creditos, sem janela, sem commit)
$ErrorActionPreference = "Stop"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$BLENDER = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$BASE = "$ROOT\production\qa\tripo-inimigos\cordacurta"
$FERR = "$BASE\ferramentas"
$RASC = "E:\TIMERUSH-rascunhos-inimigos\cordacurta\render4x_v3"
$GLB_TRIPO = "$ROOT\assets\art\concept\tripo-inimigos\cordacurta_esqueleto_tripo_v1_meshopt.glb"
$GLB_RIG = "$BASE\cordacurta_rig_v2.glb"

& $BLENDER -b --factory-startup --python "$FERR\rig_cordacurta_v2.py" -- $GLB_TRIPO $GLB_RIG "$BASE\rig_relatorio_v2.json"
& $BLENDER -b --factory-startup --python "$FERR\poses_esforco_cc.py" -- $GLB_TRIPO $GLB_RIG "$BASE\provas"
& $BLENDER -b --factory-startup --python "$FERR\render_cordacurta_v2.py" -- "ferr=$ROOT\tools\blender" "saida=$RASC" "glb=$GLB_RIG" "ss=4" "taa=16" "altura=108" "pivo_y=236"
python -I "$FERR\mede_quadros.py" "$RASC\info_cordacurta.json"
python -I "$FERR\teto_cor_cordacurta.py" $RASC 58 72
python -I "$FERR\pos_cordacurta_v4.py" --render $RASC --saida "$BASE\render" --anims "idle:4,andar:4,aviso:4,ataque:4,brecha:3,dano:2,morte:6" --nitidez 3.2 --piso-l 26.0
python -I "$ROOT\tools\arte_qc.py" "$BASE\render\atlas\char_cordacurta_atlas_unico.png" --saida "$BASE\provas\qc_cordacurta"
python -I "$FERR\mede_luz_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\medidas_luz_cordacurta.json"
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_1x_todas.png" escala=1
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_3x_idle_andar.png" escala=3 anims=idle,andar
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_3x_aviso_ataque.png" escala=3 anims=aviso,ataque
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_3x_brecha_dano_morte.png" escala=3 anims=brecha,dano,morte
python -I "$FERR\gifs_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\gifs"
Write-Host "PIPELINE_CORDACURTA_OK"



