# Revisão de código: `src/gameplay/hero.gd` (golpes, combo, corrida e impulso do especial)

- **Data:** 01/12/2026
- **Revisor:** `[2] Programador de Gameplay`
- **Escopo:** revisão independente (somente leitura; **nenhum arquivo em `src/` ou `assets/` foi alterado**) das mudanças de hoje em `src/gameplay/hero.gd` (combo emendado sem passo de `idle`, corrida no mesmo passo em que o golpe acaba, impulso do especial `special.lunge_distance`) e da máquina de estados / dados / testes do herói.
- **Arquivos lidos:** `production/TIME.md`, `production/FERRAMENTAS.md`, `design/game-brief.md`, `design/combate-e-cartas.md`, `src/gameplay/hero.gd`, `src/gameplay/antigo/hero_antes_da_corrida_no_mesmo_passo_2026-12-01.gd.txt`, `src/gameplay/actor_sprite.gd`, `src/gameplay/actor.gd`, `src/gameplay/combat_world.gd`, `src/gameplay/combat_fx.gd`, `src/gameplay/combat_modifier.gd`, `src/gameplay/strike.gd`, `src/gameplay/hero_input.gd`, `src/gameplay/player_input_source.gd`, `src/ai/enemy.gd`, `src/core/main.gd`, `assets/data/combat_hero.json`, `assets/data/actor_sprites.json`, `assets/data/vfx_jam.json`, `assets/data/jam.json`, `tests/smoke/combat_sim_check.gd`, `tests/unit/test_hero_fx_hooks.gd`, `tests/unit/test_actor_sprite_atlas.gd`.

---

## 1. Suíte headless (linha de base)

Executada a partir de `C:\Users\andre\OpenBot\Shared\projeto-roguelike-2`, sem janela:

| Suíte | Comando | Resultado | Esperado |
|---|---|---|---|
| GUT (`tests/unit`) | `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit` | **108/108** (10 scripts, 3.166 asserts, 8,092 s, saída 0) | 108/108 |
| Fumaça (`combat_sim_check`) | `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/smoke/combat_sim_check.gd` | **205/205** (0 falhas, saída 0) | 205/205 |

---

## 2. Resumo dos 5 achados mais importantes

1. **[Alta — Bug de estado] `src/gameplay/hero.gd:249-250` e `677-692`:** `_start_dodge()` não limpa `_is_moving` e o ramo `State.DODGE` não chama `_tick_free(command, 0.0)` ao encerrar — gera **1 quadro falso de `"corrida"`** ao esquivar correndo e soltar o movimento, **1 quadro fantasma de `"idle"`** ao sair da esquiva correndo ou com golpe guardado, e pode **descartar o pedido guardado** se restar menos de 1 quadro de buffer.
2. **[Alta — Diferença 60 vs 144 qps] `src/gameplay/hero.gd:240-250`, `622-637`, `696-709`:** descarte de excesso (`overshoot`) + quadro morto inicial em `FREE -> ATTACK/SPECIAL` fazem o combo de 3 golpes levar **`1,2000 s` a 60 qps** contra **`1,1736 s` a 144 qps** (e `1,1583 s` a 120 qps do teste; `1,2667 s` a 30 qps), alongam a janela ativa dos ataques 1/2 em **+25% a 60 qps (`100 ms` vs `83,3 ms` a 144 qps)** e deixam a esquiva `20,8 ms` mais travada e com menos invencibilidade efetiva a 60 qps (`166,7 ms` vs `173,6 ms`).
3. **[Alta — Bug de estado / buffer] `src/gameplay/hero.gd:531-542`, `219-221`, `237`, `561-565`:** o buffer único não verifica disponibilidade nem prioridade entre quadros — apertar `special` em recarga ou `dodge` sem carga **apaga um `attack` já guardado** (quebrando o combo para `idle`), pode **disparar atrasado** (cortando um golpe seguinte quando a carga volta dentro de `0,15 s`), e durante hitstop (`capture_input`) um clique de ataque sobrescreve uma esquiva já pedida.
4. **[Média — Bug de estado / visual na morte] `src/gameplay/hero.gd:495-505`, `229-233`, `424` (com `src/gameplay/actor.gd:63-65`):** `_on_damaged()` roda antes de `_on_died()` e define `_hurt_invulnerable_left = 0.4`; como `tick()` retorna cedo em `State.DEAD`, o cronômetro congela em `0.4`, deixando o herói **semitransparente (~84,5% de opacidade) durante toda a queda de morte**, com `is_invulnerable() == true`, e mantendo `_buffer`, `_is_moving` e `_struck` sujos.
5. **[Média — Bug de estado em cartas + dados desconectados] `src/gameplay/hero.gd:524-529`, `706-707` e `47`, `288-299`:** (a) `_dodge_recharge_left` fica sujo com o `cooldown` antigo ao encher as cargas, cobrando recarga errada na próxima esquiva após trocar cartas como `Passo Duplo`; (b) `_DEATH_ANIM_TIME = 0.8` ignora `actor_sprites.json` (`heroi.animations.morte.seconds`) e `_load_vfx_numbers()` lê `dust` e `hero_hurt_pulse` na raiz de `vfx_jam.json`, onde `dust` está sob `combat_fx_suave.dust` e `hero_hurt_pulse` não existe.

