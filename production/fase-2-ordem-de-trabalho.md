# Fase 2: ordem de trabalho dos programadores

**[2] Programador Líder, 01/12/2026.** Pedido do chefe b4cb0b45. Fontes: `design/fase-2-mecanicas-e-roguelike.md` ([2] Game Designer), `production/hora-parada-e-vigia-espec.md` ([2] Diretor Técnico), `design/versao-jam-dados.md` §4 a §7, `production/versao-jam-trilhas.md`. Envio-alvo do jam: 15/12. Este arquivo é o que vale para **quem edita o quê** e para **a forma das cartas**. Onde ele e a `versao-jam-trilhas.md` discordarem, vale este.

## 1. Quem faz o quê, na ordem

| Dono | Fila (cada item com teste) | Prazo |
|---|---|---|
| **[2] Programador de Gameplay** (G) | **G1 Hora Parada** (`hora-parada-e-vigia-espec.md` §1, mais o som: bloco B de `audio_director.gd` e `time_effects`) | 06/12 |
| | **G2 Vigia** (§2 da mesma especificação) | andando 08/12, completo 11/12 |
| **[2] Programador de Ferramentas e Testes** (T) | **T1** `cards.json`, `CardDeck`, `CardOffer`, `CardFactory` e o simulador de 10 000 ofertas | 03/12 |
| | **T2** cartas Mão Ligeira, Passo Duplo e Badalada Dupla, mais o gancho `tick` | 05/12 |
| | **T3** Lâmina Corroída (ferrugem) | 06/12 |
| | **T4** Badalada Muda (usa `freeze_one` de G1) | 08/12 |
| | **T5** teste de 1000 sementes (depois de L2) | 05/12 |
| | **T6** `controle_xbox_check` com a ação `hora_parada`; robô que aperta Q e escolhe carta; bloco do `bot_jam_b.gd` no `autoplay_bot.gd` | 09/12 |
| | **T7** (só se sobrar tempo) números fixos do `hero.gd` para `combat_hero.json`, bloco `visual` | fila de espera |
| **[2] Programador de UI e HUD** (U, a partir de 01/12) | **U1** moldura, ilustração com reserva e ícone de cada naipe na tela de oferta e nas vagas (P6). Dono de `src/ui/*`, menos as linhas `[B]` do `CordaMeter` (G) e `boss_bar.gd` (G, com aviso) | 03/12 |
| | **U2** ícones de estado no inimigo e na barra do Vigia (P7) | 04/12 |
| | **U3** números de dano flutuantes (P7) | 06/12 |
| | **U4** 4ª vaga Combo no HUD, faixa bicolor, micro-indicadores do herói (P12) | 09/12 |
| | **U5** (a confirmar) a tela do relógio "Na hora" (L4) e a da Oferta da Porta (L5); a regra e os dados ficam comigo | 11/12 e 12/12 |
| **[2] Programador Líder** (L) | **L1** `Shape.RING` em `strike.gd` e a ação `hora_parada` (Q e LB) em `project.godot` | 02/12 |
| | **L2** sorteio da tentativa: semente, `--seed`, `tower.shuffle`, `wave_variants` | **feito 01/12** (veja §6) |
| | **L3** tela de oferta, vagas no HUD, ligação com a subida e com a morte | **feito 01/12** (`production/FERRAMENTAS.md`, seção 34); daqui para a frente a tela e as vagas são de U (U1 a U4) |
| | **L4** relógio da sala "Na hora" (regra e HUD; `par_seconds` em `combat_rooms.json`) | 11/12 |
| | **L5** Oferta da Porta (`jam.door_offer_from_deaths`) | 12/12 |
| | **L6** colar o Vigia em `combat_enemies.json` e `combat_rooms.json`, `reset_run()` no `TowerRun`, a linha da fila de ondas em `CombatRoom._process` | **feito 01/12**: `vigia` (cena e ficha) e a arena `mostrador_iv`, fora de `tower.floors`; a fila de ondas e o `forget_run()` já estão. **Torre ligada 01/12 como variante** `tower.variants.vigia` (`--torre=vigia`, console `torre vigia`; 5 andares, o 5º é o `mostrador_iv`): a semente do Vigia sai do fluxo da tentativa (`CombatRoom._spawn_enemy`), `final_delay` 3,0 s nos dados da arena antes da tela final (`TowerRun`), `boss` nas stats da sala, fala de morte do Vigia e o dia "A quarta hora passou." (`final_day_boss`) na tela final; 8 testes novos em `tests/unit/test_tower_vigia.gd` (60 e 144 qps). O Vigia vira o padrão da torre em 08/12 se a suíte e os robôs estiverem verdes |
| | **L7** passo de motor do relevo de luz (normais sobre a pintura de hoje; pedido do chefe 6ffde6c2) | **feito 01/12**, desligado por padrão (seção 35 de `FERRAMENTAS.md`) |
| | Revisão: o Diretor Técnico revisa os lotes de cartas e combos de T e a medida do Vigia (decisão do chefe, 01/12); eu só reviso o que tocar em `EnemyStatus`, `time_factor`, `combat_world.gd` e `hora_parada.gd` | a cada entrega |

**Decisão do chefe (01/12, à tarde):** o sorteio da tentativa, a Oferta da Porta e o relógio "Na hora" entram no jam; o corte entre o Vigia e as cartas só vai ao usuário se faltar tempo. A regra do relógio é minha (o Game Designer a sugeriu para o Programador de Gameplay, mas ele está com a Hora Parada e o Vigia; o relógio mora em `combat_room.gd`, que é meu).

**Capacidade:** G tem 2 itens grandes em 10 dias e T tem 6 itens médios; eu sou o terceiro programador nos pontos de ligação. Se G1 passar de 06/12, o Vigia perde a fase 2 (golpe D). Se T passar de 08/12, as cartas ficam em 3 (saem Lâmina Corroída e Badalada Muda), como diz o plano do Game Designer.

## 2. Quem pode gravar em cada arquivo

Um arquivo, um dono por vez. Para mexer num arquivo que não é seu, mande mensagem ao Programador Líder antes, com o trecho. Leia o arquivo de novo logo antes de editar. Versão anterior de todo arquivo que já existe vai para `antigo/` ao lado, com o nome `<arquivo>_antes_de_<motivo>_2026-12-DD.<ext>.txt` (como os de `src/gameplay/antigo/`).

| Dono | Arquivos |
|---|---|
| **G** | `src/gameplay/hora_parada.gd`, `src/ui/corda_meter.gd`, `src/boss/*`, `scenes/actors/boss_vigia.tscn`, `assets/data/hora_parada.json`, `assets/data/boss_vigia.json`, `tests/unit/test_hora_parada.gd`, `tests/unit/test_vigia.gd`, `tests/playtest/bot_jam_b.gd`; **blocos cercados** (`# [B] Hora Parada` … `# [/B]`) em `src/gameplay/combat_world.gd` e `src/ai/enemy.gd`; `src/audio/audio_director.gd`, `src/audio/audio_buses.gd`, `tests/smoke/audio_check.gd`; `src/ui/combat_hud.gd` só nas 3 linhas do `CordaMeter`, de 03/12 a 06/12 |
| **T** | `assets/data/cards.json`, `src/gameplay/cards/*`, `src/gameplay/hero.gd`, `src/gameplay/combat_modifier.gd`, `assets/data/combat_hero.json`, `tests/unit/test_card_*.gd`, `tests/unit/test_hero_*.gd`, `tests/smoke/combat_sim_check.gd`, `tests/smoke/controle_xbox_check.gd`, `tests/playtest/autoplay_bot.gd`, `tools/*` |
| **L** | `src/gameplay/tower_run.gd`, `src/gameplay/first_room_warmup.gd`, `assets/data/first_room_warmup.json`, `src/gameplay/combat_room.gd`, `src/gameplay/strike.gd`, `src/core/*`, `src/ui/*` (menos o `CordaMeter`), `src/ui/combat_hud.gd` (menos as 3 linhas de G, e só a partir de 07/12), `assets/data/combat_rooms.json`, `assets/data/combat_enemies.json`, `assets/data/jam.json`, `project.godot`, `scenes/main.tscn`, `scenes/ui/*`, `locales/*` (pelo Líder de Localização, com a lista de chaves que eu mandar) |

**Fica fora de todos:** `src/vfx/*` e `assets/data/vfx_jam.json` ([2] Artista Técnico), `assets/data/audio_events.json` ([2] Diretor de Áudio), `assets/data/scenery_kits.json`, `docs/architecture/*`, `addons/*`.

## 3. As cartas: forma do código (contrato)

Os números vêm de `design/versao-jam-dados.md` §6; a regra, de `design/fase-2-mecanicas-e-roguelike.md` §3.2. **Copie os números dali para o JSON; nenhum número de carta vai no código.** O encaixe que já existe: `CombatModifier` (ganchos), `Hero.equip_modifier(slot, carta)`, `Hero.clear_modifiers()`, `Hero.modifiers()`, `CombatWorld.schedule_strike(atraso, golpe)`, `Strike.duplicate_strike()`, `Strike.is_echo`.

