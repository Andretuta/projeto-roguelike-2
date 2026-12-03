# Rodada 6, etapa 5: preparo do ataque1 e leitura do ataque3 de frente ([2] Artista Técnico, 01/12/2026)

Prova fora do oficial. `etapa4/atlas/` não mudou. O render é o `etapa4/ferramentas/render_e4.py`, sem mudança de código: só mudam os parâmetros, que estão em `parametros_e5.txt`. As fases, os tempos e as contagens de quadros são os mesmos.

## 1. Preparo do ataque1 (q0 = idle → q2 = armado)
O giro da lâmina por quadro é o giro 3D (`medidas_e5.txt`). Os ativos são de q2 a q6.

| | etapa 4 | 5a: meio caminho | **5b: menos armada** |
|---|---|---|---|
| q0→q1, q1→q2 (23 ms cada), se | 92°, 60° | 77°, 74° | **52°, 49°** |
| q0→q1, q1→q2, ne | 102°, 71° | 86°, 87° | **70°, 70°** |
| Ativos, por quadro (20 ms) | 49, 52, 68, 57° | igual à etapa 4 | 38, 46, 45, 48° |
| Arco de q2 a q6 | 227° | 226° | 177° |
| Lâmina nos ativos (% do arco) | 22, 45, 75, 100 | 22, 45, 75, 100 | 21, 47, 73, 100 |
| Passa do alvo (2 quadros) | 42° se / 47° ne | igual | igual |
| Onde a lâmina arma | atrás do ombro, alta | atrás do ombro, alta | atrás do quadril, baixa e horizontal |

- **5a.** O q1 sai do meio do caminho do clipe (f34,5). O salto se divide quase por igual, mas o total continua ~150–170° em 47 ms. Ainda há ~80–90° num quadro de 23 ms, e o q1 fica parecido com o de hoje.
- **5b.** O preparo é uma puxada para trás, direto do idle para o armado: o q1 é a mistura de 50% entre os dois. Cada quadro do preparo gira 49–70°, o mesmo que os ativos, então a lâmina não "teleporta".
  - Custo: o arco encolhe 50° e a lâmina não sobe atrás do ombro.
  - O golpe tem pico menor (48° por quadro contra 68°).
- **Escolha: 5b.** É a mais natural a 1x, porque nenhum quadro pula mais que os ativos. Parada, a 5a é mais bonita.

## 2. ataque3 de frente (se)
- **Tentativas:**
  - girar o corpo 15° e 25° para o mesmo lado de hoje (giro 45° e 55°): piora; a lâmina do acerto fica ainda mais deitada;
  - tirar o acerto 1 quadro antes: não muda a leitura;
  - **girar 25° para o OUTRO lado** (giro 30° → 5°, só na frente; as costas ficam iguais): resolve.
- **Resultado com o giro de 5°:**
  - q5: a lâmina aparece em diagonal por cima da cabeça;
  - q7 (acerto) a q9: desce em diagonal para baixo e para a direita.
  - A ponta desce 96 px na tela de q5 a q7. Hoje são 68 px.
- **Medidas:**
  - arco de 201°; lâmina a 20/43/74/100%;
  - passa do alvo 39°;
  - pé de trás: 0 px; mão esquerda no pomo: erro 0;
  - q0 e o último quadro ficam a 0,4 px do idle;
  - mecha: mínimo de 31 px.
- **O que piora.** O q6 (75% do arco) vira o quadro em que a lâmina aponta para a câmera (37 px de 99,5). Hoje é o q6 com 68 px e o q7 longo e deitado. A 1x isso é a passagem de 25 ms entre a diagonal de cima e a de baixo.
- **Costas (ne).** Idênticas à etapa 4.

## Conferências
- arte_qc das duas tiras novas (5b e ataque3): 2 de 2 passam (`qc/`).
- Mecha ≥ 28 px em todos os quadros dos dois golpes (`checa_mecha_e5_*.json`).
- Pé de trás e emenda com o idle conferidos no diag. O 5b fica igual à etapa 4: 0,7 px no ataque1 de frente e 0 no resto.

## Entregas
- `gifs/ataque1_e4_x_5a_x_5b.gif` e `_lento4x.gif`: as três versões do preparo lado a lado.
- `gifs/ataque3_e4_x_e5.gif` e `_lento4x.gif`.
- `gifs/combo_e4_x_e5.gif` e `_lento4x.gif`: o combo com 5b e o ataque3 novo. O ataque2 fica igual.
- `folha_e5_ataque1_preparo.png` (q0–q6) e `folha_e5_ataque3.png` (q3–q9), frente e costas.
- `medidas_e5.txt`, `parametros_e5.txt`, `checa_mecha_e5_*.json` e `qc/`.
- Os renders estão em `E:\TIMERUSH-rascunhos-at\r6e5\`.

## O que não conferi
- O encadeamento com cancelamento pelo buffer do jogo: o harness pede o golpe seguinte só no fim do anterior.
- O especial separado. Ele usa os quadros do ataque3.
- O olho do [2] Diretor de Arte na versão final.

## Troca oficial (01/12/2026, aprovada pelo CHEFAO COPIAS)
- **Atlas.** O atlas único da etapa 5 está em `etapa5/atlas/`, com 1532 × 2412 e 17,62 MB de memória de vídeo (etapa 4: 17,65 MB). Junta:
  - o ataque1 5b;
  - o ataque2 da etapa 4;
  - o ataque3 e o especial da etapa 5;
  - o resto igual.
- **Conferências antes da troca:**
  - arte_qc 1/1;
  - mecha: mínimo de 31 px nos golpes;
  - pé de trás ≤ 0,7 px no diag 3D (na imagem, ≤ 1,6 px; no q3 do ataque1 de frente, o detector confunde a lâmina baixa com a bota);
  - emenda com o idle ≤ 1,8 px;
  - fotos no jogo nos dois drivers (`fotos_e5_jogo_opengl3*.png`).
- **Suíte na cópia com o atlas da etapa 5:**
  - na 1ª rodada, GUT 128/130. As 2 falhas (recarga da esquiva e morte, em `test_hero_combat.gd`) eram iguais com o atlas da etapa 4: era o conserto do `hero.gd` em andamento;
  - depois de sincronizar de novo, GUT 136/136 e sim 207/207.
- **Troca.** Os 3 arquivos oficiais da etapa 4 foram para `assets/art/characters/antigo/heroi_3d_e4_2026-12-01/`, sem os `.import`. Os 3 da etapa 5 foram copiados para `assets/art/characters/`.
  - `actor_sprites.json`, `src/` e `tests/` não mudaram.
  - Sem commit.
- **Suíte no oficial depois da troca:**
  - import limpo nas duas rodadas;
  - GUT 139/139;
  - combat_sim_check 207/207.
- **GIF do combo final:** `gifs/combo_final_e4_x_e5.gif` e `_lento4x.gif`.
