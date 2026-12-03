# render_guias_faseA.ps1 - Fase A das folhas-guia de pose do heroi 3D (corrida 10 quadros + idle 6 quadros em S, L, N). Blender sem janela, rascunho no E:.
# Saida: assets/art/concept/guias-pose-2d/guia_heroi_<anim>_<s|l|n>_1536x1024.png (L = vista 'e' do render; N = 'norte').
$ROOT = "C:\Users\andre\OpenBot\Shared\projeto-roguelike-2"
$GI = "$ROOT\production\qa\tripo-heroi\g5-inteiro\ferramentas\roda_g5i.ps1"
$FF = "$ROOT\production\qa\heroi-2d-guias\ferramentas\guia_folha.py"
$E = "E:\TIMERUSH-rascunhos-anim3d\guias"; $S = "$ROOT\assets\art\concept\guias-pose-2d"
New-Item -ItemType Directory -Force -Path "$E\corrida","$E\idle" | Out-Null
# corrida: run_fim=15 = UM ciclo fechado (o clipe tem 2 ciclos de 15 quadros); tronco 5 graus a frente; sobe-e-desce extra de 2,5 px (quadril ~6% da altura)
# (v2, 02/12) pe de apoio travado por IK e quadril fixo no mundo: recuo por quadro 17,6 px em L, 12,4/6,2 em SE/NE, 8,8 em S/N
$XC = "run_fim=15 run_incl_alvo=5 run_bob_px=1.9 run_voo=0,0,0,1,0.5,0,0,0,1,0.5 run_trava=0.1 run_fixo=1"
powershell -NoProfile -File $GI -Anims corrida -Dirs "s,e,norte" -Saida "$E\corrida" -Extra $XC
powershell -NoProfile -File $GI -Anims corrida -Dirs "se,ne" -Saida "$E\corrida_diag" -Extra $XC
# folhas: s,l,n de $E\corrida; se,ne de $E\corrida_diag (guia_folha.py <render> corrida <vista> <saida> 5 2 0,1,...,9); medir com mede_recuo_corrida.py
# idle: 12 quadros com respiracao exagerada (idle_resp=9 graus); a folha usa os quadros 1,3,5,7,9,11 (6 quadros, ciclo fechado)
powershell -NoProfile -File $GI -Anims idle -Dirs "s,e,norte" -Saida "$E\idle" -Extra "idle_resp=9"
foreach ($v in @(@("s","s"),@("e","l"),@("norte","n"))) {
  python -I $FF "$E\corrida" corrida $v[0] "$S\guia_heroi_corrida_$($v[1])_1536x1024.png" 5 2 0,1,2,3,4,5,6,7,8,9
  python -I $FF "$E\idle" idle $v[0] "$S\guia_heroi_idle_$($v[1])_1536x1024.png" 3 2 1,3,5,7,9,11
}
