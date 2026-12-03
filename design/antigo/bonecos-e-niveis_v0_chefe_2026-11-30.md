# Bonecos, escola de inimigos e níveis (esboço v0)

**Situação: esboço do chefe, de 30/11/2026, a pedido do usuário. Nada aqui está programado nem medido.** Os números são pontos de partida para o [2] Game Designer ajustar com o robô. Base: `design/combate-e-cartas.md` (herói, 4 inimigos e o Vigia já escritos) e `design/narrativa.md`.

## 0. O que o usuário pediu (30/11/2026)

- 5 a 6 níveis; cada nível dura de 5 a 10 minutos.
- Muitos inimigos na tela.
- O poder especial do herói é **parar o tempo**: ele bate nos inimigos parados e nada acontece; quando aperta o botão de novo, um clarão de luz passa por todos os que ele atacou e eles tomam o dano.
- Sistema de dano justo.
- Todos os bonecos escritos.
- Nunca código do zero: se já existe escrito em algum lugar (código aberto), pegar e fazer do nosso jeito.

## 1. Pesquisa: o que já existe e o que aproveitamos

Regra de licença: **ideia e regra de jogo não têm dono; código tem.** Código só entra se a licença for MIT ou CC0, com o aviso em `production/CREDITOS.md`. Nada com licença GPL entra no jogo.

### 1.1 O que já é nosso (não se refaz)

| Peça | Onde | Serve para |
|---|---|---|
| Relógio da simulação (`world.step`) e pausa no acerto que congela só o combate | `src/gameplay/combat_world.gd` | Parar o tempo sem parar o jogo inteiro |
| Fator de tempo por inimigo (`time_factor`) | `src/ai/enemy.gd` | Congelar inimigo por inimigo; exceções que continuam andando |
| Golpe agendado (`world.schedule_strike`) | `combat_world.gd` | Guardar o dano e soltar depois |
| Estado "Parado" e combo "Tempo Guardado" (já escritos) | `combate-e-cartas.md`, seções 3 e 4 | A regra de "anúncio pausa, não cancela" já existe |
| Fichas de ataque (poucos inimigos atacam ao mesmo tempo) | `src/ai/attack_tokens.gd` | Muitos inimigos na tela sem virar injusto |
| Orçamento de vida por sala e inimigos em arquivo de dados | `assets/data/combat_enemies.json`, `combat_rooms.json` | Inimigo novo é uma linha de dados mais um comportamento |
| Console de testes (criar inimigo, pular andar) | `addons/limbo_console` | Testar cada boneco sem jogar o nível |

### 1.2 Código aberto para adaptar