---

## 3. Achados detalhados

### A. Bugs de estado

#### A1. Esquiva não zera `_is_moving` e não transita para ação/corrida no mesmo passo (`DODGE -> FREE`)
- **Onde:** `src/gameplay/hero.gd:249-250`, `src/gameplay/hero.gd:677-692`, `src/gameplay/hero.gd:704-709`
- **O que acontece:**
  1. `_start_dodge()` (`hero.gd:677-692`) não atribui `_is_moving = false` (ao contrário de `_begin_action()` em `hero.gd:613`). Se o herói estava correndo (`_is_moving == true`), esquiva e solta as teclas de movimento durante os `0,22 s` da esquiva, no quadro em que `_tick_dodge()` muda `state = State.FREE` (`hero.gd:705`), `_tick_free()` não é chamado: a linha 251 avança `_run_clock` e a linha 252 exibe **1 quadro falso de `"corrida"`** com o herói parado.
  2. Inversamente, se o herói esquivou a partir de parado ou cancelando `ATTACK`/`SPECIAL` (`_is_moving == false`) e segura andar ou guardou `attack`/`special` (ou 2ª `dodge` com `Passo Duplo`) no buffer, o ramo `State.DODGE` (`hero.gd:249-250`) não chama `_tick_free(command, 0.0)`: o sprite cai em **1 quadro fantasma de `"idle"`** ao sair da esquiva.
  3. Se o pedido guardado durante a esquiva tiver `_buffer_left <= delta` no quadro em que `DODGE` termina, no quadro seguinte `_tick_timers(delta)` (`hero.gd:235`) **expira o buffer antes de usá-lo**, perdendo o comando dado dentro da janela de `0,15 s`.
- **Como reproduzir:**
  - Caso 1: segurar `move_right`, disparar `dodge_pressed`, zerar `move` no passo seguinte e coletar `sprite.animation_name()` a cada passo até `0,30 s` — aparece `["corrida", "esquiva", "corrida", "idle"]` com 1 passo indevido de `"corrida"` após a esquiva.
  - Caso 2: iniciar `ataque1`, cancelar com `dodge_pressed` mantendo `move_right` (ou enviar `attack_pressed` a `0,08 s` do fim da esquiva) — aparece `"idle"` entre `"esquiva"` e `"corrida"` / `"ataque"`.
- **Gravidade:** Alta
- **Conserto proposto (sem aplicar):**
  - Em `_start_dodge()`, adicionar `_is_moving = false` e `_struck.clear()`.
  - No ramo `State.DODGE` de `tick()`, após `_tick_dodge(delta)`, verificar `if state == State.FREE:` e disparar a transição imediata no mesmo passo (checando `_BUFFER_DODGE` com carga para encadeamento de múltiplas cargas e chamando `_tick_free(command, 0.0)`).

#### A2. Sobrescrita cega de `_buffer`, perda de combo por ação em recarga e disparo atrasado
- **Onde:** `src/gameplay/hero.gd:219-221`, `src/gameplay/hero.gd:236-238`, `src/gameplay/hero.gd:531-542`, `src/gameplay/hero.gd:560-566`
- **O que acontece:**
  1. `_update_buffer()` (`hero.gd:531-542`) sobrescreve `_buffer` sempre que algum botão é pressionado, sem comparar prioridade com o comando já guardado. Durante hitstop (`capture_input()`, `hero.gd:219`) ou `DODGE`, apertar `dodge` num quadro e `attack` no quadro seguinte **apaga o `dodge`** (de maior prioridade).
  2. Apertar `special` em recarga (`_special_cd_left > 0.0`) ou `dodge` sem carga (`_dodge_charges == 0`) grava `_BUFFER_SPECIAL` / `_BUFFER_DODGE` no buffer único, **destruindo um `_BUFFER_ATTACK` válido** e fazendo o combo cair em `idle` ao terminar o golpe.
  3. Esse pedido indisponível permanece no buffer por `0,15 s`: se a carga de esquiva ou a recarga do especial terminar nesse meio-tempo, **a ação dispara sozinha atrasada** — no caso de `dodge`, na linha 237, pode cortar um ataque que o jogador começou depois.
