# Efeitos fluidos do combate: no jogo (01/12/2026, [2] Artista Técnico)

Pedido do chefe (aprovação de `production/qa/tripo-heroi/rodada1/efeitos_fluidos.md`). Ok do Programador Líder para os ganchos em `combat_fx.gd` e `combat_world.gd`.

**Estado:** os 5 efeitos estão no jogo, ligados. A suíte inteira passa. As fotos foram tiradas com o jogo escondido, nos dois drivers. O piscar do dano também foi consertado: era a origem das "nuvens brancas".

## O que mudou na tela
| Efeito | Antes | Agora |
|---|---|---|
| Corte | o arco inteiro nascia opaco no 1º quadro e só apagava | a ponta varre o arco em 0,09 s; a cauda afina e apaga atrás; borda macia; o golpe forte varre ao contrário, com risco ciano |
| Faísca | 4 riscos brancos cheios no 1º quadro | abre em 2 quadros; os riscos afinam na ponta; miolo marfim que passa a ouro; giro leve e anel curto; o golpe forte tem 6 riscos |
| Badalada | faixa chapada de 48 fatias (49 chamadas) | anel macio (miolo transparente, beira ciano) e um eco fino 0,06 s depois, numa malha só |
| Morte de inimigo | "moeda" parada que some | clarão curto, 5 a 9 lascas na cor do inimigo que saltam e caem deitadas no chão, e um anel de tinta que abre |
| Poeira | não existia | puffs deitados (2:1) em cada passo da corrida, no começo e no fim da esquiva, no golpe forte e na Badalada; ficam no chão, abaixo dos bonecos |
| Piscar do dano | figura e borda em branco puro: "nuvem branca chapada" | a figura puxa 85% para `#C9D6E8` (teto de valor), a tinta escura da arte continua tinta e a borda mantém a cor dela |

## Custo (chamadas de desenho, efeito parado no meio; mesma sala, mesmo quadro)
| | opengl3 antes | opengl3 depois | opengl3_angle antes | opengl3_angle depois |
|---|---|---|---|---|
| sala sem efeito | 154 | 154 | 150 | 150 |
| corte | 156 (+2) | 155 (+1) | 152 (+2) | 151 (+1) |
| faísca | 155 (+1) | 155 (+1) | 151 (+1) | 151 (+1) |
| Badalada | **203 (+49)** | **155 (+1)** | **199 (+49)** | **151 (+1)** |
| morte | 156 (+2) | 155 (+1) | 152 (+2) | 151 (+1) |
| poeira | — | 155 (+1) | — | 151 (+1) |
| luta cheia (golpe forte, Badalada, 3 faíscas, 2 mortes, 4 poeiras) | 210 (+56) | **156 (+2)** | 206 (+56) | **152 (+2)** |

Todos os efeitos no ar saem em 1 chamada, e a poeira no chão em mais 1, por mais efeitos que haja na tela.
Tempo de quadro: 1,1 a 1,5 ms no opengl3 e 1,9 a 2,4 ms no ANGLE, antes e depois, dentro do ruído. A GPU no opengl3 ficou em 1,0 a 1,3 ms. No ANGLE, a Godot devolve 0 para a GPU.

## Nuvens brancas no ataque 3 (pedido do Diretor de Arte)
- **O que eram:** os dois inimigos atingidos, no piscar do dano. O `actor_sprite.gdshader` fazia `rgb = branco` em toda a figura e também pintava de branco a borda de luz em volta dela. O resultado era uma silhueta branca chapada, maior que o boneco e sem a tinta.
- **Por que ninguém achou:** não está em `combat_fx`, `hero.gd` nem `strike.gd`. É o `set_flash` do `enemy.gd`, que liga o `flash` do shader.
- **Conserto:**
  - Uniforms novos `flash_color` (`#C9D6E8`) e `flash_amount` (0,85).
  - A tinta escura da arte não pisca.
  - O valor nunca passa de `#C9D6E8`.
  - A borda não fica mais branca.
  - Vale também para o herói.
