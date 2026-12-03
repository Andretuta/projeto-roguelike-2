# Herói v2 rodada 3 no jogo: hoje x rodada 2 x rodada 3 ([2] Artista Técnico, 01/12/2026)

Pedido do chefe 9a8893e4. **Estado: pronto, nada no oficial.**
- Cópia: `E:\TIMERUSH-rascunhos-at\heroi-v2\projeto-copia`, que agora tem o atlas da rodada 3.
- 0 créditos, sem commit, sem janela na tela. As 8 rodadas deram `janelas_na_tela=0 pegou_foco=nao`.

## O que foi feito
- **Atlas da rodada 3 na cópia:** `production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/render/atlas/`, md5 do PNG 70812acc…, do _n 640b8648….
- **Rodadas:** mesma sala (`casa_pesos_1`), mesmo roteiro e mesma ferramenta da rodada 2 (`../ferramentas/heroi_jogo.gd`).
  - Combinações: frente se e costas ne, opengl3 e também opengl3_angle, câmera normal e perto.
  - Ações filmadas: parado, corrida, os 3 golpes do combo, especial, esquiva, Hora Parada e queda.
- **Pranchas** com linhas hoje / v2 rodada 2 / v3 rodada 3, de frente e de costas:
  - `lado_a_lado_r3_opengl3_normal.png`
  - `lado_a_lado_r3_opengl3_perto.png`
  - `lado_a_lado_r3_opengl3_angle_normal.png`
  - `lado_a_lado_r3_opengl3_angle_perto.png`
- **Medidas:** `medidas_no_jogo_r3.json`.

## Resultado
| Item | Hoje | Rodada 2 | Rodada 3 |
|---|---|---|---|
| Pé no chão parado | 0 px | 0 px | 0 px |
| Altura na tela, frente / costas | 146 / 155 px | 145 / 154 px | 145 / 154 px |
| Quadros com golpe ativo | a1/a2 3–7, a3 e especial 4–8 | iguais | iguais |
| Ponta da espada / alcance, costas a1/a2/a3 | 1,00 / 0,95 / 0,93 | 0,94 / 0,90 / 0,88 | 0,94 / 0,90 / 0,88 (o movimento não mudou) |
| Ciano na cabeça de costas, câmera normal (px; parado / corrida / golpe) | 52 / 95 / 168 | 23 / 51 / 98 | **93 / 127 / 147** |
| Ciano na cabeça de costas, câmera perto (px) | 214 / 382 / 678 | 93 / 201 / 373 | **368 / 494 / 577** |
| Memória de texturas na sala | 110,05 MB | 109,53 MB | 109,53 MB |
| GUT na cópia | — | 288/288 | **288/288** |
| combat_sim_check na cópia | — | 217/217 | **217/217** |

- **A mecha de costas** da rodada 3 tem cerca de 4× o ciano da rodada 2 parado e passa a de hoje parado e correndo. Nos quadros de golpe fica um pouco abaixo da de hoje. Nas pranchas não se vê risco escuro dentro do cabelo branco.
- **O resto é igual à rodada 2:** pé, altura, quadros do golpe, espada, sombra, anel, Hora Parada e queda.
- **arte_qc --tela --nivel 1 --andar 1** (`qc_v3_tela.json`): 4/4 passam (parado de costas, parado de frente, especial e câmera perto).
- **actor_sprites.json:** sem mudança.
- **Nota de troca:** `../NOTA_TROCA.md` agora aponta para a rodada 3, com o md5 novo. **Não foi executada:** espera o visto do Diretor de Arte. A nota da rodada 2 está em `../antigo/NOTA_TROCA_rodada2.md`.

## Não conferido
- **Como medi o ciano:** é uma contagem simples (azul e verde altos, vermelho baixo) num recorte da cabeça. Pode pegar um reflexo da espada. Vale como comparação entre rodadas, não como medida da arte.
- **Riscos escuros no cabelo:** conferi só olhando as pranchas a 1x e na câmera perto, sem contagem.
- **Um incidente na cópia:** duas execuções da série rodaram juntas sem querer. Apaguei as fotos v3 e rodei de novo uma vez só. Por causa disso, `antigo/heroi_v2_r2_na_copia/`, dentro da cópia, ficou com o atlas da rodada 3, não com o da rodada 2. O atlas da rodada 2 continua intacto em `rodada2/render/atlas/`.