- **Como reproduzir:**
  - Durante `ataque1`, enviar `attack_pressed` (em `t = 0,20 s`) e no passo seguinte enviar `special_pressed` com `_special_cd_left > 1.0`: ao acabar `ataque1`, `_start_requested_action()` falha em `special` e não vê mais `_BUFFER_ATTACK`, caindo em `idle`.
  - Com `_dodge_charges == 0` e `_dodge_recharge_left = 0.06`, enviar `dodge_pressed`, depois `attack_pressed` quando livre: `0,06 s` depois a carga volta e `hero.gd:237` cancela o ataque com uma esquiva não solicitada naquele instante.
- **Gravidade:** Alta
- **Conserto proposto (sem aplicar):**
  - Introduzir ordem de prioridade no buffer (`dodge > special > attack`) para que um comando de menor prioridade nunca apague um de maior prioridade ainda válido.
  - Alinhar com o `[2] Game Designer` se ações em recarga/sem carga entram no buffer: caso só devam entrar se estiverem prontas (ou faltando `<= input_buffer`), impedir que uma ação indisponível sobrescreva um comando executável (ou limpar `_buffer` quando não puder ser consumido em `FREE`).

#### A3. Estado residual na morte (`_hurt_invulnerable_left` congelado em `0.4`, herói cai translúcido, `_buffer` não limpo)
- **Onde:** `src/gameplay/hero.gd:229-233`, `src/gameplay/hero.gd:424`, `src/gameplay/hero.gd:495-505` (interação com `src/gameplay/actor.gd:63-66`)
- **O que acontece:**
  - `Actor.take_hit()` (`actor.gd:63-66`) chama `_on_damaged(strike)` antes de `if health <= 0.0: _on_died(strike)`.
  - `_on_damaged()` (`hero.gd:496`) atribui `_hurt_invulnerable_left = 0.4`.
  - `_on_died()` (`hero.gd:501-505`) muda `state = State.DEAD`, mas não zera `_hurt_invulnerable_left`, `_buffer`, `_buffer_left`, `_is_moving`, `_combo_left`, `_combo_index` nem `_struck`.
  - Como `tick()` retorna cedo em `State.DEAD` (`hero.gd:229-233`) sem rodar `_tick_timers()`, `_hurt_invulnerable_left` fica congelado em `0.4` durante toda a queda de `0,8 s`. Em `_update_sprite()` (`hero.gd:424`), `_hurt_opacity()` avalia `0.55 + 0.45 * (0.5 + 0.5 * cos(0.4 * TAU * 7.0)) ≈ 0.8445`, deixando o sprite do herói morto **permanentemente semitransparente em 84,5%** durante a queda (além de `is_invulnerable()` retornar `true` para um ator morto).
  - Embora `State.DEAD` impeça hoje o disparo do `_buffer` residual, qualquer futura mecânica de reviver ou comando de teste que saia de `DEAD` dispararia o comando antigo imediatamente.
- **Como reproduzir:** com o herói em `FREE` e um pedido no buffer (`attack_pressed`), aplicar `take_hit` letal; no quadro seguinte inspecionar `hero._hurt_invulnerable_left` (`0.4`), `hero._hurt_opacity()` (`0.8445`), `hero.is_invulnerable()` (`true`) e `hero._buffer` (`&"attack"`).
- **Gravidade:** Média
- **Conserto proposto (sem aplicar):**
  - Em `_on_damaged()`, só atribuir `_hurt_invulnerable_left` se `is_alive()`.
  - Em `_on_died()`, zerar `_hurt_invulnerable_left = 0.0`, `_is_moving = false`, `_combo_left = 0.0`, `_combo_index = 0`, `_struck.clear()` e chamar `_clear_buffer()`.

#### A4. `_dodge_recharge_left` fica sujo ao completar as cargas, quebrando troca de cartas de esquiva
- **Onde:** `src/gameplay/hero.gd:524-529`, `src/gameplay/hero.gd:706-707`
- **O que acontece:**
  - Quando a recarga da esquiva termina (`hero.gd:527-528`), `_dodge_charges += 1` pode atingir `max_dodge_charges()`, mas a linha 528 sempre grava `_dodge_recharge_left = cooldown` (não `0.0`).
  - Depois, ao terminar a esquiva seguinte (`hero.gd:706-707`), a guarda `if _dodge_recharge_left <= 0.0:` falha porque `_dodge_recharge_left` ainda contém o valor da recarga anterior.
  - Se o jogador trocar ou remover uma carta que altera `dodge.cooldown` (ex.: `Passo Duplo` N1 `0,9 s` → N2 `0,6 s`, ou remover `Passo Duplo` voltando para `0,55 s`), a próxima esquiva usa o `cooldown` antigo em vez do atual.
