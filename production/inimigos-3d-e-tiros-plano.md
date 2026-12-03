# Inimigos em 3D e tiro próprio de cada um: plano de código

**Dono:** [2] Programador de Inimigos e Projéteis · **Data:** 01/12/2026 · **Responde a:** CHEFAO COPIAS
**Entradas:** decisão do usuário de 01/12 (inimigos 3D como o herói, atlas de 2 lados; cada personagem com tiro ou efeito próprio), `design/inimigos-tiros.md` (Game Designer, 01/12), `production/decisao-bonecos-3d.md` (Diretor Técnico).
**Conferido no código de hoje:** `src/ai/enemy.gd`, `melee_enemy.gd`, `ranged_enemy.gd`, `src/gameplay/actor_sprite.gd`, `projectile.gd`, `combat_world.gd` (`add_projectile`, `_tick_projectiles`, `_step_stopped`), `src/boss/vigia*.gd`, `assets/data/combat_enemies.json`, `actor_sprites.json`. Nada foi jogado por pessoas.

## 1. Como cada inimigo é desenhado e ataca hoje

| Inimigo | Desenho | Golpe | Dados | Sinais que o áudio já escuta |
|---|---|---|---|---|
| Corda-Curta (`melee_enemy.gd`) | tiras `char_cordacurta_*_se_256.png`, só frente; `ActorSprite` | arco de 100° e 1,9 U na hora, `world.strike_hero(Strike)` | `combat_enemies.json` + `actor_sprites.json` (`corda_curta`) | `telegraph_started`, `aim_locked`, `struck`, `telegraph_cancelled`, `noticed_hero` |
| Tique (`melee_enemy.gd`) | o Corda-Curta a 55% (`art` + `art_scale`) | arco de 80° e 1,0 U | idem | idem |
| Atirador (`ranged_enemy.gd`) | tiras `char_atirador_*_se_256.png` | cria um `Projectile` e o põe com `world.add_projectile`; faixa vermelha no chão desenhada pelo próprio inimigo | `projectile_speed/range/radius` em `combat_enemies.json` | os de cima + `projectile_fired(projectile)` |
| Vigia (`src/boss/vigia.gd`, `vigia_attack.gd`) | do Programador de Gameplay | A e B são arcos, C é anel que cresce, D são círculos que caem; tudo calculado dentro de `vigia_attack.gd` com `Strike`, **sem** `Projectile` | `boss_vigia.json` | os de cima |

A máquina de estados é uma só, em `Enemy` (SPAWNING, MOVING, TELEGRAPH, STRIKING, RECOVERING, STUNNED, DYING, SENTINEL). O tempo de cada inimigo é `delta * time_factor`; a Hora Parada põe `time_factor = 0` por inimigo e `CombatWorld._step_stopped` não anda os projéteis. O desenho de cada estado sai de `Enemy._update_sprite`, que pede a animação pelo nome: `idle`, `andar`, `aviso` (esticada pelo anúncio), `ataque` (3 fases pelo `phases` de `actor_sprites.json`: preparo, ativo, recuperação), `brecha`, `dano`, `morte`.

**Dois achados que mudam o plano:**
1. **O `ActorSprite` já lê atlas de 2 lados** (`char_<arte>_atlas_unico.json`, `trimmed_atlas_v1`), e já usa o lado `ne` (costas) quando o inimigo olha para cima. Ele escolhe sozinho: se o `.json` existe, usa o atlas; senão, as tiras. Então o "carregador com reserva" **já existe pela metade**; o que faltava era uma **conferência** (ver §2) que impeça um atlas errado de mudar o tempo de golpe ou deixar a animação parada.
2. **O Vigia não usa `Projectile`.** A Badalada (anel) e a Estocada (lâminas) são `Strike` dentro de `vigia_attack.gd`. Unificar tudo num sistema só obriga a mexer no Vigia, que é do Programador de Gameplay. Por isso o sistema único começa pelos projéteis de verdade (Atirador) e **oferece** o caminho ao Vigia sem forçar.

## 2. O que falta para um inimigo usar atlas único de 2 lados vindo do 3D, sem mudar o tempo de golpe

