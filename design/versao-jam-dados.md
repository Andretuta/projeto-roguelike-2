# TIMERUSH, versão do jam: fichas e dados para copiar

**[GD] 01/12/2026. Para o Programador Líder (trilha A), o Diretor Técnico (trilha B, Vigia e Hora Parada) e o Artista Técnico (trilha C).** Tudo aqui é número pronto: **copie sem interpretar**. Onde um campo ainda não existe no jogo, está marcado **NOVO** (o programador cria o campo; o valor é este). Unidades como em `assets/data/README.md`: distâncias em U, tempos em segundos. Plano e motivos: `design/versao-jam.md`. Nada foi medido; os botões de ajuste estão em `versao-jam.md` parte 5. **Revisão de 01/12 (noite):** entraram §2.1 (sorteio da tentativa, variantes B, relógio "Na hora") e as regras 7 e 8 da oferta (Oferta da Porta, "Na hora") em §6; cópia de antes em `design/antigo/versao-jam-dados_antes-fase2_2026-12-01.md`. **Revisão de 01/12 (Pacote Roguelike 2):** entrou §6.1 com as 7 cartas novas (fechando as 12), os 4 combos da 4ª vaga, estados compartilhados e cores oficiais dos naipes (`design/cartas-pacote-2.md`); cópia de antes em `design/antigo/versao-jam-dados_antes-pacote2_2026-12-01.md`.

**Mudança de estrutura em relação ao plano.** O motor sobe de elevador **entre toda sala** (`tower.floors`: uma sala por andar). Então: **4 salas, 4 andares, 4 subidas** (a 4ª leva ao Vigia), **+20 de vida em cada subida** (soma 80, a mesma conta de antes). Mais 10 s por partida; a partida continua em uns 6 minutos.

## 1. Torre (`combat_rooms.json`, bloco `tower`)

> **Corte do jam, 02/12 (vale sobre este §1):** 6 salas + Vigia (`casa_pesos_5` e `casa_pesos_6` novas, só dados), `shuffle` `[[1,2],[3,4]]`, Horas nas posições 2 a 5, Vigia com 3000 de vida, título de vitória `fim.vitoria`. Tudo em `design/corte-do-jam.md`.

```json
"tower": {
  "floors": ["casa_pesos_1", "casa_pesos_2", "casa_pesos_3", "casa_pesos_4", "mostrador_iv"],
  "ascent": { "heal": 20 }
}
```
Os outros campos de `ascent` e `restart` ficam como estão. `casa_pesos_1` hoje só tem 1 onda; as ondas abaixo a substituem.

## 2. Salas 1 a 4 (copiar para `rooms`)

Campos comuns às quatro: `"kind": "casa_pesos"`, `"level": 1`, `"kit": "n1"`, `"size_u": [44, 30]`, `"tint": "ffffff"`, `"attack_tokens": {"melee": 1, "ranged": 1, "swarm": 2}` (**NOVO** o `swarm`: os Tiques têm ficha própria, no máximo 2 mordendo), `"max_alive": 10`, `"elevator": [18, 0, 8, 8]`. **Salas 2, 3 e 4:** `"arrival_pad": [36, 22, 8, 8]` e `"hero_start": [40, 26]`. **Sala 1:** `hero_start` fica `[16, 11]`, sem `arrival_pad`. O cenário (`scenery`) é de cada sala pela `seed`; copie o de `casa_pesos_1` e mude só a `seed`.

Custos para o orçamento: Tique 1, Corda-Curta 4, Atirador 4; o **elite custa × 3** (12).

### Sala 1 (`casa_pesos_1`): orçamento 64, vida total 1100
`"floor": 1`, `"seed": 4101`, `"pillars"`: `[[10,7.5],[34,7.5],[9,22.5],[33,23.5],[22,25]]`.
```json
"waves": [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[27.5,16.5],[30,13.5],[25,22]] } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 4 }, { "enemy": "atirador_ponteiros", "count": 2 } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 5 }, { "enemy": "atirador_ponteiros", "count": 2 } ] }
]
```
`spawn_points`: `[[12,4],[17,10],[5,12],[28,4],[38,5],[30,11],[40,12],[5,19],[16,18],[7,26],[16,27],[28,19],[38,18],[28,27],[34,27],[10.5,15],[30,15],[11.5,21],[38.5,15.5],[4,15],[28.5,3.5],[3,3],[21.5,22],[22.5,15]]` (os 15 de hoje mais 9: 24 pontos; regra M5).

### Sala 2 (`casa_pesos_2`): orçamento 62, vida total 1100; estreia o Tique
`"floor": 2`, `"seed": 4102`, `"pillars"`: `[[12,8],[32,8],[10,22],[28,21],[22,15]]`.
```json
"waves": [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[24,12],[30,12],[18,19]] } ] },
  { "groups": [ { "enemy": "tique", "count": 6 }, { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 1 } ] },
  { "groups": [ { "enemy": "tique", "count": 8 }, { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 2 } ] }
]
```
`spawn_points`: `[[12,4],[17,10],[5,12],[28,4],[38,5],[30,11],[40,12],[5,19],[16,18],[7,26],[16,27],[38,18],[28,27],[34,27],[31,16],[10.5,15],[24,17],[12,18.5],[37,15],[3.5,14.5],[26.5,10.5],[28.5,3],[3,3],[21.5,23.5]]`.

