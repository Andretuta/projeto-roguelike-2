# ADR-0005: Montagem da subida por semente, e perigos de sala

## Status

Proposed

> Proposto pelo [2] Diretor Técnico em 2026-11-30, a pedido do chefe (CHEFAO COPIAS),
> para a decisão do usuário de 30/11: o salão de hoje é o último nível (6) e os outros
> cinco são montados "de forma procedural ou de outra forma que conecte com a
> história". Base: `design/niveis-esboco.md`, seção 3, com a revisão do [2] Diretor
> de Narrativa (salas fechadas em todos os níveis; as salas giram como o tambor de
> uma caixinha de música quando o dia volta). **A implementação só começa depois do
> sim do usuário ao esboço.** Quem implementa é o [2] Programador Líder.

## Date

2026-11-30

## Decision Makers

[2] Diretor Técnico (proposta). Aprovação: chefe e usuário. Implementação: [2] Programador Líder.
Números dos perigos e das ondas: [2] Game Designer.

## Summary

As formas das salas continuam feitas à mão, como dados em `combat_rooms.json` (os
"moldes"). Um sorteador nosso, de umas 150 linhas, recebe uma semente e devolve a
lista de salas da subida, já no formato que o jogo lê hoje. Os perigos de sala são
dados numa lista do `CombatWorld`, andando no relógio `cenario` do ADR-0004. Nenhum
addon entra.

## Context

O que já existe e serve sem mudança:

- A sala é um dicionário de dados. `CombatRoom.room_override` aceita uma sala montada
  em código, e `GameData.with_room_defaults` põe os padrões por baixo. Os testes já
  usam esse caminho.
- `TowerRun` sobe por uma lista de salas (`tower.floors`) e já pede em segundo plano
  a cena da sala seguinte e as cenas dos inimigos dela.
- O cenário de cada sala é espalhado por uma semente própria (`seed` da sala,
  `RoomScenery`), com um `RandomNumberGenerator` só dele.
- As duas paredes do fundo são a mesma arte espelhada (`Iso.wall_transform`), e o
  piso do elevador já aponta para qualquer uma das duas (`_plate_turn`).
- `production/TIME.md` já prevê um kit por andar e dois kits na memória durante a
  subida.

O que não existe:

- **Vão no piso.** `src/gameplay/hole_set.gd` não faz vão: ele abre um buraco
  transparente num pilar ou numa parede da frente quando um boneco passa atrás. Hoje o
  piso é um retângulo inteiro, e andar, câmera, mapa de luz e decalques contam com
  isso. O esboço (e o aviso do chefe) diz que o vão "já existe": está errado.
- Um kit herdar de outro. Hoje um kit novo precisaria repetir todas as peças do
  `torre01`.
- Arquivo de jogo salvo. O jogo não grava nada em `user://`.
- Perigos de sala.

## Decision

### 1. Moldes são salas de `combat_rooms.json`, com 5 chaves opcionais a mais

| Chave | O que é | Padrão |
|---|---|---|
| `level` | nível do molde, de 1 a 6 | sem nível: fica fora do sorteio |
| `role` | `entrada` (primeira sala do nível, fixa), `sorteio` ou `guardiao` (fixa) | `sorteio` |
| `mirror` | se o molde pode sair espelhado | `true` |
| `gaps` | vãos no piso: lista de retângulos `[x, y, largura, fundo]` em U (item 7) | nenhum |
| `hazards` | perigos da sala: lista de `{"type", "at", ...}` (item 8) | nenhum |

- `waves` passa a ser opcional nos moldes de `sorteio`: sem ondas, o diretor de ondas
  compra os inimigos com o orçamento do nível (regra do Game Designer em
  `design/bonecos-e-niveis.md`, seção 5).
- Os moldes de `entrada` e `guardiao` têm as ondas escritas à mão.
- Nenhuma chave de hoje muda de nome ou de sentido.

### 2. Bloco `tower.levels` em `combat_rooms.json`; `tower.floors` fica