O tempo de golpe vive em `actor_sprites.json`: `ataque.phases` (hoje Corda-Curta `[0,1,3]` = 4 quadros; Atirador `[0,1,2]` = 3) e `tail`, mais `strike_time`/`telegraph`/`recovery` de `combat_enemies.json`. O combate **não** lê quadros: o quadro é sempre calculado do relógio. Logo, regra de ouro: **a soma de `phases` tem de ser igual aos quadros do atlas**. As outras animações (idle, andar, aviso, brecha, dano, morte) têm quadros livres, porque o tempo vem de `fps` ou de segundos.

Contrato do atlas do inimigo (o mesmo do herói, `char_<arte>_atlas_unico.{png,json,_n.png}`):
- schema `trimmed_atlas_v1`, imagem até 4096 px de lado, coordenadas pares (relevo em meia resolução), 2 px de margem entre quadros;
- animações com os nomes de `actor_sprites.json` (`idle`, `andar`, `aviso`, `ataque`, `brecha`, `dano`, `morte`), lados `se` e `ne`, **a mesma quantidade nos dois lados**;
- animação que o dado marca com `fallback` pode faltar (Atirador: `brecha` usa `idle`);
- cada recorte cabe no quadro de `frame_px` do personagem, com o pé no `pivot_px`.

| # | Falta | Quem | Situação |
|---|---|---|---|
| A1 | **Conferência do atlas** contra `actor_sprites.json` (soma das fases, animação sem arte, `ne` com outra quantidade, recorte fora da imagem ou do quadro, imagem grande demais) | eu | **Feito 01/12**: `src/ai/enemy_atlas.gd` + `tests/unit/test_enemy_atlas.gd` (9 testes verdes; o atlas real do herói passa) |
| A2 | **Gancho de reserva** em `ActorSprite.make()` | Programador Líder (aplicou a própria versão, 01/12; o herói fica fora da conferência) | **Feito.** Meus 2 testes de ponta a ponta ligaram sozinhos e passam (atlas ruim volta às tiras; atlas bom mantém as fases do golpe) |
| A3 | Atlas dos 3 inimigos (arte) | [2] Animador 3D de Inimigos | Fora do meu código. Entrego a ele a lista de quadros esperados (§5) |
| A4 | Luz com relevo no inimigo (bloco `lighting` em `actor_sprites.json`, como o do herói) | [2] Artista Técnico | Depois do atlas; sem ele o inimigo 3D fica sem luz de sala |
| A5 | O Tique ganhar atlas próprio (hoje é o Corda-Curta a 55%) | Animador 3D | Entra só trocando `art` e `art_scale` em `combat_enemies.json` |
| A6 | Chave de corda com osso próprio (aviso: gira mais rápido; brecha: gira solta) | Animador Técnico 3D | Pedido do Game Designer, não é código |

Efeito no jogo: o **Atirador 3D** (`char_atirador_atlas_unico.{png,json,_n.png}`, quadros 4/4/4/3/2/6 nos dois lados) entrou em `assets/art/characters/` em 01/12 com as tiras 2D mantidas ao lado como reserva; o gancho `_vetted` em `actor_sprite.gd` aprova o atlas em jogo e `tests/unit/test_enemy_atlas.gd` prova frente/costas e os 3 quadros de `ataque`. Fotos 2D × 3D nos 6 estados em `production/qa/evidence/atirador-3d-no-jogo/rodada-1/` (aguarda conferência e assinatura do portão `production/qa/regressao-2d-para-3d.md` pelo QA Lead e bloco `lighting` pelo Artista Técnico). Corda-Curta e Tique seguem nas tiras 2D até o atlas deles chegar.

## 3. Sistema único de projéteis (prazo 06/12)

> **ADR-0004 (aprovada em 30/11) quer projéteis em lote** (registros numa lista, um nó `ProjectileLayer` desenha todos, teto de 30 com o projétil de hoje e 200 em lote). Plano em dois degraus: **(a) até 06/12** o `Projectile` de hoje ganha estado único, sinais, rastro, cravar e cair, dados em `enemy_projectiles.json`; o áudio já escuta o nó (`start_loop(loop, projectile, ...)`), então não quebro nada do Programador de Gameplay. O Atirador solta 1 tiro a cada 3 s, longe do teto de 30. **(b) depois**, só se um padrão de tiro (anel, leque) precisar de mais de 30 no ar, o lote da ADR: registros + `ProjectileLayer`, com os mesmos dados e sinais. Divergência a registrar com o Diretor Técnico e o Líder (donos da ADR); `combat_world.gd` só muda no degrau (b), fora dos blocos `[B]`. O ponteiro 3D em 16 direções já existe em `production/qa/tripo-inimigos/ponteiro/atlas/` (72 px, quadros d00..d15) e é o desenho do tiro.

