# Hora Parada e Vigia: especificação para implementar (jam TIMERUSH)

**[2] Diretor Técnico, 01/12/2026. Pedido do chefe b4cb0b45.**

- **Quem implementa:** o [2] Programador de Gameplay. O [2] Programador Líder passa a tarefa e revisa.
- **Quem decide as dúvidas de arquitetura:** eu.

**Fontes:**
- números: `design/versao-jam-dados.md`, §4 (Vigia) e §5 (Hora Parada); **copie de lá, não daqui**;
- regras: `design/versao-jam.md`;
- arquitetura: `docs/architecture/adr-0004-hora-parada-e-projeteis-em-lote.md`;
- divisão de arquivos: `production/versao-jam-trilhas.md` (a coluna e os blocos B passam a ser do Programador de Gameplay).

**Prazos:**
- Hora Parada: **06/12**;
- Vigia andando: **08/12**;
- Vigia completo: **11/12**.

**Primeiro corte, se apertar:** a fase 2 do Vigia com o golpe D.

## 0. O que já existe (não refazer)

| Peça | Onde | Estado |
|---|---|---|
| Visual da Hora Parada (tela fria, Marca ciano, risco do Estalo, clarão) | `src/vfx/hora_parada_vfx.gd` ([2] Artista Técnico), teste `tests/unit/test_hora_parada_vfx.gd` | Pronto. O contrato está no topo do arquivo |
| Sons da Hora Parada e do Vigia | `assets/data/audio_events.json` (`time_stop_*`, `boss_vigia_*`, `time_effects`) | Prontos, falta ligar |
| Tecla | `Q` e `LB` (botão 9) livres no mapa de entrada | Falta criar a ação `hora_parada` |
| Relógio do combate | `CombatWorld.step(delta)`; `Enemy.time_factor` já escala o estado, a IA e a animação | Usar |
| Lógica da Hora Parada, Vigia | — | **Nada escrito** |

## 1. Hora Parada

### Arquivos

| Arquivo | O quê |
|---|---|
| `src/gameplay/hora_parada.gd` (novo, `class_name HoraParada`, `extends Node`) | Toda a lógica: Corda, estado parado, caderno de golpes, Estalo |
| `assets/data/hora_parada.json` (novo) | O bloco `hora_parada` de `versao-jam-dados.md` §5, mais `"enemy_cost": {"tique": 1, "corda_curta": 4, "atirador_ponteiros": 4}` e `"elite_cost_scale": 3` |
| `src/ui/corda_meter.gd` (novo) | Barra da Corda debaixo da barra da Badalada; liga em `corda_changed` |
| `tests/unit/test_hora_parada.gd` (novo, GUT) | Os testes da seção 1.5 |
| Blocos cercados `# [B] Hora Parada` … `# [/B]` | `combat_world.gd`, `enemy.gd`, `combat_hud.gd`, `audio_director.gd`, `project.godot` (seção 1.3). O [2] Programador Líder sabe e libera o horário |

### Comportamento

**API:**
- Sinais: `started`, `marked(enemy)`, `estalo_pulse(enemy)`, `estalo_done`, `ended`, `corda_changed(valor, maximo)`, `corda_full`, `denied`.
- Métodos: `toggle()`, `is_stopped()`, `is_frozen(enemy)`, `freeze_one(enemy, segundos)` (para a carta Badalada Muda), `reset_run()`.

**Corda:**
- Começa em 100.
- Ligar exige 100. Sem Corda cheia, emite `denied` e nada acontece.
- Ao ligar, vai a 0.
- Sobe com `world.enemy_died`: `corda_per_cost × custo`, × 3 para `enemy.is_elite`.
- Não sobe enquanto o tempo está parado.
- O Estalo dá Corda pelas mortes que causa.
- **Vive a partida inteira:** passa de sala para sala. O `TowerRun` chama `reset_run()` em toda partida nova, também depois de morrer.

**Parado (3,0 s no relógio real do herói, ou até apertar de novo):**
- Inimigos, projéteis, fichas de ataque, avisos de surgimento e a fila de ondas não andam.
- O herói anda, esquiva, ataca e usa a Badalada. As recargas dele andam.
- Nada fere o herói.
- A pausa de acerto (`hitstop`) não vale durante a parada.

**Golpe em inimigo parado:**
- Não chama `take_hit`, nem `impact`, nem empurrão.
- Anota no caderno `{inimigo, dano, ordem}`. O dano é o do `Strike`, sem cartas.
- Chama `vfx.mark(enemy)` e emite `marked`.
- **Já vale para o `strike.is_echo`** (repetição de carta): conta como golpe.

**Fim (tecla ou 3,0 s):**
1. A Hora Parada chama `vfx.release(hero, alvos_na_ordem_da_marca)`. O `release` já chama `end_stop`; não chame de novo.
2. A cada sinal `vfx.reached(enemy)`:
   - se `is_instance_valid(enemy)` e ele estiver vivo, aplica **todo o dano guardado de uma vez**;
   - se o inimigo tiver `estalo_cap_fraction` (o Vigia tem 0,12), o dano vai até `max_health × fração`;
   - emite `estalo_pulse`.
