param([string]$anims="idle", [string]$ks="", [string]$tag="p1", [string]$extra="")
$R="C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"; $B="$R\production\qa\tripo-inimigos\cordacurta"; $F="$B\ferramentas"
$out="E:\TIMERUSH-rascunhos-inimigos\cordacurta\prev_$tag"
$args=@("-b","--factory-startup","--python","$F\render_cordacurta_v3.py","--","ferr=$R\tools\blender","saida=$out","glb=$B\cordacurta_rig_v2.glb","ss=2","taa=4","altura=108","pivo_y=236","anims=$anims")
if($ks -ne ""){ $args += "ks=$ks" }
if($extra -ne ""){ $args += ($extra -split " ") }
& "E:\ferramentas\blender-5.2.5-windows-x64\blender.exe" @args 2>&1 | Select-String 'Traceback|Error|CHAVE_FRENTE|ESCALA' | % Line
python -I "$F\previa_cc.py" $out "$B\diag\previa_$tag.png" $anims 300 crop