Princípio: **uma classe, um arquivo de dados, nenhum edit em `combat_world.gd`**. `Projectile` continua sendo o que o mundo guarda em `world.projectiles` (assim `add_projectile`, `_tick_projectiles`, `ground_drawables`, a esquiva e a pausa da Hora Parada continuam valendo como estão). Mudo por dentro e por dados.

**Dados novos: `assets/data/enemy_projectiles.json`** (um bloco por tipo de tiro; os números de jogo de hoje ficam em `combat_enemies.json` e **não mudam**):

| Campo | O que é | Hoje no Atirador |
|---|---|---|
| `speed`, `radius`, `range` | U/s, U, U (lidos de `combat_enemies.json` como hoje; o bloco novo só diz `"from": "enemy"`) | 10, 0,25, 14 |
| `height_px` | altura do voo | 84 |
| `trail` | `{ "length_u", "max_seconds", "color" }`: rastro vermelho fino atrás da ponta (Game Designer: 1 U, até 0,2 s de vida) | 1,0 U |
| `warning` | `{ "from": "telegraph" }`: o aviso continua sendo o do inimigo (faixa vermelha, trava, pisca nos últimos 0,2 s); o projétil só garante que a faixa tem a largura do raio | já existe |
| `on_pillar` | `"stick"` + `stuck_seconds` 0,5: crava, **não fere**, some | hoje: some na hora |
| `on_range_end` | `"fall"` + `fall_seconds` 0,3: cai no chão, **não fere**, some | hoje: some na hora |
| `on_hero` | `"burst"` (já existe: estoura) | igual |
| `model` | nome do desenho 3D do tiro (ponteiro em 16 direções) e `fallback` para o traço vermelho de hoje | traço vermelho |

**Estado único por projétil** (um só campo `phase`, não vários booleanos): `FLYING` → (`STUCK` | `FALLING` | `HIT`) → `DONE`. Só `FLYING` fere. `finished` continua existindo (mundo e áudio já o usam).

**Sinais** (todos no `Projectile`, emitidos dentro de `tick`, nunca por tempo de relógio de parede):
- Nascimento: `Enemy.projectile_fired(projectile)` (já existia; não repeti no projétil). No `Projectile`: `stuck(projectile, at)` (cravou), `landed(projectile, at)` (começou a cair), `hit_hero(projectile, strike)`, `expired(projectile, at, reason)` (`reason`: `hit`, `range`, `floor`, `pillar`: o que terminou o voo).
- `Enemy.projectile_fired(projectile)` **continua como está** (assinatura igual): o áudio do Programador de Gameplay não quebra. Os sinais novos servem ao efeito visual (Artista Técnico) e aos sons que faltam (`enemy_atirador_projectile_stick`).

**Hora Parada:** como hoje, o mundo não chama `tick` dos projéteis enquanto o tempo está parado; rastro, `stuck_seconds` e `fall_seconds` só andam dentro de `tick`, então congelam junto. Teste novo: durante a parada, a posição do projétil e do rastro não muda em 2 quadros seguidos; na volta anda.

**Testes (sem janela):** 60 e 144 qps dão o mesmo ponto de acerto (passo fixo, sem tunelamento); esquiva atravessa e não acerta de novo; crava no pilar e não fere; cai no fim do alcance e não fere; o rastro nunca passa de `length_u`; o aceite 3 do Game Designer (passo de lado de 0,5 U na trava: 0 acertos em 100 tiros, de 6 a 8 U).

**Vigia (Badalada e Estocada):** deixo no `vigia_attack.gd`. Quando o Programador de Gameplay quiser, o anel e as lâminas podem virar `Projectile` com `kind` próprio usando o mesmo bloco de dados (sinais, rastro, Hora Parada iguais). Combinar com ele depois de 06/12; não é pré-requisito.

