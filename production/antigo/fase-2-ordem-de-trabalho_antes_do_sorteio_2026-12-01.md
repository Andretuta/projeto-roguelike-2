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
| **[2] Programador Líder** (L) | **L1** `Shape.RING` em `strike.gd` e a ação `hora_parada` (Q e LB) em `project.godot` | 02/12 |
| | **L2** sorteio da tentativa: semente, `--seed`, `tower.shuffle`, `wave_variants` | 05/12 |
| | **L3** tela de oferta, vagas no HUD, ligação com a subida e com a morte | 10/12 |
| | **L4** relógio da sala "Na hora" (regra e HUD; `par_seconds` em `combat_rooms.json`) | 11/12 |
| | **L5** Oferta da Porta (`jam.door_offer_from_deaths`) | 12/12 |
| | **L6** colar o Vigia em `combat_enemies.json` e `combat_rooms.json`, `reset_run()` no `TowerRun`, a linha da fila de ondas em `CombatRoom._process` | até 1 h depois do aviso de G |
| | Revisão de tudo que G e T entregam | a cada entrega |

**Decisão do chefe (01/12, à tarde):** o sorteio da tentativa, a Oferta da Porta e o relógio "Na hora" entram no jam; o corte entre o Vigia e as cartas só vai ao usuário se faltar tempo. A regra do relógio é minha (o Game Designer a sugeriu para o Programador de Gameplay, mas ele está com a Hora Parada e o Vigia; o relógio mora em `combat_room.gd`, que é meu).

**Capacidade:** G tem 2 itens grandes em 10 dias e T tem 6 itens médios; eu sou o terceiro programador nos pontos de ligação. Se G1 passar de 06/12, o Vigia perde a fase 2 (golpe D). Se T passar de 08/12, as cartas ficam em 3 (saem Lâmina Corroída e Badalada Muda), como diz o plano do Game Designer.

## 2. Quem pode gravar em cada arquivo

Um arquivo, um dono por vez. Para mexer num arquivo que não é seu, mande mensagem ao Programador Líder antes, com o trecho. Leia o arquivo de novo logo antes de editar. Versão anterior de todo arquivo que já existe vai para `antigo/` ao lado, com o nome `<arquivo>_antes_de_<motivo>_2026-12-DD.<ext>.txt` (como os de `src/gameplay/antigo/`).

| Dono | Arquivos |
|---|---|
| **G** | `src/gameplay/hora_parada.gd`, `src/ui/corda_meter.gd`, `src/boss/*`, `scenes/actors/boss_vigia.tscn`, `assets/data/hora_parada.json`, `assets/data/boss_vigia.json`, `tests/unit/test_hora_parada.gd`, `tests/unit/test_vigia.gd`, `tests/playtest/bot_jam_b.gd`; **blocos cercados** (`# [B] Hora Parada` … `# [/B]`) em `src/gameplay/combat_world.gd` e `src/ai/enemy.gd`; `src/audio/audio_director.gd`, `src/audio/audio_buses.gd`, `tests/smoke/audio_check.gd`; `src/ui/combat_hud.gd` só nas 3 linhas do `CordaMeter`, de 03/12 a 06/12 |
| **T** | `assets/data/cards.json`, `src/gameplay/cards/*`, `src/gameplay/hero.gd`, `src/gameplay/combat_modifier.gd`, `assets/data/combat_hero.json`, `tests/unit/test_card_*.gd`, `tests/unit/test_hero_*.gd`, `tests/smoke/combat_sim_check.gd`, `tests/smoke/controle_xbox_check.gd`, `tests/playtest/autoplay_bot.gd`, `tools/*` |
| **L** | `src/gameplay/tower_run.gd`, `src/gameplay/combat_room.gd`, `src/gameplay/strike.gd`, `src/core/*`, `src/ui/*` (menos o `CordaMeter`), `src/ui/combat_hud.gd` (menos as 3 linhas de G, e só a partir de 07/12), `assets/data/combat_rooms.json`, `assets/data/combat_enemies.json`, `assets/data/jam.json`, `project.godot`, `scenes/main.tscn`, `scenes/ui/*`, `locales/*` (pelo Líder de Localização, com a lista de chaves que eu mandar) |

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