- **Foto:** `piscar-dano-antes-depois.png`. O "antes" é a foto da rodada 4.
- **Prova:** não reproduzi a mesma foto da rodada 4 com o shader velho. A conclusão vem do código e de as nuvens estarem onde estavam os inimigos atingidos.

## Arquivos
- **Novo:** `src/vfx/combat_fx_suave.gd`.
- **Ampliado:** `src/vfx/vfx_tris.gd` (triângulo com cor por canto, disco macio).
- **Mudados, com ok do Programador Líder:**
  - `src/gameplay/combat_fx.gd`: `suave`, `dust(ground, direction, kind)` com os tipos `step`, `dodge_start`, `dodge_end`, `heavy` e `special`; `watch_hero()`; `draw_ground()`; teto de 96 efeitos; a API de antes ficou igual;
  - `src/gameplay/combat_world.gd`: 2 linhas, `fx.watch_hero(hero)` em `add_hero` e `fx` no fim de `ground_drawables()`.
- **Mudado:** `src/shaders/actor_sprite.gdshader` (o piscar do dano).
- **Dados:** `assets/data/vfx_jam.json`, bloco `combat_fx_suave`. Todos os números estão lá; `"enabled": false` volta ao desenho e aos tempos de antes, sem poeira.
- **Cópias de antes:** `antigo/efeitos-fluidos-2026-12-01/`.
- **Teste:** `tests/unit/test_combat_fx_suave.gd`, 12 de 12.
- **Roteiro de fotos:** `tests/playtest/fx_suave_antes_depois.gd`.

## Suíte (depois da última mudança)
- **GUT:** 88 de 88 testes, 374 verificações; o meu teste tem 12 de 12.
- **Testes rápidos do jogo:**
  - `combat_sim_check` 187/187;
  - `audio_check` 90/90;
  - `controle_xbox_check` 26/26;
  - `pacote_check` ok;
  - `audio_probe_check` 16/16.
- **No jogo de verdade (escondido):**
  - `fx_custo.gd` de antes roda igual;
  - o robô `--autoplay=fight` jogou a sala inteira e subiu de elevador sem erro: `luta-autoplay-opengl3/`.
- **Janelas:** `janelas_na_tela=0 pegou_foco=nao` em todas as rodadas.

## Evidência
- `folha-antes-depois-opengl3.png` e `folha-antes-depois-opengl3_angle.png`: cada efeito, antes e depois, nos quadros 0 a 22 a 60 qps.
- `piscar-dano-antes-depois.png`.
- `folha-tela-fria-opengl3.png` e `folha-tela-fria-opengl3_angle.png`: os mesmos efeitos com a Hora Parada ligada (`begin_stop()`), a pedido do Programador Líder; o custo é o mesmo, 1 chamada por efeito; quadros em `v3-frio-<driver>/`.
- `v2-<driver>/fx.json`: custo e todos os quadros.
- `v1-opengl3-primeira-rodada/`: a 1ª rodada, antes de engrossar o corte, as lascas e a poeira.

## Hora Parada
O CombatFx continua no relógio real do `step()`. Ele não lê nem muda o tempo de nenhum boneco, então não interfere no tempo parado por boneco do Diretor Técnico. Os efeitos que nascem durante o tempo parado andam normalmente, como antes.

## O que não conferi
- **Gosto:** a força do corte (está mais leve que o antigo) e o tamanho das lascas. Os números estão no JSON para o Diretor de Arte e o Game Designer ajustarem.
- **Navegador:** o WebGL 2 de verdade.
- **Luta grande:** 20 inimigos morrendo juntos. Pela conta, continua 1 chamada; o teto é de 96 efeitos.
- **Hora Parada:** a lógica do Diretor Técnico, ligada junto com os efeitos.
