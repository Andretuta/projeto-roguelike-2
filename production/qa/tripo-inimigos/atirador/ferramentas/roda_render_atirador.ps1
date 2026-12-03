param([string]$Glb, [string]$Saida, [string]$Extra = "")
$BL = "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe"
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$F = "$ROOT\production\qa\tripo-inimigos\atirador\ferramentas"
New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$args2 = @("-b", "--factory-startup", "--python", "$F\render_atirador.py", "--", "ferr=$ROOT\tools\blender", "glb=$Glb", "saida=$Saida", "ss=4")
if ($Extra) { $args2 += ($Extra -split " ") }
& $BL @args2 > "$Saida\render.log" 2>&1
Get-Content "$Saida\render.log" | Select-String "ESCALA|RENDER_ATIRADOR_OK|Traceback|Error"
