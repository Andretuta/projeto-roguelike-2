# Rodada 6, etapa 4: golpes do Mixamo no herói ([2] Artista Técnico, 01/12/2026)

Prova fora do oficial. Nenhum arquivo de `assets/`, `src/` ou `tests/` do projeto mudou. A suíte rodou numa cópia em `E:\TIMERUSH-rascunhos-at\r6e4\projeto-teste`.

## Escolhas
| Golpe | Clipe | Por quê |
|---|---|---|
| ataque1 | Standing Melee Attack Horizontal | Varre da direita para a esquerda do herói, subindo. A lâmina arma atrás à esquerda (f47) e cruza a frente em f59. |
| ataque2 | Stable Sword Inward Slash | Medi a varredura dos 3 candidatos. Só este vai no sentido OPOSTO ao do ataque1: da esquerda para a direita, descendo. O Outward e o Backhand também varrem da direita para a esquerda, apesar do nome. Arma atrás (f68,5), cruza a frente em f76,5. |
| ataque3 e especial | Great Sword Slash - Downward (duas mãos) | Arma atrás da cabeça (f33), passa por cima e desce na frente (f44,5). A mão esquerda fica no pomo por IK, com erro 0 de q1 a q13. O plano B (Standing Melee Attack Downward) não foi preciso. |

Não falta nenhum clipe.

## Método
- **Quadros.** ataque1 e ataque2 têm 12 quadros, fases [3, 4, 5]. ataque3 e especial têm 16, fases [4, 4, 8]. Os tempos são os de hoje: 0,07/0,08/0,15 s e 0,14/0,10/0,31 s.
- **Preparo.** Começa no idle q0 e vai até o fim do preparo do ator. A lâmina chega armada no último quadro do preparo.
- **Ativos.** Os 4 quadros ativos caem em 20/45/75/100% do arco (tabela abaixo). Comprimi o tempo, não cortei o arco.
- **Recuperação.** Passa 30–60° do alvo, freia e volta para a guarda.
- **Fecho com o idle.** O último quadro é o idle q0 (giro, escala e âncora do idle). O primeiro quadro de cada golpe também é o idle q0, então cada golpe emenda no anterior.
- **Pé de trás.** Fica preso no mundo enquanto o corpo gira do giro do idle para o do golpe.
  - Isso é novo (`render_e4.py`, `pe_no_mundo`). Antes, o pé girava junto com o corpo e escorregava até 17 px.
  - O quadril fica para trás (`atraso` 0,6 no ataque1/2 e 0,85 no ataque3) para a perna alcançar.
  - O pé da frente dá o passo de 0,4 U. Não há root motion.
- **Seguimento do ataque3.** O clipe freia só ~18° depois do contato. Por isso somei:
  - seguimento dos braços para baixo, até 25° (`a3_braco`);
  - peito inclinado até 20°, de q6 a q14.
- **Espada.** Filha do R_Hand. No ataque3, a mão esquerda fica no pomo.
- Os parâmetros estão em `parametros_e4.txt`. As ferramentas estão em `ferramentas/`: `render_e4.py`, `folhas_e4.py`, `leque_e4.py`, `golpe_e4_jogo.gd/.tscn`, `fotos_e4.py` e `mede_pe_e4.py`.

## Tabela de regras por golpe (`regras_e4.json`)
O arco é o giro 3D da lâmina, somado quadro a quadro, do último quadro do preparo ao último ativo.

| | ataque1 se / ne | ataque2 se / ne | ataque3 se / ne |
|---|---|---|---|
| Arco | 227° / 227° | 199° / 199° | 199° / 202° |
| Lâmina nos 4 ativos (% do arco) | 22, 45, 75, 100 | 20, 45, 74, 100 | 20, 44, 74, 100 |
| Giro por quadro ativo | 49, 52, **68**, 57° | 40, 49, **59**, 51° | 40, 47, **60**, 52° |
| Pico (trecho mais rápido) | 45→75% do arco | 45→74% | 44→74% |
| Passa do alvo (2 quadros depois do acerto) | 42° / 47° | 50° / 44° | 33° / 39° |
| Freio depois do acerto (1º e 2º quadros) | 30° → 12° / 30° → 17° | 25° → 25° / 25° → 19° | 25° → 9° / 29° → 10° |
| Leitura | horizontal subindo, da direita para a esquerda | revés descendo, da esquerda para a direita | de cima: atrás da cabeça, por cima, até a frente |
| q0 e último quadro x idle q0 (punho/ponta) | 0,4–0,5 px / 1,8 px | 0,4–0,5 / 1,8 px | 0,4–0,5 / 1,8 px |
| Lâmina na tela nos ativos (inteira = 99,5 px) | 97, 88, 69, 96 / 89, 66, 96, 93 | 84, 49, 91, 95 / 99, 69, 74, 99 | 93, **41**, 68, 100 / 67, **23**, 94, 92 |

## Pé de trás (`medida_pe_e4_3d.json` e `medida_pe_e4_imagem.txt`)
- **Medida 3D.** É a bola do pé de trás no mundo do jogo, em px da tela, com o impulso somado. Vai de q0 até o quadro antes de o pé recolher:
  - ataque1 se: 0,7 × 0,35 px;
  - ataque1 ne e todos os outros: 0 × 0 px.
  - Erro máximo do IK: 0,0065 (ataque1 se, q5–q8; o resto é 0).
- **Medida na imagem do atlas** (o mesmo método da etapa 2). Dá ≤ 1,6 px em todos os golpes. Há duas exceções, que são erros do detector e não do pé:
  - ataque1 ne q1: as botas trocam de ordem;
  - ataque3 se q1: o detector perde a bota de trás.