### 3.1 Dados: `assets/data/cards.json`

```json
{
  "schema_version": 1,
  "max_level": 3,
  "slot_names": {"ataque": "attack", "especial": "special", "esquiva": "dodge"},
  "offer": {
    "count": 3,
    "weights": {"nova": 3, "melhoria": 2, "troca": 1},
    "owned_suit_scale": 1.5, "refused_scale": 0.5,
    "max_troca": 1, "max_same_suit": 2,
    "first_offer": {"distinct_suits": 3, "min_attack": 1}
  },
  "cards": { "<o bloco "cards" de versao-jam-dados.md §6, igual>" }
}
```

### 3.2 Classes (todas em `src/gameplay/cards/`)

| Arquivo · classe | Papel e assinaturas |
|---|---|
| `card_deck.gd` · `CardDeck` (`RefCounted`) | O que o herói tem na partida: uma carta por vaga, nível 1 a `max_level`. `signal changed`. `card_in(slot: StringName) -> StringName` (`&""` se vazia). `level_of(id: StringName) -> int` (0 se não tem). `take(id: StringName, bonus_levels: int = 0) -> Dictionary` aplica uma carta escolhida: vaga vazia → nível 1; mesma carta → +1; outra carta na vaga → **troca e entra no nível da que saiu**; depois soma `bonus_levels` e limita a `max_level`; devolve `{id, slot, level, kind}`. `clear()`. `bind(hero: Hero)`: `hero.clear_modifiers()` e, para cada vaga cheia, `hero.equip_modifier(slot, CardFactory.make(id, level))`. Chame `bind` depois de todo `take` e `clear` |
| `card_offer.gd` · `CardOffer` (`RefCounted`, funções estáticas, **sem estado global, só o `rng` recebido**) | `static roll(deck: CardDeck, rng: RandomNumberGenerator, refused: Array[StringName] = [], first_offer: bool = false) -> Array[Dictionary]`. Cada item: `{id, slot, kind, level_after}`, com `kind` em `&"nova"`, `&"melhoria"`, `&"troca"` (`level_after` sem o bônus "Na hora"). As regras são as de `versao-jam-dados.md` §6 "Oferta", itens 1 a 6, com os números de `offer` |
| `card_factory.gd` · `CardFactory` | `static make(id: StringName, level: int) -> CombatModifier`: lê `cards.json` e devolve a subclasse certa já com os números do nível. Id desconhecido: `push_error` e `null` |
| `mods/card_<nome>.gd` · uma subclasse de `CombatModifier` por carta | `func setup(level: int, cfg: Dictionary)` guarda os números do nível; sobrescreve só os ganchos de que precisa |

**Gancho novo (T2):** `CombatModifier.tick(hero: Hero, delta: float)`, vazio por padrão, chamado por `Hero.tick` uma vez por passo para cada carta equipada. É para a Lâmina Corroída (relógio da ferrugem) e para a imunidade da Badalada Muda. **O tempo parado:** com `hero.world.time_stop` existindo e `is_stopped()` verdadeiro, a ferrugem não anda (regra do Game Designer); fora isso, anda no relógio do herói.

### 3.3 As cartas e onde cada efeito entra

| Carta | Gancho | Aceite (Game Designer, `fase-2-mecanicas-e-roguelike.md` §3.2) |
|---|---|---|
| Mão Ligeira | `modify_spec(KIND_ATTACK)`: `windup`, `active` e `recovery` × `attack_time_scale[nível-1]` | N1: o combo de 3 dura 0,92 s (1,150 × 0,80), com 1 passo de folga |
| Passo Duplo | `modify_spec(KIND_DODGE)`: `charges` e o tempo por carga | N1: 2 esquivas seguidas em menos de 0,3 s; a 3ª só depois de 0,9 s |
| Badalada Dupla | `on_strike_started` no `KIND_SPECIAL`: `duplicate_strike()` com `is_echo = true`, dano × `repeat_damage_fraction`, **mesma `origin` do golpe** (a do começo do ativo, decisão A6), `world.schedule_strike(repeat_delay, cópia)` | N1: um 2º acerto 0,8 s depois, no mesmo centro, com 24 de dano; não sai um 3º. Teste com o herói parado e em movimento: o 2º acerto atinge o mesmo ponto |
| Lâmina Corroída | `on_strike_hit` (nunca no eco): +1 pilha por inimigo atingido (máx. `max_stacks`, dura `stack_duration`, renova a cada pilha); `tick` aplica `damage_per_stack_per_second × pilhas × pulse_interval` a cada `pulse_interval`. Dano de ferrugem não é golpe: sem empurrão, sem pausa, sem pilha nova | N1: 1 golpe num boneco de teste dá 16 de dano de ferrugem em 4 s (2 a cada 0,5 s). Anda no Parado; para na Hora Parada |
| Badalada Muda | `on_strike_hit` no `KIND_SPECIAL`: `world.time_stop.freeze_one(inimigo, segundos)` (API de G1). Elite e Vigia: `segundos × elite_and_guardian_scale`; depois do Parado, `immune_after` s sem poder ser parado de novo (a imunidade vive na carta, por inimigo, no `tick`) | N1: inimigo comum com `time_factor` 0 por 1,5 s, elite por 0,6 s, depois imune por 2 s. O aviso retoma de onde parou |

### 3.4 Simulador de ofertas (T1)

`tests/unit/test_card_offer.gd` (GUT): 10 000 ofertas com sementes de 1 a 10 000, de decks variados. Confere: nunca 2 cartas iguais; no máximo 1 `troca`; no máximo 2 do mesmo naipe; nenhuma carta no nível 3; a primeira oferta tem 3 naipes diferentes e pelo menos 1 de Ataque; a mesma semente e o mesmo deck dão a mesma oferta; as frequências de `nova`, `melhoria` e `troca` seguem os pesos (3, 2, 1), com folga; se sobram menos de 3 cartas, devolve as que há.

### 3.5 Como a partida liga isso (L3, depois que T1 entregar)

`TowerRun` guarda um `CardDeck` e um `RandomNumberGenerator` da semente da tentativa. Ao receber `room_cleared`, antes da subida, mostra a tela de oferta (`CardOffer.roll`); a escolha vai em `deck.take(id, bonus)` e `deck.bind(hero)`. Na morte: `deck.clear()` e `deck.bind(hero)`. O HUD mostra as 3 vagas lendo `deck`. A tela e o HUD são meus; T e G não mexem em `tower_run.gd`, `combat_hud.gd` (fora das 3 linhas de G) nem em `src/ui/*`.

## 4. Regras para tudo o que for entregue

- **Sem janela na tela do usuário.** Teste com `--headless`; imagem só por `tools/run_hidden.py` (a última linha tem de dizer `janelas_na_tela=0 pegou_foco=nao`). Pasta de fotos nova a cada rodada.
- **Sem commit nem push; nada apagado.**
- **Números nos dados**, não no código; a especificação de cada coisa diz de onde copiar.
- **Tempo:** todo temporizador novo passa a sobra de tempo adiante em vez de jogá-la fora, e toda duração é testada a 60 e a 144 qps (regra do Diretor Técnico para código novo).
- **Cada item com teste.** GUT com `"C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit`. Teste que ainda não passa fica numa subpasta de `tests/unit/` (o `-gdir` não entra em subpasta) até passar; só então sobe para `tests/unit/`.
- **Antes de dizer "pronto":** rodar a suíte inteira (GUT, `combat_sim_check`, `audio_check`, `pacote_check`) e dizer os números. A suíte de hoje: GUT 141/141, `combat_sim_check` 207/207, `audio_check` 90/90.
- **Cada entrega vai ao Programador Líder em 3 linhas** (Status, Resultado, Evidência), com o caminho dos arquivos e os nomes dos testes. Eu reviso o diff, rodo a suíte sozinho e devolvo "ok" ou a lista do que corrigir. O que muda o jogo para quem joga vai ao usuário pelo chefe, não por vocês.
- **Dúvida de arquitetura de código:** a mim. **Dúvida da Hora Parada e do Vigia:** ao Diretor Técnico (a mim primeiro, se tocar em arquivo de outro dono).

## 5. Plano de implementação (item, dono, arquivos, tamanho, data, risco)

Tamanhos como no Game Designer: pequeno até 1 dia, médio 2 a 3, grande 4 a 5. Ordem de corte se atrasar (dele, aceita por mim): Oferta da Porta → recompensa do "Na hora" → variantes B → 2 cartas (Lâmina Corroída e Badalada Muda) → fase 2 do Vigia → Vigia. Nunca cortar: a Hora Parada (no mínimo o plano B de 2 s sem Marca), a oferta de cartas (no mínimo 3 cartas), a semente e o contador do dia.