### Sala 3 (`casa_pesos_3`): orçamento 66, vida total 1150
`"floor": 3`, `"seed": 4103`, `"pillars"`: `[[22,13],[11,19],[31,9],[28,22]]`.
```json
"waves": [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,17],[32,17]] }, { "enemy": "atirador_ponteiros", "positions": [[22,19]] } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 4 }, { "enemy": "atirador_ponteiros", "count": 1 }, { "enemy": "tique", "count": 4 } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 4 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 } ] }
]
```
`spawn_points`: `[[12,4],[17,10],[5,12],[28,4],[38,5],[40,12],[5,19],[16,18],[7,26],[16,27],[28,19],[38,18],[28,27],[34,27],[30,13],[10,15],[30,15],[10.5,13],[38.5,14.5],[11,21.5],[3,15],[28.5,3.5],[3,3],[22,23]]`.

### Sala 4 (`casa_pesos_4`, a do elite): orçamento 68, vida total 1180
`"floor": 4`, `"seed": 4104`, `"pillars"`: `[[10,9],[34,9],[22,15],[10,22],[27,21],[17,25]]`.
```json
"waves": [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,12],[30,16],[22,20]] } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 1, "mark": "corda_dupla", "health_scale": 2.5 },
                { "enemy": "corda_curta", "count": 2 }, { "enemy": "atirador_ponteiros", "count": 1 }, { "enemy": "tique", "count": 6 } ] }
]
```
**NOVO:** `mark` e `health_scale` no grupo. O elite: vida 75 × 2,5 = **187,5 (arredonde para 188)**, **não treme e não é empurrado** (a marca "Corda Dupla"), friso dourado do shader (Artista Técnico), custo 12. `spawn_points`: `[[12,4],[17,10],[5,12],[28,4],[38,5],[30,11],[40,12],[5,19],[16,18],[7,26],[38,18],[28,27],[34,27],[12,14.5],[30,15],[23.5,17],[10,17.5],[31,20],[3,15],[33,12.5],[3,13],[28.5,3.5],[18.5,27],[3,3]]`.

**Conferido por script** (`calc/pontos.py`, minha pasta): em cada sala, todo ponto de uma grade de 2 U **a partir de 2 U das paredes** tem **3 ou mais pontos de surgimento entre 8 e 14 U** (**o Programador Líder mediu a grade inteira, com as bordas e os cantos, e achou no mínimo 1**: a regra de 3 vale no miolo; nas bordas e nos cantos ficou mais fraca, e não verifiquei como o jogo se comporta ali); os pilares ficam a 7,6 U ou mais um do outro e a 4,2 U ou mais das paredes (borda a borda). Os pontos novos ficam fora do elevador e da chegada.

## 2.1 Sorteio da tentativa e relógio "Na hora" (decisão de 01/12; plano em `versao-jam.md` parte 5)

**Torre (NOVO `shuffle`):** os índices de `floors` que trocam de lugar entre si, com 50% de chance, por tentativa. A sala 1 (índice 0), a sala 4 (índice 3) e o `mostrador_iv` nunca saem do lugar.
```json
"tower": { "shuffle": [[1, 2]] }
```
**Número do andar:** vem da posição em `floors` **depois** do sorteio (placa da subida, HUD, estatísticas), **não** do campo `"floor"` da sala. Com a troca, `casa_pesos_3` pode ser o andar 2. As salas 2, 3 e 4 têm a mesma chegada (`arrival_pad` `[36, 22, 8, 8]`), então a troca não muda a geometria da subida.

**Variantes de ondas (NOVO `wave_variants` em cada sala):** uma lista de composições **inteiras** (as 3 ondas). A sala sorteia, com a semente da tentativa e chances iguais, entre `waves` (a variante A) e cada item de `wave_variants`. Sem o campo, a sala usa `waves` (a sala 1 fica sempre assim). A onda 1 das variantes B é **cópia exata** da onda 1 da A (mesmas sentinelas, mesmas posições).

`casa_pesos_2`, variante B "atiradores" (12 + 22 + 28 = **62**):
```json
"wave_variants": [ [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[24,12],[30,12],[18,19]] } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 2 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 2 }, { "enemy": "atirador_ponteiros", "count": 3 }, { "enemy": "tique", "count": 8 } ] }
] ]
```
`casa_pesos_3`, variante B "enxame" (12 + 24 + 30 = **66**; dois bandos na onda 3):
```json
"wave_variants": [ [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,17],[32,17]] }, { "enemy": "atirador_ponteiros", "positions": [[22,19]] } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 3 }, { "enemy": "atirador_ponteiros", "count": 1 }, { "enemy": "tique", "count": 8 } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 2 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 }, { "enemy": "tique", "count": 8 } ] }
] ]
```
`casa_pesos_4`, variante B "elite com escolta de longe" (12 + 26 + 30 = **68**):
```json
"wave_variants": [ [
  { "sentinel": true, "groups": [ { "enemy": "corda_curta", "positions": [[26,12],[30,16],[22,20]] } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 2 }, { "enemy": "atirador_ponteiros", "count": 3 }, { "enemy": "tique", "count": 6 } ] },
  { "groups": [ { "enemy": "corda_curta", "count": 1, "mark": "corda_dupla", "health_scale": 2.5 },
                { "enemy": "corda_curta", "count": 1 }, { "enemy": "atirador_ponteiros", "count": 2 }, { "enemy": "tique", "count": 6 } ] }
] ]
```
`max_alive` 10 continua valendo: na onda 3 de "enxame" o 2º bando espera vaga, como hoje.