3. O `reached` vem para todo alvo, também com o visual desligado. **Nunca solte o dano por outro caminho**, ou ele dobra.
4. Depois do último `reached`, emite `estalo_done` e roda as regras da volta:
   - **todo inimigo em aviso com menos de 0,5 s restante passa a 0,5 s:** `enemy.stretch_telegraph(0.5)`, bloco B em `enemy.gd`;
   - nenhum inimigo começa aviso novo por 0,3 s: `world.hold_enemies(0.3)`, que já existe. Aceito que eles também não andem nesses 0,3 s;
   - o pisca de 0,2 s dos projéteis fica para depois de 06/12.
5. Só então emite `ended`. **Ordem garantida: `estalo_done` → ajuste dos avisos → `ended`.** O áudio depende dela: o som do aviso volta de `T − telegraph_left()`.
6. Troca de sala ou morte durante a parada: chama `vfx.clear()`, descarta o caderno sem dano, emite `ended`, e a Corda fica como estava.

### Encaixe no `CombatWorld` (blocos B)

- `var time_stop: HoraParada` é criado em `setup()` como filho. Recebe o `world` e cria o `HoraParadaVfx`.
- No início de `step(delta)`, quando `time_stop.is_stopped()`:
  - roda `fx.tick`, `hero.tick(delta)`, `_tick_scheduled(delta)`, `time_stop.tick(delta)` e `_after_step(delta)`;
  - não roda `tokens.tick`, os inimigos, `_tick_dying`, `_tick_projectiles` nem `_separate_bodies`;
  - ignora o `hitstop`;
  - depois, `return`.
- **Durante o Estalo** (depois do fim, até `ended`) o tempo já anda normal. Os inimigos marcados que ainda não levaram o dano continuam agindo: é o comportamento do plano (o risco passa em ≤ 0,6 s).
- `strike_enemies()`: se `time_stop.is_stopped()` e o alvo estiver parado, chama `time_stop.note(enemy, strike)` no lugar de `take_hit`. O inimigo entra em `victims`, para o golpe do herói contar como acerto (combo e sons).
- **Fila de ondas:** `CombatRoom._process` chama `_tick_spawns`. Ponha no começo dele `if world.time_stop and world.time_stop.is_stopped(): return`. É 1 linha, em arquivo de A (`combat_room.gd`), com o OK do Programador Líder.
- **`freeze_one`** (carta): põe `enemy.time_factor = 0` por N segundos no relógio do herói e o devolve ao valor de antes. Não mexe nos outros.
- **Áudio** (`audio_director.gd`, bloco B): em `bind_room()`, liga `world.time_stop.started` e `ended` a `time_effects.frozen` (passa-baixas) e aos eventos `time_stop_start`, `time_stop_end`, `time_stop_mark` (no `marked`), `time_stop_estalo_pulse` (no `estalo_pulse`), `time_stop_estalo`, `time_stop_ready` (no `corda_full`) e `time_stop_denied`. Os nomes estão em `audio_events.json`.

### Testes mínimos (GUT, sem janela, passo de 1/120 s e de 1/60 s)

1. Ligar sem Corda cheia: emite `denied`, nada para.
2. Ligar com 100: inimigo e projétil não se movem por 3,0 s; o herói se move; a Corda fica em 0.
3. 8 golpes do combo num inimigo parado: 0 de dano durante a parada; no Estalo, **190** de dano de uma vez (conta de `versao-jam-dados.md` §5).
4. Teto: um alvo com `max_health` 2400 e `estalo_cap_fraction` 0,12 recebe no máximo 288.
5. Aviso com 0,2 s restante antes da parada: depois de `ended`, `telegraph_left()` = 0,5; a ordem dos sinais é `estalo_done` → `ended`.
6. Morte de um Corda-Curta comum dá +5,2 de Corda; de elite, +15,6; durante a parada, +0.
7. Alvo que morre (por outro golpe) antes do seu `reached`: nada quebra, e o dano não vai para outro.
8. `vfx` com `"enabled": false`: o dano chega uma vez só.
9. O mesmo teste 3 a 60 e a 144 qps: mesmo dano e mesma duração (±1 passo).

## 2. O Vigia

### Arquivos

| Arquivo | O quê |
|---|---|
| `src/boss/vigia.gd` (novo, `class_name Vigia`, `extends Enemy`) | Fases, escolha de golpe, pausa entre golpes, andar até o herói dentro do raio de 9 U |
| `src/boss/vigia_attack.gd` (novo) | Os golpes A–D como dados → `Strike`; desenho do aviso no chão (o vermelho é da engine) |
| `src/boss/boss_bar.gd` (novo) | Barra de vida do chefe e letreiro, numa `CanvasLayer` própria |
| `scenes/actors/boss_vigia.tscn` (nova) | Cena com o script |
| `assets/data/boss_vigia.json` (novo) | O bloco `vigia` de `versao-jam-dados.md` §4, mais `"body": {...}` (seção 2.3) |
| `tests/unit/test_vigia.gd` (novo, GUT) e `tests/playtest/bot_jam_b.gd` (robô) | Seção 2.4 |
| Dados de A (o Programador Líder cola) | Em `combat_enemies.json`: `"vigia": {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"}`. Em `combat_rooms.json`: a sala `mostrador_iv` (§4 dos dados), com uma onda `{"enemy": "vigia", "positions": [[18, 18]]}` |