| # | Item | Dono | Arquivos principais | Tam. | Data | Risco |
|---|---|---|---|---|---|---|
| 1 | Hora Parada + som `time_effects` | G | `hora_parada.gd`, `hora_parada.json`, `corda_meter.gd`, blocos B de `combat_world.gd`, `enemy.gd`, `combat_hud.gd`, `audio_director.gd`; `test_hora_parada.gd`, `audio_check.gd` | grande | 06/12 (esqueleto 02/12) | **alto**: primeiro item grande do bot, mexe no relógio do combate (arquivo central). Plano B: 2 s parado, sem Marca |
| 2 | Cartas: dados, baralho, oferta, simulador de 10 000 ofertas | T | `cards.json`, `cards/card_deck.gd`, `card_offer.gd`, `card_factory.gd`, `test_card_offer.gd` | médio | 03/12 | médio: primeiro código de jogo do bot; o contrato está escrito (§3) |
| 3 | Cartas: 5 efeitos e o gancho `tick` | T | `cards/mods/*`, `hero.gd`, `combat_modifier.gd`, `test_card_*.gd` | médio | 05/12 (3 cartas) · 06/12 (Lâmina) · 08/12 (Muda) | **médio-alto**: a Badalada Muda espera o `freeze_one` do item 1; a ferrugem precisa de relógio próprio |
| 4 | Sorteio da tentativa: semente, `--seed`, ordem das salas 2 e 3, variantes B | L (teste T5) | `tower_run.gd`, `combat_room.gd`, `combat_rooms.json`, `test_tower_seed.gd` | pequeno | 05/12 | baixo: dados prontos no Game Designer; teste de 1000 sementes |
| 5 | Tela de oferta, vagas no HUD, ligação com a subida e com a morte | L | `src/ui/card_offer_screen.gd` + cena, `combat_hud.gd`, `tower_run.gd` | médio | 10/12 | médio: depende do item 2 (03/12) e das chaves de texto; o HUD só abre para mim depois de G sair dele (07/12) |
| 6 | Relógio "Na hora" (regra + HUD; chaves `hud.relogio` = só a palavra, o tempo e o alvo vão ao lado pelo código, e `oferta.na_hora`, já em `locales/ui.csv`) | L | `combat_room.gd`, `combat_hud.gd`, `combat_rooms.json` (`par_seconds`), `tower_run.gd` (bônus de nível) | pequeno | 11/12 | baixo; para na Hora Parada, então depende do item 1 |
| 7 | Oferta da Porta (título: chave `oferta.porta.titulo`, já em `locales/ui.csv`) | L | `tower_run.gd`, `jam.json` (`door_offer_from_deaths`), tela do item 5 | pequeno | 12/12 | baixo; é o primeiro a cair |
| 8 | Vigia | G | `src/boss/*`, `boss_vigia.tscn`, `boss_vigia.json`, `test_vigia.gd`, `bot_jam_b.gd` | grande | andando 08/12 · completo 11/12 | **alto**: começa só depois de 06/12; arte do Ilustrador pode atrasar (corpo provisório de Corda-Curta × 1,8). Corte: fase 2 |
| 9 | Pontos de ligação do Vigia e da Hora Parada: `Shape.RING`, ação `hora_parada`, linha da fila de ondas, entradas dos JSON, `reset_run()` | L | `strike.gd`, `project.godot`, `combat_room.gd`, `combat_enemies.json`, `combat_rooms.json`, `tower_run.gd` | pequeno | **RING e a ação: feitos hoje**; o resto até 1 h depois do aviso de G | baixo |
| 10 | Robôs: Q e escolha de carta, `controle_xbox_check` com `hora_parada`, bloco do `bot_jam_b` | T | `autoplay_bot.gd`, `controle_xbox_check.gd` | médio | 09/12 | médio: só roda depois dos itens 1 e 5 |
| 11 | Números fixos do `hero.gd` para os dados | T | `hero.gd`, `combat_hero.json` | pequeno | fila de espera | baixo; não muda o que se vê |
| — | `latency_comp_s` | — | — | — | — | **sem trabalho de código**: o código e o teste já existem (`audio_check.gd`, linhas 401 a 404); falta o número, que é a medida no navegador do [2] Release Manager (hoje 0,0) |
| — | Passo fixo do mundo | — | — | — | depois do jam | decidido pelo Diretor Técnico (§3 da especificação dele) |

**Onde o plano é frágil:** (a) eu sou o revisor de dois bots e dono de 5 itens, e a revisão é o gargalo; por isso cada entrega chega em 3 linhas com os nomes dos testes e eu rodo a suíte sozinho; (b) o Programador de Gameplay tem os dois itens grandes e o caminho crítico do jam (Hora Parada 06/12, Vigia 11/12); se o item 1 passar de 06/12, o Vigia perde a fase 2; (c) a velocidade do Programador de Ferramentas e Testes em código de jogo ainda não foi medida: o item 2 (03/12) é o primeiro sinal; se passar de 04/12, eu pego o item 2 e passo ao bot só os efeitos.

## 6. Sorteio da tentativa (L2, feito 01/12): o que existe e como testar

**Classe:** `RunPlan` (`src/gameplay/run_plan.gd`, `RefCounted`, puro). **Quem usa:** `TowerRun` (um plano por tentativa, no `start()` e no recomeço), `CombatRoom` (variante de ondas, número do andar, fluxo dos pontos de surgimento).

| Chamada | O que faz |
|---|---|
| `RunPlan.draw(floor_ids, shuffle_groups, variant_counts, seed)` | O sorteio puro: devolve o plano (`floors`, `variants`, `seed_value`, `offers_rng`). Para os testes de 1000 sementes (calcule `variant_counts` uma vez, com `RunPlan.variant_count(GameData.room(id))`). |
| `RunPlan.for_tower(GameData.tower(""), seed)` | O mesmo, lendo a torre dos dados (lê as 4 salas: caro para 1000 sementes). |
| `RunPlan.plain(floor_ids)` | Sem sorteio: ordem dos dados, tudo A. É o que um `TowerRun` novo usa. |
| `RunPlan.waves_for(room_cfg, variante)` | As ondas da sala na variante (0 = A; 1 = `wave_variants[0]`). |
| `plan.offers_rng` | O gerador das ofertas de carta da tentativa: passe a `CardOffer.roll(deck, plan.offers_rng, ...)`. |
| `plan.spawn_rng(posicao)` | O gerador dos pontos de surgimento daquele andar (novo a cada chamada, sempre do mesmo ponto). |
| `plan.order_changed()`, `plan.variant_at(pos)`, `plan.describe()` | Consulta e linha de log. |
| `TowerRun.enable_draw(semente = -1)` | Liga o sorteio. A `Main` liga sempre. Semente N: a 1ª tentativa usa N, as seguintes N+1, N+2...; sem semente, uma nova ao acaso por tentativa. |
| `TowerRun.plan` | O plano da tentativa de agora. |
| `--seed=N` | Depois de `--`, na linha de comando da `Main`. O log escreve `[tentativa] semente=N andares=[casa_pesos_1:A, casa_pesos_3:B, ...]`. |

**Regras (iguais às do design, §3.5):** as salas dos índices 1 e 2 de `floors` (2 e 3) trocam com 50% (`tower.shuffle: [[1, 2]]`); cada sala de 2 a 4 sorteia entre a A (`waves`) e as suas B (`wave_variants`, uma lista de composições inteiras, a onda 1 igual à da A); a sala 1 abre e a 4 fecha; o número do andar é a **posição** (`CombatRoom.floor_override`), não o `floor` dos dados. Numa sala só (`start_room`), vale o `floor` dos dados.

**Um desvio do texto do design, com motivo:** o design pede "um único gerador por tentativa, nesta ordem de uso". Fiz **fluxos independentes**, todos nascidos da mesma semente e de um nome (`hash([semente, nome])`): o plano (ordem e variantes, nessa ordem), as ofertas e cada andar. As garantias de aceite são as mesmas (mesma semente, mesma ordem, mesmas variantes, mesmas ofertas na mesma ordem, em qualquer taxa de quadros), e as ofertas não dependem mais de quantos pontos de surgimento as salas anteriores usaram. O acaso do combate (lado do desvio dos inimigos, faíscas) continua do motor e não sai da semente.

**Medido (1000 sementes, 1 a 1000):** ordem trocada em 508; variante B em 491 (sala 2), 515 (sala 3) e 519 (sala 4); as 16 combinações de ordem e variantes aparecem (53 a 80 vezes cada). Mesmo resultado em dois processos separados.

**Testes:** `tests/unit/test_run_plan.gd` (17: regras, 1000 sementes, orçamentos 62/66/68, `TowerRun` com semente). O teste de integração do T5 (`test_tower_seed.gd`) fica com o T: as mesmas 4 ofertas com a mesma semente em 2 rodadas, os pontos de surgimento de uma sala com o herói parado, e o robô com `--seed`.

**Sobre dados:** a B da sala 4 e as outras estão em `combat_rooms.json` (`wave_variants`); a torre do salão (`variants.salao`) tem `shuffle: []`. A arena `mostrador_iv` e o `vigia` estão nos dados, **fora** de `tower.floors` até o Vigia andar.

