# render_guia_vigia.ps1 - folhas-guia de POSE do Vigia 3D v3 (retarget de clipes CC0 da Quaternius), cinza liso, so SE. Blender sem janela, rascunho no E:, 0 creditos.
# uso: powershell -NoProfile -File render_guia_vigia.ps1 [-Anims g_parado,g_golpe_a,...] [-Tag r1] [-Ks 0,1]
param([string]$Anims = "", [string]$Tag = "r1", [string]$Ks = "")
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$VG = "$ROOT\production\qa\vigia-2d-guias"
$env:VIGIA_GUIA_CFG = "$VG\prova-1\guia_cfg.json"
if ($Anims -eq "") { $Anims = ((Get-Content -Raw $env:VIGIA_GUIA_CFG | ConvertFrom-Json).anims.PSObject.Properties.Name) -join "," }
$R = "E:\TIMERUSH-rascunhos-inimigos\vigia-guia\render_$Tag"
$a = @('-b','--factory-startup','--python',"$VG\ferramentas\render_vigia_guia.py",'--',"ferr=$ROOT\tools\blender","saida=$R","glb=$ROOT\production\qa\tripo-inimigos\vigia-multivista\vigia_rig_v2_oliva_caixa_ferro.glb",'ss=2','taa=4','dirs=se',"anims=idle,$Anims")
if ($Ks -ne "") { $a += "ks=$Ks" }
& "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe" @a
Write-Host "RENDER_GUIA_OK $R"
