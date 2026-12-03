param([string]$tag="x", [string]$anims="", [string]$dirs="se", [string]$extra="", [string]$grupos="")
$VG='C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-inimigos\vigia'; $RP='C:\Users\andre\OpenBot\Shared\projeto-roguelike-2'
$out="E:\TIMERUSH-rascunhos-inimigos\vigia\prev_$tag"
$a=@('-b','--factory-startup','--python',"$VG\ferramentas\render_vigia.py",'--',"ferr=$RP\tools\blender","saida=$out","glb=$RP\production\qa\tripo-inimigos\vigia-multivista\vigia_rig_v2.glb",'ss=2','taa=4',"dirs=$dirs")
if($anims -ne ""){ $a += "anims=$anims" }
if($extra -ne ""){ $a += ($extra -split ' ') }
& 'E:\ferramentas\blender-5.2.5-windows-x64\blender.exe' @a 2>&1 | Select-String 'Traceback|Error|line \d' | select -First 6
if($grupos -eq ""){ $grupos="" }
python -I "$VG\ferramentas\previa_vigia.py" $out "$VG\diag\p_$tag.png" 8 $grupos