## 7. Pacote Roguelike 2: 12 cartas, combos, estados visíveis e arte das cartas (01/12/2026, [2] Programador Líder, pedido do chefe 8fbcc9a1)

Meta do chefe: 12 cartas até **08/12**, combos até **10/12**, sem atrasar o Vigia (11/12), o relógio "Na hora" (11/12) e a Oferta da Porta (12/12). **Números, regras de estado, combos, oferta e cores:** `design/cartas-pacote-2.md` (Game Designer, 01/12; dados copiáveis em `design/versao-jam-dados.md` §6.1). Este plano é a parte de código: o que construir, quem faz e quando. Nome fechado da `pressa_especial`: **Badalada Rápida** (chave `card.badalada_rapida`, `mod` `card_badalada_rapida`; o id continua `pressa_especial`).

### 7.1 O que já existe e o que falta (conferido no código em 01/12)

- **No jogo (5 de 12):** `pressa_ataque`, `ferrugem_ataque`, `eco_especial`, `pausa_especial`, `pressa_esquiva`. **Faltam 7:** `pausa_ataque` (Golpe Arrastado), `eco_ataque` (Golpe em Eco), `pressa_especial` (Badalada Rápida), `ferrugem_especial` (Badalada Oxidante), `pausa_esquiva` (Instante Perfeito), `eco_esquiva` (Passo em Eco), `ferrugem_esquiva` (Rastro de Ferrugem). **Combos (4ª vaga): 4**, Estilhaço, Tempo Guardado, Pós-imagem e Fricção.
- **Ganchos prontos:** `modify_spec`, `on_strike_started`, `on_strike_hit`, `on_dodge_started`, `on_hit_avoided`, `tick`, `Hero.reduce_special_cooldown`, `CombatWorld.schedule_strike`, `HoraParada.freeze_one`. Seis das sete cartas cabem neles; o Rastro precisa de uma zona no chão.
- **O que a engine não tem:**
  1. **Dono dos estados do inimigo.** O Parado mexe em `Enemy.time_factor` direto (`freeze_one` guarda o fator e devolve); a ferrugem mora dentro da instância da Lâmina Corroída (e mais duas cartas passam a pôr ferrugem); Lento e Marca-de-carta não existem. As regras do GD (§3 do doc dele) pedem um estado único por inimigo.
  2. **Ecos agendados esperam a Hora Parada** (regra do GD). Hoje não esperam: `CombatWorld._step_stopped` chama `_tick_scheduled`, então um golpe agendado dispara durante a parada. Precisa de uma marca por entrada.
  3. **4ª vaga Combo** (`CardDeck.SLOTS` tem 3), com a regra "combo apagado se faltar um dos 2 naipes".
  4. **Zona no chão** (Rastro) e **número de dano flutuante**.
  5. **Cores:** `src/ui/card_slots.gd` usa cores provisórias trocadas; vale a paleta oficial de `direcao-de-arte.md` §2 (Pressa `#FF9F1C`, Pausa `#3FE0E8`, Eco `#9B6BFF`, Ferrugem `#5FBF7A`).
  6. **Arte:** a moldura 480x720 e os ícones de naipe e de vaga existem em `assets/art/ui/`; a ilustração `ui_carta_arte_<id>_392x256.png` ainda não; a tela de oferta de hoje desenha cartões lisos, sem a moldura.
  7. **Um sinal único por efeito de carta** para o Artista Técnico e o Diretor de Áudio.

### 7.2 Peças novas (contrato curto; o detalhe sai com o código)

- **`EnemyStatus`** (`src/ai/enemy_status.gd`, minha; um por inimigo, `enemy.status`). Regras do GD §3, sem mudar nenhum número:
  - **Parado:** não acumula (vale o maior restante); ao acabar, 2,0 s de imunidade compartilhada entre Badalada Muda e Golpe Arrastado; elite e Vigia x0,4 (hoje isso mora na Badalada Muda e sobe para cá). O relógio do aviso pausa, não cancela.
  - **Lento:** vale a maior lentidão e a maior duração; 100% em elite e Vigia.
  - **Ferrugem:** até 5 pilhas, cada pilha nova renova 4,0 s, pulso de 0,5 s (0,33 s com Fricção), dano por pilha = o maior entre as cartas de Ferrugem equipadas; **uma tabela só**, não uma por carta.
  - **Na Hora Parada:** Lento e Parado pausam o temporizador; a Ferrugem congela inteira (não soma, não pulsa, não perde tempo); **no Parado de carta a Ferrugem continua pulsando**.
  - Perguntas que os combos fazem: `is_slowed_or_stopped()`, `consume_rust() -> pilhas` (Estilhaço), `damage_logged_while_stopped` (Tempo Guardado).
  - Fator de tempo composto (Hora Parada x Parado x Lento) sai dali; `Enemy.time_factor` passa a ser lido do status. Sinais `changed(tipo, pilhas, segundos_restantes)` e `pulsed(pilhas, dano)` (a cada pulso da Ferrugem: o número flutuante e o som leem).
- **`Hero.card_effect(card_id, kind, at, data)`:** sinal que cada carta emite quando faz algo que se vê (eco agendado, eco que cai, faixa que nasce, pilha que entra, combo que dispara). `data` leva o que o Artista Técnico precisa para desenhar o **aviso do eco** (formato, raio ou alcance, direção e o atraso até bater: 0,35 / 0,4 / 0,6 / 0,8 s), como o GD pede. Gancho único do Artista Técnico e do Diretor de Áudio.
- **4ª vaga:** `CardDeck.COMBO_SLOT = &"combo"`, `CardFactory.suits_of(id)`, `CombatModifier.SLOT_COMBO`; o combo roda por último no `on_strike_hit` (as 3 vagas primeiro); `combo_active` falso quando falta um dos 2 naipes. Botões em `cards.json` (números no JSON, não no código): `combo_chance 0,45`, `combo_pity_after 1`, `max_troca 1`; o combo não recebe "+1 nível" e nunca aparece na Oferta da Porta.
- **Ecos agendados que esperam:** `schedule_strike(delay, strike, espera_hora_parada = false)`; as cartas passam `true`.
- **Arte:** `CardOfferScreen` e `CardSlots` leem `ui_carta_arte_<id>_392x256.png` se existir; sem o arquivo, aparece a placa com o ícone do naipe (o combo usa a faixa bicolor com os 2 ícones, custo de arte zero). Ilustração nova não pede código.

### 7.2b Assinaturas dos contratos (fechadas em 01/12; doc em `production/FERRAMENTAS.md` em 02/12, código em 03/12)

- **`EnemyStatus`** (`src/ai/enemy_status.gd`; `enemy.status`, um por inimigo, nunca nulo). Tipos de estado, `StringName`: `EnemyStatus.PARADO` (`&"parado"`), `LENTO` (`&"lento"`), `FERRUGEM` (`&"ferrugem"`), `MARCA` (`&"marca"`). `signal changed(kind: StringName, stacks: int, seconds_left: float)`: sai quando o estado nasce, renova, muda de pilhas ou acaba (acabou: `stacks` 0 e `seconds_left` 0,0); não sai todo quadro, então a tela lê por pergunta: `status.seconds_left(kind) -> float`, `status.total(kind) -> float` (a duração da última aplicação, para o arco), `status.stacks(kind) -> int` e `status.is_paused() -> bool` (a Hora Parada pausa os temporizadores). `signal pulsed(stacks: int, damage: float)` a cada pulso da Ferrugem.
- **Como a tela acha o inimigo:** `CombatWorld.enemy_added(enemy)` (já existe) e `enemy.status`.
- **Número de dano:** `Actor.damaged(actor, strike)` (já existe). Cor e tamanho por `strike.kind`, `strike.is_echo`, `strike.combo_index` e um `Strike.tag: StringName` novo (`&""`, `&"estalo"`, `&"estilhaco"`, `&"tempo_guardado"`); a ferrugem chega como `Strike.KIND_DOT`.
- **`Hero.card_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary)`:** `at` em U no chão (`Iso.to_screen` para a tela). A lista final de `kind` sai no doc de 02/12 (`eco_agendado`, `eco_cai`, `faixa_nasce`, `pilha`, `combo`, `recarga`, `janela_armada`); `data` leva `delay`, `shape`, `reach` ou `radius`, `direction`, `seconds`.
- **4ª vaga:** `CardDeck.COMBO_SLOT = &"combo"`, `CombatModifier.SLOT_COMBO`, `CardFactory.suits_of(id) -> Array[StringName]` (os 2 naipes do combo; para carta comum, o naipe dela) e `CardDeck.combo_active() -> bool`; `CardDeck.changed` continua sendo o sinal. Chaves de texto novas (estados, "combo"): a lista vai direto ao Líder de Localização (dono de `locales/*`) e ao Diretor de Narrativa.

### 7.2e `EnemyStatus` e os ganchos das cartas: entraram em 02/12/2026 (pedido do chefe a1d8569a), um dia antes do plano

