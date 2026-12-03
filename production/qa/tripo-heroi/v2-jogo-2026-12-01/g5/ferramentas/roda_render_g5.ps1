# roda_render_g5.ps1 - G5: quadros de PREPARO (3+3+4) dos 3 golpes do heroi nas 5 direcoes unicas (s,se,e,ne,norte), 4x.
# Mesmos parametros da rodada 3 (roda_tudo_r3.ps1 passo 2), so muda dirs/ks/g5. Sem janela. Rascunho no E:.
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$P = "$ROOT\production\qa\tripo-heroi\v2-jogo-2026-12-01"
$R3 = "$P\rodada3"; $G5 = "$P\g5"
$M = "$ROOT\assets\art\concept\movimento-livre\mixamo"
$V1 = "$ROOT\production\qa\tripo-heroi\pesos-casaco-2026-12-01\heroi_casaco_consertado_v1_meshopt.glb"
$V2 = "$R3\malha\heroi_v2b_150k_r3.glb"
$E = "E:\TIMERUSH-rascunhos-anim3d\g5"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
New-Item -ItemType Directory -Force -Path "$E\render4x" | Out-Null
$E4 = (Get-Content "$R3\ferramentas\parametros_e4.txt" -Raw) -replace "`r?`n", " "
$E4Args = $E4.Trim() -split "\s+"
$mix = "mixamo_fbx=$M\Standing Melee Attack Horizontal.fbx;$M\Stable Sword Inward Slash.fbx;$M\Great Sword Slash - Downward.fbx"
$bArgs = @("-b", "--factory-startup", "-P", "$G5\ferramentas\render_g5.py", "--",
  "ferr=$ROOT\tools\blender", "concept=$ROOT\assets\art\concept\tripo-heroi",
  "glb=$V2", "retarget_v1=$V1", "saida=$E\render4x",
  "anims=ataque1,ataque2,ataque3", "dirs=s,se,e,ne,norte", "ss=4", "g5=1",
  "ks=ataque1:0,1,2;ataque2:0,1,2;ataque3:0,1,2,3",
  "v2=1", "limpa_pesos=0", "liga_casaco=0", "lamina=0.468",
  "cabeca=1", "tronco=1", "perna=1", "braco=1", "mao=1", "pe=1") + $E4Args + @(
  "a1_fonte=1,49.4,49.4,51.3,54,57.2,59.15,59.9,60.4,60.9,61.3,75",
  "a1_idle_w=1,0.5,0,0,0,0,0,0,0.1,0.35,0.65,1",
  "a3_giro_se=5", $mix, "mixamo_nomes=STANDING_H,STABLE_IN,GS_DOWN")
& $BL @bArgs > "$E\render4x.log" 2>&1
Write-Host "RENDER_G5_FIM codigo=$LASTEXITCODE"
# Depois deste render (rascunho em E:\TIMERUSH-rascunhos-anim3d\g5):
#   python -I rodada3\ferramentas\cabecas_do_info.py $E\render4x\info_e2.json $E\cabecas.json
#   python -I rodada3\ferramentas\pos_r3.py --render $E\render4x --saida $E\pos --dirs s,se,e,ne,norte --anims ataque1:3,ataque2:3,ataque3:4 --protege-ciano 0.7 --cabecas $E\cabecas.json
#   python -I g5\ferramentas\foto_depois.py <atlas oficial png> <json> $E\pos\tiras_grade g5\provas\foto_q0_antes_depois.png 0