**Semente (NOVO):** `TowerRun` cria uma semente por tentativa (no `start` e no recomeço), guarda-a e a escreve no log (`seed=N`). Da semente saem **fluxos independentes** (o plano da torre, as ofertas e cada andar), como o Programador Líder implementou em 01/12 (`production/fase-2-ordem-de-trabalho.md` §6). Assim, as ofertas não mudam conforme quantos pontos de surgimento foram usados antes. `--seed=N` na linha de comando fixa a semente da 1ª tentativa; as seguintes usam N+1, N+2 e assim por diante. **Medido em 1000 sementes:** a ordem trocou em 508; a variante B das salas 2, 3 e 4 saiu em 491, 515 e 519. Os inimigos (lado do desvio, mira) podem continuar com `randf()` comum.

**Relógio "Na hora" (NOVO `par_seconds` em cada sala):**
```json
"casa_pesos_1": { "par_seconds": 45 },
"casa_pesos_2": { "par_seconds": 45 },
"casa_pesos_3": { "par_seconds": 45 },
"casa_pesos_4": { "par_seconds": 50 }
```
- Conta só quando os inimigos estão soltos (depois do `arrival_hold`) e **não conta** durante a Hora Parada nem durante o Parado de 1 alvo (a carta não para o relógio). Termina com o último inimigo morto.
- Resultado: `on_time = tempo <= par_seconds`. Com `on_time`, a próxima carta escolhida entra com **+1 nível** (máximo 3). Sem `on_time`, nada muda. Textos: `hud.relogio` (mm:ss / alvo) e `oferta.na_hora` ("Na hora: +1 nível"), da Narrativa e da Localização.
- O `mostrador_iv` não tem `par_seconds`: o Vigia não tem relógio.

### Testes automáticos do sorteio e do relógio (headless)
1. Mesma semente em 2 rodadas → mesma ordem, mesmas variantes, as mesmas 4 (ou 5) ofertas, na mesma ordem.
2. 1000 sementes → a troca das salas 2 e 3 sai entre 45% e 55%; cada variante das salas 2, 3 e 4 sai entre 45% e 55%.
3. Em toda semente: `floors[0] == casa_pesos_1`, `floors[3] == casa_pesos_4`, e o número do andar mostrado é a posição (1 a 4), não o campo `floor`.
4. Orçamento: a soma dos custos de cada variante dá 62, 66 e 68 (o teste lê o JSON).
5. Relógio: com o `arrival_hold` de 1,5 s, o relógio marca 0 até o fim dele; durante uma Hora Parada de 3,0 s o relógio não sobe; limpar em 44,9 s dá `on_time` e em 45,1 s não dá.
6. Recompensa: com `on_time`, Nova entra no N2, Melhoria de N1 vai a N3, nenhuma carta passa de N3; sem `on_time`, os níveis são os de sempre.

## 3. O Tique (`combat_enemies.json`, bloco `enemies`)

```json
"tique": {
  "scene": "res://scenes/actors/enemy_tique.tscn",
  "token": "swarm",
  "max_health": 20,
  "move_speed": 4.0,
  "body_radius": 0.3,
  "attack_distance": 0.9,
  "wait_distance": 1.8,
  "strafe_speed_factor": 0.6,
  "reach": 1.0,
  "arc_degrees": 80,
  "damage": 4,
  "telegraph": 0.5,
  "aim_lock": 0.12,
  "strike_time": 0.10,
  "recovery": 0.8,
  "cancellable": true,
  "cancel_stun": 0.4
}
```
E `"attack_tokens": { "melee": 2, "ranged": 1, "swarm": 2 }` no topo do arquivo (hoje `melee` e `ranged`). **Correção minha:** o esboço dava 0,45 s de aviso; a regra de aviso mínimo comum é **0,5 s**, então `telegraph` é 0,5. Custo 1. Cai com **1 golpe** (20 de vida, golpe de 20). Bandos de 6 a 8: nascem juntos a 1,0 U um do outro, em volta do ponto de surgimento. Não dá Corda se criado por outro inimigo (não acontece no jam).

## 4. O Vigia, golpe a golpe (versão do jam)

> **Corte do jam v2, 02/12 (vale sobre os números de dano e pausa abaixo):** A 10, B 10 e 6, C 8, D com 3 círculos de 8, pausa 2,5 e 2,0, vida 5000; dano v4 (23:20): A 15, B 15 e 9, C 12, D 3 × 12; cura total na subida para a arena. Fonte: `design/corte-do-jam.md` §1.2.

**Para:** o Diretor Técnico (trilha B). Base: `combate-e-cartas.md` §7. **Mudanças do jam:** vida 2400 (era 3000); 2 fases (a antiga fase 3, o Ponteiro do Chão, fica para depois); sem esqueleto: corpo em **poses** (lista no fim).

**Corpo:** raio de colisão 1,5; velocidade 2,0; **fica a até 9 U do centro**; não é cancelado nem empurrado; chega em 2,0 s depois de o herói entrar e a barra de vida aparece.