```json
"tower": {
  "seed_mode": "a",
  "levels": [
    {"level": 1, "kit": "pesos", "tint": "c8cfdc", "rooms": 4, "budget": 10},
    {"level": 6, "kit": "torre01", "tint": "dce6ff", "rooms": 2, "budget": 0}
  ],
  "floors": ["salao_andar_1", "salao_andar_2"],
  "ascent": {}, "restart": {}
}
```

- `rooms` é quantas salas o nível tem, contando a de entrada e a do guardião.
- Sem `levels` (ou com a lista vazia), o jogo usa `floors` como hoje. É o caminho dos
  testes e da subida fixa enquanto o nível 1 não existe.
- Os números de exemplo acima são de exemplo: quem dá é o Game Designer.

### 3. Sorteador da subida (`TowerPlan`, código nosso, cerca de 150 linhas)

- **Entrada:** a semente e `tower.levels`. **Saída:** uma lista de salas, cada uma um
  dicionário completo no formato de hoje.
- Para cada nível, monta: a sala de `entrada`, depois as de `sorteio` sem repetir
  (saco embaralhado), depois a do `guardiao`.
- Cada sala recebe `floor` (número do andar na subida), `kit` e `tint` do nível, e uma
  `seed` própria para o cenário.
- **Espelhar é trocar x por y** em todas as coordenadas do molde, e trocar
  `scenery.wall_gx` por `scenery.wall_gy`. Na projeção do jogo, trocar os eixos do
  chão espelha a sala na tela da esquerda para a direita, e as duas paredes do fundo
  continuam no fundo.
  - A troca fica numa função só, com a lista explícita dos campos: `size_u`,
    `hero_start`, `arrival_pad`, `elevator`, `pillars`, `spawn_points`, as
    `positions` das ondas, `gaps`, `hazards` (`at` e direções) e `scenery` (`props`,
    `chandeliers`, `medallion`, `runner`).
  - O espelho troca a forma, não a arte. O piso, o medalhão e os números do relógio
    não ficam invertidos.
  - A luz segue a regra de hoje: a parede da esquerda é sempre a mais escura.
- **O sorteador tem o seu próprio `RandomNumberGenerator`.** Ele nunca chama
  `randi()`, `randf()` nem `seed()` globais, que são do combate.
- A semente de cada parte (nível, sala, ondas) é uma conta de inteiros: por exemplo
  `semente × 1000003 + nível × 1009 + sala × 31 + etapa`. Não se usa `hash()`, que
  pode mudar entre versões da Godot.
- Mesma semente e mesmos dados dão a mesma subida.

### 4. `TowerRun` passa a subir por uma lista de dicionários

- `_floors` aceita nome de sala (como hoje) ou dicionário (vindo do `TowerPlan`).
- As 3 leituras de `GameData.room(str(_floors[i]))` passam por uma função
  `_floor_cfg(i)`.
- `_make_room` põe o dicionário em `room_override`.
- Em `start` e no recomeço (`_mount_restart`), o `TowerRun` pede a lista nova ao
  `TowerPlan` com a semente do modo escolhido (item 10).
- `TowerRun.plan_override` deixa um teste fixar a lista.

### 5. Kit e luz por nível

> **Primeiro passo montado em 30/11/2026 (Casa dos Pesos, sala 1, `casa_pesos_1`).** Entrou só a chave de sala `level` e a chave de kit `base`; o resto do ADR (sorteio, perigos, vãos, `tower.levels`) segue para depois. Três acertos de percurso: (1) o kit do nível 1 se chama **`n1`**, não `pesos`, porque as peças novas já nasceram como `env_n1_*` e o `RoomKit` acha a peça pelo nome do kit; (2) as 30 peças trocadas de cor têm o mesmo nome das do `torre01`, então o kit ganhou a chave **`art_dir`** (a subpasta `assets/art/environment/n1/`), e a busca é kit, depois base, cada uma olhando primeiro a pasta do kit e depois a geral; sem isso as cópias sobrescreveriam o salão; (3) a sala abre por `TowerRun.start_room(id)`, pelo argumento `--room=`, pelo dado `tower.start_room` e pelo comando de console `sala <id>`, sem mudar o jogo de sempre (`tower.floors` segue sendo o salão).