- **Como reproduzir:** equipar um `CombatModifier` que defina `spec["cooldown"] = 0.9` para `Strike.KIND_DODGE`; esquivar e avançar `1,0 s` até encher a carga; chamar `clear_modifiers()`; esquivar novamente — `dodge_recharge_left()` inicia em `0,9 s` em vez de `0,55 s`.
- **Gravidade:** Média
- **Conserto proposto (sem aplicar):**
  - Em `_tick_timers()` (`hero.gd:527-528`), só rearmar o temporizador se ainda faltarem cargas:
    ```gdscript
    if _dodge_charges < max_dodge_charges():
        _dodge_recharge_left += GameData.num(_spec_for(Strike.KIND_DODGE, _dodge_cfg), "cooldown")
    else:
        _dodge_recharge_left = 0.0
    ```

#### A5. Cancelar ataque no preparo (`windup`) com esquiva avança o combo sem ter golpeado
- **Onde:** `src/gameplay/hero.gd:595`, `src/gameplay/hero.gd:678-680`
- **O que acontece:**
  - `_start_attack()` incrementa `_combo_index = (index + 1) % steps.size()` no instante em que o golpe começa (`hero.gd:595`), antes da fase ativa.
  - Ao cancelar nos primeiros `0,02 s` com esquiva, `_start_dodge()` (`hero.gd:678-679`) ainda abre `_combo_left = 0.4`. Como a esquiva dura `0,22 s`, restam `0,18 s` de janela ao final, fazendo o ataque seguinte sair como `ataque2` (e repetindo, pular direto para `ataque3` com 35 de dano e cancelamento de anúncio) sem jamais ter desferido os golpes 1 e 2.
- **Como reproduzir:** enviar `attack_pressed`, avançar `0,02 s` (ainda em `windup`), enviar `dodge_pressed`, avançar `0,25 s` e enviar `attack_pressed` — o sinal `attack_started` dispara com `combo_index == 1` (`ataque2`).
- **Gravidade:** Média (depende de confirmação de design)
- **Conserto proposto (sem aplicar):** confirmar com o `[2] Game Designer` se cancelar no `windup` deve preservar o passo do combo; se sim, avançar `_combo_index` apenas ao entrar na fase ativa (`_strike != null`) ou só abrir `_combo_left` em `_start_dodge()` quando `_strike != null`.

#### A6. Desalinho entre o impulso (`lunge_distance`), a hitbox em movimento e o VFX fixo (ataques e Badalada)
- **Onde:** `src/gameplay/hero.gd:623-634`, `src/gameplay/combat_fx.gd:112-114`, `src/gameplay/combat_fx.gd:124-128`, `src/gameplay/combat_world.gd:259-266`
- **O que acontece:**
  1. Em `_tick_action()`, o impulso avança durante `windup + active` e atualiza `_strike.origin = ground_pos` a cada passo ativo (`hero.gd:633`), mas `world.fx.strike_shape(_strike)` é desenhado **uma única vez** no 1º passo do ativo (`hero.gd:630`). Na Badalada (`0,18 + 0,10 s`), o anel visual fica parado onde o ativo começou (`+0,257 U`), enquanto a hitbox real continua avançando até `+0,400 U` (`+0,143 U` / ~9 px à frente do anel). Nos ataques 1 e 2, a diferença chega a `+0,213 U` (~13,6 px).
  2. A poeira da Badalada (`combat_fx.gd:112-114`) está ligada a `special_started`, nascendo no ponto inicial (`0,0 U`), `0,40 U` atrás do ponto final do impulso.
  3. Como `hero.tick()` executa `_resolve_strike()` antes de `CombatWorld._separate_bodies()` (`combat_world.gd:266`), um golpe dado colado em parede/pilar testa `_strike.origin` 1 passo de impulso além do limite físico antes do empurrão de volta.
