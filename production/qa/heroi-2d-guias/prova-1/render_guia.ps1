# render_guia.ps1 - folha-guia de POSE do heroi 3D em cinza liso (Blender sem janela, rascunho no E:).
# uso: powershell -NoProfile -File render_guia.ps1 [-Anims corrida] [-Dirs s,e,norte] [-N 10]
# 1) render 4x pelo roda_g5i.ps1 (mesmo boneco v2 r3 e mesma camera do jogo; passes toon/nor/prof) -> E:\TIMERUSH-rascunhos-anim3d\guias\<anim>
# 2) guia_cinza.py -> quadros/*.png (256x256, pivo [128,224], cinza liso, sem marcas) e folha_<anim>.png (com marcas)
# Golpes (ataque1..3) usam os parametros do G5 inteiro (-Anims ataque1 -N 12 ...); esquiva ainda nao testada no render_g5i.
param([string]$Anims = "corrida", [string]$Dirs = "s,e,norte", [int]$N = 10)
$AQUI = Split-Path -Parent $MyInvocation.MyCommand.Path
$R = "E:\TIMERUSH-rascunhos-anim3d\guias\$Anims"
powershell -NoProfile -File "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-heroi\g5-inteiro\ferramentas\roda_g5i.ps1" -Anims $Anims -Dirs $Dirs -Saida $R
python -I "$AQUI\guia_cinza.py" $R $AQUI $Anims $Dirs $N