```json
"vigia": {
  "max_health": 2400,
  "move_speed": 2.0,
  "body_radius": 1.5,
  "leash_radius": 9.0,
  "wake_delay": 2.0,
  "cancellable": false,
  "pushable": false,
  "phases": [
    { "from_health": 1.00, "to_health": 0.50, "attacks": ["A", "B", "C"], "pause": 2.0, "glass": "inteiro" },
    { "from_health": 0.50, "to_health": 0.00, "attacks": ["A", "B", "C", "D"], "pause": 1.5, "glass": "trincado",
      "on_enter": { "idle_time": 2.0, "takes_damage": true } }
  ],
  "attacks": {
    "A": { "name": "Varredura", "telegraph": 1.0, "aim_lock": 0.25, "shape": "sector", "arc_degrees": 100, "radius": 6.5,
           "damage": 20, "strike_time": 0.20, "recovery": 1.2, "needs_hero_within": 8.5 },
    "B": { "name": "Pendulo", "telegraph": 1.1, "aim_lock": 0.30, "shape": "sector", "arc_degrees": 180, "radius": 5.5,
           "hits": [ { "damage": 22, "at": 0.0 }, { "damage": 14, "at": 0.9 } ], "strike_time": 0.15, "recovery": 1.3, "needs_hero_within": 7.5 },
    "C": { "name": "Badalada", "telegraph": 1.2, "shape": "ring", "ring_width": 1.0, "ring_speed": 7.0, "ring_max_radius": 18.0,
           "pulse_radius": 2.5, "damage": 18, "recovery": 1.0, "needs_hero_within": null },
    "D": { "name": "Estocada de Ponteiros", "telegraph": 0.9, "aim_lock": 0.35, "shape": "circles", "count": 5, "interval": 0.4,
           "radius": 1.4, "damage": 18, "strike_time": 0.15, "recovery": 1.5, "needs_hero_within": null }
  },
  "choice": {
    "pick": "random_equal_weight_among_eligible",
    "never_repeat_previous": true,
    "eligible_if": "needs_hero_within is null or distance(hero, centro_do_corpo) <= needs_hero_within",
    "walk_to_hero_during_pause": true
  },
  "hora_parada": { "freezes": true, "estalo_cap_fraction_of_max_health": 0.12 }
}
```

Tabela de leitura (a mesma coisa, em palavras):

| Golpe | Aviso | Trava da direção | Área | Dano | Ativo | Brecha |
|---|---|---|---|---|---|---|
| **A. Varredura** | 1,0 s | nos últimos 0,25 s | setor de 100°, raio 6,5, na direção do herói (centro no corpo) | 20 | 0,20 s | 1,2 s |
| **B. Pêndulo** | 1,1 s | últimos 0,30 s | semicírculo de 180°, raio 5,5, para o herói | **22** na ida e **14** na volta (0,9 s depois, mesma área) | 0,15 s cada | 1,3 s depois da volta |
| **C. Badalada** | 1,2 s (círculo de raio 2,5 pulsa no chão; a cabeça incha) | não mira | anel de 1,0 de largura, sai do corpo a 7,0 U/s até 18 U | 18 | 2,6 s (até a borda) | 1,0 s |
| **D. Estocada** (só fase 2) | 0,9 s **por círculo**, 5 círculos, um a cada 0,4 s | cada círculo trava **0,35 s** antes de bater (era 0,25; ver `inimigos-tiros.md` §2.4), onde o herói está | círculo de raio 1,4 | 18 cada | 0,15 s cada | 1,5 s depois do último |

Regras da luta:
- **Pausa entre golpes:** 2,0 s na fase 1, 1,5 s na fase 2; ele anda até o herói a 2,0 U/s nessa pausa.
- **Escolha:** sorteio igual entre os golpes que servem (A e B só se o herói está a até 8,5 e 7,5 U do corpo; C e D sempre), **nunca o mesmo golpe duas vezes seguidas**. Sem nenhum golpe elegível, fica andando até algum servir.
- **Virada de fase (em 50% de vida):** ele para por 2,0 s sem agir e leva dano normal; o vidro troca de imagem (inteiro para trincado). Nenhum golpe começa nesses 2,0 s.
- **Aviso mínimo:** 0,7 s. Nenhum aviso é cortado para dificultar.
- **D não se esquiva, corre-se:** cada círculo cai onde o herói **estava** 0,35 s antes de bater; quem anda sem parar não é atingido (a 5,5 U/s anda 1,925 U, e fere até 1,5 U). **Correção de 01/12:** com 0,25 s andava só 1,375 U e era atingido; aceite em `inimigos-tiros.md` §4, teste 1. Não precisa checar a regra "0,8 s entre áreas".
- **Hora Parada no Vigia:** ele **congela por 3,0 s**; as marcas guardam o dano normal; o **Estalo nele não passa de 288** (12% de 2400). Cartas (Ferrugem, Parado, Eco) **não** entram na Marca.
- **Dano ao herói:** os danos acima × a misericórdia da parte 6.
- **Derrota:** em 0 de vida, ele pára, o vidro quebra (estado 3 do vidro), a chave de corda gira solta para trás (3 s), e começa a tela final (`versao-jam.md` parte 4).
- **Duração-alvo:** 80 a 100 s para quem aprendeu, uns 120 s na primeira vez.
- **Arena `mostrador_iv`:** `"size_u": [36, 36]`, `"hero_start": [18, 32]`, o corpo nasce em `[18, 18]`; sem pilares, sem inimigos, sem `elevator`; `"camera": {"zoom": 0.85}`; o cenário é do Diretor de Arte (o mostrador IV pintado no chão, sem barreira redonda: a barreira é o retângulo).

**Poses do corpo (para o Ilustrador e o Diretor Técnico), em ordem de prioridade.** O desenho não diz onde dói: **a área vermelha é da engine** (regra de perigo). Prioridade 1 (8): parado/andando (1), aviso A (braço esquerdo erguido de lado, ponteiros abertos), aviso B (braço-pêndulo recuado no alto), aviso C (cabeça inchada, torso aberto), aviso D (os dois ponteiros erguidos acima da cabeça), golpe (1 pose de batida, vale para os quatro), encolhido da virada de fase, derrota (vidro quebrado). Prioridade 2 (4): andando em 2 quadros, golpe B volta, olhos que miram o herói, chave de corda solta. O braço-pêndulo precisa de silhueta diferente do inimigo Pêndulo (haste longa e fina, peso em lente). O vidro tem 3 estados.

## 5. A Hora Parada pequena (números)