- **Como reproduzir:** posicionar inimigo a `2,75 U` na direção da mira e disparar Badalada (raio `2,4 U` + impulso `0,4 U`): o acerto ocorre nos últimos quadros do ativo com o anel visual desenhado atrás da borda de impacto.
- **Gravidade:** Baixa (impacto visual/leitura; importante quando a carta `Badalada Dupla` for implementada)
- **Conserto proposto (sem aplicar):** confirmar com o `[2] Game Designer` e `[2] Artista Técnico` se o impulso deve encerrar antes do ativo ou se o efeito visual acompanha a posição; ao implementar `Badalada Dupla`, fixar explicitamente qual ponto do impulso o eco repete; para parede/pilar, aplicar clamp de piso antes de `_resolve_strike()` ou aceitar o deslocamento mínimo de 1 passo.

#### A7. Falta de guarda `world != null` em caminhos isolados de `hero.gd`
- **Onde:** `src/gameplay/hero.gd:405`, `src/gameplay/hero.gd:497-498`, `src/gameplay/hero.gd:630`, `src/gameplay/hero.gd:662`
- **O que acontece:** `draw_ground()` e `_light_from_room()` protegem acessos com `if world != null`, mas `_draw()` (linha 405, `world.sim_time` no modo sem arte) e `_on_damaged()` (linhas 497–498) assumem `world != null`. Em testes unitários GUT sem cena (padrão de `test_hero_fx_hooks.gd`), chamar `take_hit()` ou desenhar sem arte falha com erro de referência nula.
- **Como reproduzir:** instanciar `Hero.new()` sem atribuir `world` e chamar `take_hit(strike)` com dano > 0.
- **Gravidade:** Baixa
- **Conserto proposto (sem aplicar):** guardar `if world != null:` em `_on_damaged()` e `_draw()` (linha 405).

---

### B. Diferenças entre 60 e 144 quadros por segundo (FPS)

A simulação roda em `CombatWorld._process(delta)` com passo variável (`minf(delta, 1.0 / 30.0)` em `combat_world.gd:243-244`). O `combat_sim_check` usa `STEP = 1/120`, que é divisor exato de `0,30 s` e `0,55 s`, mascarando desvios reais em 60 e 144 qps.

#### B1. Duração do combo, janela ativa e responsividade da esquiva mudam entre 60 e 144 qps
- **Onde:** `src/gameplay/hero.gd:237-250`, `src/gameplay/hero.gd:507-508`, `src/gameplay/hero.gd:618-637`, `src/gameplay/hero.gd:694-709`
- **O que acontece:**
  1. **Assimetria no quadro 0:** `FREE -> ATTACK/SPECIAL` inicia em `_tick_free()` com `_action_time = 0.0` e **não executa `_tick_action(delta)` nesse quadro** (1 quadro morto inteiro: `+16,7 ms` a 60 qps, `+6,9 ms` a 144 qps, `+33,3 ms` a 30 qps). Já `DODGE` inicia na linha 238 e executa `_tick_dodge(delta)` imediatamente na linha 250.
  2. **Descarte de excesso (`overshoot`) + precisão de ponto flutuante:** em IEEE-754 double (mesma aritmética de `float` no GDScript), somar `1.0 / 60.0` dezoito vezes resulta em `0,29999999999999993 < 0,30`, empurrando `ataque1` e `ataque2` para **19 ticks (`0,3167 s`)** a 60 qps. O excesso não é repassado para a ação encadeada em `_tick_free(command, 0.0)`.
  3. **Tabela comparativa (calculada diretamente nas fórmulas de `hero.gd`):**

| Métrica | Dado (`combat_hero.json`) | 30 qps (`MAX_STEP`) | 60 qps | 120 qps (`combat_sim_check`) | 144 qps | Diferença 60 vs 144 qps |
|---|---|---|---|---|---|---|
| `ataque1` / `ataque2` (duração) | `0,300 s` | `0,3333 s` (10) | `0,3167 s` (19) | `0,3000 s` (36) | `0,3056 s` (44) | **+11,1 ms** cada a 60 qps |
| `ataque3` / `especial` (duração) | `0,550 s` | `0,5667 s` (17) | `0,5500 s` (33) | `0,5500 s` (66) | `0,5556 s` (80) | `-5,6 ms` a 60 qps |
| Combo completo (c/ quadro 0) | `1,150 s` | `1,2667 s` | **`1,2000 s`** | `1,1583 s` | **`1,1736 s`** | **+26,4 ms** mais lento a 60 qps |
| Janela ativa `ataque1/2` (`80 ms`) | `80,0 ms` | `100,0 ms` (3) | **`100,0 ms`** (6) | `91,7 ms` (11) | **`83,3 ms`** (12) | **+16,7 ms (+20%)** a 60 qps |
| 1º quadro ativo `ataque1/2` (`70 ms`) | `70,0 ms` | `100,0 ms` | `83,3 ms` | `75,0 ms` | `76,4 ms` | `+6,9 ms` de atraso a 60 qps |
| Janela ativa `ataque3` (`100 ms`) | `100,0 ms` | `133,3 ms` (4) | `116,7 ms` (7) | `108,3 ms` (13) | `104,2 ms` (15) | `+12,5 ms` a 60 qps |
| Invencibilidade `dodge` (`180 ms`) | `180,0 ms` | `166,7 ms` (5) | **`166,7 ms`** (10) | `175,0 ms` (21) | **`173,6 ms`** (25) | **-6,9 ms** a 60 qps |
| Tempo até voltar a agir após `dodge` | `220,0 ms` | `266,7 ms` | **`250,0 ms`** | `233,3 ms` | **`229,2 ms`** | **+20,8 ms** travado a 60 qps |

  4. A posição inicial do VFX de golpe (`hero.gd:630`) também muda com o FPS porque `lunge` corre antes de `_build_strike()` no primeiro quadro em que `_action_time >= windup`: `0,222 U` a 60 qps vs `0,204 U` a 144 qps (`0,267 U` a 30 qps).
