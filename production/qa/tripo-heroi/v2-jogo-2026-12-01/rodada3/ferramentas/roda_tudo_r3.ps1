# roda_tudo_r3.ps1 - Rodada 3 do heroi v2: textura r3 -> GLB r3 -> render 4x (176q, retarget r2 intacto) -> pos_r3 -> atlas unico
# Todo rascunho pesado (>200 MB) vai para E:\TIMERUSH-rascunhos-chefe\v2-rodada3\
# Sem janela (Blender -b --factory-startup; Python -I).
$ErrorActionPreference = "Continue"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$P = "$ROOT\production\qa\tripo-heroi\v2-jogo-2026-12-01"
$R3 = "$P\rodada3"
$M = "$ROOT\assets\art\concept\movimento-livre\mixamo"
$V1 = "$ROOT\production\qa\tripo-heroi\pesos-casaco-2026-12-01\heroi_casaco_consertado_v1_meshopt.glb"
$V2 = "$R3\malha\heroi_v2b_150k_r3.glb"
$E = "E:\TIMERUSH-rascunhos-chefe\v2-rodada3"
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$ANIMS = "idle,corrida,ataque1,ataque2,ataque3,esquiva,morte"
$ANIMS_SPEC = "idle:12,corrida:10,ataque1:12,ataque2:12,ataque3:16,esquiva:6,morte:20"

New-Item -ItemType Directory -Force -Path "$E\render4x", "$E\pos", "$E\troca_vazia", "$R3\render\atlas" | Out-Null

Write-Host "[1/5] Textura rodada 3 e embutimento no GLB..."
python -I "$R3\ferramentas\retoca_textura_r3.py" "$P\textura\tex_v2_original_2048.png" "E:\TIMERUSH-rascunhos-anim3d\v2jogo\rotulos.npz" "$R3\textura\tex_v2_r3_2048.png"
if ($LASTEXITCODE -ne 0) { throw "retoca_textura_r3 falhou" }
& $BL -b --factory-startup --python "$R3\ferramentas\aplica_textura.py" -- "$P\malha\heroi_v2b_150k_esqueleto_tex.glb" "$R3\textura\tex_v2_r3_2048.png" "$V2" > "$E\aplica_tex_r3.log" 2>&1
if ($LASTEXITCODE -ne 0) { throw "aplica_textura falhou" }

$E4 = (Get-Content "$R3\ferramentas\parametros_e4.txt" -Raw) -replace "`r?`n", " "
$E4Args = $E4.Trim() -split "\s+"
$mix = "mixamo_fbx=$M\Standing Melee Attack Horizontal.fbx;$M\Stable Sword Inward Slash.fbx;$M\Great Sword Slash - Downward.fbx"

Write-Host "[2/5] Render 4x dos 176 quadros no Blender (-b, retarget r2 intacto)..."
$bArgs = @("-b", "--factory-startup", "-P", "$R3\ferramentas\render_v2_r2.py", "--",
  "ferr=$ROOT\tools\blender", "concept=$ROOT\assets\art\concept\tripo-heroi",
  "glb=$V2", "retarget_v1=$V1", "saida=$E\render4x",
  "anims=$ANIMS", "dirs=se,ne", "ss=4",
  "v2=1", "limpa_pesos=0", "liga_casaco=0", "lamina=0.468",
  "cabeca=1", "tronco=1", "perna=1", "braco=1", "mao=1", "pe=1") + $E4Args + @(
  "a1_fonte=1,49.4,49.4,51.3,54,57.2,59.15,59.9,60.4,60.9,61.3,75",
  "a1_idle_w=1,0.5,0,0,0,0,0,0,0.1,0.35,0.65,1",
  "a3_giro_se=5", $mix, "mixamo_nomes=STANDING_H,STABLE_IN,GS_DOWN")
& $BL @bArgs > "$E\render4x.log" 2>&1
if ($LASTEXITCODE -ne 0) { throw "Blender falhou com codigo $LASTEXITCODE" }

Write-Host "[3/5] Cabecas e acabamento pos_r3 (sem tinta interna no cabelo)..."
python -I "$R3\ferramentas\cabecas_do_info.py" "$E\render4x\info_e2.json" "$E\cabecas.json"
if ($LASTEXITCODE -ne 0) { throw "cabecas_do_info falhou" }

python -I "$R3\ferramentas\pos_r3.py" --render "$E\render4x" --saida "$E\pos" --anims $ANIMS_SPEC --protege-ciano 0.7 --cabecas "$E\cabecas.json" > "$E\pos.log" 2>&1
if ($LASTEXITCODE -ne 0) { throw "pos_r3 falhou" }

Write-Host "[4/5] Empacotamento do atlas unico + normal meia resolucao..."
python -I "$R3\ferramentas\reempacota_e3.py" --tiras "$E\pos\tiras_grade" --troca "$E\troca_vazia" --anims $ANIMS_SPEC --saida "$R3\render\atlas" > "$E\reempacota.log" 2>&1
if ($LASTEXITCODE -ne 0) { throw "reempacota_e3 falhou" }

Write-Host "[5/5] Resumo:"
Get-Content "$E\pos.log" | Select-String "PESO_R5_TOTAIS"
Get-Content "$E\reempacota.log" | Select-Object -Last 5
Write-Host "RENDER_R3_TUDO_OK"
