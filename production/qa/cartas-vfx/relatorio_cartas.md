# Efeitos visuais das 5 cartas no jogo ([2] Artista Técnico, 01/12/2026)

Pedido do chefe ff74bbd1. **Estado: pronto na cópia; nada no oficial.**
- Cópia: `E:\TIMERUSH-rascunhos-at\cartas-vfx\projeto-copia`. É o código oficial de 01/12 às 15:55, com o herói da rodada 3, mais as mudanças abaixo.
- 0 créditos, sem commit, sem arquivo de imagem novo, sem IA: tudo é desenhado pelo motor (triângulos).
- Todas as rodadas deram `janelas_na_tela=0 pegou_foco=nao`.
- Direção seguida: `design/cartas-arte.md` (c), do DA.

## O que cada carta mostra

Os GIFs estão em `gifs/`, um por driver (`_opengl3` e `_opengl3_angle`). Cada um põe lado a lado, a 1x, a cena sem a carta (esquerda) e com a carta (direita), mais as vagas do HUD embaixo.

| Carta | O que aparece | GIF |
|---|---|---|
| Mão Ligeira (Pressa, ataque) | Fio laranja na borda do corte, com o mesmo tempo de varredura do corte de hoje. 2 cópias finas atrás (35% e 15%, 0,06 s). 4 riscos de velocidade atrás do herói. | `mao_ligeira_*.gif` |
| Passo Duplo (Pressa, esquiva) | Rastro laranja no chão, com tinta escura por baixo para dar contraste. Na 2ª esquiva seguida: faixa dupla e 2 pinos. As poças da esquiva do herói ficam laranja. | `passo_duplo_*.gif` |
| Badalada Dupla (Eco, especial) | Anel roxo de 2 px que se fecha até a hora do eco (0,8 s). O eco sai em roxo, não em ciano, e solta estilhaços roxos. No máximo 2 fantasmas. | `badalada_dupla_*.gif` |
| Lâmina Corroída (Ferrugem, ataque) | Até 5 pinos verdes de 6 px em arco sobre a cabeça. A cada pulso: clarão verde de 120 ms, 2 gotas, mancha verde de borda dura no chão (45%) e o número do dano. | `lamina_corroida_*.gif` |
| Badalada Muda (Pausa, especial) | Inimigo Parado: verniz ciano na borda do corpo (pelo mesmo shader da Hora Parada) e ícone de pausa num aro de 18 px acima da barra de vida. Nada no chão. | `badalada_muda_*.gif` |

Os outros pedidos:
- **Vaga do HUD acende** na cor do naipe por 0,35 s quando a carta da vaga entra em ação (golpe, especial ou esquiva). Aparece em todos os GIFs.
- **Brilho da carta escolhida** na tela de oferta: moldura e sombra na cor do naipe, abrindo em 0,45 s. GIF: `oferta_brilho_*.gif`.
- **Aviso vermelho por cima:** tudo o que a carta põe no chão vai para a camada do chão antes dos inimigos, então o aviso vermelho é desenhado por cima. Perto de um aviso, o alfa cai à metade (raio de 3,2 U).
  - Prova: `aviso_sobre_passo_*.gif`, em t ≈ 1,84 a 2,08 s: o rastro laranja passa por dentro do leque vermelho, e o leque e a borda dele ficam por cima.
  - `aviso_sobre_eco_*.gif` mostra o anel roxo com os inimigos soltos, mas sem cruzar um aviso. A badalada atordoa o inimigo antes que ele avise; não consegui juntar os dois numa cena real.
- **Regras do DA:** muda só cor e forma, nunca tamanho nem tempo do golpe. Chão com alfa ≤ 45% e traço de 2–3 px. Nada vermelho nem ouro; clarão ≤ #C9D6E8. Nada no chão dentro do anel do herói.

## Medidas
Fonte: `medidas/custo_sem_captura.json`, rodadas que não gravam imagem. Os `medidas/<carta>_<driver>.json` vêm das rodadas que gravaram os GIFs, cujo custo inclui a captura.

| Carta | CPU do efeito por quadro, médio (opengl3 / angle) | Pico | Chamadas de desenho (sem → com) |
|---|---|---|---|
| Sem carta (o efeito só vigia) | 40–57 µs | ≤ 117 µs | — |
| Mão Ligeira | 151 / 135 µs | 363 µs | 167,6 → 168,2 |
| Passo Duplo | 271 / 238 µs | 873 µs | 166,3 → 167,6 |
| Badalada Dupla | 170 / 170 µs | 339 µs | 168,1 → 169,0 |
| Lâmina Corroída | 415 / 442 µs | 787 µs | 167,3 → 172,6 (o número é texto) |
| Badalada Muda | 251 / 287 µs | 822 µs | 168,0 → 168,7 |

- **O que entra na conta:** o tempo de CPU do próprio efeito, por quadro desenhado. O jogo inteiro gasta de 11 a 14 ms de processo por quadro nessas cenas, então o efeito fica abaixo de 0,9 ms mesmo no pico.
- **Otimização feita:**
  - Antes, cada arco passava pelo `VfxTris.polyline`, que põe um disco de 8 triângulos em cada ponto. Custava 0,4 a 1,4 ms por quadro durante o golpe.
  - Troquei por uma faixa de 2 triângulos por trecho: a Mão Ligeira caiu de 372 para 151 µs de média, e de 1158 para 363 µs no pico.