## 4. Tiro ou efeito de cada inimigo (do `design/inimigos-tiros.md`; prazo 06/12)

| Inimigo | O que entra no código | Arquivo meu | Depende de |
|---|---|---|---|
| Atirador de Ponteiros | tiro com ponteiro 3D, rastro, cravar no pilar, cair no fim | `ranged_enemy.gd`, `projectile.gd`, `enemy_projectiles.json` | arte do ponteiro (Blender), `enemy_fx` do Artista Técnico |
| Corda-Curta | efeito "Patada de Mola": 3 riscos de cobre seguindo o arco, a 40 px de altura, 0,15 s; faísca no acerto; vapor na brecha | `melee_enemy.gd` (sinais `swipe_started`, `recovery_started`) | `enemy_fx.corda_curta` |
| Tique | "Mordida de Catraca": pulinho só no desenho (0,3 U, a área não muda), faíscas | `melee_enemy.gd` | `enemy_fx.tique` |
| Vigia | sem mudança meu (Gameplay) | — | — |

Regras do Game Designer que viram teste: só o vermelho do chão diz onde dói; coisa que fere em voo é vermelha e o resto usa cor de metal; inimigo nunca usa cor de naipe; rastro até 0,2 s; no máximo 40 partículas de inimigo na tela; aceites 3 e 4 (esquiva do ponteiro e da patada em 100 tentativas).

## 5. Trechos e listas prontos

**Gancho A2 (em `actor_sprite.gd`, `make()`, logo depois de `var atlas: Dictionary = _atlas_of(art)`):**
```gdscript
if not atlas.is_empty():
	var problems: Array[String] = EnemyAtlas.problems(atlas, cfg)
	if not problems.is_empty():
		push_warning("ActorSprite: atlas de %s recusado (%s); a arte fica em tiras" % [art, "; ".join(problems)])
		_atlases[art] = {}
		atlas = {}
```
O `_begin()` já lê `_atlas_of(art)` depois, então a reserva vale para o sprite inteiro.

**Quadros que o código espera de cada atlas** (soma de `phases`; o resto é livre): Corda-Curta e Tique, `ataque` = 4 quadros nos dois lados (fases 0 + 1 + 3); Atirador, `ataque` = 3 (0 + 1 + 2). `aviso` é esticado pelo anúncio (qualquer quantidade, de preferência 8 ou mais para ficar fluido em 0,5 a 0,8 s). Todo inimigo precisa de `idle`, `andar`, `aviso`, `ataque`, `dano`, `morte` e `brecha` (o Atirador pode usar `idle`).

## 6. Divisão de arquivos (combinada por mensagem em 01/12; Gameplay respondeu, Líder só avisou do EnemyStatus de 03/12)

| Arquivo | Dono | Eu |
|---|---|---|
| `src/ai/enemy_atlas.gd`, `src/ai/melee_enemy.gd`, `src/ai/ranged_enemy.gd`, `src/gameplay/projectile.gd`, `src/projectiles/`, `assets/data/enemy_projectiles.json`, os testes novos | eu | edito |
| `src/ai/enemy.gd` (blocos), `src/boss/*`, `src/audio/audio_director.gd` | [2] Programador de Gameplay | só peço; aviso quando criar sinais novos |
| `src/gameplay/combat_world.gd`, `hora_parada.gd`, EnemyStatus (03/12) | [2] Programador Líder | só peço; o plano não precisa de edição aqui |
| `src/gameplay/actor_sprite.gd` | meu no que for de inimigo (Gameplay, 01/12) | o gancho só entra com o OK do Líder (ordem do chefe) |
| `src/gameplay/hora_parada.gd`, `hora_parada.json`, `boss_vigia.json`, blocos `[B]` de `enemy.gd` e `combat_world.gd`, `time_factor` e `status.hold` | [2] Programador de Gameplay e [2] Programador Líder | não toco; todo projétil meu obedece à Hora Parada e todo temporizador novo é testado a 60 e 144 qps |
| `assets/data/vfx_jam.json` (`enemy_fx`), efeitos visuais | [2] Artista Técnico | só leio |

## 7. Datas