- **Como reproduzir:** executar `_check_combo()` e `_check_dodge()` com `STEP = 1.0 / 60.0` e `STEP = 1.0 / 144.0` e registrar tempo total, ticks ativos e ticks de invencibilidade.
- **Gravidade:** Alta
- **Conserto proposto (sem aplicar):**
  - Opção estrutural (decisão do `[2] Programador Líder` / `[2] Diretor Técnico`): rodar `CombatWorld.step()` em passo fixo com acumulador (ex.: 120 Hz) desacoplado do `_process(delta)`, garantindo determinismo idêntico em 30, 60 e 144 qps.
  - Opção pontual em `hero.gd` (mantendo passo variável): propagar o `overshoot = _action_time - total` ao encadear ação ou corrida (`_tick_free(command, overshoot)`), usar tolerância `- 1e-6` nos limites de fase/duração, e padronizar o tratamento do quadro 0 entre `ATTACK`/`SPECIAL` e `DODGE`.

#### B2. Corrida no mesmo passo avança `_run_clock` com `delta` cheio enquanto o deslocamento foi `0`
- **Onde:** `src/gameplay/hero.gd:244-252`
- **O que acontece:** quando o golpe acaba com a tecla de movimento segurada, `_tick_free(command, 0.0)` marca `_is_moving = true` sem mover `ground_pos` (`* 0.0`), mas a linha 251 chama `_advance_run_clock(delta)` com o **`delta` cheio** do quadro. A 60 qps, `_run_clock` já nasce adiantado em `16,7 ms` (a 30 qps, `33,3 ms`) sem 1 pixel de deslocamento no chão; a 144 qps, apenas `6,9 ms`.
- **Como reproduzir:** encerrar `ataque1` segurando `move_right` em `dt = 1/60` vs `dt = 1/144` e inspecionar `hero._run_clock` e a variação de `ground_pos` no passo em que a animação troca para `"corrida"`.
- **Gravidade:** Média
- **Conserto proposto (sem aplicar):** passar para `_advance_run_clock()` apenas o tempo efetivamente gasto correndo nesse quadro (`0.0` se a opção for não mover no passo de transição, ou o `overshoot` se o deslocamento passar a usar o resto do quadro).

#### B3. Espaçamento do rastro da esquiva (`_trail_gap`) descarta resto de `delta`
- **Onde:** `src/gameplay/hero.gd:700-703`
- **O que acontece:** `_trail_gap = _TRAIL_SPACING` zera o erro acumulado em vez de somar `_TRAIL_SPACING`, fazendo o intervalo efetivo entre fantasmas variar com o FPS (`33,3 ms` a 60 qps vs `34,7 ms` a 144 qps).
- **Como reproduzir:** comparar os instantes de criação de cada item em `_trail` durante uma esquiva a `1/60` vs `1/144`.
- **Gravidade:** Baixa
- **Conserto proposto (sem aplicar):** trocar `_trail_gap = _TRAIL_SPACING` por `_trail_gap += _TRAIL_SPACING`.

---

### C. Números fixos no código que deviam estar nos dados (`assets/data/*.json`)

