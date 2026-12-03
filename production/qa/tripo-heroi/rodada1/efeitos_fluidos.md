# Efeitos fluidos sem arte nova: o que trava ou pisca hoje e o que eu suavizo até 08/12

[2] Artista Técnico, 01/12/2026. Pedido do chefe: f95c939f, item 3.

**Como medi:** o roteiro `tests/playtest/fx_custo.gd` roda escondido na Casa dos Pesos, nos dois drivers. O mundo fica parado e o relógio dos efeitos anda à mão, 1/60 s por quadro.

**Evidência:**
- `efeitos_quadro_a_quadro_opengl3.png`: 12 quadros de cada efeito, a 60 por segundo;
- `efeitos-<driver>/fx.json`: as chamadas de desenho, com o efeito parado no meio.

**Veredito seco:** os quatro efeitos de hoje "estalam":
- o corte e a faísca nascem inteiros e brancos no 1º quadro e só apagam;
- o estouro de morte é uma moeda parada;
- a Badalada cresce, mas custa 49 chamadas de desenho;
- poeira não existe.

Todos são consertáveis só com código, sem arte nova, em **cerca de 2 dias**, e cabem até 08/12 depois da Hora Parada. Ao contrário de hoje, cada efeito custa 1 chamada de desenho: uso o mesmo `VfxTris` da Marca e do Estalo.

## O que trava ou pisca hoje

| Efeito | Onde nasce | O que se vê (folha quadro a quadro) | Chamadas, opengl3 (a sala sem nada = 133) |
|---|---|---|---|
| **Rastro do golpe** (corte) | `CombatFx.slash`, 0,16 s | O arco inteiro aparece de uma vez, marfim opaco, no 1º quadro. Depois só encolhe e apaga em linha reta. Não "varre": lê como um piscar em vez de um golpe. Sem borda macia, o polígono fica serrilhado | +2 (135) |
| **Faísca do acerto** | `CombatFx.spark`, 0,14 s | 4 riscos brancos, no tamanho cheio e a 100% no 1º quadro, apagando em linha reta: um clarão de 1 quadro. Pequena perto do boneco | +1 (134) |
| **Badalada** (anel) | `CombatFx.ring`, 0,28 s | Já cresce com curva suave. Mas é uma faixa chapada, de borda dura, que some por igual. E **cada uma das 48 fatias é um polígono separado** | **+49 (182)** |
| **Morte de inimigo** (estouro) | `CombatFx.burst`, 0,3 s, mais o boneco apagando | Disco pequeno da cor do inimigo, com anel de tinta: uma "moeda" quase parada que some. O boneco sem a tira "morte" só apaga e achata | +2 (135) |
| **Poeira** | não existe | A corrida, a esquiva e a parada de golpe não levantam nada do chão | — |
| **Piscar do herói ferido** | `hero.gd`: a opacidade troca entre 0,45 e 1 a cada 0,05 s | Liga e desliga duro, 10 vezes por segundo, durante a invencibilidade. É o que mais "pisca" na tela, e é ruim para quem é sensível a luz piscando | — |
| Piscar do aviso do inimigo | `enemy.gd`, `_telegraph_blink_on` | É de propósito (aviso de golpe). Não mexo; deixo anotado para o Game Designer | — |
| Bonecos a 12 qps | as tiras | O passo do boneco anda a 12 qps sobre um movimento a 60. É o "trava" que o caminho A resolve com 24 qps nos golpes (veja `fluido_memoria.md`) | — |

O tempo de quadro do jogo, com qualquer efeito, ficou dentro do ruído: de 1,5 a 2,4 ms no opengl3 e de 2,4 a 3,8 ms no ANGLE, com o mundo parado. O custo que importa é o das chamadas da Badalada, que se somam ao resto numa luta cheia.

## O que eu suavizo até 08/12

Tudo por código, nas cores da paleta que já existem (marfim, ciano do tempo, tinta, ouro), em triângulos com borda macia (vértices com alfa 0 na beira), 1 chamada de desenho por efeito, todos juntos.

| # | Efeito | Como fica | Custo no jogo | Meu tempo |
|---|---|---|---|---|
| 1 | Corte | Varre: a ponta corre do início ao fim do arco durante o tempo ativo do golpe (0,08 s, o mesmo dado do `combat_hero.json`), com cauda que afina e apaga atrás dela. Borda macia, curva de saída (não linear). O golpe forte fica mais largo e com risco ciano | 1 chamada (hoje 2) | 3 h |
| 2 | Faísca | Nasce pequena e abre em 2 quadros, sem estalar. Riscos que afinam na ponta, miolo marfim que passa a ouro, um giro leve e um anel curto. O golpe forte ganha 2 riscos a mais | 1 chamada | 2 h |
| 3 | Badalada | O mesmo crescimento, numa malha só. Faixa com degradê de dentro para fora (miolo transparente, beira ciano) e um 2º anel fino atrasado 0,05 s | **1 chamada (hoje 49)** | 2 h |
| 4 | Morte de inimigo | Um sopro de 6 a 8 lascas (triângulos) na cor do inimigo. Saem em arco com "gravidade" na vista do jogo e caem no chão. Mais um anel de tinta deitado que abre, no lugar da moeda | 1 chamada | 3 h |
| 5 | Poeira | Puffs deitados, elipses 2:1 que abrem e somem em 0,35 s: em cada passo da corrida (2 por ciclo), no começo e no fim da esquiva e no golpe forte. Cor do chão clareada, alfa baixo | 1 chamada para todos | 3 h |
| 6 | Piscar do herói ferido | Pulso suave (seno) de 0,55 a 1,0, a 6 a 8 Hz, no lugar do liga e desliga. Continua lendo "invencível" sem piscar duro | 0 | 0,5 h |

**Total:** cerca de 13,5 h, uns 2 dias. Mais 0,5 dia para as fotos quadro a quadro de antes e depois, a medida nos dois drivers e a folha.

**Quem mexe onde (para não pisar em ninguém):**
- **Itens 1 a 4 e 5:**
  - a forma de cada efeito fica num arquivo novo meu, `src/vfx/combat_fx_suave.gd`;
  - o `CombatFx` só passa a chamá-lo. São poucas linhas em `combat_fx.gd`, que é do Programador Líder; aviso e peço o ok antes.
- **Item 5:** precisa saber quando o pé toca o chão. Sem mexer no `hero.gd`, um emissor meu olha a posição e o relógio de corrida do herói a cada quadro. Se o Programador Líder preferir, um sinal de 1 linha no `hero.gd` resolve melhor.
- **Item 6:** é uma linha no `hero.gd` (do Programador Líder). Proponho a ele, não mexo sozinho.
- Tudo com chave `enabled` num bloco novo do `vfx_jam.json`: desligado, volta ao de hoje.

## O que não conferi

- **Luta de verdade:** com 20 inimigos e vários efeitos ao mesmo tempo, só medi um efeito por vez e um "combo" (1 corte, 1 anel, 3 faíscas e 2 estouros: 189 chamadas).
- **Navegador:** o WebGL 2 de verdade.
- **Gosto:** se as cores e os tempos novos agradam. Isso é do Diretor de Arte e do Game Designer, nas fotos de antes e depois.
- **Aviso do inimigo:** o piscar dele foi só anotado, não medido.
