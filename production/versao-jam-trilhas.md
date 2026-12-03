# TIMERUSH (jam): divisão de arquivos entre as trilhas

**[2] Diretor Técnico, 01/12/2026.**
- Plano: `design/versao-jam.md`.
- Números: `design/versao-jam-dados.md`.
- Sem commit: três bots editam a mesma pasta. Esta folha diz **quem pode gravar em cada arquivo**.

**Regra de ouro:** só grave num arquivo da sua coluna. Para mexer num arquivo de outra trilha:
1. mande antes uma mensagem ao dono, com o trecho exato;
2. escreva só dentro de um **bloco cercado** (veja abaixo);
3. avise ao terminar.

Leia o arquivo de novo logo antes de editar: outra trilha pode ter gravado nele há pouco.

> **Mudança de 01/12 (noite), pedido do chefe b4cb0b45:** quem implementa a trilha B (Hora Parada e Vigia) é o **[2] Programador de Gameplay**, seguindo a especificação `production/hora-parada-e-vigia-espec.md`. O [2] Programador Líder passa a tarefa e revisa; eu decido as dúvidas de arquitetura. Os arquivos e os blocos cercados da coluna B abaixo passam a ser dele.

## Quem faz o quê

| Trilha | Quem | O quê | Prazo |
|---|---|---|---|
| **A** | [2] Programador Líder | Laço (título, salas 1–4, subida, morrer e recomeçar, tela final), Tique, elite (lógica), contador do dia, cartas, interface, salvar, exportação Web com o Release Manager | fatia 1: 04/12 · cartas: 12/12 |
| **B** | [2] Diretor Técnico | **Lógica da Hora Parada** (Corda, 3,0 s, Marca, Estalo, teto de 12% no Vigia) e **o Vigia** (2400 de vida, 2 fases, golpes A–D, barra, letreiro, arena) | Hora Parada: 06/12 · Vigia: 11/12 (aviso em 08/12 se não estiver andando) |
| **C** | [2] Artista Técnico | Friso dourado do elite e visual da Hora Parada (tela fria, Marca ciano, Estalo e clarão) | pronto em código; ajustes até 07/12 |

## Arquivos de cada trilha

| Trilha | Cria e altera à vontade |
|---|---|
| **A** | `src/core/main.gd`, `src/core/game_data.gd`, `src/gameplay/tower_run.gd`, `src/gameplay/combat_room.gd`, `src/gameplay/combat_world.gd` (fora dos blocos B), `src/gameplay/hero.gd`, `src/gameplay/hero_input.gd`, `src/gameplay/player_input_source.gd`, `src/ai/*` (fora do bloco B em `enemy.gd`), `src/ui/*` (menos `src/ui/corda_meter.gd`), `src/audio/*` (fora do bloco B), `scenes/main.tscn`, `scenes/ui/*`, `scenes/actors/enemy_*.tscn`; dados `combat_rooms.json`, `combat_enemies.json`, `combat_hero.json`, `cards.json` e `jam.json` (novos); `project.godot`; exportação (`export_presets.cfg`, com o Release Manager); `tests/smoke/combat_sim_check.gd`, `tests/playtest/autoplay_bot.gd` |
| **B** | `src/gameplay/hora_parada.gd`, `src/ui/corda_meter.gd`, `src/boss/*` (Vigia, golpes, barra do chefe, letreiro), `scenes/actors/boss_vigia.tscn`; dados `assets/data/hora_parada.json`, `assets/data/boss_vigia.json`; arte `assets/art/characters/boss_vigia/` (desenhos do Ilustrador); testes `tests/smoke/jam_b_check.gd`, `tests/unit/test_hora_parada.gd`, `tests/playtest/bot_jam_b.gd`; fotos em `production/qa/evidence/jam-b-<data>-<n>/` |
| **C** | `src/vfx/*`, `scenes/vfx/*`, `assets/data/vfx_jam.json`, `src/shaders/actor_sprite.gdshader` (`mark_color` e borda), `src/shaders/screen_grade.gdshader` (`freeze_*` e clarão), `tests/playtest/jam_vfx_*` |

**Ninguém toca sem avisar o chefe:**
- `addons/`;
- os arquivos de arte que não são seus;
- `assets/data/scenery_kits.json` (Diretor de Arte / Artista Técnico);
- `assets/data/audio_events.json` (Diretor de Áudio);
- `docs/architecture/*` (Diretor Técnico);
- os outros shaders de `src/shaders/`.

## Blocos cercados (o pouco que B grava em arquivos de A)

Cada bloco começa com `# [B] Hora Parada` ou `# [B] Vigia` e termina com `# [/B]`. A não edita o miolo do bloco; B não edita nada fora dele. **B grava os blocos uma vez em 02/12, cedo, e avisa A; depois só mexe com aviso.**

| Arquivo de A | Bloco B (tamanho) | Para quê |
|---|---|---|
| `src/gameplay/combat_world.gd` | `var time_stop` e a criação em `setup()` (~4 linhas); o desvio no início de `step()` (~10); 3 linhas em `strike_enemies()` | Com o tempo parado: só o herói e os golpes agendados andam; inimigos, projéteis e fichas ficam parados; golpe em inimigo parado vira Marca em vez de dano |
| `src/ai/enemy.gd` | `func stretch_telegraph(min_left)` (~6 linhas) | Na volta, todo aviso com menos de 0,5 s passa a 0,5 s |
| `src/ui/combat_hud.gd` | 3 linhas em `bind()` que põem o `CordaMeter` debaixo da barra da Badalada | O medidor de Corda |
| `src/audio/audio_director.gd` | ligação dos sinais `time_stop.*` e `boss.*` aos eventos que o Diretor de Áudio já pôs em `audio_events.json` (~25 linhas) | Sons da Hora Parada e do Vigia |
| `project.godot` | a ação `hora_parada` (Q e LB, botão 9 do controle) | Tecla. Conferido: Q e LB estão livres no mapa |

