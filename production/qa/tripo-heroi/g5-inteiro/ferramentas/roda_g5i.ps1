# roda_g5i.ps1 - golpe INTEIRO do heroi (preparo+ativo+recuperacao) nas 5 vistas (s,se,e,ne,norte), 4x. Sem janela. Rascunho no E:.
# param: -Anims ataque1 -Saida E:\...\render4x -Extra "so_diag=1 g_ataque1_s=20" 
param([string]$Anims = "ataque1,ataque2,ataque3", [string]$Saida = "E:\TIMERUSH-rascunhos-anim3d\g5full\render4x", [string]$Extra = "", [string]$Dirs = "s,se,e,ne,norte")
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$P = "$ROOT\production\qa\tripo-heroi\v2-jogo-2026-12-01"
$R3 = "$P\rodada3"; $GI = "$ROOT\production\qa\tripo-heroi\g5-inteiro"
$M = "$ROOT\assets\art\concept\movimento-livre\mixamo"
$V1 = "$ROOT\production\qa\tripo-heroi\pesos-casaco-2026-12-01\heroi_casaco_consertado_v1_meshopt.glb"
$V2 = "$R3\malha\heroi_v2b_150k_r3.glb"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$E4 = (Get-Content "$R3\ferramentas\parametros_e4.txt" -Raw) -replace "`r?`n", " "
$E4Args = $E4.Trim() -split "\s+"
$mix = "mixamo_fbx=$M\Standing Melee Attack Horizontal.fbx;$M\Stable Sword Inward Slash.fbx;$M\Great Sword Slash - Downward.fbx"
$bArgs = @("-b", "--factory-startup", "-P", "$GI\ferramentas\render_g5i.py", "--",
  "ferr=$ROOT\tools\blender", "concept=$ROOT\assets\art\concept\tripo-heroi",
  "glb=$V2", "retarget_v1=$V1", "saida=$Saida",
  "anims=$Anims", "dirs=$Dirs", "ss=4", "g5=1", "full=1",
  "v2=1", "limpa_pesos=0", "liga_casaco=0", "lamina=0.468",
  "cabeca=1", "tronco=1", "perna=1", "braco=1", "mao=1", "pe=1") + $E4Args + @(
  "a1_fonte=1,49.4,49.4,51.3,54,57.2,59.15,59.9,60.4,60.9,61.3,75",
  "a1_idle_w=1,0.5,0,0,0,0,0,0,0.1,0.35,0.65,1",
  "a3_giro_se=5", $mix, "mixamo_nomes=STANDING_H,STABLE_IN,GS_DOWN") + @($Extra -split "\s+" | Where-Object { $_ })
& $BL @bArgs > "$Saida\render4x.log" 2>&1
Write-Host "RENDER_G5I_FIM codigo=$LASTEXITCODE"