- **Kit:** cada nível tem um kit em `scenery_kits.json` com a chave nova `base`.
  - `GameData.scenery_kit` junta o kit `base` por baixo.
  - `RoomKit.texture` procura a peça no kit do nível e, se não achar, no kit `base`.
  - Assim, o kit `pesos` só traz o que é novo (piso de pedra bruta, parede com vigas,
    peso, guincho, monte de corda) e usa o resto do `torre01` com outra cor.
- **Luz:** a luz já mora no kit (`interior.light_map`, `interior.fog`,
  `interior.window_shaft`, `light_fx`), mais o `tint` da sala.
  - O kit do nível troca só as cores e forças de que precisa.
  - Um bloco `screen` dentro do kit, se houver, vale por cima do `screen` geral.
  - Nenhum arquivo novo de luz.
- **Carga entre níveis:** quando o andar seguinte é de outro kit, o `_request_next`
  também pede em segundo plano as texturas desse kit.
  - Sem isso, a primeira sala do nível carregaria dezenas de MB no meio da subida.
  - A troca de sala na subida já custa de 20 a 29 ms com tudo carregado.
- **Poço e fundo da subida:** o poço é herdado de uma sala para a outra. Na troca de
  nível, a cor dele passa de um nível para o outro durante a subida.
  - A arte é a mesma: a torre é a mesma.
  - É ali que a luz muda para a próxima parte do dia (esboço, seção 3).

### 6. Diretor de ondas (código nosso, cerca de 150 linhas)

Compra inimigos com o orçamento do nível e as regras de composição do Game Designer.
Escreve `waves` no formato de hoje: grupos com `enemy` e `count`, e a onda 1 com
`positions` de sentinela. Anda com a semente da sala (item 3), num gerador próprio.

### 7. Vão no piso (novo)

`gaps` são retângulos alinhados aos eixos do chão, em passos de 0,5 U, no máximo 4
por sala.

- **Corpo:** é um obstáculo retangular. Herói e inimigos param na borda, e o
  empurrão também para ali.
  - Ninguém cai na primeira versão. Cair é regra de design nova, do Game Designer.
  - Projétil passa por cima.
  - A IA contorna o vão como contorna um pilar.
- **Desenho:**
  - O shader do piso (`floor_lit`) corta o vão por uma máscara: um canal a mais do
    mapa de luz, que já é uma imagem por U da sala.
  - As duas faces internas do fundo do vão são tiras de parede desenhadas com o mesmo
    `Iso.wall_transform` das paredes do fundo.
  - Embaixo, um degradê escuro. Na sala fechada não se vê o poço.
- **Cenário:** decalques, tapete e objetos evitam o vão, pela mesma lista que já
  evita o elevador (`_avoid_rects`). Pilares, pontos de surgimento e perigos ficam
  fora dele (o teste confere).
- **Fenda do pêndulo (nível 5):** é um vão estreito. Onde o herói atravessa a fenda
  é desenho do Game Designer: uma passarela é um trecho sem vão.
- Custo estimado: de 150 a 250 linhas, entre `CombatWorld`, `RoomScenery`,
  `RoomLightMap` e a IA.

### 8. Perigos de sala: lógica em dados, desenho dividido

- **Lógica:** uma lista de registros no `CombatWorld`, como os projéteis do ADR-0004.
  - Cada registro tem `type`, `at`, direção, fase, tempo e estado.
  - A lista anda no relógio `cenario`. Na Hora Parada, todos param.
  - O acerto passa pelo mesmo caminho dos golpes (`take_hit`, empurrão) e fere herói
    e inimigos conforme o tipo.
  - Os números de cada tipo (dano, tempo, alcance, aviso) ficam em dados, num bloco
    `hazard_types` de `combat_rooms.json`, e são do Game Designer.
  - Isso torna os perigos testáveis sem janela no `combat_sim_check`.