## Mecha, arte_qc e suíte
- **Mecha** (`checa_mecha_e4.json`). O menor valor nos golpes é 32 px (ataque3 se q6), acima do mínimo de 28. Abaixo de 28 só ficam os quadros de bruços da morte, como já aprovado.
- **arte_qc** (`qc/arte_qc.json`):
  - atlas sem leque: PASSA;
  - atlas com leque: REPROVADO por "auréola clara na borda" (delta L 16,5; borda clara 21,9%). É a borda macia do leque marfim.
- **Suíte na cópia**, com o atlas novo e as 3 mudanças do PL abaixo (`suite/`):
  - import limpo;
  - GUT 108/108;
  - combat_sim_check 205/205.
  - Sem a mudança 2c, o GUT dá 107/108.

## Custo
Atlas único com relevo em meia resolução:

| | memória de vídeo | atlas |
|---|---|---|
| Hoje (oficial, etapa 3 mecha) | 16,13 MB | 1020 × 3316 |
| Etapa 4 (12/12/16) | **17,65 MB (+1,52)** | 1532 × 2416 |
| Etapa 4 + leque | 17,77 MB (+1,64) | 1532 × 2432 |

- Os 16 quadros do ataque3 (+2 por lado) são a proposta.
- Continua 1 textura e 1 chamada de desenho para o herói, como hoje.

## O que muda para o [2] Programador Líder (se aprovado; tudo junto com o atlas)
1. Em `assets/data/actor_sprites.json`, as fases do herói mudam assim:

   | Animação | Hoje | Novo |
   |---|---|---|
   | ataque1 | [2, 2, 4] | [3, 4, 5] |
   | ataque2 | [2, 2, 4] | [3, 4, 5] |
   | ataque3 | [4, 3, 7] | [4, 4, 8] |
   | especial | [4, 3, 7] | [4, 4, 8] |

2. Em `tests/unit/test_actor_sprite_atlas.gd`:
   - a. `COUNTS` passa a ter ataque1 12, ataque2 12 e ataque3 16.
   - b. O total de quadros passa de 156 para **176** (linhas 120 e 293).
   - c. Na linha 149, `_rect("ataque3", "se", 7)` passa a `_rect("ataque3", "se", 8)`: o `play_span(0.5)` de 16 quadros cai em q8.
3. Não mudam: `play_phases`, `hero.gd`, `combat_hero.json`, os tempos, o impulso e o encadeamento.

## Entregas
- `gifs/combo_hoje_x_e4.gif` e `_lento4x.gif`: o combo a1→a2→a3 do oficial de hoje × etapa 4, frente e costas, 1:1, com o impulso.
  - `gifs/combo_hoje_x_e4_leque*.gif`: o mesmo, com leque.
  - `gifs/ataque{1,2,3}_hoje_x_e4*.gif`: cada golpe sozinho.
- `folha_e4_se.png` e `folha_e4_ne.png`: todos os quadros do atlas novo. As versões `_leque` mostram o leque.
- `fotos_e4_jogo_opengl3.png` e `fotos_e4_jogo_opengl3_angle.png`: no jogo, câmera de perto. Mostram os 3 acertos (75% do arco e o acerto), frente e costas, sem e com leque. As fotos completas estão em `E:\TIMERUSH-rascunhos-at\r6e4\fotos-completas\`.
- `atlas/`: atlas único da etapa 4. `atlas_leque/`: o mesmo com o leque.
- `regras_e4.json`, `medida_pe_e4_3d.json`, `medida_pe_e4_imagem.*`, `checa_mecha_e4.json`, `qc/`, `suite/` e `parametros_e4.txt`.

## Leque (opcional)
- **O que é.** Um leque cheio por quadro ativo, entre a lâmina do quadro anterior e a do atual. Fica por baixo do herói e não leva cópias da lâmina.
  - Começa a 35% da lâmina, em marfim, mais forte na ponta.
  - A borda de fora é ciano.
  - Fica parado no mundo, descontado o impulso.
- **No jogo.** Ele fica no ar, junto da lâmina, e o corte do jogo fica no chão. Os dois não se cobrem.
- **Contra.** É reprovado no arte_qc (auréola). Parado, ele lê como uma forma a mais. Precisa do olho do [2] Diretor de Arte.

## O que está imperfeito
- **ataque3, topo do arco.** A lâmina fica em escorço por cima da cabeça em q5 (41 px em se, 23 px em ne), então o topo do arco lê curto. O leque ajuda.
- **ataque3, passagem do alvo.** Os 33–39° vêm do seguimento que somei, não do clipe.
- **ataque1, preparo.** O preparo salta 92–102° de q0 para q1 (23 ms), do idle direto para armado. Lê como um estalo de antecipação.
- **Acertos parecidos.** Em se, os quadros de acerto do ataque2 e do ataque3 se parecem: a lâmina fica na frente, para baixo e à direita. A diferença está no caminho: o revés vem do lado esquerdo e o golpe de cima vem por cima da cabeça. O ataque1 termina com a lâmina alta.
- **Quadril atrasado.** Com o atraso, o corpo avança menos nos ativos e alcança na recuperação. O pé da frente anda os 0,4 U inteiros.
- **Harness.** Meu harness pede o próximo golpe só quando o anterior termina. Por isso aparece 1 quadro de idle entre os golpes no jogo. Não usei o buffer de entrada real.

## O que não conferi
- O encadeamento com cancelamento no meio da recuperação (o buffer do jogo). Só conferi do fim de um golpe para o começo do outro.
- O especial separado. Ele usa os quadros do ataque3 (fallback).
- O olho do [2] Diretor de Arte nas poses e no leque.
- No GIF de 20 ms por passo, o q1 de 23 ms do ataque1/2 pode aparecer uma ou duas vezes.