- **Entrou:** `src/ai/enemy_status.gd` + `assets/data/enemy_status.json` (Parado, Lento, Ferrugem e Marca; `changed`, `pulsed`; fator de tempo composto); `enemy.gd` (`status` e `time_factor` como propriedade, bloco `# [L]`); `hora_parada.gd` (`freeze_one` é o Parado do status; saiu o "guarda e devolve", a Marca vai ao status); `combat_world.gd` (`schedule_strike(delay, strike, wait_for_time_stop = false)`, `Hero.card_effect` de `eco_agendado` e `eco_cai`); `strike.gd` (`tag`, `card_id`); `hero.gd` (`signal card_effect`, `EFFECT_*`, `rust_damage_per_stack()`); `combat_modifier.gd` (`card_id`, `rust_dps()`); `card_factory.gd` (põe o `card_id`); Lâmina Corroída e Badalada Muda sobre o status; os 3 ecos esperam a Hora Parada; `cards.json` sem os números que viraram do estado.
- **Regras do GD de 02/12:** a Lâmina só põe pilha em golpe de Ataque; a Badalada Muda e a Badalada Dupla não agem dentro da Hora Parada.
- **Teste:** `tests/unit/test_enemy_status.gd` (25) e os da Lâmina, da Muda e dos dois ecos (os dois que esperavam este código rodam agora). Contrato e o que sobrou: `production/FERRAMENTAS.md` §36.
- **Quem liga o quê:** o Programador de UI e HUD lê `enemy.status` (já ligou os ícones); o Artista Técnico troca a leitura de `_rust` e `_parados` por `EnemyStatus.changed`, `pulsed` e `Hero.card_effect` (até 04/12); o Programador de Gameplay emite os `card_effect` que faltam (`faixa_nasce`, `recarga`, `janela_armada`, `combo`) e liga os sons.

### 7.2f Relógio "Na hora": entrou em 02/12/2026 (L4, um dia antes do plano)

- **Entrou:** `par_seconds` em `combat_rooms.json` (45/45/45/50), o relógio no `CombatWorld` (`clock_seconds`, `is_clock_running`, `stop_clock`), `CombatRoom.clock_seconds/par_seconds/has_clock/is_on_time` e `clock`, `par_seconds`, `on_time` nas stats da sala. O +1 nível (Nova N2, Melhoria +2, Troca +1, teto N3) já estava em `CardDeck.take(id, bonus)` e `TowerRun`; agora o `on_time` vem do relógio real. Teste: `tests/unit/test_room_clock.gd` (9). Contrato e o que sobrou: `production/FERRAMENTAS.md` §37.
- **Para U (04/12):** o relógio na tela lê `room.clock_seconds()` e `room.par_seconds()`; esconde sem `has_clock()`.

### 7.2g Oferta da Porta: entrou em 02/12/2026 (L5, dois dias antes do plano)

- **Entrou:** `jam.door_offer_from_deaths` e `offer_screen.door_release_hold` em `jam.json`; `TowerRun.saved_deaths`, `door_offer_applies()`, `is_door_offer()` e a Porta armada na sala 1 (começo e recomeço); `CardOffer.roll(..., door)` (só Novas); `RunPlan.door_rng` (fluxo "porta"); a Main põe `saved_deaths` pelo `JamSave`. Teste: `tests/unit/test_door_offer.gd` (16). Contrato e o que sobrou: `production/FERRAMENTAS.md` §38.
- **Para U:** título `oferta.porta.titulo` quando `TowerRun.is_door_offer()`.

### 7.2h A 4ª vaga no código: entrou em 02/12/2026 (L6, três dias antes do plano)

- **Entrou:** `CardDeck.COMBO_SLOT`, `combo_id()`, `combo_active()`, `has_suit()`; `CombatModifier.SLOT_COMBO`; `CardFactory.suits_of()`, `combo_ids()`, `all_ids()`, `is_combo()`; `Hero.modifiers()` com o combo por último; `CardOffer.roll(..., combo_dry)` e `eligible_combos()`; `TowerRun._combo_dry`; `offer.combo_chance` (0,45) e `offer.combo_pity_after` (1) em `cards.json`. Teste: `tests/unit/test_combo_slot.gd` (18). Contrato e o que sobrou: `production/FERRAMENTAS.md` §39.
- **Para G:** os 4 combos entram como entradas de `cards` com `"slot": "combo"`, `"suits"`, `"mod"` e `"name_key"`; os testes que contam as cartas usam `ids()` (as 12 comuns) e `combo_ids()`. **Para U:** a 4ª vaga lê `deck.combo_id()` e `deck.combo_active()`.

### 7.2i Hora da Sala: entrou em 02/12/2026 (L7, quatro dias antes do plano)

- **Entrou:** `tower.hours` em `combat_rooms.json` (4 Horas: Pesada, Ligeira, Cheia, Surda); `RunPlan.hours`/`hour_at()`/`hour_rng` (fluxos `horas` e `hora_oferta`); `CombatRoom.hour_id`/`hour_cfg`/`hour_suit()`/`scaled_count()` e `par_seconds()` com o `par_add_seconds`; `Enemy.move_speed_scale`; `Hero.special_cooldown_scale`; `CardOffer.roll(..., hour)` com a garantia do naipe e o `hour_bonus`; `TowerRun.offer_hour()` e o bônus somado na escolha. Teste: `tests/unit/test_hora_da_sala.gd` (29). Contrato e o que sobrou: `production/FERRAMENTAS.md` §40.
- **Para U (07/12):** faixa de chegada, linha abaixo do relógio e selo "+1 nível" na oferta (`hour_bonus`, `TowerRun.offer_hour()`); textos `hora.<id>.nome` e `hora.<id>.regra` ainda faltam em `locales/ui.csv`.
- **Junto (nit do Diretor Técnico):** `CombatWorld.pin_enemies()`/`release_pinned_enemies()`: a Oferta da Porta prende os inimigos e o fim da Hora Parada (`hold_enemies(0,3)`) não solta mais. Teste em `test_door_offer.gd`.

### 7.2c Efeitos visuais das cartas (`CardFx`): aplicado em 01/12/2026, por ordem do chefe

- Entrou: `src/vfx/card_fx.gd` (novo; dono: Artista Técnico), 4 trechos em `src/gameplay/combat_fx.gd` (dono: Artista Técnico), 1 em `combat_world.gd` (`ground_drawables`, fora dos blocos `[B]`), 2 em `hero.gd` (`trail_color`, a cor das poças da esquiva; T não remove) e o bloco `cartas` de `vfx_jam.json` (`enabled: false` desliga tudo). Teste: `tests/unit/test_card_fx.gd` (5).
- Dois ajustes meus na revisão: (1) as sementes dos desenhos saem de um fluxo próprio (`_seeds`); o `randi()` global do patch gastava o sorteio de `melee_enemy`, `ranged_enemy` e `combat_room`, e com carta equipada a mesma semente dava outra luta; (2) o `CardFx` nasce filho do `CombatFx` (`_init`), sem nó órfão nos testes.
- Pendente: o `CardFx` lê campos internos das cartas (`_rust`, `pulse_left`, `_parados`); quebra se T renomear. Troca pelos sinais do contrato (`EnemyStatus.changed` e `pulsed`, `Hero.card_effect`) junto com P2 e P3 (03 a 05/12). O anel do eco corre em tempo real: quando o eco passar a esperar a Hora Parada, o anel tem de pausar também (o `card_effect` de `eco_agendado` leva o `delay`).
- Pinos de Ferrugem, número de dano e ícone de pausa do `CardFx` ficam atrás de `marca.enabled` e `lamina_corroida.numero`; U desliga quando P7a e P7b entrarem (04/12 e 06/12).

### 7.2d Ambiente em arte 3D no jogo oficial (pedido do chefe, 01/12/2026; visto final do Diretor de Arte em tudo da prova 3)

Como entra: pasta `assets/art/environment/n1_3d/` com peças de MESMO nome e tamanho das de hoje (mais o mapa `_n_`, meia resolução). `RoomKit` procura nela primeiro (`scenery_kits.json`, kit `n1`, `art_3d.enabled`); a peça que não está lá, ou a chave desligada, devolve a arte de hoje sozinha. O relevo (`relief.enabled`) fica DESLIGADO (decisão do chefe), então os mapas `_n_` só viajam no pacote e não são carregados. Quem aplica: eu (os arquivos de chão, arena e `RoomKit` são meus); o Artista de Ambiente 3D entrega as peças em `assets/art/environment/prova3d/` e eu copio, nunca ele no oficial.