| Projeto | Licença | O que aproveitamos | Situação |
|---|---|---|---|
| [godot-timeflow](https://github.com/zekostudio/godot-timeflow) (zekostudio) | MIT, GDScript, Godot 4.2+ | A ideia de **relógios com nome** (mundo, jogador, inimigo, ambiente), cada um com a sua velocidade. Levar para dentro do nosso relógio da simulação: `mundo`, `heroi`, `inimigos`, `projeteis` | **A conferir pelo Diretor Técnico.** O addon conta o tempo no `_process` da engine; o nosso combate anda no `world.step`. Provável: copiar a ideia, não instalar |
| [Beehave](https://github.com/bitbrain/beehave) | MIT | Árvore de comportamento para os 6 guardiões e para os inimigos de apoio (Engraxador, Dá-Corda) | Já aprovado para o Vigia |
| [godot-steering-ai-framework](https://github.com/GDQuest/godot-steering-ai-framework) (GDQuest) | MIT, GDScript | Comportamentos de movimento em grupo: separar (não empilhar), cercar, perseguir, fugir. É o que faz 14 inimigos andarem sem virar uma bola | **A conferir:** última atualização em 2024; ver se roda na 4.7.2. Se não, copiar só as fórmulas |
| [BulletUpHell](https://github.com/Dark-Peace/BulletUpHell) | MIT, GDScript | Padrões de tiro (leque, anel, espiral) para o Carrilhão e os guardiões | **A conferir:** os nossos projéteis andam no relógio da simulação; provável aproveitar os padrões, não o addon |
| Stylized 2D VFX Lite | MIT | Corte de luz para o clarão do fim da Hora Parada | Já aprovado para teste (FERRAMENTAS, seção 5) |

### 1.3 Regras de jogos conhecidos que adaptamos (só a ideia)

| Fonte | A ideia | Como vira nosso |
|---|---|---|
| Risk of Rain 2, o ["Diretor" com créditos](https://riskofrain2.wiki.gg/wiki/Directors) | Cada monstro tem um preço; o jogo ganha créditos e compra grupos | Cada inimigo tem **custo**; cada sala tem **orçamento**. É o nosso orçamento de vida com outro nome (seção 5) |
| Left 4 Dead, o ["Diretor de IA"](https://cdn.fastly.steamstatic.com/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf) | Ritmo em três tempos: subir, pico, descansar | Cada sala e cada nível seguem subir, pico e descanso (seção 5) |
| Doom Eternal, inimigos como ["peças de xadrez"](https://www.gamedeveloper.com/design/q-a-evolving-the-combat-design-of-id-software-s-i-doom-eternal-i-) em três pesos (miúdo, pesado, superpesado) | Cada inimigo tem um papel que obriga o jogador a se mexer de um jeito | A escola de inimigos da seção 3: pesos e papéis |
| Jogos de luta, ["damage scaling"](https://www.dustloop.com/w/BBCPE/Damage) | Cada golpe seguido no mesmo alvo vale menos, com um piso | O dano guardado na Hora Parada diminui no mesmo alvo, com piso de 40% (seção 2) |
| Dishonored, ["Bend Time"](https://dishonored.fandom.com/wiki/Bend_Time) | O herói anda livre com o mundo parado, por poucos segundos | Duração curta e medidor |
| Transistor (modo "Turn()") e JoJo ("The World") | Planejar golpes com o tempo parado e ver tudo acontecer de uma vez | É o coração do pedido do usuário. **Citado de memória, não conferido na pesquisa** |

Conferência dos links em 30/11/2026: os do GitHub, o PDF da Valve, o da Game Developer e o da Dustloop abriram. As duas wikis (Risk of Rain 2 e Dishonored) recusam robô; o endereço não foi aberto na conferência.

## 2. O poder do herói: a Hora Parada (nome provisório)

### 2.1 Como funciona

1. **Apertar o botão** (tecla Q ou gatilho do controle; botão novo): o tempo para. Inimigos, projéteis, armadilhas e avisos congelam. O aviso de golpe **pausa, não cancela** (regra do "Parado" que já existe). A tela perde cor, o som abafa, o tique-taque da torre para.
2. **O herói anda, esquiva e bate normalmente.** Cada golpe num inimigo parado **não causa dano nem empurra**: deixa uma **Marca** (um corte de luz ciano que fica pendurado no boneco) e o inimigo ganha um risquinho no contador de marcas.
3. **Apertar de novo** (ou acabar o tempo): o **Estalo**. Um raio de luz sai do herói e passa por todos os inimigos marcados, na ordem em que foram marcados (0,05 s por inimigo, no máximo 0,6 s no total). Cada um toma de uma vez todo o dano guardado, com o empurrão somado.
4. O tempo volta.

### 2.2 Números de partida

| Botão de ajuste | Valor | Por quê |
|---|---|---|
| Duração máxima | 3,0 s | Dá para 2 combos e meio (8 golpes) |
| Medidor "Corda" | 0 a 100; a Hora Parada só liga com 100 | Não vira botão de apertar sempre |
| Ganho de Corda | +4 por golpe do ataque que acerta alguém; +2 por inimigo morto; +8 por esquiva no tempo certo (golpe atravessa o herói invencível) | Cerca de **uma Hora Parada por sala**; quem joga bem ganha mais |
| Corda durante a Hora Parada | não enche | Não se emenda uma na outra |
| Começo da tentativa | Corda cheia | A primeira sala ensina o poder |
| Depois do Estalo | 1,5 s sem poder ligar de novo; Corda em 0 | — |

### 2.3 Dano justo

Para o jogador não quebrar o jogo:

1. **O dano guardado é o mesmo que o golpe daria.** Cartas valem igual. O ganho da Hora Parada é bater sem levar troco e pegar muitos de uma vez, não um multiplicador grátis.
2. **Dano que diminui no mesmo alvo** (regra dos jogos de luta): dentro de uma Hora Parada, os golpes 1 a 3 no mesmo inimigo valem 100%; o 4º, 85%; o 5º, 70%; o 6º, 55%; do 7º em diante, 40% (piso). Oito golpes num alvo só rendem cerca de 155 em vez de 205.
3. **Bônus de corrente:** +5% no dano do Estalo para cada inimigo marcado além do primeiro, até +30% (7 inimigos ou mais). Premia espalhar as marcas, que é o que fica bonito.
4. **Teto por alvo, por Hora Parada:** inimigo comum, sem teto; elite, no máximo 35% da vida dele; guardião, no máximo 12% da vida dele.
5. **Escudo e couraça continuam valendo:** marca na frente do escudo não pega. A Hora Parada serve para dar a volta.

Para o jogo não ser injusto com o jogador:

6. **Na volta do tempo**, todo aviso com menos de 0,5 s restante volta para 0,5 s, e nenhum inimigo começa aviso novo por 0,3 s.
7. Projétil parado no ar volta piscando por 0,2 s antes de andar.
8. Nada fere o herói com o tempo parado, a não ser as exceções da seção 3, que são anunciadas.
9. Todas as regras de perigo que já existem continuam: área vermelha igual à área real, direção travada no fim do aviso, fichas de ataque.

### 2.4 O que muda no que já estava escrito

- **A Badalada (clique direito) fica.** A Hora Parada é um quarto botão, com medidor próprio. Recomendação do chefe: assim as 12 cartas já escritas continuam valendo (5 delas mexem na Badalada).
- O naipe **Pausa** e o combo **Tempo Guardado** precisam de revisão pelo Game Designer para conversar com as Marcas (sugestão: Tempo Guardado passa a dar +25% no dano das Marcas).
- **Gancho da história que já existe:** "o vidro do Vigia trinca cada vez que o herói dobra o tempo diante dele". Cada Hora Parada na luta trinca o vidro.

## 3. A escola de inimigos

Todos são **autômatos de corda do Relojoeiro**: latão, ferro escuro, engrenagem à mostra, chave de corda. A cor do perigo é vermelha; a do tempo, ciano.

### 3.1 Pesos

| Peso | Vida | Quantos vivos | Reage ao golpe | Custo |
|---|---|---|---|---|
| **Miúdo** | cai com 1 ou 2 golpes | bandos de 4 a 8 | voa longe | 1 a 2 |
| **Comum** | cai com 1 combo | 3 a 6 | treme; o golpe 3 cancela o aviso | 3 a 8 |
| **Pesado** | 2 a 4 combos | 1 ou 2 | não é cancelado nem empurrado | 10 a 18 |
| **Elite** | um comum ou pesado com vida × 2,5 e uma marca dourada | 1 por sala de elite | não treme | custo × 3 |
| **Guardião** | luta própria, 3 fases | 1 | — | — |

### 3.2 Papéis (o que cada um obriga o jogador a fazer)

| Papel | Obriga a | Bonecos |
|---|---|---|
| Enxame | usar golpe em área; é o alvo perfeito da Hora Parada | Tique, Traça |
| Perto | esquivar de arco curto | Corda-Curta |
| Longe | fechar a distância | Atirador de Ponteiros, Lançador de Molas |
| Investida | sair da linha; usar a parede | Pêndulo, Afiador |
| Bomba | matar antes ou sair do círculo | Cuco-Bomba, Mola |
| Escudo | dar a volta | Escudeiro, Couraça |
| Apoio | escolher o alvo certo primeiro | Engraxador, Dá-Corda |
| Zona | esquivar no tempo certo | Sineiro, Bate-Estaca, Carrilhão |
| Contra o tempo | pensar antes de parar o tempo | Ampulheta, Contratempo |

### 3.3 Fichas: todos os inimigos

Distâncias em U, tempos em segundos, como em `combate-e-cartas.md`. "Nível" é o primeiro nível em que aparece. Vida e dano são do nível de estreia; a seção 5 diz como crescem.

**Miúdos**

| # | Boneco | Nível | Vida | Vel. | Golpe (dano · aviso) | Brecha | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|---|---|
| 1 | **Tique** (enxame) | 1 | 20 | 4,0 | Mordida em arco de 80°, alcance 1,0 · 4 · 0,45 s | 0,8 s | Para. É o alvo que mais rende | Besouro de latão do tamanho de um prato, chave de corda nas costas, 6 patinhas de arame |
| 2 | **Mola** (bomba que pula) | 2 | 35 | 3,0 | Salta até onde o herói está: círculo de raio 1,2 · 8 · 0,7 s (sombra no chão) | 1,0 s agachada | Para no ar, no meio do salto | Caixinha com uma mola no lugar das pernas e dois olhos de parafuso |
| 3 | **Traça de Latão** (enxame voador) | 3 | 25 | 4,5 | Rasante em linha de 4 × 0,8 · 6 · 0,6 s. Passa por cima de pilares | 1,2 s pousada | Para no ar; dá para bater | Mariposa de folha de latão, asas de mostrador rachado |

**Comuns**

| # | Boneco | Nível | Vida | Vel. | Golpe (dano · aviso) | Brecha | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|---|---|
| 4 | **Corda-Curta** (perto) — já existe | 1 | 75 | 3,0 | Patada em arco de 100°, alcance 1,9 · 7 · 0,6 s | 0,9 s | Para | Barril de cobre com garra enorme e chave de corda |
| 5 | **Atirador de Ponteiros** (longe) — já existe | 1 | 50 | 2,2 | Projétil a 10 U/s · 8 · 0,8 s. Fica a 6–8 U | 3,0 s entre tiros | Para; o ponteiro para no ar | Autômato esguio com besta de ponteiros |
| 6 | **Cuco-Bomba** (bomba) — já escrito | 2 | 30 | 4,2 | Incha e explode, raio 2,2 · 25 · 0,9 s. Fere inimigos | Morto antes, não explode | **Marcado, explode no Estalo** e fere quem está perto, inclusive outros inimigos | Passarinho de cuco redondo, pavio de corda, portinha no peito |
| 7 | **Escudeiro de Mostrador** (escudo) | 2 | 110 | 2,4 | Pancada de escudo em arco de 120°, alcance 1,8 · 12 · 0,7 s. Escudo tapa 140° à frente: golpe ali não fere. A Badalada abre a guarda por 1,5 s | 1,0 s | Para. **Marca na frente não pega**; nas costas, sim | Corda-Curta mais alto, com um mostrador de relógio como escudo |
| 8 | **Lançador de Molas** (longe, zona) | 3 | 60 | 2,0 | Arremessa mola em arco: círculo de raio 1,6 · 12 · 1,0 s. A mola fica 4 s no chão e empurra 2 U quem pisa | 3,5 s entre arremessos | Para; a mola para no ar | Esguio corcunda com um cesto de molas nas costas |
| 9 | **Engraxador** (apoio) | 3 | 60 | 3,2 | Não ataca. Lança óleo num aliado a até 7 U: ele fica 25% mais rápido por 4 s (fio de óleo visível, 0,8 s de aviso) | 5 s entre óleos; foge do herói | Para. Aliado com óleo perde o efeito no Estalo | Baixinho com almotolia gigante no lugar da cabeça |
| 10 | **Afiador** (investida, flanco) | 3 | 65 | 5,0 | Contorna e corta em linha de 5 × 1,0 · 14 · 0,5 s | 1,2 s cravado no chão | Para | Magro, dois ponteiros-lâmina, roda de amolar no peito |
| 11 | **Sineiro** (zona) | 4 | 90 | 1,8 | Badala: anel de 0,8 de largura que cresce a 6 U/s até 8 U · 10 · 1,0 s. O anel passa em menos tempo que a esquiva protege | 2,0 s | Para; **o anel para no ar** e dá para atravessar andando | Corpo fino com um sino no lugar da cabeça, badalo de pêndulo |
| 12 | **Ampulheta** (contra o tempo) | 4 | 80 | 2,4 | Bola de areia lenta (5 U/s, raio 0,4) · 10 · 0,8 s; onde cai, deixa areia que dá Lento 30% ao herói por 1,5 s | 3,0 s | **Não para de todo: anda a 35%**, mas não ataca. Recebe Marcas normalmente | Ampulheta de vidro com pernas de aranha; a areia é ciano |
| 13 | **Dá-Corda** (apoio, invocador) | 4 | 100 | 2,6 | Canaliza 2,5 s para dar corda num aliado caído (volta com 50% da vida); qualquer golpe interrompe. Sem aliado caído: solta 2 Tiques a cada 8 s (até 4 vivos dele) | Parado enquanto canaliza | Para; a canalização pausa | Barril com uma chave de corda enorme na mão, como uma lança |

**Pesados**

| # | Boneco | Nível | Vida | Vel. | Golpe (dano · aviso) | Brecha | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|---|---|
| 14 | **Pêndulo** (investida) — já escrito | 1 (sala 3 em diante) | 150 | 2,0 | Investida reta de 9 × 1,4 a 14 U/s · 22 · 1,0 s | Tonto 1,5 s se bate na parede | Para, mesmo no meio da investida | Bruto compacto com um peso de pêndulo no lugar da cabeça |
| 15 | **Bate-Estaca** (zona) | 3 | 260 | 1,6 | Pancada no chão: círculo de raio 3,0 · 20 · 1,1 s; 0,5 s depois, anel de 3 a 5 U · 12 | 1,4 s | Para | Pistão a vapor sobre duas pernas curtas, braços de marreta |
| 16 | **Carrilhão** (artilharia) | 4 | 220 | 1,0 | Leque de 3 tiros (3 linhas no aviso) · 8 cada · 0,9 s | 4,0 s entre leques | Para; os tiros param no ar | Torre de sinos que anda devagar sobre rodas dentadas |
| 17 | **Couraça de Ferro** (escudo pesado) | 5 | 300 | 2,2 | Varredura de 150°, alcance 2,6 · 18 · 0,9 s. Pela frente toma só 50% do dano | 1,3 s | Para. **Marca nas costas vale 100%; na frente, 50%** | Cavaleiro de armadura com visor de mostrador e alabarda de ponteiro |
| 18 | **Contratempo** (contra o tempo) | 5 | 240 | 2,4 | Dois martelos em sequência: arco de 120°, alcance 2,2 · 14 e 14 · 0,8 s e 0,4 s | 1,2 s | Para. **Cada Hora Parada usada a até 8 U deixa ele 15% mais rápido** (até 3 vezes; perde uma a cada 6 s). Avisa com faíscas ciano | Autômato de dois braços-martelo e um metrônomo no peito, que acelera |

**Marcas douradas de elite** (um comum ou pesado com vida × 2,5 e uma destas):

| Marca | Efeito |
|---|---|
| Corda Dupla | Não treme nem é empurrado |
| Blindado | Ganha o escudo frontal de 140° |
| Apressado | 25% mais rápido em tudo |
| Ancorado | **Acorda no meio da Hora Parada** (depois de 40% da duração) e anda; só volta a atacar depois do Estalo |

### 3.4 Guardiões (um por nível)

Regras para todos: 3 fases por vida, aviso mínimo de 0,7 s, não são empurrados nem cancelados, teto de 12% da vida por Hora Parada.

| Nível | Guardião | Vida | Golpes | Fases | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|
| 1 | **O Vigia da Quarta Hora** — já escrito (`combate-e-cartas.md`, seção 7) | 3000 | Varredura, Pêndulo, Badalada, Estocada de Ponteiros | 3; na 3ª, o Ponteiro do Chão gira | Para. O vidro trinca a cada uso | Autômato de ombros largos, cabeça de mostrador, braço de pêndulo |
| 2 | **O Ferreiro das Molas** | 3800 | **Marretada:** círculo de raio 3,5 · 22 · 1,1 s. **Chuva de Molas:** 6 círculos de raio 1,4 · 12 · 1,0 s. **Bigorna:** linha de 12 × 2 · 20 · 1,0 s | 2ª: solta 3 Molas a cada 12 s. 3ª: o chão em volta dele fica quente (anel de 4 U, 8 de dano por segundo) entre os golpes | Para; o chão quente apaga durante a parada | Gigante de avental de ferro, um braço é marreta, o outro é mola enrolada; forja acesa na barriga |
| 3 | **A Sineira-Mor** | 4700 | **Badalada Tripla:** 3 anéis seguidos, 0,7 s entre eles · 12 cada · 1,2 s. **Sino que Cai:** 4 círculos de raio 2,0 · 18 · 1,1 s, e o sino fica como obstáculo por 8 s. **Corda:** puxa o herói 4 U na direção dela · 0 · 0,9 s | 2ª: os anéis vêm de dois sinos. 3ª: os anéis têm uma falha (um vão de 60°) e passam mais rápido | Para; **os anéis parados viram paredes de luz** que dá para atravessar | Figura alta de saia de sino, braços de corda, coroa de sininhos |
| 4 | **Os Gêmeos do Escapamento** (Tic e Tac) | 2900 cada | Um só se mexe quando o outro para (como a âncora do relógio). **Tic:** estocada em linha de 8 × 1,2 · 18 · 0,8 s. **Tac:** arco de 180°, alcance 3,5 · 20 · 1,0 s. Trocam a cada golpe | 2ª: trocam mais rápido. 3ª: quando um cai, o outro age sem pausa e 20% mais rápido | Param os dois. O teto de 12% vale para **cada um** | Dois autômatos esguios espelhados, presos por uma haste de âncora no alto |
| 5 | **O Mestre do Pêndulo** | 7000 | A sala tem um pêndulo gigante que cruza o chão a cada 6 s (faixa de 3 U · 20 · sombra o tempo todo). **Corte Montado:** linha de 14 × 2 · 22 · 1,0 s. **Peso Solto:** círculo de raio 3,0 · 24 · 1,2 s. **Corrente:** arco de 200°, alcance 5 · 16 · 0,9 s | 2ª: o pêndulo cruza a cada 4 s. 3ª: dois pêndulos em cruz | Para tudo, **inclusive o pêndulo gigante**: é a hora de atravessar a sala | Cavaleiro magro montado no peso do pêndulo, lança de ponteiro |
| 6 | **O Relojoeiro** | 9000 | Usa os quatro naipes do herói. **Pressa:** 3 cortes seguidos em arco · 12 cada · 0,7 s. **Ferrugem:** poças que ficam · 6 por segundo. **Eco:** repete o último golpe dele 1,0 s depois. **A Hora Dele:** ele para o tempo, espalha áreas vermelhas em volta do herói e, quando o tempo volta, elas batem · 20 cada · sempre com 0,7 s ou mais para sair | 1ª: Pressa e Ferrugem. 2ª: entra o Eco. 3ª: entra A Hora Dele | **Na 3ª fase a Hora Parada do herói dura só 40%** (ele "prendeu o dia"). Nas outras, vale inteira | Velho alto e curvo, casaco comprido cheio de relógios, uma lupa no olho, mãos de ferramenta |

## 4. O herói

| Item | Valor (já em `combate-e-cartas.md`, seção 1) |
|---|---|
| Vida | 100; +25 em cada subida de elevador |
| Ataque | Combo de 3 golpes: 20, 20 e 35 de dano em 1,15 s |
| Badalada (clique direito) | Círculo de raio 2,4: 40 de dano, recarga 4 s |
| Esquiva | 3,2 U, invencível por 0,18 s, recarga 0,55 s |
| **Hora Parada (novo)** | Seção 2 deste documento |
| Desenho | Cabelo branco, casaco claro, cinto de latão com engrenagem, lança de ponteiro com ponta ciano (já desenhado) |

## 5. Os 6 níveis

### 5.1 Formato de cada nível (alvo: 7 a 9 minutos)

Andar A (3 salas) → subida de elevador → Andar B (3 salas; a última é de elite) → subida → guardião.

- 6 salas de 45 a 60 s, 2 subidas de 5 s e uma luta de guardião de 70 a 120 s.
- 6 escolhas de carta por nível (uma por sala); 36 na tentativa inteira.
- **Ritmo** (subir, pico, descanso): sala 1 apresenta o inimigo novo sozinho; sala 2 mistura; sala 3 é o pico; a subida é o descanso. Repete no andar B, com o elite como pico.
- Dentro da sala: onda 1 de sentinela, onda 2 é o pico, onda 3 mistura. A escolha de carta é o descanso.
- **Tentativa inteira: 6 níveis, 42 a 54 minutos.** O conceito falava em 20 a 30 minutos: é uma mudança, a confirmar com o usuário.

### 5.2 Muitos inimigos sem virar injusto

- Vivos ao mesmo tempo: sobe de 8 para **14**, sendo no máximo 6 que não são miúdos e no máximo 2 pesados. **A conferir pelo Diretor Técnico** (teto de desenho e de tempo de quadro com 14 e com 20).
- Os miúdos têm ficha de ataque própria: no máximo 2 mordendo ao mesmo tempo.
- Ondas por sala: 3 nos níveis 1 e 2; 4 do nível 3 em diante.

### 5.3 Custo e orçamento

Custo de cada inimigo: Tique 1 · Mola 2 · Traça 2 · Cuco-Bomba 3 · Corda-Curta 4 · Atirador 4 · Lançador 5 · Engraxador 5 · Afiador 6 · Ampulheta 6 · Escudeiro 7 · Sineiro 7 · Dá-Corda 8 · Pêndulo 10 · Carrilhão 14 · Bate-Estaca 16 · Contratempo 16 · Couraça 18.

A sala 1 de hoje (12 Corda-Curta e 4 Atiradores) custa 64. É a régua.

| Nível | Hora | Lugar | Orçamento por sala | Vida dos inimigos | Dano dos inimigos | Inimigos | Novos | Guardião |
|---|---|---|---|---|---|---|---|---|
| 1 | IV | Salão das Engrenagens (já pintado) | 55–65 | × 1,0 | × 1,0 | Tique, Corda-Curta, Atirador, Pêndulo | 4 | O Vigia |
| 2 | VI | Casa das Molas (forja, luz laranja, vapor) | 75–90 | × 1,25 | × 1,1 | Tique, Corda-Curta, Mola, Cuco-Bomba, Escudeiro, Pêndulo | 3 | O Ferreiro das Molas |
| 3 | VIII | O Carrilhão (sinos, cordas, arcos abertos, vento) | 95–110 | × 1,55 | × 1,2 | Traça, Atirador, Afiador, Lançador, Engraxador, Bate-Estaca | 5 | A Sineira-Mor |
| 4 | X | Oficina dos Autômatos (bonecos pela metade nas bancadas) | 115–130 | × 1,9 | × 1,3 | Mola, Escudeiro, Sineiro, Ampulheta, Dá-Corda, Carrilhão | 4 | Os Gêmeos do Escapamento |
| 5 | XI | Poço do Pêndulo Maior | 135–150 | × 2,3 | × 1,4 | Traça, Afiador, Cuco-Bomba, Engraxador, Ampulheta, Couraça, Contratempo | 2 | O Mestre do Pêndulo |
| 6 | XII | O Mostrador Maior (topo, céu aberto) | 150–170 | × 2,8 | × 1,5 | Todos, com marcas douradas mais frequentes; nenhum novo | 0 | O Relojoeiro |

A vida dos inimigos cresce porque o herói cresce com as cartas. O dano cresce pouco porque a vida do herói quase não muda. As horas dos níveis 2 a 6 são sugestão; quem fecha é o [2] Diretor de Narrativa.

## 6. Como desenhar 25 bonecos sem travar

O Ilustrador hoje é o gargalo. Proposta:

1. **5 famílias de corpo.** Cada família reaproveita o mesmo esqueleto e parte das peças.
   - Barril de corda: Corda-Curta, Escudeiro, Dá-Corda, Cuco-Bomba.
   - Esguio de ponteiros: Atirador, Afiador, Lançador de Molas.
   - Inseto de latão: Tique, Traça, Mola.
   - Bruto: Pêndulo, Bate-Estaca, Couraça, Contratempo.
   - Torre: Sineiro, Carrilhão, Ampulheta, Engraxador.
2. **Elite é cor, não desenho novo:** friso dourado feito pelo shader.
3. **Um desenho de referência por boneco** (o Ilustrador faz, sem custo) → **modelo 3D no Tripo Studio** (cerca de 25 créditos cada) → **Blender sem janela** tira as imagens em todas as direções. **Ainda não provado:** depende do teste do Corda-Curta. Se o teste falhar, os comuns continuam em desenho quadro a quadro e só os guardiões vão para esqueleto 2D.
4. Ordem de produção: os 3 inimigos novos do nível 1 e 2 primeiro (Tique, Mola, Escudeiro); guardiões por último.

## 7. Em aberto

- Nada foi medido. O robô precisa jogar com 14 vivos e com a Hora Parada antes de qualquer número valer.
- Hora Parada em botão próprio com a Badalada mantida: recomendação do chefe, o usuário pode mandar trocar.
- Tentativa de 42 a 54 minutos, contra os 20 a 30 do conceito.
- Revisão das cartas do naipe Pausa e do combo Tempo Guardado.
- Nomes: todos provisórios.
- Licença e versão dos três projetos marcados "a conferir" na seção 1.2.
