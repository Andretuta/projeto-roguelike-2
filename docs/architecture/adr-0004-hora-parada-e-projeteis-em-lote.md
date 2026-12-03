# ADR-0004: Hora Parada nos relógios da simulação, e projéteis em lote

## Status

Accepted

> Proposto pelo [2] Diretor Técnico em 2026-11-30, a pedido do chefe (CHEFAO COPIAS),
> para o poder especial que o usuário pediu (parar o tempo) e para "muitos inimigos
> na tela". Aprovado pelo chefe em 2026-11-30. A implementação só começa depois da
> revisão dos números pelo [2] Game Designer e do sim do usuário ao esboço; exceções
> por inimigo (a Ampulheta a 35%, a elite Ancorada) usam o `time_factor` de cada um
> por cima do relógio `inimigos`. Base: `design/bonecos-e-niveis.md`
> (esboço) e as medidas de `production/FERRAMENTAS.md`, seção 9.

## Date

2026-11-30

## Decision Makers

[2] Diretor Técnico (proposta). Aprovação: chefe. Implementação: [2] Programador Líder.

## Summary

A Hora Parada usa o relógio que o combate já tem (`CombatWorld.step`), dividido em
relógios com nome, e não um addon. Golpes dados com o tempo parado não ferem: vão
para um caderno e saem todos no Estalo. Os projéteis deixam de ser um nó cada e
passam a ser dados numa lista, desenhados por um único nó.

## Context

- O usuário quer parar o tempo: o herói bate nos inimigos parados sem efeito, e ao
  apertar de novo um clarão passa pelos atingidos e o dano cai.
- O combate já anda num relógio próprio (`world.step`), e `Enemy.time_factor` já
  escala o estado, a IA e a animação do inimigo. Mas ninguém muda o `time_factor`,
  e várias partes andam fora dele (lista abaixo).
- O godot-timeflow, o BulletUpHell e o steering da GDQuest são MIT e compilam na
  4.7.2, mas os dois primeiros andam no `_process` da engine. Instalados, fugiriam
  do nosso relógio, da pausa no acerto e dos testes quadro a quadro.
- Medido: cada projétil no ar custa cerca de 2 chamadas de desenho. Com 14 inimigos
  e 150 projéteis, a sala passa de 400 chamadas (teto do ADR-0003).

## Decision

1. **Relógios com nome no `CombatWorld`** (ideia do godot-timeflow, código nosso).
   Os relógios são `heroi`, `inimigos`, `projeteis` e `cenario`, cada um com uma
   escala. O passo de cada grupo é `delta × escala`. A Hora Parada põe `inimigos`,
   `projeteis` e `cenario` em 0, e `heroi` continua em 1. A pausa no acerto não
   vale durante a Hora Parada.
2. **Tudo o que é do inimigo anda no relógio dele:**
   - o estado e a IA (já é assim);
   - a animação de morrer;
   - o empurrão (`_tick_feedback` usa hoje o tempo cheio);
   - os avisos de surgimento e a fila de ondas (hoje no `CombatRoom._process`);
   - as fichas de ataque (`tokens.tick`).
3. **Caderno de golpes.** Com o tempo parado, `strike_enemies` não chama
   `take_hit`, `impact` nem o empurrão. Ele anota {inimigo, golpe, ordem} e desenha
   a Marca. No Estalo, o caderno se esvazia no relógio do herói, um inimigo a cada
   0,05 s. Aplica, nesta ordem:
   - a queda do dano no mesmo alvo;
   - o bônus de corrente;
   - o teto por alvo.

   Os números ficam em dados, não no código. O `schedule_strike` de hoje não serve
   para isso: ele testa uma área de novo, e o caderno precisa de um alvo certo.
4. **Inimigo parado não se move.** `_separate_bodies` não empurra quem está parado:
   o parado conta como obstáculo para o herói.
5. **Projéteis em lote** (ideia do BulletUpHell, código nosso):
   - cada projétil é um registro (posição, velocidade, raio, dano, alcance, dono)
     numa lista do `CombatWorld`;
   - um nó `ProjectileLayer` desenha todos com a mesma textura, em 1 a 2 chamadas
     no total;
   - eles andam no relógio `projeteis`;
   - a lista já serve de pool: não é preciso pooling de nós;
   - os padrões de tiro (anel, leque, espiral) são funções que devolvem
     registros, com os parâmetros do `PatternCircle` e do `PatternLine`.
6. **Limites até nova medida:**
   - até 14 inimigos vivos;
   - até 30 projéteis no ar com o projétil de hoje;
   - até 200 com o projétil em lote, depois de medir.
7. **O que é só visual fica fora do relógio da simulação**, mas segue o relógio
   `cenario`, por um adaptador que copia a escala:
   - as engrenagens das paredes (`WallMachine`) e o balanço dos lustres;
   - as partículas (`speed_scale`);
   - o tique-taque.

   A cor da tela (`screen_grade`) e o som abafado vêm de um sinal "tempo parado"
   do mundo.