#### C1. `_DEATH_ANIM_TIME = 0.8` duplicado e desconectado de `assets/data/actor_sprites.json`
- **Onde:** `src/gameplay/hero.gd:47`, `src/gameplay/hero.gd:429` (e fallback em `432`, `435`, `479`, `482`)
- **O que acontece:** `assets/data/actor_sprites.json:18` já declara `"morte": {"seconds": 0.8}`, e `src/ai/enemy.gd:111-112` lê esse valor dos dados. Porém `hero.gd` ignora o JSON e usa a constante fixa `_DEATH_ANIM_TIME = 0.8`. Qualquer ajuste de duração da morte no JSON dessincroniza o herói do véu em `assets/data/jam.json`.
- **Como reproduzir:** alterar `heroi.animations.morte.seconds` em `actor_sprites.json` para `1.2` e observar que `hero.gd:429` continua fechando a animação em `0,8 s`.
- **Gravidade:** Média
- **Conserto proposto (sem aplicar):** ler `_death_time = _sprite.spec_num("morte", "seconds", _DEATH_ANIM_TIME)` no `_ready()` de `hero.gd` (como faz `enemy.gd`) e atualizar `combat_sim_check.gd:1479` para validar contra o valor lido dos dados.

#### C2. `_load_vfx_numbers()` lê chaves inexistentes na raiz de `vfx_jam.json`, mantendo constantes fixas ativas
- **Onde:** `src/gameplay/hero.gd:52-56`, `src/gameplay/hero.gd:288-299` vs `assets/data/vfx_jam.json:56-64`
- **O que acontece:** `hero.gd` procura `data.get("dust", {})` e `data.get("hero_hurt_pulse", {})` na **raiz** de `vfx_jam.json`. No arquivo real, `"dust"` está dentro de `"combat_fx_suave"` (`vfx_jam.json:63`) e `"hero_hurt_pulse"` não existe em nenhum nível. Resultado: o pulso de dano (`7,0 Hz`, opacidade mínima `0,55`) está preso nos valores fixos de `hero.gd:55-56`, e um eventual `step_seconds` adicionado em `combat_fx_suave.dust` será ignorado silenciosamente.
- **Como reproduzir:** inspecionar `assets/data/vfx_jam.json` e executar `hero._load_vfx_numbers()`: ambos os blocos retornam `{}`.
- **Gravidade:** Média
- **Conserto proposto (sem aplicar):** alinhar o contrato de `vfx_jam.json` com o `[2] Artista Técnico` (adicionar o bloco `"hero_hurt_pulse"` ao JSON e ler `dust` em `combat_fx_suave.dust` com fallback para a raiz), além de testar `_load_vfx_numbers()` contra dados reais no GUT.

#### C3. `_BODY_HEIGHT_PX = 144.0` (`center_height_px() = 72.0`) diverge de `actor_sprites.json` (`body_center_px: 96`) e demais constantes visuais/controle em `hero.gd`
- **Onde:**
  - `src/gameplay/hero.gd:40` (`_MOVE_DEADZONE = 0.1`, usado em `553`, `572`, `681`)
  - `src/gameplay/hero.gd:41-42`, `317-318` (`_TRAIL_TIME = 0.28`, `_TRAIL_SPACING = 0.03`, raio `1.2`, alfa `0.45`)
  - `src/gameplay/hero.gd:43`, `199`, `204` (`_BODY_HEIGHT_PX = 144.0` vs `actor_sprites.json:9` `"body_center_px": 96`)
  - `src/gameplay/hero.gd:308` (`0.45`, `0.1`, `0.05` do piscar legado), `323-333` (pesos/raios de sombra), `337-339` (opacidades `0.18`/`0.7` da Badalada), `425` (brilho da esquiva `0.3`), `455-460` (geometria do triângulo de mira)
  - `src/gameplay/hero.gd:593`: `base["lunge_distance"] = GameData.num(_attack_cfg, "lunge_distance")` sobrescreve incondicionalmente um `lunge_distance` específico que venha a ser colocado em `attack.steps[i]`.
- **O que acontece:** parâmetros de controle, geometria e feedback visual ficam fora de `assets/data/*.json`, contrariando `design/combate-e-cartas.md:3`, e `hero.gd:593` impede balancear impulso diferente para o golpe 3 sem mexer no código.
- **Como reproduzir:** inspeção direta de `hero.gd` vs `combat_hero.json`, `actor_sprites.json` e `vfx_jam.json`.
- **Gravidade:** Baixa
- **Conserto proposto (sem aplicar):** mover `_MOVE_DEADZONE` e `body_height_px` para `combat_hero.json`, rastro/brilho da esquiva para `vfx_jam.json`, reconciliar `72 px` vs `96 px` com o `[2] Diretor Técnico` / `[2] Artista Técnico`, e em `hero.gd:593` aplicar o valor global de `attack.lunge_distance` apenas quando `not base.has("lunge_distance")`.

---

### D. Casos sem teste (cobertura faltante)

