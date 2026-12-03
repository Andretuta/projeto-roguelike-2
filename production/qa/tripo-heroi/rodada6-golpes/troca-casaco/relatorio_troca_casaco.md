# Troca oficial: herói com o casaco consertado ([2] Artista Técnico, 01/12/2026, aprovada pelo CHEFAO COPIAS)

O atlas é o do [2] Animador Técnico 3D: `pesos-casaco-2026-12-01/render-jogo/atlas/`. Ele tem 1536 × 2412 e 17,67 MB de memória de vídeo. O oficial anterior (etapa 5) tinha 1532 × 2412 e 17,62 MB, então a troca acrescenta 0,05 MB.

## Olho do dono antes da troca
- Comparei os 176 quadros nos dois lados: oficial × casaco, pixel a pixel e em recorte 1:1. As maiores diferenças estão em:
  - corrida ne q0/q5;
  - esquiva se;
  - morte se.
- Nenhum quadro ficou pior que o oficial.
  - **Corrida, costas.** Some a aba de casaco que voava como asa (q4, q5, q9).
  - **Corrida, frente.** O casaco fica mais fechado e mais comprido na coxa. Lê como casaco pesado e não atrapalha a passada.
  - **Esquiva, frente, q2/q3.** A aba passa um pouco do joelho. É leve, e a 1x não aparece.
  - **ataque1, ataque2, ataque3 e morte.** Só muda o caimento do casaco. Lâmina, mãos, pés e mecha ficaram iguais.

## Fotos no jogo
- Fotos de perto, frente e costas: corrida q2/q4/q5/q9, os 3 acertos do combo e esquiva q2/q3.
  - `fotos_casaco_jogo_opengl3.png`
  - `fotos_casaco_jogo_opengl3_angle.png`
- O harness é `ferramentas/casaco_jogo.gd/.tscn` e a prancha sai de `ferramentas/fotos_casaco.py`. Rodou pelo `tools/run_hidden.py`, sem janela.
- As fotos completas estão em `E:\TIMERUSH-rascunhos-at\casaco\fotos-completas\`.

## Troca
- **Antes:** o JSON tem o mesmo esquema (`trimmed_atlas_v1`) e as mesmas contagens por animação (176 quadros).
- **Arquivos:**
  - os 3 arquivos oficiais foram para `assets/art/characters/antigo/heroi_3d_e5_2026-12-01/`. A importação da Godot recriou os `.import` lá, como nas cópias anteriores;
  - os 3 arquivos novos foram copiados para `assets/art/characters/`.
- `actor_sprites.json`, `src/` e `tests/` não mudaram. Não fiz commit.
- **Suíte no oficial depois da troca** (`suite/`):
  - import sem erros nas duas rodadas;
  - GUT 141/141 (3541 asserts);
  - combat_sim_check 207/207.

## Render padrão daqui em diante
O render padrão agora é o GLB consertado com `liga_ossos_casaco`, por `render_casaco_e5.py` e `roda_render_casaco.sh`. Está anotado em `production/FERRAMENTAS.md`, seção 7.

## GIFs antes × depois (1x e 4x lento)
Ficam em `pesos-casaco-2026-12-01/render-jogo/gifs/`:
- `corrida_oficial_x_casaco.gif` e `_lento4x.gif`;
- `combo_oficial_x_casaco.gif` e `_lento4x.gif`;
- os da esquiva e da morte.

## O que não conferi
- O olho do [2] Diretor de Arte na aba do joelho (esquiva, frente, q2/q3).
- O combo com cancelamento pelo buffer real do jogo.
- O especial separado. Ele usa os quadros do ataque3.
- A morte no jogo. Só a conferi nas folhas e nos GIFs.