| Data | Entrega | Estado |
|---|---|---|
| 01/12 | plano (este arquivo) + conferência do atlas (`enemy_atlas.gd`, 9 testes) | feito |
| 01/12 | gancho A2 aplicado em `actor_sprite.gd` (versão do Líder, herói de fora); Atirador 3D em `assets/art/characters/` + prova em foto 2D×3D (`atirador-3d-no-jogo/rodada-1/`) | feito (aguarda assinatura do portão `regressao-2d-para-3d.md` pelo QA Lead e `lighting` pelo Artista Técnico) |
| 04/12 | atlas do Corda-Curta (previsto 04/12) e render final do ponteiro 3D (mesmo nome `proj_ponteiro_atlas_unico.*`) conferidos ao chegar | a fazer |
| 01/12 | **`Projectile` com estado único, sinais, rastro, cravar (0,5 s) e cair (0,3 s), `enemy_projectiles.json`, ligado ao Atirador; ponteiro 3D em 16 direções (substituto aprovado em `assets/art/projectiles/proj_ponteiro_atlas_unico.*`, fotos em `projetil-ponteiro/rodada-2` e `rodada-3`); 13 testes a 60 e 144 qps (aceite 3: 40 tiros com passo de lado, 0 acertos; controle parado, 20 de 20)** | **feito** (render novo do Animador Técnico 3D entra trocando os 3 arquivos de mesmo nome; sem o arquivo volta o traço vermelho) |
| 06/12 | efeito de golpe do Corda-Curta e do Tique (sinais para o Artista Técnico) | a fazer |
| 01/12 | sorteio do lado de strafe do Corda-Curta e do Atirador com RNG próprio (`melee_enemy.gd`, `ranged_enemy.gd`; `reseed(valor)` para a sala passar a semente de `spawn_rng`); `randf()` global não é mais usado; teste `tests/unit/test_enemy_strafe_seed.gd` (2 testes); originais em `src/ai/antigo/` | feito (a sala ainda não chama `reseed`: é `combat_world.gd`/`combat_room`, do Líder) |
| 01/12 | **Jogo pronto para as animações do Vigia** (plano_vigia.md): `Enemy.anim_suffix` + `_anim()`, golpes B e D por intervalo (`"span"` em actor_sprites.json), `despertar` e `virada` por intervalo, bloco `vigia` dormente + camada `vigia_cabeca_f2` (fase 2), corpo provisório com volta automática (`Vigia.resolve_body`, `ActorSprite.art_available`); 11 testes em `tests/unit/test_vigia_arte.gd` com atlas falso, 60 e 144 qps, nenhum tempo de combate muda | feito (sem o atlas nada muda na tela; a troca final é só de dado em `boss_vigia.json` depois do visto do Diretor de Arte) |
| 01/12 | **Memória dos bonecos (orcamento-cenario-3d.md 3.1, decisão A + M)**: `ActorSprite.release_unused(ids)` (solta atlas e tiras que a arena não usa; o herói e o atlas de preparo nunca saem), `Projectile.release_models()`, `VigiaArena` (`is_arena`, `actors`, `preload_paths`, `release`); **atlas de boneco importado sem mipmaps** (`char_heroi*`, `char_heroipreparo*`, `char_atirador*`, `proj_ponteiro*`; regra para Corda-Curta, Tique e Vigia: `mipmaps/generate=false` ao chegar); prova: foto isolada antes×depois com 0 pixels diferentes; `arte_qc` 4 de 4; 9 testes em `tests/unit/test_art_memory.gd` (libera, herói fica, recarga, 5 recomeços sem vazamento, sem mipmaps) | feito (falta o gancho no `tower_run.gd`, do Líder: 2 linhas, enviadas) |
| 02/12 | **Tique 3D v3 no jogo** (visto final do Diretor de Arte): atlas em `assets/art/characters/char_tique_atlas_unico.{png,_n.png,json}` (importado sem mipmaps), bloco `tique` em `actor_sprites.json` (quadro 128, pivô [64,92]), `combat_enemies.json` `tique` com `art` "tique", `art_scale` 1, `body_height_px` 40, a CHAVE `art_3d` (falso = volta ao Corda-Curta a 55%) e o bloco `fallback`; `src/ai/enemy_art.gd` (`EnemyArt.resolve`, a reserva também entra sozinha sem o atlas), ganchos em `enemy.gd` e `melee_enemy.gd`; 11 testes em `tests/unit/test_tique_3d.gd`; nenhum número de gameplay mudou. Fotos: `production/qa/evidence/tique-3d-no-jogo/rodada-2/` | feito |
| 02/12 | **Atirador v6 e Tique v4 no jogo** (visto final do Diretor de Arte): atlas v6 do Atirador (884x692, mesmos quadros, nomes e pivô; recortes de aviso e ataque iguais aos do v4, só a cor mudou) e v4 do Tique (retoque dos olhos do aviso; json idêntico) copiados para `assets/art/characters/` (sem mipmaps); os anteriores estão em `assets/art/characters/antigo/*.png.txt`; nenhum dado nem número de jogo mudou; sondas `tests/playtest/atirador_v6_fotos.{gd,tscn}`, `atirador_memoria.{gd,tscn}` e `tools/atirador_andar_cabeca.py`. Fotos: `production/qa/evidence/atirador-3d-no-jogo/rodada-4/` e `production/qa/evidence/tique-3d-no-jogo/rodada-3/` | feito |

