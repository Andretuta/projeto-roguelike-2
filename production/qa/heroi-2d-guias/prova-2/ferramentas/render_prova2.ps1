# render_prova2.ps1 - folhas-guia de pose do heroi 3D com as animacoes Quaternius UAL1/UAL2 (CC0), retarget para o esqueleto do heroi. Blender sem janela.
# uso: powershell -NoProfile -File render_prova2.ps1 -Anims gjog,gsprint [-Dirs s,se,e,ne,norte]
# Rascunho pesado em E:\TIMERUSH-rascunhos-anim3d\guias\prova2\render\<anim>. Os GLB da UAL sao COPIAS em E:\...\prova2\ual\ (UAL1.glb, UAL2.glb); nada roda de dentro das pastas baixadas.
param([string[]]$Anims = @("gjog","gsprint"), [string]$Dirs = "s,se,e,ne,norte")
$Anims = @($Anims | ForEach-Object { $_ -split "," })
$GI = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-heroi\g5-inteiro\ferramentas\roda_g5i.ps1"
$U = "E:\TIMERUSH-rascunhos-anim3d\guias\prova2\ual"; $R = "E:\TIMERUSH-rascunhos-anim3d\guias\prova2\render"
$SW = "-0.36,-0.78,-0.46"     # sabre solto (relaxado, para baixo e para tras) quando o clipe nao segura espada
$AR = "Sword_Regular_A"; $BR = "Sword_Regular_B"; $CR = "Sword_Regular_C"; $HC = "Sword_Heavy_Combo"
$D = @{
 gidle   = "gx_gidle_acao=Sword_Idle gx_gidle_n=6 gx_gidle_ciclo=1"
 gjog    = "gx_gjog_acao=Jog_Fwd_Loop gx_gjog_n=10 gx_gjog_ciclo=1 gx_gjog_espada=$SW"
 gsprint = "gx_gsprint_acao=Sprint_Loop gx_gsprint_n=10 gx_gsprint_ciclo=1 gx_gsprint_espada=$SW"
 gata1   = "gx_gata1_acao=$AR gx_gata1_f=${AR}:0,${AR}:3.5,${AR}:6,${AR}:7.5,${AR}_Rec:8,${AR}_Rec:20"
 gata2   = "gx_gata2_acao=$BR gx_gata2_f=${BR}:0,${BR}:4,${BR}:6,${BR}:7.5,${BR}_Rec:6,${BR}_Rec:20"
 gata3   = "gx_gata3_acao=$CR gx_gata3_f=${CR}:0,${CR}:5.5,${CR}:12,${CR}:15,${CR}:16.5,${CR}:22,${CR}:32,${CR}:44"
 gbad1   = "gx_gbad1_acao=$HC gx_gbad1_f=${HC}:54,${HC}:59,${HC}:61,${HC}:62.5,${HC}:70,${HC}:90"
 gbad2   = "gx_gbad2_acao=Spell_Simple_Shoot gx_gbad2_n=6 gx_gbad2_espada=$SW"
 gesq1   = "gx_gesq1_acao=Roll gx_gesq1_n=6 gx_gesq1_espada=$SW"
 gesq2   = "gx_gesq2_acao=Sword_Dash gx_gesq2_f=0,2.5,5,8.5,12,24"
 gdano   = "gx_gdano_acao=Hit_Chest gx_gdano_f=0,3,8 gx_gdano_espada=$SW"
 gmorte  = "gx_gmorte_acao=Death01 gx_gmorte_n=10 gx_gmorte_espada=$SW"
}
foreach ($a in $Anims) {
  $out = "$R\$a"; New-Item -ItemType Directory -Force -Path $out | Out-Null
  $extra = "ancora_sem_espada=1 fonte=ual ual_glb=$U\UAL1.glb;$U\UAL2.glb gx_nomes=$a " + $D[$a]
  & $GI -Anims $a -Dirs $Dirs -Saida $out -Extra $extra
}