- **Desenho: um nó por peça**, que só lê o registro. Ao contrário dos projéteis, são
  poucas peças (até 8), e a medida não mostrou ganho em desenhar tudo por um nó só:
  as mesmas chamadas de desenho e o mesmo tempo de quadro.
  - O que é chato no chão (sombra do peso, placa, marca do vapor, esteira, faixa do
    pêndulo, anel do sino) fica na camada de decalques.
  - O que é alto (peso com corrente, sino, haste e peso do pêndulo) fica na camada
    ordenada por Y, com os bonecos e os pilares.
  - Quando uma peça alta cobre o herói, ela abre buraco com o mesmo `HoleSet` dos
    pilares.
- **Vapor:** partículas da engine, que pausam na Hora Parada (ADR-0004, item 7).
- **Cor:** o aviso de perigo não lê `time_stop` (ADR-0004, item 9) e segue o vermelho
  de perigo do guia de arte. A peça em si (peso, sino, pêndulo) é cenário e perde a
  cor.
- **Os perigos não contam no teto de 48 decalques nem no de 72 peças de cenário.**
  Têm teto próprio (item 9).

### 9. Limites dos perigos (medidos; tabela em Performance Implications)

- **Um tipo de perigo por sala**, o do nível. A sala do guardião pode não ter.
- **Até:**
  - 6 pesos;
  - 8 placas de mola;
  - 6 respiros de vapor;
  - 4 esteiras.
- **Sino:** 1 sino por sala e até 2 anéis no ar ao mesmo tempo.
  - O anel vai até a diagonal da sala, que é o maior que ele precisa.
  - Ele é desenhado como uma linha (polígono fino), nunca como um disco cheio por
    cima da tela.
- **Pêndulo:** 1 por sala.
  - O peso do pêndulo tem no máximo 512×512 px, a mesma regra de quadro do guardião
    (`production/TIME.md`, "Quadros dos bonecos").
  - A haste é uma tira repetida de até 64 px de largura, não uma imagem inteira de
    1600 px.
- **Arte dos perigos:** conta na verba do kit do nível (até 64 MB). Um peso de
  pêndulo em 512 com mipmaps custa cerca de 1,3 MB sem perda e 0,35 MB em BPTC.

### 10. Semente: A ou B (decisão do usuário)

| | A. A torre dá corda de novo | B. O mesmo dia |
|---|---|---|
| Quando muda | a cada tentativa | só quando um guardião cai pela primeira vez |
| O que o jogo salvo precisa | **nada**. A semente nasce no começo da tentativa | **um arquivo salvo novo** (o primeiro do jogo): `{"versao", "semente_do_dia", "guardioes_vencidos": [...]}` em `user://`, gravado quando um guardião cai pela primeira vez |
| Código a mais | 0 | cerca de 60 linhas, mais a regra de arquivo salvo |
| Risco | nenhum novo | gravação pela metade (gravar num arquivo temporário e renomear) e dados do jogo que mudam entre versões. Se a versão dos moldes mudou, a semente é sorteada de novo |

- Nos dois modos a semente aparece no relatório do robô e no console, com o comando
  `semente N`, para repetir um erro.
- O "mesmo dia" de B repete salas, ordem, espelho, ondas e perigos. As escolhas finas
  do combate (ponto exato de surgimento, lado do desvio) continuam no gerador global
  e mudam de uma tentativa para a outra.
  - Para repetir também essas escolhas, o combate teria de passar a usar um gerador
    com semente. São umas 8 chamadas em `src/`.
- **Recomendação:** lançar com A. Deixar B como modo quando o jogo tiver arquivo salvo
  por outro motivo (progresso entre tentativas). É a mesma máquina: muda de onde vem
  a semente.

### 11. O salão de hoje vira o nível 6 sem quebrar o `combat_sim_check`