| Etapa | Peças | Data | Estado | Volta ao 2D de hoje |
|---|---|---|---|---|
| 1. Arena | `env_n1_mostrador_iv_2048.png` + `_n_2048` (peça nova, só a arena do Vigia) | **01/12** | **entrou, versão 0,76 (o VI livre, ok do Diretor de Arte)**: `room_kit.gd`, `game_data.gd`, `room_scenery.gd` (`_build_arena_dial`), `tower_run.gd` (pedido em segundo plano antes da arena), `scenery_kits.json`; `tests/unit/test_environment_3d.gd` (9); fotos `production/qa/evidence/arena-3d-no-jogo/rodada-6/` (a de 0,86, rodada 5, cobria o VI e foi para `n1_3d/antigo/`) | arquivo ausente ou `art_3d.enabled: false`: o medalhão pequeno de hoje |
| 2. Pisos | `env_torre01_piso_laje_tile_1024`, `_b_`, `_c_` (+ `_n_`, 512) | 02/12 (entrou 01/12) | **entrou 01/12**, com o visto do Diretor de Arte nas fotos do oficial com relevo desligado; fotos `production/qa/evidence/ambiente-3d-no-jogo/pisos/rodada-1/` | o piso de hoje (n1/) |
| 3. Pilar e peso | `env_pilar_torre01_192x448`, `env_n1_peso_grande_224x239` (+ `_n_`) | 03/12 (entrou 01/12) | **entrou 01/12**, mesmo visto; fotos `production/qa/evidence/ambiente-3d-no-jogo/tudo/rodada-1/` | o de hoje |

Antes de cada etapa 2 e 3: o Artista de Ambiente 3D roda as 4 portas dele com `relief.enabled` falso (o visto do Diretor de Arte foi dado com o relevo ligado) e o Diretor de Arte vê as fotos do oficial. A cada etapa, eu rodo GUT, `combat_sim_check` e `audio_check`, e fotos sem janela casa_pesos_1 hoje x 3D.
Medida da arena (sem janela, `opengl3`, 4 rodadas): montar a sala 10 a 25 ms com a 3D já carregada (igual à de hoje); a 1ª montagem do processo custa +70 a 90 ms só para ler o mostrador de 2048 px, por isso a torre o pede em segundo plano na sala anterior. A memória de textura da arena sobe cerca de 22 MB (2048 x 2048 RGBA8 com mipmaps), dentro do teto de 96 MB do cenário (81 MB medido pelo Artista de Ambiente 3D com relevo ligado). Não medido: GPU integrada, Web em navegador, `opengl3_angle`.

**Memória da arena (01/12/2026, ganchos do Programador de Inimigos e Projéteis aplicados por mim em `tower_run.gd`).** `_request_next()` pede também `VigiaArena.preload_paths()` (atlas do Vigia e da cabeça trincada; lista vazia enquanto o atlas não existe) quando a sala seguinte é a arena; `_swap_rooms()` chama `VigiaArena.release()` logo depois de `old_room.queue_free()`, só quando a sala nova é a arena (herói nunca sai; entre salas comuns nada é solto; na volta a uma sala comum a arte é lida de novo). Cópia do arquivo antes: `src/gameplay/antigo/tower_run_antes_da_memoria_da_arena_2026-12-01.gd.txt`. Teste: `tests/unit/test_tower_arena_memory.gd` (5; sem os ganchos 3 falham). Suíte: GUT 426/427 (1 pendente, o eco do T), `combat_sim_check` 217/217, `audio_check` 106/106, `pacote_check` e `controle_xbox_check` verdes, 2 rodadas. Robô da torre do Vigia (2 tentativas, `--com-oferta`, sem janela): chega à arena, morre, recomeça numa sala comum e segue, sem erro nem vazamento no registro; o pior quadro (~760 a 820 ms) é igual com e sem os ganchos. Falta, do Programador de Inimigos e Projéteis: a linha de memória da arena (hoje 142,8 MB; teto 230 MB) com os ganchos ligados.

**Aquecimento da 1ª sala (02/12/2026, pedido do chefe após medir o pico do clique).** Medida: o quadro do clique no título (a 1ª sala é montada em `Main._begin`) levava 0,6 a 0,8 s sem janela e ~0,85 s (0,84 a 0,92) com `opengl3` invisível; a causa é ler e decodificar ~64 texturas na thread principal. Agora, enquanto o título está na tela, `TowerRun.warm_first_room()` (1 linha na `Main`, depois de pôr o título) pede os 67 arquivos da `casa_pesos_1` em segundo plano e os guarda até o `start()` montar a sala (`src/gameplay/first_room_warmup.gd`, `assets/data/first_room_warmup.json`; chave única `enabled`; orçamento `frame_budget_ms` 4 por quadro e `max_in_flight` 4 para o título não engasgar; sem threads na web o pedido carrega na hora e por isso é repartido por quadros). Clique antes do fim: o que ainda carrega termina sozinho, o que não foi pedido a sala lê como sempre (pior caso = o de antes). Resultado, 3 pares alternados, `opengl3` via `run_hidden`, título 3 s: sem aquecimento 847/838/915 ms, com 124/142/159 ms; clique com 0,5 s de título: 890 contra 431 ms; pior quadro do título com o aquecimento ~23 a 30 ms (sem: 16 a 19). Teste: `tests/unit/test_first_room_warmup.gd` (8). Suíte 2 rodadas: GUT 434/435 (1 pendente do T), `combat_sim_check` 217/217, `audio_check` 106/106, `pacote_check` e `controle_xbox_check` verdes. Sondas: `tests/playtest/picos_torre.gd`, `tests/playtest/primeira_sala_custo.gd`, gerador da lista `tests/playtest/gerar_lista_aquecimento.py`. Não medido: navegador. Cópias antes: `src/gameplay/antigo/tower_run_antes_do_aquecimento_da_1a_sala_2026-12-02.gd.txt`, `src/core/antigo/main_antes_do_aquecimento_da_1a_sala_2026-12-02.gd.txt`. Depois (02/12/2026, noite): sem janela (`--headless`) o jogo não aquece sozinho (chave `em_headless` em `first_room_warmup.json`, padrão `false`), por causa de uma corrida de texturas entre threads no renderizador dummy da Godot que soltava `Parameter "t" is null` no arranque; com janela de verdade nada mudou (`production/FERRAMENTAS.md` §44).

### 7.3 Plano (item, dono, data, tamanho, risco)

> **Donos mudados em 01/12 por decisão do chefe (pedido d9f6a1d9), a partir de 02/12:** o **Diretor Técnico** revisa os lotes de cartas e combos do T (P13) e confere a medida do Vigia (P14); eu só reviso o que tocar em `EnemyStatus`, `time_factor`, `combat_world.gd` e `hora_parada.gd`. O **Programador de Gameplay** liga os 12 sons (P9), porque `audio_director.gd` é dele.