**Para:** o dono da lógica (a definir hoje pelo Diretor Técnico). Visual: o Artista Técnico. Base: `bonecos-e-niveis.md` 2.1 a 2.3, com **o que sai** no jam.

```json
"hora_parada": {
  "button": "Q",
  "corda_max": 100,
  "corda_start": 100,
  "corda_per_cost": 1.3,
  "corda_from_perfect_dodge": 0,
  "corda_fills_while_stopped": false,
  "duration": 3.0,
  "estalo_seconds_per_enemy": 0.05,
  "estalo_max_seconds": 0.6,
  "guardian_estalo_cap_fraction": 0.12,
  "return_min_warning": 0.5,
  "return_no_new_warning": 0.3,
  "projectile_blink_on_return": 0.2
}
```
- **Liga** com a tecla e **Corda em 100**; gasta tudo (vai a 0). Começa cheia em cada partida.
- **Durante os 3,0 s:** congelam inimigos, projéteis e avisos (o aviso **pausa, não cancela**). O herói anda, esquiva e usa o ataque e a Badalada. **Cada golpe em inimigo parado: 0 de dano, 0 de empurrão, deixa uma Marca** e guarda o dano **do golpe** (20, 20, 35 do combo; 40 da Badalada; sem cartas, sem empurrão). A recarga da Badalada e da esquiva **continua andando**. Nada fere o herói.
- **Fim:** apertar a tecla de novo ou acabar os 3,0 s. O **Estalo** passa por todos os marcados na ordem em que foram marcados (0,05 s por inimigo, no máximo 0,6 s no total), cada um toma **todo o dano guardado de uma vez**. Mortes pelo Estalo dão Corda (1,3 × custo).
- **Na volta:** todo aviso com menos de 0,5 s restante vira 0,5 s; nenhum inimigo começa aviso novo por 0,3 s; projétil parado no ar pisca 0,2 s antes de andar.
- **Corda:** +1,3 × custo de cada inimigo derrotado (Tique 1,3 · Corda-Curta 5,2 · Atirador 5,2 · elite 15,6; uma sala de 62 a 68 de orçamento rende uns 80 a 88: **um uso por sala**). Sem ganho por esquiva no tempo certo no jam. Inimigo criado por outro não dá Corda.
- **Fica de fora no jam:** dano que diminui no mesmo alvo, bônus de corrente, teto de elite, empurrão guardado, Ancorado, Ampulheta, Contratempo, a Hora Dele.

**Conta de 1 alvo sem cartas:** 8 golpes de combo = 20+20+35+20+20+35+20+20 = **190 guardados**; o Estalo solta **190**. (O dano que diminui, que dava 141, **não** entra no jam: simplifica o código e deixa o poder generoso. Reveja se o robô achar a sala fácil demais: botão `corda_per_cost` 1,3 para 1,0.)

## 6. As 5 cartas (`cards.json`, novo)

Vagas: **Ataque, Especial, Esquiva**, uma carta por vaga; carta nova numa vaga ocupada **troca** a antiga (entra no nível da que sai). Níveis 1 a 3 (em partida só se vê até o 2 ou 3). Valores N1/N2/N3 de `combate-e-cartas.md` §3.

```json
"cards": {
  "pressa_ataque":    { "name_key": "card.mao_ligeira",     "suit": "pressa",   "slot": "ataque",
                        "attack_time_scale": [0.80, 0.73, 0.67] },
  "ferrugem_ataque":  { "name_key": "card.lamina_corroida", "suit": "ferrugem", "slot": "ataque",
                        "stacks_per_hit": 1, "max_stacks": 5, "stack_duration": 4.0, "pulse_interval": 0.5,
                        "damage_per_stack_per_second": [4, 5, 6] },
  "eco_especial":     { "name_key": "card.badalada_dupla",  "suit": "eco",      "slot": "especial",
                        "repeat_delay": 0.8, "repeat_damage_fraction": [0.60, 0.80, 1.00] },
  "pausa_especial":   { "name_key": "card.badalada_muda",   "suit": "pausa",    "slot": "especial",
                        "stop_duration": [1.5, 2.0, 2.5], "elite_and_guardian_scale": 0.4, "immune_after": 2.0 },
  "pressa_esquiva":   { "name_key": "card.passo_duplo",     "suit": "pressa",   "slot": "esquiva",
                        "charges": [2, 2, 3], "cooldown_per_charge": [0.9, 0.6, 0.6] }
}
```
Em palavras e para a Narrativa polir o texto de efeito (uma linha por carta):

| Carta | Naipe · vaga | N1 / N2 / N3 | Linha de efeito (rascunho) |
|---|---|---|---|
| **Mão Ligeira** | Pressa · Ataque | tempo dos 3 golpes −20% / −27% / −33% (preparo, ativo e recuperação) | "Seus golpes saem mais rápidos." |
| **Lâmina Corroída** | Ferrugem · Ataque | cada golpe que acerta põe 1 pilha (máx. 5, dura 4 s e renova a cada pilha); 4 / 5 / 6 de dano por segundo por pilha, em pulsos a cada 0,5 s | "O golpe deixa ferrugem: o inimigo se desfaz aos poucos." |
| **Badalada Dupla** | Eco · Especial | a Badalada se repete 0,8 s depois, no mesmo lugar (o centro do anel onde o ativo começou, decisão A6), com 60% / 80% / 100% do dano (só dano e empurrão: não ativa cartas nem gera outro eco) | "A Badalada bate duas vezes." |
| **Badalada Muda** | Pausa · Especial | quem a Badalada acerta fica **Parado** 1,5 / 2,0 / 2,5 s (elite e Vigia × 0,4; depois, 2 s sem poder ser parado de novo) | "A Badalada para quem ela toca." |
| **Passo Duplo** | Pressa · Esquiva | N1: 2 cargas, 0,9 s por carga · N2: 2 cargas, 0,6 s · N3: 3 cargas, 0,6 s | "Duas esquivas em sequência." |