1. Os nomes `salao_andar_1` e `salao_andar_2` **não mudam**. Eles aparecem no teste
   (`SALAO_ID`), em 3 provas de `prototypes/perf_picos` e no padrão do
   `CombatRoom.room_id`.
2. As duas salas ganham `"level": 6`. A 1 ganha `"role": "entrada"` e a 2 fica de
   `sorteio`. A arena do Relojoeiro, quando existir, é a sala `guardiao` do nível.
   Nenhum código lê essas chaves hoje: os 136 testes não mudam.
3. `tower.floors` fica como está. `tower.levels` só entra nos dados quando o nível 1
   tiver moldes. Até lá, a subida é a de hoje.
4. O `floor` das salas do salão passa a ser escrito pelo `TowerPlan`. O que está nos
   dados vale só no caminho de `floors`, que é o dos testes de hoje.
5. Testes novos no `combat_sim_check`:
   - a mesma semente dá o mesmo plano, e sementes diferentes dão planos diferentes;
   - espelhar duas vezes devolve o molde igual;
   - em todo molde, normal e espelhado: o herói, a chegada, os pontos de surgimento,
     os pilares, os perigos e os vãos ficam dentro do piso, e nada fica dentro de
     pilar ou vão;
   - os testes que hoje percorrem `tower.floors` (validade das salas e ondas)
     passam a percorrer também todas as salas com `level`;
   - a subida com `plan_override` de 2 salas sorteadas chega ao andar 2.

## Consequences

- O formato de sala não muda. Molde novo é dado, sem código. O nível 1 pode nascer só
  com o kit `pesos`, 4 moldes e o tipo de perigo `contrapeso`.
- A subida inteira passa a ser uma lista conhecida antes de começar. Isso facilita
  pedir as cargas em segundo plano, e o HUD pode mostrar "andar 3 de 24".
- **Maior risco:** o vão no piso é o único sistema novo que mexe em andar, IA,
  desenho e cenário ao mesmo tempo, e o nível 3 (passarelas) e o 5 (fenda) dependem
  dele.
  - Fazer primeiro os níveis 1, 2 e 4, que não precisam de vão.
  - Fazer o vão antes do nível 3.
- **Segundo risco:** a troca de kit no meio da subida, se as texturas do nível
  seguinte não forem pedidas antes (item 5).
- O espelho dobra as salas sem arte nova. Se alguém acrescentar um campo de
  coordenada novo na sala e esquecer a lista do item 3, o teste do espelho duplo e o
  de "dentro do piso" pegam.
- O trabalho é do [2] Programador Líder:
  - `src/core/game_data.gd`, `src/core/room_kit.gd`, `src/gameplay/tower_run.gd`;
  - novo `src/gameplay/tower_plan.gd`, novo diretor de ondas e novo
    `src/gameplay/room_hazards.gd`;
  - `combat_world.gd` (vãos e perigos), `room_scenery.gd` e `room_light_map.gd`
    (vãos).

## Performance Implications

Medido em 30/11/2026 com `prototypes/perf_perigos/perigos.gd`: sala 1, 14 inimigos
vivos em volta do herói, perigos em quantidade máxima, todos na tela (pior caso),
desenhos provisórios do tamanho previsto, 1280×720, sem vsync, 600 quadros. Os
resultados estão em `production/qa/evidence/perigos-sala/resultados.txt`.

| Caso, com 14 vivos | Chamadas de desenho GL3 / ANGLE (média) | Quadro GL3, média (ms) | Lógica dos perigos (ms por quadro) |
|---|---|---|---|
| Sem perigo | 169 a 187 / 169 | 5,7 a 8,0 (4 rodadas) | 0 |
| 6 pesos (com corrente e sombra) | 205 / 187 | 6,2 | 0,06 a 0,10 |
| 8 placas de mola | 171 / 170 | 5,6 | 0,03 a 0,05 |
| 6 respiros de vapor (16 partículas cada) | 177 / 176 | 5,7 | 0,03 a 0,05 |
| 1 sino com anel | 191 / 191 | 6,3 | 0,03 a 0,04 |
| 3 sinos com anel ao mesmo tempo | 179 / 197 | 7,6 | 0,05 |
| 4 esteiras | 174 / 173 | 7,0 | 0,03 a 0,04 |
| 1 pêndulo (peso de 512 px e haste) | 173 / 190 | 6,2 | 0,05 |
| 2 pêndulos | 176 / 175 | 5,7 | 0,05 |
| Todos ao mesmo tempo, um nó por peça | 206 a 224 / 206 | 6,4 a 10,0 (média de 4 rodadas: 8,5) | 0,11 a 0,17 |
| Todos ao mesmo tempo, chão num nó só | 206 a 224 / 206 | 7,1 a 9,9 (média de 4 rodadas: 8,6) | 0,12 a 0,16 |

