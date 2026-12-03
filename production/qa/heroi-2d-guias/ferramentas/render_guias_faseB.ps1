$G = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\production\qa\tripo-heroi\g5-inteiro\ferramentas\roda_g5i.ps1"
$B = "E:\TIMERUSH-rascunhos-anim3d\guias\fb"
$a1 = "a1_idle_w=0,0.5,0,0,0,0,0,0,0.1,0.35,0.65,1 a1_acao0=STANDING_H g_ataque1_s=-2 g_ataque1_se=-26 g_ataque1_e=-16 g_ataque1_ne=10 g_ataque1_norte=-2"
$a2 = "a2_idle_w=0,0.35,0,0,0,0,0,0,0.1,0.35,0.65,1 g_ataque2_s=0 g_ataque2_se=-26 g_ataque2_e=-16 g_ataque2_ne=10 g_ataque2_norte=0 a2_acao0=STANDING_H"
$a2f = "64,68.5,70.1,71.7,73.8,76.5,78,79.5,81,84,90"
$a3 = "a3_fonte=1,20,28,33,35.4,37.8,40.6,44.5,46,47.5,49,51,54,58,63,70 a3_idle_w=0,0.5,0.15,0,0,0,0,0,0,0,0.1,0.25,0.45,0.65,0.85,1 a3_solta=0,0.5,0,0,0,0,0,0,0,0,0,0.25,0.5,0.75,1,1 g_ataque3_s=-4 g_ataque3_se=-8 g_ataque3_e=22 g_ataque3_ne=26 g_ataque3_norte=-4"
$incl = "incl_dirs=s incl_min=0.62 incl_livre=90"
$runs = @(
 @("a1se","ataque1","s,e","$a1 incl_anims=ataque1 $incl incl_ref=95.4"),
 @("a1n","ataque1","norte","$a1"),
 @("a2se","ataque2","s,e","$a2 a2_fonte=1,$a2f incl_anims=ataque2 $incl incl_ref=94.7"),
 @("a2n","ataque2","norte","$a2 a2_fonte=14,$a2f"),
 @("a3se","ataque3","s,e","$a3 incl_anims=ataque3 $incl incl_ref=87.2"),
 @("a3n","ataque3","norte","$a3"),
 @("esq","esquiva","s,e,norte","")
)
$filas = @{ A = @(0,1,2,3); B = @(4,5,6) }
foreach ($nome in "A","B") {
  $cmds = foreach ($idx in $filas[$nome]) { $r=$runs[$idx]; "& '$G' -Anims '$($r[1])' -Dirs '$($r[2])' -Saida '$B\$($r[0])' -Extra '$($r[3])'" }
  $f = "$B\fila_$nome.ps1"
  ($cmds + "'FILA_FIM' | Set-Content '$B\fila_$nome.done'") | Set-Content -Path $f -Encoding utf8
  Start-Process powershell -ArgumentList "-NoProfile","-File",$f -WindowStyle Hidden
}