8. **Exceções por inimigo** (Ampulheta, elite Ancorada; acrescentado em 30/11 a
   pedido do chefe). Multiplicar `time_factor` pela escala do relógio `inimigos`
   não serve: com o relógio em 0, a Ampulheta também pararia.
   - A conta é: escala do inimigo = `time_factor` × (tempo parado ?
     `time_stop_scale` : 1).
   - `time_stop_scale` é um número por inimigo, nos dados
     (`combat_enemies.json`), com padrão 0. A Ampulheta tem 0,35.
   - A elite Ancorada começa em 0 e passa a 1 no instante em que acorda.
   - O `time_factor` continua sendo das cartas (Lento, Parado) e multiplica por
     cima.
   - O visual lê a mesma escala: `frozen` = 1 − escala do inimigo.
9. **Visual do tempo parado** (perguntas do [2] Diretor de Arte, 30/11; prova:
   `prototypes/time_stop/prova_global.gd`).
   - **Uniforme global de shader `time_stop`** (0 a 1), registrado em
     `project.godot`, seção `[shader_globals]`. É lido pelos shaders do cenário
     (piso, paredes, relevo, tampo, massa, luz) com um `mix` para cinza-azulado.
     Funciona no GL3 e no ANGLE: medido, o cenário vai para o cinza com
     `time_stop` = 1, e um shader que não lê o global fica com a cor cheia.
   - **Os atores não usam o global.** Cada um tem o uniforme próprio `frozen`
     (= 1 − escala do inimigo), porque a Ampulheta (60% da cor), a Ancorada (que
     acorda) e o herói (sempre em cor cheia) são diferentes entre si. Cada ator já
     tem material próprio no `actor_sprite.gdshader`.
   - **O que é perigo não lê nada:** áreas de golpe, projéteis e núcleos.
   - **O que não tem shader** (Polygon2D, decalques simples) recebe um material
     comum `time_tint`, com o global. Partículas pausam (`speed_scale` 0), não
     mudam de cor.
   - A vinheta das bordas fica no `screen_grade`, que já lê a tela: só um uniforme
     a mais, sem passe novo.
   - Não se usa passe de tela inteira para tirar a cor: ele tiraria também a cor
     do herói e do vermelho.
10. **Marca e anel** (medido em 30/11 com 14 inimigos marcados, no pior caso:
    cada traço e cada anel preso ao seu inimigo, intercalado com os bonecos).
    - 30 traços (Line2D aditivo) e 14 anéis de 12 marcas somaram +35 chamadas de
      desenho (de 187 para 222 no GL3; de 169 para 204 no ANGLE) e +0,2 a 0,3 ms
      por quadro.
    - Limite seguro: o conjunto de 30 traços e 1 anel por inimigo vivo (14).
    - Os traços usam um material aditivo compartilhado e o anel é desenhado em
      código: nenhum dos dois conta no teto de 48 decalques.
    - Se um dia faltar folga, desenhar todos os traços num nó só por cima dos
      atores (1 a 2 chamadas).

## Consequences

- A Hora Parada fica testável sem janela: o `combat_sim_check` avança o mundo
  quadro a quadro e confere que, com o tempo parado, nenhum inimigo, projétil ou
  aviso andou, e que o Estalo entrega o dano certo.
- Carta nova de tempo (Lento, Parado, Tempo Guardado) usa os mesmos relógios.
- O trabalho é do [2] Programador Líder em `src/gameplay/combat_world.gd`,
  `src/ai/enemy.gd`, `src/gameplay/projectile.gd` e `src/gameplay/combat_room.gd`.
- Créditos: as ideias citadas não exigem crédito, porque nenhum código é copiado. Se
  alguém copiar código de um deles, o aviso MIT vai para `production/CREDITOS.md`.

## Performance Implications

Medido em 30/11/2026 (`prototypes/perf_inimigos/inimigos.gd`; FERRAMENTAS.md, seção 9):

| Caso | Quadro médio GL3 | Quadro médio ANGLE | Chamadas de desenho |
|---|---|---|---|
| 14 inimigos vivos | 5,7 ms | 9,0 ms | 169 |
| 20 inimigos vivos | 6,7 ms | 11,1 ms | 193 a 211 |
| 14 inimigos e 150 projéteis (um nó cada) | 15,1 ms | 27,0 ms | 451 |

Com o projétil em lote, a previsão é de 150 projéteis em cerca de 2 chamadas, em vez
de 300. Vale a medida depois de pronto.

## Alternatives Considered

| Alternativa | Por que não |
|---|---|
| Instalar o godot-timeflow | Anda no `_process` da engine, fora do `world.step`; pausa no acerto e testes quadro a quadro quebrariam |
| Instalar o BulletUpHell | Sem escala de tempo, física e coordenadas de tela; os tiros seguiriam voando com o tempo parado |
| Usar `Engine.time_scale = 0` | Para também o herói, o HUD e a câmera |
| Usar `get_tree().paused` | Mesmo problema: para tudo, e o herói precisa andar |
| Pooling de nós de projétil | Criar um nó custa 0,008 ms; o caro é ter um nó por projétil, e o pool não resolve isso |

## Validation

- Compilação dos três addons na 4.7.2 (projeto de teste separado): 80 scripts, 0 erros.
- Medidas dos inimigos e projéteis: FERRAMENTAS.md, seção 9.
- Depois de implementado:
  - teste novo no `combat_sim_check`: com o tempo parado, nada anda e o Estalo
    entrega o dano;
  - nova medida com 14 e 20 vivos e 150 projéteis.