Não existe hoje suíte unitária GUT para combate do herói (`tests/unit/` tem apenas `test_hero_fx_hooks.gd` e `test_actor_sprite_atlas.gd`); todo o combate do herói está em `tests/smoke/combat_sim_check.gd` rodando exclusivamente a `120 qps` (`STEP = 1.0 / 120.0`).

| # | Caso sem teste | Arquivo relacionado | O que pegaria / risco | Gravidade |
|---|---|---|---|---|
| D1 | Combate do herói em **60 qps, 144 qps e 30 qps** (combo completo, janela ativa, esquiva, corrida pós-golpe) | `tests/smoke/combat_sim_check.gd:12` | Pegaria imediatamente B1 e B2 (`1,200 s` vs `1,173 s`, `+25%` janela ativa a 60 qps) | Alta |
| D2 | Saída da esquiva (`DODGE -> FREE`) soltando movimento, segurando movimento ou com ataque/especial/esquiva no buffer | `src/gameplay/hero.gd:249-250`, `677-709` | Pegaria A1 (quadro falso de `"corrida"`, quadro fantasma de `"idle"` e buffer expirando) | Alta |
| D3 | Prioridade e sobrescrita do `input_buffer` (hitstop via `capture_input`, `special` em recarga e `dodge` sem carga) | `src/gameplay/hero.gd:219-221`, `531-542` | Pegaria A2 (perda de combo e disparo atrasado de esquiva/especial) | Alta |
| D4 | Emendas cruzadas `ATTACK -> SPECIAL`, `SPECIAL -> ATTACK` e troca de mira (`facing`) entre golpes encadeados | `tests/smoke/combat_sim_check.gd:237-260` | Hoje `_check_combo_chain` só testa `ataque -> ataque`, `ataque1 -> corrida`, `especial -> corrida` e mira fixa | Média |
| D5 | Cancelamento de `SPECIAL` com `DODGE` (windup e ativo) e cancelamento de `ATTACK` no `windup` | `tests/smoke/combat_sim_check.gd:390-396` | Verifica recarga gasta sem acertar, ausência de dano após cancelar e regra de `_combo_index` (A5) | Média |
| D6 | Morte com buffer preenchido e verificação de opacidade/invulnerabilidade do herói morto | `tests/smoke/combat_sim_check.gd:408-433` | Pegaria A3 (`_hurt_opacity() == 0.8445` e `is_invulnerable() == true` durante a queda) | Média |
| D7 | `CombatModifier` (`equip_modifier`, `clear_modifiers`, `reduce_special_cooldown`) e múltiplas cargas de esquiva (`Passo Duplo`) | `src/gameplay/hero.gd:130-185`, `524-529` | Pegaria A4 (`_dodge_recharge_left` sujo após trocar carta) e cobre todo o gancho de cartas do passo 2 | Média |
| D8 | Impulso do especial (`special.lunge_distance`) encostado em parede/pilar e direção sem mouse (controle) | `tests/smoke/combat_sim_check.gd:339-363` | Garante limite físico e alinhamento de hitbox/efeito (A6) | Baixa |
| D9 | `_load_vfx_numbers()` contra `vfx_jam.json` real e leitura de `morte.seconds` de `actor_sprites.json` | `tests/unit/test_hero_fx_hooks.gd:122-130` | Pegaria C1 e C2 (hoje o teste injeta `_step_from_data = true` manualmente) | Média |
| D10 | Proteção contra golpe duplo explícita a 144 qps (muitos ticks na fase ativa + inimigo entrando no meio do ativo) | `src/gameplay/hero.gd:627-635` | Confirma 1 acerto por inimigo por golpe em taxas altas de quadros | Baixa |

- **Conserto proposto (sem aplicar):** criar `tests/unit/test_hero_combat.gd` no GUT cobrindo D1 a D10 em matriz de passos (`1/30`, `1/60`, `1/120`, `1/144`), mantendo `combat_sim_check.gd` intacto como regressão de integração.

---

## 4. O que não foi conferido nesta revisão

- **Jogo na mão (sensação de controle):** tudo rodou sem janela (`--headless`), sem teclado, mouse ou controle reais.
- **Execução no navegador (WebGL 2 / pacote `.zip`):** não foi exportado nem medido com `delta` real de navegador em monitores de 60 Hz e 144 Hz.
- **Pé de trás do especial em pixels sobre o atlas atual:** não foram geradas fotos com `tools/run_hidden.py` nesta revisão estática.
- **Interação futura com a Hora Parada:** ainda não está integrada em `src/gameplay/hero.gd`.
- **Demais arquivos de `src/` fora do escopo pedido** (`combat_room.gd`, `tower_run.gd`, `room_scenery.gd`, `audio_director.gd`).