- **Chamadas de desenho:** cada tipo soma no máximo umas 20, e todos juntos somam de
  20 a 55. O pior visto foi 227, longe do teto de 400.
- **Tempo de quadro:** um tipo sozinho fica dentro do ruído da medida. Todos juntos
  somam cerca de 1 a 1,5 ms no GL3. Por isso a regra de um tipo por sala.
- **Lógica:** fica abaixo de 0,2 ms mesmo com todos os tipos, conferindo o acerto
  contra o herói e os 14 inimigos a cada quadro.
- **Ruído:** a placa de vídeo e o processador estavam ocupados por outros programas.
  O mesmo caso variou até 3 ms de uma rodada para a outra, e no ANGLE a sala sem
  perigo deu 12,1 ms, mais que a sala com todos. Por isso a tabela não traz o tempo
  do ANGLE.
- Vale a comparação de chamadas de desenho, que não depende da carga da máquina.
- Falta medir com a máquina livre, para conferir a meta de 6 ms (`production/TIME.md`).

## Alternatives Considered

| Alternativa | Por que não |
|---|---|
| Gaea 2.0 (MIT) | Gera grade de quadradinhos para `TileMapLayer`/`GridMap` por um grafo de nós. As nossas salas são pintadas à mão e montadas por peças. Além disso, cada nó dele chama `seed()` global (`node_resource.gd`, linha 799), que é o gerador do nosso combate. Fica só a ideia de uma semente mais um "sal" por etapa |
| godot-constraint-solving, WFC (MIT) | Monta mapa de quadradinhos por regra de vizinhança (`TileMap`, `GridMap`). Não serve para arena feita à mão. O cenário já é espalhado por semente (`RoomScenery`) |
| SmartShape2D (MIT) | Desenha bordas texturizadas ao longo de um polígono livre na tela. A sala é fechada e os vãos são retângulos no chão: as faces do vão usam o mesmo `Iso.wall_transform` das paredes. Só valeria com passarela curva |
| Edgar.Godot (MIT) | Monta mapas de salas ligadas por portas (grafo). Exige a Godot com .NET ou uma extensão nativa, e está em desenvolvimento. A nossa torre é uma fila, não um grafo |
| SimpleDungeons (CC0), FloorArchitect (MIT) | Masmorras em 3D, ou planta em grade estilo Isaac. Outro problema |
| Moldes como cenas `.tscn` | O jogo já monta a sala de dados, os testes usam dados, e espelhar um dicionário é uma função só |
| Sala toda gerada (forma também) | O esboço e o guia de arte pedem formas pensadas à mão. Gerar a forma pediria regras de leitura e de câmera que não temos |
| Perigo como nó com `_process` | Andaria fora do relógio `cenario` e da pausa no acerto, e não seria testável quadro a quadro |

## Validation

- Compilação dos três addons olhados na 4.7.2, num projeto de teste separado:
  - Gaea: 136 scripts, 0 erros;
  - WFC: 36 scripts, 0 erros;
  - SmartShape2D: 50 scripts, 0 erros.

  Nenhum entra no jogo.
- Medida dos perigos: acima.
- Depois de implementado: os testes do item 11.5, mais a medida de novo com a arte de
  verdade e com o perigo lendo o relógio `cenario`.