### Como encaixa sem código novo no laço

- O Vigia nasce pela onda da sala e morre pelo caminho de sempre (`notify_enemy_died` → sala limpa).
- A tela final de A espera `boss_defeated`: o vidro quebra e a chave gira por 3 s.
- **Chave de liga e desliga:** `tower.floors` de `combat_rooms.json`. Com `"mostrador_iv"` no fim, a sala 4 sobe para a arena; sem ele, a sala 4 é o final. Fica **fora** até ele andar (08/12).

### Golpes, como usar o que existe

| Golpe | Forma | Como |
|---|---|---|
| A. Varredura | setor de 100°, raio 6,5 | `Strike.Shape.ARC` (já existe) |
| B. Pêndulo | setor de 180°, raio 5,5, 2 batidas (0 s e 0,9 s) | Dois `Strike` ARC contra o herói (`world.strike_hero`). A 2ª batida sai de um temporizador próprio no relógio do Vigia. Não use `world.schedule_strike`, que é para golpes contra inimigos |
| C. Badalada | anel de 1,0 de largura que cresce a 7 U/s até 18 U | **Novo:** `Shape.RING` em `strike.gd`, com `inner_reach`, e `contains` testa `inner ≤ d ≤ reach`. Muda um arquivo de A: peça ao Programador Líder. A cada passo o anel testa o herói **uma vez por golpe** (guarde "já acertou") |
| D. Estocada (só fase 2) | 5 círculos de raio 1,4, um a cada 0,4 s, cada um trava 0,25 s antes de bater, onde o herói **estava** | `Shape.CIRCLE`; o aviso de cada círculo segue o herói até a trava |

- **Todo o tempo do Vigia** (aviso, trava, ativo, pausa, virada de fase) anda em `delta × time_factor`. A Hora Parada o congela igual aos outros, sem código especial.
- Ele não é cancelado nem empurrado: `cancellable: false`, `pushable: false` → ignore `apply_knockback` e `cancels_telegraph`.
- **Escolha do golpe:** sorteio igual entre os elegíveis, nunca o mesmo duas vezes seguidas, com o **RNG próprio do Vigia** (`RandomNumberGenerator` com semente da sala), não o `randi()` global. Assim o teste repete.
- **Virada em 50%:** para por 2,0 s sem agir, levando dano normal; troca o vidro; nenhum golpe começa.
- **Aviso mínimo de 0,7 s:** assert ao carregar os dados.

### Corpo provisório (os desenhos do Ilustrador podem atrasar)

- `boss_vigia.json` → `"body": {"art": "cordacurta", "scale": 1.8}`: usa as tiras do Corda-Curta ampliadas (plano B de `versao-jam.md`, risco 6).
- Quando chegarem as poses, a troca é só de dado (`"art": "vigia"` + `actor_sprites.json`). A cabeça de mostrador desenhada em código fica para o fim, se sobrar tempo.

### Testes

1. Fase 1 só escolhe A, B e C; fase 2 inclui D; nunca repete o golpe anterior (1.000 sorteios com semente fixa).
2. A e B só com o herói a até 8,5 U e 7,5 U do corpo.
3. O anel acerta o herói uma vez quando passa por ele, e não acerta quem está dentro do raio interno.
4. Virada em 50%: 2,0 s sem golpe, com dano normal.
5. Hora Parada no Vigia: ele congela por 3,0 s; o Estalo nele ≤ 288.
6. **Robô** (`bot_jam_b.gd`, ligado no `autoplay_bot.gd` com um bloco de 10 linhas pelo Programador Líder): esquiva de 70% vence; esquiva de 30% perde. Mede a duração (meta: 80 a 120 s) e a vida perdida. Fotos em `production/qa/evidence/jam-b-<data>-<n>/` (pasta nova).

## 3. Passo fixo: decisão

**Depois do jam.** Até 15/12 o mundo continua com passo variável e teto (`step(minf(delta, MAX_STEP))`).

Motivo:
- Passo fixo sem interpolação faz o boneco tremer em monitor de 144 Hz.
- Com interpolação, mexe em todo ator, na câmera e nos testes: são dias, e o jam não tem.
- O que o passo fixo resolveria já está controlado no herói: a sobra de tempo passa de uma ação para a seguinte, e tudo fica a ±1 passo do dado em 30, 60, 120 e 144 qps (`FERRAMENTAS.md` §30).

**Regra até lá, para código novo (Hora Parada e Vigia):**
- todo temporizador passa a sobra adiante, em vez de jogá-la fora;
- toda duração é testada a 60 e a 144 qps.

**Depois do jam:** ADR com passo fixo de 120 Hz no `CombatWorld`, acumulador e interpolação só no desenho.