| # | Item | Dono | Data | Tam. | Risco e observação |
|---|---|---|---|---|---|
| P1 | Lista fechada, números N1/N2/N3, 4 combos, regra de oferta, regras de estado, cores | Game Designer | **feito 01/12** (`design/cartas-pacote-2.md`) | — | os números vêm de modelo (`calc/dps_pacote2.py`), não de partida; revisar depois do P5 |
| P2 | `EnemyStatus` + composição do `time_factor` + ecos que esperam a Hora Parada, com testes a 60 e 144 qps | L | 03/12 · **entrou 02/12** (pedido do chefe a1d8569a: a mecânica virou a prioridade 1; ver 7.2e) | médio | toca `enemy.gd` (blocos de G; o Programador de Inimigos e Projéteis também mexe em inimigos), `hora_parada.gd` e `combat_world.gd`: aviso aos dois antes; G troca o "guarda e devolve" por `status.hold` (03/12); confirmo os testes que hoje esperam eco disparando na parada |
| P3 | Contrato dos ganchos (`card_effect` com `data` do aviso do eco, `EnemyStatus.changed`) e das cores por vaga | L | doc 02/12 · código 03/12 · **doc e código entraram 02/12** (`production/FERRAMENTAS.md` §36; as cores por vaga seguem em aberto) | pequeno | o Artista Técnico e o Diretor de Áudio só começam depois |
| P4 | As 7 cartas, em lotes de 2, cada uma com os 3 testes de aceite do GD (60 e 144 qps): Golpe em Eco e Badalada Rápida (03 a 04/12); Lâmina e Badalada Muda passam a usar `EnemyStatus` (04/12); Badalada Oxidante e Golpe Arrastado (04 a 05/12); Passo em Eco e Instante Perfeito (05 a 06/12); Rastro de Ferrugem com a zona no chão, desenho provisório por código (06/12) | T | **12 de 12 em 06/12**, folga até 08/12 | grande | só 2 cartas por dia e eu reviso entre uma e outra; o Rastro é o único com objeto novo no mundo |
| P5 | Simulador de ofertas com as 12 e os 4 combos no código real; robô `--carta=N` por estilo de partida; conferir os números do modelo do GD | T (critério do GD) | 07/12 | médio | precisa dos 12 prontos; o GD já rodou o modelo dele (`calc/sim_pacote2.py`) |
| P6 | **Cores oficiais dos naipes: feito 01/12** (`Palette.suit`, uma fonte só, lida pelas vagas do HUD e pela tela de oferta; teste `tests/unit/test_card_suit_colors.gd`; foto `production/qa/evidence/oferta-cartas/rodada-3-cores-oficiais`) · tela de oferta e vagas com a moldura (base, faixa na cor do naipe, **ícone de cada naipe no lugar do losango igual para todos**, pinos) e ilustração com reserva (05/12) | **U** (UI e HUD) | cores feito 01/12 · moldura 03/12 | médio | 3 cartas de 480 px não cabem em 1280: escala ~0,72 e o texto de 22 px vira uns 16 px; conferir a leitura na web |
| P7 | Estados no inimigo: ícone de 18 px acima da barra de vida com arco de duração (Parado, Lento) e engrenagem com número 1 a 5 (Ferrugem), mais ícone e número na barra do Vigia, com os ícones que já existem (04/12). Número de dano flutuante com as cores e os tamanhos do GD §3 (06/12) | **U** | ícones 04/12 · números 06/12 | médio | os números flutuantes são cortáveis, os ícones não |
| P8 | Efeitos por estado e por carta: película do Parado, anel do Lento, flocos da Ferrugem, **aviso do eco** (arco, anel ou círculo violeta que fecha até bater), faixa do Rastro, cor do fio do corte e do anel por naipe da vaga; `src/vfx/*` lendo `changed` e `card_effect` | Artista Técnico | peço até 07/12 | médio | começa com o contrato de 03/12; é o item que mais pesa na leitura do eco |
| P9 | **Sons (G liga).** Prontos pelo Diretor de Áudio (12 eventos em `assets/data/audio_events.json` com `signal` "pendente"): **4 de tela**, ligados a sinais que já existem (`card_chosen` com `level_after` toca `ui_card_sobe_nivel`; oferta com `on_time` toca `ui_card_na_hora`; troca numa vaga toca `ui_card_troca`; `CardSlots` toca `ui_vaga_acende`) · **8 de carta** (`card_mao_ligeira_fio`, `card_passo_duplo_segundo`, `card_passo_duplo_carga`, `card_badalada_dupla_eco`, `card_lamina_corroida_pega`, `card_lamina_corroida_pulso`, `card_badalada_muda_para`, `card_badalada_muda_solta`), ligados a `Hero.card_effect` e ao `EnemyStatus` (`changed`, `pulsed`). Cada evento com um teste que prova **1 disparo**; o pulso da ferrugem usa o `max_voices` por evento que o diretor já tem (3) e peço `cooldown_s` de 0,08 s ao Áudio se vários inimigos empilharem. Sons das 7 cartas novas: lista do Áudio até 04/12 (base: GD §4), ligação 06/12 | **Programador de Gameplay** liga (dono de `audio_director.gd`) · Diretor de Áudio lista | **4 de tela 03/12 · 8 de carta 04/12** · cartas novas 06/12 | pequeno | os 4 de tela não dependem de mim; os 8 de carta esperam o meu código de 03/12 (`Hero.card_effect`, `EnemyStatus.changed` e `pulsed`): se P2 atrasar, atrasa a ligação |
| P10 | Textos: nome e uma descrição por nível de cada carta e combo (`card.<id>`, `card.<id>.desc.1` a `.3`) e os textos dos estados; a `pressa_especial` já tem nome | Diretor de Narrativa e Líder de Localização | 03/12 | pequeno | sem chave a tela mostra a chave; o teste de localização pega |
| P11 | Ilustrações `ui_carta_arte_<id>_392x256.png` (12; os 4 combos usam a faixa bicolor) | Diretor de Arte e Ilustrador Gemini | data deles | — | o código não espera: sem arquivo aparece a reserva |
| P12 | **Combos (4ª vaga):** contrato (L, 02/12) · `CardDeck`, `CardOffer`, `CardFactory` e a regra de oferta com combo apagado (T, 07 a 08/12) · Estilhaço e Fricção 08/12, Pós-imagem 09/12, Tempo Guardado 10/12 (T) · Estalo +25% só com Tempo Guardado equipado (G, 09/12) · 4ª vaga no HUD com a faixa bicolor, o apagado a 40% e os micro-indicadores do herói (anel de recarga do Instante Perfeito, fio da Pós-imagem armada) (U, 09/12) | T, U, L e G | **10/12** | grande | muda o contrato da oferta: o simulador de P5 roda de novo com combos; Tempo Guardado é o mais caro (mexe no Estalo de G e no registro de dano durante o Parado) |
| P13 | Revisão de cada lote de cartas e combos do T: diff e suíte inteira sem janela (GUT e `combat_sim_check`, a 60 e 144 qps). **Eu só reviso o que tocar em `EnemyStatus`, `time_factor`, `combat_world.gd` e `hora_parada.gd`** | **Diretor Técnico** (L nesses 4 pontos) | a partir de 02/12, todo dia | — | decisão do chefe para tirar o gargalo; lotes de 2 cartas e entrega do T em 3 linhas |
| P14 | **Medir o Vigia com as 4 builds do GD §5.2** (Relâmpago, Relógio Parado, Praga Lenta, Corrosão Acelerada): G acrescenta `--build=<estilo>` em `tests/playtest/bot_jam_b.gd` (equipa as 3 cartas no nível 2, mais o combo quando existir) · 1ª medida com as 12 cartas e sem combo, 70% de esquiva e uptime 1 (tempo para derrubar o Vigia e vida perdida) · 2ª medida com os combos · o Diretor Técnico confere a medida e manda o número ao GD, que decide se a vida vai de 2400 para 2700 a 3000 (`boss_vigia.json`) | G (robô) · Diretor Técnico (conferência) · GD (decisão) | flag 07/12 · 1ª medida 08/12 · 2ª medida e decisão 10/12 | médio | o número precisa estar decidido antes do Vigia fechar em 11/12; lembrar que, na torre real, a cura teto é 100 (G mediu: 180 de vida é orçamento total das 5 salas) |

### 7.4 Minha agenda (não bate com o Vigia, o relógio e a Oferta da Porta)

02/12 contratos (P3, P12); o Vigia na torre já está pronto desde 01/12 (variante `vigia`) · 03/12 P2 e `Strike.tag` (o que o número flutuante lê) · 04/12 regra do relógio "Na hora" (L4, adiantada: `par_seconds`, `on_time`, +1 nível; a tela é de U) · 05/12 regra da Oferta da Porta (L5, adiantada; a tela é de U) · 06/12 folga para o que atrasar em P2 e P3 · 07/12 só reviso o que tocar em `EnemyStatus` e `time_factor`; o resto do lote é do Diretor Técnico · 08/12 o Vigia vira o padrão da torre (se G, T e o Diretor Técnico derem verde; 1ª medida do Vigia, P14, é deles) · 09/12 ligação da 4ª vaga no `Main` e no `TowerRun` (o HUD é de U) · 10/12 suíte inteira com a torre do Vigia; a revisão dos combos e a 2ª medida do Vigia são do Diretor Técnico · 11/12 relógio pronto (L4 e U) e Vigia completo (G) · 12/12 Oferta da Porta (L5 e U) e a suíte final.

### 7.5 Ordem de corte, se faltar tempo

Vale a ordem do GD (§6 do doc dele), com o custo de código que eu vejo:
1. Ilustrações dos 4 combos (custo zero: faixa bicolor). 2. Fricção, depois os outros combos; **a exceção que recomendo:** se o Estalo de G não estiver pronto em 09/12, sai o Tempo Guardado antes da Fricção (é o mais caro; o estilo Relógio Parado perde o combo-assinatura, decisão do GD). Se apertar mais, sai a 4ª vaga inteira e ficam as 12 cartas. 3. Números de dano flutuantes (ficam os ícones de estado e as cores das vagas). 4. Rastro de Ferrugem, depois Instante Perfeito, depois Passo em Eco (9 cartas). 5. Golpe em Eco, Golpe Arrastado, Badalada Oxidante, Badalada Rápida (volta às 5 cartas prontas). Efeitos próprios do Artista Técnico entram na fila dele por último: sem eles ficam os ícones de estado.
**Não corta:** as 4 cores oficiais, os ícones de Parado e Ferrugem no inimigo e a tela de oferta com moldura (sem ilustração, com a reserva). O Vigia, o relógio e a Oferta da Porta têm prioridade sobre todo o P4 a P13: quem sai antes deles é este pacote, nunca o contrário.

### 7.6 Riscos e o que não foi conferido