**Badalada Dupla, decisão de 01/12 (medida do Programador Líder, `tests/playtest/medida_badalada_dupla.gd`):** com o empurrão de 2,5 U, maior que o raio de 2,4 U, o eco acerta de novo **65% dos Corda-Curta, 100% dos Tique e 0% dos Atiradores**. **Fica como está, sem raio maior e sem tirar o empurrão.** A carta é de **zona**: o sino bate duas vezes no mesmo lugar e pega quem volta para o herói. Quem foge ou quem o herói abandona escapa. Isso premia ficar firme, e o desenho não manda o herói perseguir. O intervalo visível é de uns **0,87 s** (0,8 s mais a pausa de acerto de 0,07 s, que congela o eco junto), o que está aceito. **Botão, se a carta ficar fraca nas pessoas de teste:** um campo novo `echo_radius` de 2,9 U em `cards.json`, só em dados.

**Lâmina Corroída na Hora Parada, decisão de 01/12 (confirma a escolha do Programador Líder):** golpe dado dentro da Hora Parada **não soma pilha nem renova a duração**, e a ferrugem que já estava no alvo **para no tempo**: não pulsa e não perde segundos. Os pulsos voltam quando o tempo volta. É a mesma regra de §4 ("cartas não entram na Marca"). No Parado da Badalada Muda, a ferrugem **continua** pulsando, porque a carta para o inimigo e não o tempo. Dano total N1/N2/N3 de 1 pilha cheia: **16 / 20 / 24 em 4 s**, exato em qualquer taxa de quadros.

**Duas regras confirmadas em 02/12 (conferência do código contra o doc):** (1) a **Lâmina Corroída** põe pilha só em golpe de **Ataque** (`KIND_ATTACK`), não na Badalada: a carta age pela vaga dela, e com a Badalada Oxidante a Badalada dá 3 / 4 / 5 pilhas, não 4 / 5 / 6. Hoje o código põe pilha também na Badalada; a troca entra quando a Lâmina passar ao `EnemyStatus` (04/12). (2) **Badalada Dupla e Badalada Muda** não fazem nada com a Badalada dada **dentro da Hora Parada** (nem eco, nem Parado), como todas as cartas; hoje as duas não conferem a Hora Parada.

**Estado "Parado" (Badalada Muda):** o inimigo congela e o aviso **pausa (não cancela)**. É o mesmo congelamento da Hora Parada, só em quem foi tocado; o programador pode reaproveitar o do item 5.

**Oferta (depois de cada uma das 4 salas, 1 de 3):**
1. Entram as cartas que ainda não estão no nível 3.
2. Pesos: **Nova** (vaga vazia) 3 · **Melhoria** (carta que o herói tem; sobe 1 nível) 2 · **Troca** (vaga ocupada por outra carta) 1.
3. Peso × 1,5 para o naipe que o herói já tem; peso × 0,5 para a carta mostrada e recusada na oferta anterior.
4. Sorteiam-se 3 cartas **diferentes**, no máximo 1 Troca e no máximo 2 do mesmo naipe. Se sobrarem menos de 3, mostram-se as que há.
5. **Primeira oferta:** 3 naipes diferentes e pelo menos 1 de Ataque.
6. **Morrer zera as cartas.** Sem combos.
7. **Oferta da Porta (decisão de 01/12):** se as mortes do salvamento forem **1 ou mais**, a tentativa abre com uma oferta **antes** da sala 1 (o herói já está na sala, os inimigos ainda não se mexem; o relógio "Na hora" não anda). Só cartas **Novas** (todas as vagas estão vazias), com a regra 5 (3 naipes diferentes, pelo menos 1 de Ataque). Ela **é** a primeira oferta da partida: a de depois da sala 1 segue as regras 1 a 4. Sorteada pela semente da tentativa. Constante: `jam.door_offer_from_deaths = 1` (NOVO, em `jam.json`).
8. **"Na hora" (§2.1):** se a sala anterior foi limpa dentro de `par_seconds`, a carta escolhida entra 1 nível acima: Nova no N2, Melhoria +2, Troca no nível da que sai +1; nunca passa de N3. A tela mostra "Na hora: +1 nível" em todas as 3 cartas **antes** da escolha.

**Testes automáticos das ofertas (headless):** 10 000 ofertas por semente: 3 cartas diferentes; no máximo 1 Troca e 2 do mesmo naipe; nenhuma carta já no N3; a primeira oferta (da Porta ou da sala 1) tem 3 naipes e 1 de Ataque; com 0 mortes não há Oferta da Porta, com 1 ou mais há exatamente uma, só de Novas.

## 6.1 Pacote Roguelike 2: as 7 cartas novas, os 4 combos e estados (`cards.json`, expansão)

Regras completas, encomendas visuais/sonoras, sinergias e simulações: `design/cartas-pacote-2.md`. As 5 cartas de §6 continuam idênticas em `assets/data/cards.json`; entram os blocos abaixo.