| 02/12 | **Foto do Vigia 3D (atlas v3 de QA) na arena** (nada oficial mudou; atlas lido em memória, sem mipmaps): sondas `tests/playtest/vigia_3d_fotos.{gd,tscn}`, `vigia_memoria.{gd,tscn}` e `tools/medir_vigia_fotos.py`; 45 fotos, medidas de tamanho, luz, vermelho, alcance contra o raio dos golpes e memória nas duas réguas (robô e real). Achados: ataque A do ne abre para o lado errado; Estocada D não casa com o desenho; as peças da subida ficam na memória por causa da própria sala (liberar = mudança na sala, ~16 MB). Fotos: `production/qa/evidence/vigia-3d-no-jogo/rodada-1/` | feito |
| 02/12 | **Golpe 1 do herói inteiro em 5 vistas no jogo (atlas de QA com S e SE consertados, em memória; nada oficial mudou)**: sondas `tests/playtest/heroi_g5_golpe1_inteiro_fotos.{gd,tscn}`, `tools/medir_heroi_golpe1.py`, `tools/montar_heroi_golpe1.py`; mosaico, sequências, antes×depois, q6 a 3x com a área de dano, medidas (lâmina S/SE 70% de L, emendas sem salto, escala igual ao idle, dano no 1º quadro do ativo e lâmina na mira só em q6). Fotos: `production/qa/evidence/heroi-golpe1-inteiro/rodada-1/` | feito (rodada 2 dispensada: o atlas já era o consertado) |
| 02/12 | **VOLTA AO 2D (ordem do chefe)**: herói, Atirador e Tique de volta ao desenho 2D no jogo oficial (cenário, regras, cartas, salas, EnemyStatus e HUD ficam). Atlas 3D movidos para `assets/art/characters/antigo/3d_2026-12-02/`; blocos `heroi` e `atirador_ponteiros` em `actor_sprites.json` e `art_3d: false` do Tique (cópias em `assets/data/antigo/*_antes_da_volta_ao_2d_2026-12-02.*`); `first_room_warmup.json` com as tiras. Testes: lista em `tests/unit/antigo/LEIA_ME_volta_ao_2d.md`; fotos `production/qa/evidence/volta-ao-2d/rodada-1/`. O virote saindo da ponta da besta (projectile.gd, ranged_enemy.gd) segue no código, dormente sem `muzzle_px`. |
| 02/12 | **Sala presa em SPAWNING (bloqueio do jam)**: causa no robô (2º Esc pausava o jogo depois de o 1º ser ignorado com a oferta aberta), não no jogo; conserto em `tests/playtest/autoplay_bot.gd`; rede de segurança no jogo `spawn_failsafe_seconds` (5 s, 0 desliga) em `combat_enemies.json` + `enemy.gd`; teste `tests/unit/test_spawn_failsafe.gd`; 6 sementes sem sala presa. Notas: `E:/TIMERUSH-rascunhos-2026-12-02/ferramentas/sala-presa-2026-12-02/LEIA_ME.md`. |