- **Revisão dividida:** o Diretor Técnico revisa os lotes do T; o que tocar em `EnemyStatus`, `time_factor`, `combat_world.gd` ou `hora_parada.gd` passa por mim também, e o T avisa quando um lote tocar nesses arquivos. G passa a ter 4 sons em 03/12 e 8 em 04/12 além do `status.hold` (03/12), da flag `--build` (07/12) e do Estalo (09/12): se apertar, o Diretor Técnico decide a ordem entre eles.
- `time_factor` é um arquivo central com três donos (G, T, L): só G e eu editamos em 03/12 (P2); T só começa as cartas que dependem do status depois disso. As cartas Lâmina e Muda já têm teste e precisam continuar verdes depois da troca.
- A regra "eco agendado espera a Hora Parada" muda o comportamento de hoje; confirmo se algum teste ou a Badalada Dupla dependem do contrário antes de editar `combat_world.gd`.
- **Vigia:** o GD avisa que, com as 12 cartas e um combo, o jogador fica 70 a 90% mais forte; se o robô de 70% derrubar o Vigia em menos de 65 s, a vida sobe de 2400 para 2700 a 3000 (botão em `boss_vigia.json`). A medida é o P14 (08/12 e 10/12); a decisão é do GD com o número.
- A velocidade do Programador de Ferramentas e Testes nas 5 primeiras cartas é o que sustenta a meta de 06/12; não é garantia. Se o 1º lote (04/12) atrasar um dia, o corte do item 4 é decidido já em 05/12, não em 08/12.
- Não conferi: se os números do modelo do GD se sustentam no robô, a data das ilustrações, a leitura do texto da moldura a 0,72, o custo na web dos ícones e dos números flutuantes, e a poluição visual de Golpe em Eco + Pós-imagem + Rastro juntos.

## 8. Donos de arquivos (01/12/2026, ordem geral do chefe: "nada de dois donos no mesmo arquivo")

Regra: um arquivo tem um dono só. Quem precisa de uma mudança num arquivo de outro pede ao dono (3 linhas: o que, onde, para quando) e não edita. Dentro de um arquivo com dois donos (só os que a tabela marca), cada dono edita **só o bloco marcado com a letra dele** (`// [B]`, comentário de G, é o da Hora Parada; `# [L]`, o meu, é o do `EnemyStatus`) e avisa o outro antes de mexer em linha vizinha. A versão antiga de todo arquivo que mudar vai para o `antigo/` dele.

| Arquivos | Dono | Observação |
|---|---|---|
| `src/ai/melee_enemy.gd`, `src/ai/ranged_enemy.gd`, `src/ai/attack_tokens.gd`, `src/gameplay/projectile.gd`, `assets/data/combat_enemies.json` (os números vêm do Game Designer), as partes de inimigo de `assets/data/actor_sprites.json` | **[2] Programador de Inimigos e Projéteis** (P) | tiros e efeitos próprios de cada inimigo, atlas 3D de inimigo; o efeito visual do tiro é do Artista Técnico (P emite o sinal, ele lê) |
| `src/gameplay/actor_sprite.gd` | **P** | serve ao herói também: o herói não muda de comportamento e os testes dele (`test_hero_*`, `arte_qc`) ficam verdes a cada mudança. **01/12:** o gancho de reserva do atlas de inimigo (`EnemyAtlas.problems` em `make()`) está revisado por mim: OK, com uma mudança, o herói fica de fora da conferência (`actor_id != "heroi"`: ele não tem tiras de reserva, e um atlas recusado o deixaria sem desenho). **Quem aplica é P**, o dono do arquivo; eu o apliquei sem esperar e desfiz no mesmo dia (o arquivo voltou ao que era). A versão com função testável e 6 testes está em `src/gameplay/antigo/actor_sprite_com_gancho_vetted_2026-12-01.gd.txt` e `tests/unit/antigo/test_actor_sprite_atlas_hook_para_o_gancho_do_atlas_2026-12-01.gd.txt`, para P aproveitar se quiser. **Regra G5** (herói virado para o mouse só no preparo, `production/qa/tripo-heroi/v2-jogo-2026-12-01/g5/LEIA_ME_G5.md`): **entrou em 01/12, escrita por P** (`prep_view`, `_try_select_prep`, atlas `char_heroipreparo_atlas_unico` em `assets/art/characters/`, backup `antigo/actor_sprite_antes_do_g5_2026-12-01.gd.txt`); **revisada por mim, OK**: só no preparo (fase 0 de `play_phases`), tempos e assinaturas iguais, sem o atlas de preparo ou sem o quadro o herói cai no atlas oficial, o gancho `_vetted` (herói fora) segue no arquivo. Não há chave em `actor_sprites.json`: o atlas de preparo é o interruptor (tirar o arquivo desliga). Suíte na minha rodada: GUT 385/386 (1 pendente, o eco do T), combat_sim 217/217, audio 106/106, pacote e xbox ok. Não conferi as fotos no jogo (`production/qa/evidence/heroi-g5-preparo/rodada-1/`) nem a memória de vídeo (+cerca de 2,9 MB, pela conta do Animador Técnico 3D) |
| `src/ai/enemy.gd` | **L até o lote do `EnemyStatus` ser revisado (decisão do Diretor Técnico, 02/12; `production/ordem-de-edicao-mecanica.md`)**; depois **P**, menos os blocos `// [B]` (G, Hora Parada) e o bloco `# [L]` do `status` e do `time_factor` | P não edita `enemy.gd` até eu avisar que o lote saiu (hoje, 02/12); depois, P avisa antes de mexer perto dos blocos `[B]` e `[L]` |
| `src/ai/enemy_status.gd` e `assets/data/enemy_status.json` (novos) | **L** | contrato em §7.2b, código e testes em §7.2e |
| `src/gameplay/combat_world.gd`, `strike.gd`, `combat_room.gd`, `tower_run.gd`, `run_plan.gd`, `src/core/*`, `project.godot`, `scenes/*`, `assets/data/combat_rooms.json`, `jam.json` | **L** (com os blocos `// [B]` de G em `combat_world.gd`) | P, U e G pedem ganchos novos a mim (por exemplo, a API para criar projétil) |
| `src/gameplay/hora_parada.gd`, `src/boss/*`, `src/audio/audio_director.gd`, `assets/data/boss_vigia.json`, `hora_parada.json` | **[2] Programador de Gameplay** (G) | `boss_bar.gd`: U edita só o trecho do ícone de estado e dos pinos, com aviso a G antes |
| `src/gameplay/cards/*`, `assets/data/cards.json`, `src/gameplay/combat_modifier.gd`, `src/gameplay/hero.gd`, `assets/data/combat_hero.json`, `tests/playtest/autoplay_bot.gd` | **[2] Programador de Ferramentas e Testes** (T) | como em §2 (G1, 01/12). O sinal `Hero.card_effect` é uma linha que eu acrescento em `hero.gd` em 03/12 (bloco `# [L]`), avisando T antes; T só o emite. G não edita `hero.gd` |
| `src/ui/*` (menos o `CordaMeter` e as linhas `[B]`, de G) | **[2] Programador de UI e HUD** (U) | |
| `src/vfx/*` (menos `hora_parada_*`, de G), `src/gameplay/combat_fx.gd`, `assets/data/vfx_jam.json` | **[2] Artista Técnico** | só efeitos visuais: cartas, tiros, impactos, golpes |
| `assets/data/audio_events.json`, `assets/audio/*` | **[2] Diretor de Áudio** | a ligação no jogo é de G |
| `src/gameplay/room_*.gd`, `scenery_*.gd`, `wall_*.gd`, `ground_layer.gd`, `front_walls.gd`, `src/shaders/*`, `assets/data/scenery_kits.json` | **L** até a prova 3 do ambiente 3D (03/12) | o **[2] Artista de Ambiente 3D** diz que arquivos precisa mudar para o chão e a arena em 3D; combinamos o dono de cada um depois da prova, sem edição dupla |


## 9. Menu animado, tela de carregamento e fim de run (02/12/2026, pedido do usuário via chefe d410cbaf)

Dono: **L** (as exceções de dono em `src/ui/`, aprovadas pelo chefe: `title_screen.gd`, `run_screens.gd` e os arquivos novos `title_backdrop.gd`, `title_menu_item.gd`, `iris_wipe.gd`, `loading_screen.gd`, `ui_menu_data.gd`; `card_offer_screen.gd` e `combat_hud.gd` continuam do U, `src/vfx/` do Artista Técnico). Números em `assets/data/ui_menu.json`, cada bloco com a sua chave `enabled`. Três entregas em ordem: (1) o menu animado e a íris do clique, entregue; (2) a tela de carregamento com o progresso real do aquecimento da 1ª sala; (3) a entrada animada dos números nas telas de morte e vitória, sem mudar conteúdo. Como funciona, medida e o que não conferi: `production/FERRAMENTAS.md` §41. Aprovação de cada parte: Diretor de Arte ("visto"), com as fotos de `production/qa/evidence/menu-animado/`. Estado em 02/12/2026: (1) e (2) com o visto do Diretor de Arte (a carga com 2 ajustes já aplicados: o tique dourado em 100% e a abertura do jogo esperando 0,2 s para não embaralhar com o mostrador que sai); (3) entregue ao chefe e ao Diretor de Arte, fotos em `production/qa/evidence/fim-animado/`. Sinais para o áudio (Gameplay liga em `AudioDirector`; as telas nunca tocam som): `TitleScreen.focus_moved`, `LoadingScreen.loading_started` e `LoadingScreen.loading_done`.