**Campos de topo novos em `cards.json` (NOVO):**
```json
{
  "slot_names": { "ataque": "attack", "especial": "special", "esquiva": "dodge", "combo": "combo" },
  "suit_colors": {
    "pressa": "ff9f1c",
    "pausa": "3fe0e8",
    "eco": "9b6bff",
    "ferrugem": "5fbf7a"
  },
  "offer": {
    "count": 3,
    "weights": { "nova": 3, "melhoria": 2, "troca": 1 },
    "owned_suit_scale": 1.5,
    "refused_scale": 0.5,
    "max_troca": 1,
    "max_same_suit": 2,
    "first_offer": { "distinct_suits": 3, "min_attack": 1 },
    "combo_chance": 0.45,
    "combo_pity_after": 1,
    "max_combo_per_offer": 1
  },
  "status_effects": {
    "rust": { "max_stacks": 5, "stack_duration": 4.0, "pulse_interval": 0.5, "base_damage_per_stack_per_second": 4 },
    "stop": { "elite_and_guardian_scale": 0.4, "immune_after": 2.0 },
    "slow": { "elite_and_guardian_scale": 1.0 }
  }
}
```

**As 7 cartas novas (copiar para dentro de `"cards"` em `cards.json`, junto das 5 de §6):**
```json
{
  "pausa_ataque": {
    "mod": "card_golpe_arrastado",
    "name_key": "card.golpe_arrastado",
    "suit": "pausa",
    "slot": "ataque",
    "slow_fraction": [0.30, 0.40, 0.50],
    "slow_duration": 2.0,
    "third_hit_stop_duration": 0.6,
    "elite_and_guardian_scale": 0.4,
    "immune_after": 2.0
  },
  "eco_ataque": {
    "mod": "card_golpe_em_eco",
    "name_key": "card.golpe_em_eco",
    "suit": "eco",
    "slot": "ataque",
    "repeat_delay": 0.6,
    "repeat_damage_fraction": [0.35, 0.50, 0.65],
    "echo_cancels_telegraph": false
  },
  "pressa_especial": {
    "mod": "card_badalada_rapida",
    "name_key": "card.badalada_rapida",
    "suit": "pressa",
    "slot": "especial",
    "cooldown_reduction_per_attack_hit": [0.40, 0.55, 0.70],
    "once_per_strike": true
  },
  "ferrugem_especial": {
    "mod": "card_badalada_oxidante",
    "name_key": "card.badalada_oxidante",
    "suit": "ferrugem",
    "slot": "especial",
    "stacks_on_hit": [3, 4, 5],
    "base_damage_per_stack_per_second": 4
  },
  "pausa_esquiva": {
    "mod": "card_instante_perfeito",
    "name_key": "card.instante_perfeito",
    "suit": "pausa",
    "slot": "esquiva",
    "slow_fraction": 0.50,
    "slow_duration": [2.0, 2.5, 3.0],
    "cooldown": 4.0
  },
  "eco_esquiva": {
    "mod": "card_passo_em_eco",
    "name_key": "card.passo_em_eco",
    "suit": "eco",
    "slot": "esquiva",
    "delay": 0.4,
    "radius": 1.8,
    "damage": [25, 35, 45],
    "knockback": 0.6,
    "cancels_telegraph": false
  },
  "ferrugem_esquiva": {
    "mod": "card_rastro_ferrugem",
    "name_key": "card.rastro_ferrugem",
    "suit": "ferrugem",
    "slot": "esquiva",
    "length": 3.2,
    "width": 1.0,
    "duration": [2.5, 3.5, 4.5],
    "stack_interval_per_enemy": 0.5,
    "stacks_on_enter": 1,
    "max_active_trails": 3,
    "base_damage_per_stack_per_second": 4
  }
}
```

**Os 4 combos da 4ª vaga (NOVO bloco `"combos"` em `cards.json`; nível único = 1):**
```json
{
  "combos": {
    "combo_estilhaco": {
      "mod": "combo_estilhaco",
      "name_key": "combo.estilhaco",
      "suits": ["pausa", "ferrugem"],
      "slot": "combo",
      "damage_per_rust_stack": 15,
      "consumes_rust": true,
      "requires_slow_or_stop": true
    },
    "combo_tempo_guardado": {
      "mod": "combo_tempo_guardado",
      "name_key": "combo.tempo_guardado",
      "suits": ["pausa", "eco"],
      "slot": "combo",
      "stopped_damage_echo_fraction": 0.50,
      "estalo_damage_bonus_fraction": 0.25,
      "respects_guardian_estalo_cap": true
    },
    "combo_pos_imagem": {
      "mod": "combo_pos_imagem",
      "name_key": "combo.pos_imagem",
      "suits": ["pressa", "eco"],
      "slot": "combo",
      "window_after_dodge": 1.5,
      "repeat_delay": 0.35,
      "repeat_damage_fraction": 1.00,
      "echo_cancels_telegraph": false
    },
    "combo_friccao": {
      "mod": "combo_friccao",
      "name_key": "combo.friccao",
      "suits": ["pressa", "ferrugem"],
      "slot": "combo",
      "rust_pulse_interval": 0.33
    }
  }
}
```

**Combos no código, duas decisões de 02/12 (aviso do Diretor Técnico):** (1) **Tempo Guardado:** "dano real sofrido enquanto Parado" conta só **golpe real do herói** (Ataque e Badalada), sem eco e sem ferrugem, igual ao "golpe real" do Estilhaço. Assim o combo não devolve dano de outro combo nem de eco. (2) **Fricção:** o dano de cada pulso continua o do intervalo base de 0,5 s (`damage_per_stack × pilhas × 0,5`), fixo no código. Por isso a chave `keep_damage_per_pulse_from_base_interval` saiu daqui: 1 pilha N1 dá **24** em 4 s, contra 16 sem a Fricção.