**Dados de A que B precisa** (B manda o trecho pronto, A cola; ou B cola com o OK de A):
- `combat_enemies.json`: a entrada `"vigia": {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"}`. Os números do Vigia ficam em `boss_vigia.json`, que é de B.
- `combat_rooms.json`: a sala `mostrador_iv`, com uma onda de um grupo `{"enemy": "vigia", "positions": [[18, 18]]}`. Assim, o sistema de ondas que já existe faz o Vigia nascer, sem código novo em `combat_room.gd`.

## Pontos de encaixe (os nomes que não mudam sem avisar)

**Hora Parada: B → C.** É a API que o Artista Técnico já escreveu em `src/vfx/hora_parada_vfx.gd`. A lógica chama só isto:
- `HoraParadaVfx.create(world)`, uma vez por sala;
- `begin_stop()` quando o tempo para;
- `mark(enemy)` a cada golpe num parado;
- `release(hero, alvos)` no Estalo;
- `end_stop()`;
- `clear()` na troca de sala e na morte.

O dano do Estalo entra quando chega o sinal `reached(enemy)` do efeito. A ordem dos alvos é a lógica que dá: a ordem em que foram marcados, como diz o plano. Com `"enabled": false` no visual, a lógica solta o dano sozinha, 0,05 s por alvo.

**Hora Parada: B → A.**
- `CombatWorld.time_stop` (classe `HoraParada`) tem:
  - `is_stopped()`;
  - `is_frozen(enemy)`;
  - `freeze_one(enemy, segundos)`: é o mesmo congelamento, em um alvo só, para a carta Badalada Muda (estado "Parado");
  - `toggle()`: o robô usa este, sem teclado.
- Os sinais de `HoraParada` são:
  - `started`;
  - `marked(enemy)`;
  - `estalo_pulse(enemy)`;
  - `estalo_done`;
  - `ended`;
  - `corda_changed(valor, maximo)`;
  - `corda_full`;
  - `denied`.
- **Para o áudio** (pedido do Diretor de Áudio, `direcao-de-audio.md` §10, itens 5 e 6):
  - Os sinais ficam em `world.time_stop` (a instância de `HoraParada` que é filha do `CombatWorld`). O `AudioDirector` liga neles em `bind_room()`.
  - `started()` sai no quadro em que o tempo para, **depois** de todo inimigo e projétil já estar congelado.
  - `ended()` sai no quadro em que o tempo volta, **depois** do ajuste dos avisos. Nesse momento, `enemy.telegraph_left()` de todo inimigo em aviso já vale o resto final: quem tinha menos de 0,5 s já está em 0,5 s.
  - Ordem garantida no fim: `estalo_done` → ajuste dos avisos (`stretch_telegraph`) → `ended`.
  - Os nomes `time_stop.started` e `time_stop.ended` de `audio_events.json` (`new_signals`) correspondem a esses dois.
- **A Corda vive a partida inteira:** ela passa de sala para sala. A chama `HoraParada.reset_run()` ao começar uma partida nova (depois de morrer). Ela começa cheia, em 100.
- A Corda sobe com `enemy_died`, pelo custo de cada inimigo: Tique 1, Corda-Curta 4, Atirador 4, × 3 se `is_elite`. Os custos ficam em `hora_parada.json`.

**Vigia: B → A.**
- O Vigia é um `Enemy` (classe `Vigia`, cena `boss_vigia.tscn`). Ele nasce pela onda da sala e morre pelo caminho de sempre (`enemy_died`): a sala fica limpa e A mostra a tela final.
- Sinais do Vigia:
  - `boss_awake` (letreiro);
  - `phase_changed(n)`;
  - `boss_defeated`: o vidro quebra e a chave gira por 3 s. A espera esse sinal para abrir "Continua.".
- O Vigia tem `estalo_cap_fraction = 0.12`, e a Hora Parada respeita isso em qualquer inimigo que tenha o campo.
- A barra de vida do chefe e o letreiro ficam numa `CanvasLayer` própria do Vigia: não entram em `combat_hud.gd`.

**Chave de liga e desliga do Vigia** (pedido do chefe):
- **`tower.floors` em `combat_rooms.json`.** Com `"mostrador_iv"` no fim, a sala 4 sobe para a arena. Sem ele, a sala 4 é o final.
- Nenhuma outra mudança é necessária: o laço de A trata "última sala limpa" como fim da partida.
- Até 08/12, o `mostrador_iv` fica **fora** da lista; B o põe quando o Vigia andar, com aviso a A.

**Elite: A ↔ C.** É `Enemy.make_elite(fator)`, de A, que liga o friso de C (`src/vfx/elite_trim.gd`). Isso já está em curso; não muda.

## Testes

- Cada trilha roda o smoke e o GUT antes de dizer pronto.
- Se um teste de outra trilha quebrar, avise o dono; não conserte o arquivo dele.
- O robô (`autoplay_bot.gd`) é de A. B escreve `tests/playtest/bot_jam_b.gd`, com a Hora Parada e a luta com o Vigia, e A liga esse arquivo no robô com um bloco cercado de 10 linhas, depois de 04/12.
