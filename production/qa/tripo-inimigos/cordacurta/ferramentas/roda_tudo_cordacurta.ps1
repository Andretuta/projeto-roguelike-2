# roda_tudo_cordacurta.ps1 (rodada 2) - reproduz a pipeline completa do Corda-Curta 3D (0 creditos, sem janela, sem commit)
$ErrorActionPreference = "Stop"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$BLENDER = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$BASE = "$ROOT\production\qa\tripo-inimigos\cordacurta"
$FERR = "$BASE\ferramentas"
$RASC = "E:\TIMERUSH-rascunhos-inimigos\cordacurta\render4x_r2"
$GLB_RIG = "$BASE\cordacurta_rig_v2.glb"

# (o rig v2 nao mudou: o antebraco mais grosso e escala de osso na animacao)
& $BLENDER -b --factory-startup --python "$FERR\render_cordacurta_v3.py" -- "ferr=$ROOT\tools\blender" "saida=$RASC" "glb=$GLB_RIG" "ss=4" "taa=16" "altura=108" "pivo_y=236"
python -I "$FERR\mede_quadros.py" "$RASC\info_cordacurta.json"
python -I "$FERR\teto_cor_cordacurta.py" $RASC 58 72
python -I "$FERR\pos_cordacurta_v6.py" --render $RASC --saida "$BASE\render" --anims "idle:4,andar:4,aviso:4,ataque:4,brecha:3,dano:2,morte:6" --nitidez 3.2 --piso-l 26.0
python -I "$ROOT\tools\arte_qc.py" "$BASE\render\atlas\char_cordacurta_atlas_unico.png" --saida "$BASE\provas\qc_cordacurta"
python -I "$FERR\mede_luz_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\medidas_luz_cordacurta.json"
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_1x_todas.png" escala=1
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_3x_idle_andar.png" escala=3 anims=idle,andar
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_3x_aviso_ataque.png" escala=3 anims=aviso,ataque
python -I "$FERR\folha_final_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\folha_3x_brecha_dano_morte.png" escala=3 anims=brecha,dano,morte
python -I "$FERR\gifs_cc.py" "$BASE\render\tiras_grade" "$BASE\provas\gifs"
Write-Host "PIPELINE_CORDACURTA_R2_OK"