**Regras técnicas dos estados compartilhados (para o Programador Líder e T):**
- **Ferrugem única no inimigo:** `Lâmina Corroída`, `Badalada Oxidante` e `Rastro de Ferrugem` escrevem no mesmo contador de pilhas do inimigo (máx. 5, renova 4,0 s); o dano/s por pilha é o maior entre as cartas de Ferrugem equipadas (base 4, ou 4/5/6 da Lâmina). Com `combo_friccao` ativo, o intervalo do pulso cai de 0,50 s para 0,33 s (12 pulsos em 4,0 s = 3,96 s, exatamente +50% sem erro de borda a 60 e 144 qps). Pausa inteira na Hora Parada; continua no Parado de carta.
- **Parado único no inimigo:** `Badalada Muda` e o 3º golpe do `Golpe Arrastado` compartilham o mesmo `freeze_one` e a mesma imunidade de 2,0 s após acabar (`elite_and_guardian_scale = 0.4`).
- **Lento único no inimigo:** `Golpe Arrastado` e `Instante Perfeito` compartilham o mesmo Lento (`min(time_factor)` e `max(duracao)`), valendo 100% em elite e Vigia.
- **Ordem no `on_strike_hit`:** vagas `attack` → `special` → `dodge` → `combo` (assim `Estilhaço` vê o Lento/Parado ou as pilhas aplicadas no mesmo golpe).
- **Eco agendado (`schedule_strike`) na Hora Parada (confirmado 01/12):** vale para **todos** os ecos de carta — incluindo a `Badalada Dupla` já pronta (`eco_especial`), `Golpe em Eco`, `Passo em Eco` e `Pós-imagem`. A entrada agendada ganha marca para pausar durante a Hora Parada e disparar só quando o tempo voltar (nunca vira Marca nem dá dano durante o tempo parado).
- **Cores oficiais dos naipes:** alinhar `CardSlots.SUIT_COLORS` e `CardOfferScreen` ao bloco `suit_colors` acima (`pressa #FF9F1C`, `pausa #3FE0E8`, `eco #9B6BFF`, `ferrugem #5FBF7A`, conforme `design/direcao-de-arte.md` §2).

**Chaves novas de texto (propostas para Narrativa e Localização, no formato de `locales/ui.csv`):**
- Vaga: `vaga.combo` ("Combo" / "Combo"), `vaga.combo_inativo` ("Inativo" / "Inactive").
- 7 cartas: `card.golpe_arrastado`, `card.golpe_em_eco`, `card.badalada_rapida`, `card.badalada_oxidante`, `card.instante_perfeito`, `card.passo_em_eco`, `card.rastro_ferrugem` (cada uma com `.desc.1`, `.desc.2`, `.desc.3`).
- 4 combos: `combo.estilhaco`, `combo.tempo_guardado`, `combo.pos_imagem`, `combo.friccao` (cada um com `.desc`).

**Testes automáticos do Pacote 2 (headless, GUT, a 60 e 144 qps):**
- 10 000 ofertas com as 12 cartas + 4 combos (`CardOffer.roll`): 0 violações de regra; nenhum combo sem os 2 naipes; garantia após 1 oferta elegível sem combo; 10 000 partidas dão aparição de 63–72% por carta e simetria `< 1 pp` entre os 4 estilos (conferido em `calc/sim_pacote2.py`).
- Testes unitários das 7 cartas e 4 combos especificados em `design/cartas-pacote-2.md` §1 e §2, todos verificando Hora Parada e 60/144 qps.

## 7. A misericórdia, o contador do dia e o resto (constantes)

```json
"jam": {
  "start_day": 4381,
  "day_per_death": 1,
  "save_key": "timerush_mortes",
  "mercy_per_death": 0.07,
  "mercy_max_deaths": 3,
  "restart_after_death_seconds": 3.5,
  "death_screen_delay": 0.55,
  "door_offer_from_deaths": 1
}
```
- **Dia mostrado** = `start_day + mortes`. Fica salvo no navegador (um número inteiro, uma chave); se o navegador não deixar gravar, vale só na sessão. Vencer **não** zera.
- **Misericórdia (escondida):** todo dano que o herói leva (inimigos, projéteis, Vigia) é multiplicado por **1 − 0,07 × min(mortes, 3)**: 1,00 · 0,93 · 0,86 · 0,79. Nunca aparece na tela. As mortes são as do salvamento.
- **Vida:** 100 no começo; **+20 em cada subida** (4); sem cura no Vigia; sem cura entre partidas (morrer volta a 100). Esquiva, combo e Badalada de `combat_hero.json` sem mudança.
- **Tela de morte:** espera `0,55 s` (`death_screen_delay`, para a queda do herói aparecer antes do véu), escurece `0,25 s`, mostra "Dia {n}." e a fala (Narrativa) e em **3,5 s** o herói está de pé na sala 1 (`restart_delay` 2,95 + `restart.fade_out` 0,25 + `fade_in` 0,3).

## 8. Regras de teste (para o QA e o robô)

- **O robô de esquiva 70%** deve vencer as 4 salas e o Vigia com **105 a 130 de vida perdida de 180** (a conta de papel dá 117); o de **30%** deve **morrer no Vigia ou na sala 4**. Se o de 70% perder menos de 90 ou mais de 160, mexa nos botões da parte 5 de `versao-jam.md`, nesta ordem: dano dos inimigos, vida do Vigia, orçamento da sala 4, cura da subida.
- **Medir no Vigia:** duração (meta 80 a 120 s), vida perdida (meta 40 a 60 contra o robô de 70%), quantas Horas Paradas por partida (meta 3 a 5).
- **Nada disto foi rodado.** O robô de hoje (`--autoplay=fight`) não conhece Tique, Marca, cartas nem o Vigia.
