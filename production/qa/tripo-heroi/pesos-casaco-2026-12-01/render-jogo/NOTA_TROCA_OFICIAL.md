# Troca oficial do atlas com o casaco consertado (nota para o [2] Artista Técnico, 01/12/2026)

Nada em `assets/` foi tocado. O atlas novo está em `render-jogo/atlas/` (1536 × 2412, 17,67 MB de vídeo; o oficial de hoje é 1532 × 2412, 17,62 MB). Mesmas 176 quadros, mesmo json (`trimmed_atlas_v1`).

1. Render 4x (96 s por direção; saída no E:). O script é o `ferramentas/roda_render_casaco.sh`: usa `render_casaco_e5.py` (= `render_e4.py` + 1 chamada a `liga_ossos_casaco(arm)` + `Coat_*` fora da mistura de pés), o GLB `../heroi_casaco_consertado_v1_meshopt.glb`, os parâmetros da etapa 4 com o 5b e `a3_giro_se=5`, e `limpa_pesos=0`:
   `bash <render-jogo>/ferramentas/roda_render_casaco.sh E:/pasta-nova/render4x idle,corrida,ataque1,ataque2,ataque3,esquiva,morte se,ne`
2. Cabeças (mecha) por quadro: `cabecas_casaco.json` (tirado do `info_e2.json` do render; vale para esta pasta).
3. Acabamento: `python -I ferramentas/pos_e3.py --render E:/pasta-nova/render4x --saida E:/pasta-nova/pos --anims idle:12,corrida:10,ataque1:12,ataque2:12,ataque3:16,esquiva:6,morte:20 --protege-ciano 0.7 --cabecas cabecas_casaco.json` (o 0,7 foi achado por calibração: reproduz o quadro oficial com 0 px de diferença).
4. Atlas: `python -I ferramentas/reempacota_e3.py --tiras E:/pasta-nova/pos/tiras_grade --troca <pasta vazia> --anims <as mesmas> --saida <pasta>`.
5. Troca (igual à da etapa 5): mover `char_heroi_atlas_unico.png`, `.json` e `_n.png` de `assets/art/characters/` para `assets/art/characters/antigo/heroi_3d_e5_2026-12-01/` (sem os `.import`), copiar os 3 de `render-jogo/atlas/` para `assets/art/characters/`.
6. Suíte já rodada numa cópia com o atlas novo: import limpo (2 rodadas), GUT `test_actor_sprite_atlas.gd` 14/14, `combat_sim_check` 207/207 (`suite/`). Falta só repetir depois da troca oficial.
7. Os FBX do Mixamo e os clipes não mudam. Só o GLB do boneco troca (o consertado) e o render precisa chamar `liga_ossos_casaco` (já está no `render_casaco_e5.py`); um GLB sem essa chamada perde as restrições dos 6 ossos `Coat_*`.
8. Ressalva a decidir (olho do [2] Diretor de Arte): o casaco novo é fechado e um pouco mais comprido na coxa; na esquiva de frente (q2, q3) a aba aparece para fora do joelho.
9. O render do casaco é reproduzível: rodei o script de novo em ataque1 e esquiva (se) e deu 0 px de diferença contra os quadros do atlas.
10. Medidas, folhas e GIFs: `RELATORIO_render_jogo.md`.