- **Desenho:** o efeito usa 2 chamadas, uma no chão e uma no ar, mais o texto do número.
- **Memória:** a de texturas fica igual em todas as cartas, menos na Lâmina: +0,25 MB, das letras do número.
- **arte_qc --tela --nivel 1 --andar 1:** 28 de 28 passam (`qc/arte_qc_tela.txt`). São 2 telas com carta de cada cena, nos 2 drivers.
- **Suíte na cópia, já com a otimização:**
  - GUT: 314 de 315 passam e 1 fica pendente, o mesmo do oficial (eco agendado na Hora Parada);
  - combat_sim_check: 217 de 217;
  - logs: `E:\TIMERUSH-rascunhos-at\cartas-vfx\logs\gut4.log` e `sim4.log`.

## Entrega para o oficial (nada aplicado)
- **Para o [2] Programador Líder (motor), em `patch/`:**
  - `novos/src/vfx/card_fx.gd`: arquivo novo, todo o efeito.
  - `mudancas_src.diff`: 16 linhas a mais e 1 trocada, nestes arquivos:
    - `combat_fx.gd`: cria o CardFx, liga ao herói e passa cada golpe a ele;
    - `combat_world.gd`: põe o CardFx no chão antes dos inimigos;
    - `hero.gd`: `trail_color`, a cor das poças da esquiva.
  - `vfx_jam_bloco_cartas.json`: o bloco `"cartas"` para o `assets/data/vfx_jam.json`. `"enabled": false` desliga tudo. As cores dos naipes vêm de `Palette.suit`.
- **Para o [2] Programador de UI e HUD, em `patch/proposta_ui/`:**
  - Os diffs da vaga que acende e do brilho da carta escolhida foram feitos sobre a versão oficial das 15:52.
  - Os dois arquivos já foram refeitos por esse programador (miniaturas, `slot_lit`, brilho de foco). Por isso vão como referência de comportamento, não como patch para aplicar.
  - O `combat_hud.gd` só precisa chamar `bind_hero(hero)` nas vagas quando o herói muda.
- **Ferramentas, em `ferramentas/`:**
  - `gif_carta.py` e `gif_oferta.py`;
  - `roda_cartas4.sh` e `roda_medir.sh`;
  - o roteiro das cenas, em `patch/novos/tests/playtest/cartas_vfx/`.

## Não conferido / avisos
- **Como o efeito acha o estado das cartas hoje:** lê variáveis internas das cartas (`_rust` da Lâmina, `_parados` da Muda), sem gancho próprio. Quando sair o contrato do PL, de 02 e 03/12 (`Hero.card_effect`, `EnemyStatus.changed/pulsed`), troco a leitura por esses sinais.
- **Pinos, ícone de pausa e número do dano:** o PL disse que os ícones de estado e os números flutuantes são da UI dele. Ficam atrás de `marca.enabled` e `lamina_corroida.numero`; desligue quando a UI dele entrar, para não aparecerem dobrados.
- **Leitura da Lâmina:** pinos de 6 px e número de 18 px, como mandou o DA, ficam pequenos na câmera normal. Vale o DA olhar o GIF.
- **Badalada Dupla com aviso:** não ficou provado o anel roxo cruzando um aviso vermelho (veja acima). A regra é a mesma do Passo, que está provado.
- **Fora dos efeitos:** a carta nova `golpe_em_eco` aparece na oferta como `card.golpe_em_eco`, sem texto. Está no oficial.
- **Memória de vídeo:** varia de 132 a 165 MB entre rodadas, até sem carta. Não serve para comparar; usei a memória de texturas.
- **O tempo de quadro na GPU** não foi medido, só a CPU do efeito e as chamadas de desenho.
- **As 7 cartas do pacote 2** (`design/cartas-pacote-2.md`) ainda não têm efeito.

## Depois da aplicação pelo PL (01/12, à noite): edição no oficial
O PL aplicou os efeitos no oficial e pediu dois ajustes. Os dois foram feitos no oficial; as versões anteriores estão em `src/vfx/antigo/*_antes_da_faixa_e_sementes_2026-12-01.gd.txt` e `src/gameplay/antigo/combat_fx_antes_das_sementes_2026-12-01.gd.txt`.
- **Sorteio próprio nos efeitos:** nenhum efeito visual usa mais o `randi()`/`randf()` global, que é o da luta.
  - `combat_fx.gd`: o ângulo da faísca passou a sair de `_seeds`, um fluxo próprio com semente 1.
  - `combat_fx_suave.gd`: as 2 sementes dos estouros também passaram a sair de `_seeds`.
- **Faixa de 2 triângulos:** `VfxTris.strip()` é novo e faz juntas em esquadria, limitadas a 2× a meia largura.
  - O Estalo da Hora Parada e o CardFx passaram a usá-lo.
  - `polyline()` continua, marcado como caro.
  - O Estalo ficou com a mesma cara, de cantos mais secos: compare `production/qa/vfx/jam/final-opengl3/hp-05-estalo-100.png` com `estalo-faixa-opengl3/`, a mesma cena com o código novo.
  - O processo no Estalo ficou com máximas de 1,7 a 2,6 ms, contra 2,1 a 3,1 ms antes (`medidas/v4-faixa-opengl3.json` × `v3-opengl3.json`, jogo inteiro).
- **Suíte no oficial:** GUT 351 de 352, com 1 pendente (o mesmo); combat_sim_check 217 de 217.
- **Fica para quando o PL avisar:**
  - o anel do eco (ECO_FECHA) pausa junto com o eco que espera a Hora Parada (03/12);
  - trocar a leitura de `_rust`, `pulse_left` e `_parados` pelos sinais `EnemyStatus.changed/pulsed` e `Hero.card_effect` (03 a 05/12).
