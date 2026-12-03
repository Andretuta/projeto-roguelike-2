# Bonecos, escola de inimigos e níveis (esboço v0)

**Situação: esboço do chefe, de 30/11/2026, a pedido do usuário, revisado pelo [2] Game Designer no mesmo dia. Nada aqui está programado nem medido.** A versão do chefe, sem as correções, está em `design/antigo/bonecos-e-niveis_v0_chefe_2026-11-30.md`. Marcas de revisão: **[GD]** é uma correção ou decisão do Game Designer; **[OPÇÃO]** é gosto, para o usuário decidir (o padrão escolhido vale até lá). Os números são pontos de partida para ajustar com o robô. Base: `design/combate-e-cartas.md` (herói, 4 inimigos e o Vigia já escritos) e `design/narrativa.md`.

**[GD] Mudança de 30/11/2026, decisão do usuário: a torre tem 3 níveis (Casa dos Pesos, Casa das Molas, Salão da Meia-Noite).** Vale a **seção 8**. O que é dos 6 níveis (seção 5, guardiões 3 a 5, 8 inimigos) fica guardado como **[FUTURO]**, sem apagar. Versão de antes: `design/antigo/bonecos-e-niveis_antes-3-niveis_2026-11-30.md`.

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
| Duração máxima | 3,0 s | Dá para 2 combos e meio (8 golpes) **sem andar**; andando até os inimigos, 4 a 6 golpes **[GD]** |
| Medidor "Corda" | 0 a 100; a Hora Parada só liga com 100 | Não vira botão de apertar sempre |
| Ganho de Corda **[GD]** | **Por inimigo derrotado: custo × `corda_por_custo` do nível** (N1 1,3 · N2 1,0 · N3 0,8 · N4 0,65 · N5 0,55 · N6 0,5, que é 80 ÷ orçamento do nível). Inimigo que outro inimigo criou (Tique do Dá-Corda) não dá nada. **+6 por esquiva no tempo certo** (golpe atravessa o herói invencível), no máximo 4 por sala | Cerca de **uma Hora Parada por sala** em todos os níveis (80 por morte + até 24 de esquivas). A regra do chefe (+4 por golpe que acerta, +2 por morte) dava 1,7 a 2,3 Horas por sala no nível 1 e **5 a 12** nos níveis 4 a 6, porque os golpes necessários crescem com a vida dos inimigos (seção 2.5) |
| Corda durante a Hora Parada | não enche | Não se emenda uma na outra |
| Começo da tentativa | Corda cheia | A primeira sala ensina o poder |
| Depois do Estalo | 1,5 s sem poder ligar de novo; Corda em 0 | — |

### 2.3 Dano justo

Para o jogador não quebrar o jogo:

1. **O dano guardado é o mesmo que o golpe daria.** Cartas valem igual. O ganho da Hora Parada é bater sem levar troco e pegar muitos de uma vez, não um multiplicador grátis.
2. **Dano que diminui no mesmo alvo** (regra dos jogos de luta): dentro de uma Hora Parada, os golpes 1 a 3 no mesmo inimigo valem 100%; o 4º, 85%; o 5º, 70%; o 6º, 55%; do 7º em diante, 40% (piso). Oito golpes num alvo só rendem **141 em vez de 190** **[GD: o esboço dizia 155 e 205; a conta é 20+20+35+17+14+19+8+8 contra 20+20+35+20+20+35+20+20]**.
3. **Bônus de corrente:** +5% no dano do Estalo para cada inimigo marcado além do primeiro, até +30% (7 inimigos ou mais). Premia espalhar as marcas, que é o que fica bonito.
4. **Teto por alvo, por Hora Parada:** inimigo comum, sem teto; elite, no máximo 35% da vida dele; guardião, no máximo 12% da vida dele. **[GD]** Os tetos são rede de segurança: sem cartas, um alvo só toma no máximo 141 (4,7% do Vigia, contra 360 de teto); com Mão Ligeira N3 e Golpe em Eco N3 chega a cerca de 305, ainda abaixo. No elite, o teto só morde no nível 1 (Pêndulo elite: 131).
5. **Escudo e couraça continuam valendo:** marca na frente do escudo não pega. A Hora Parada serve para dar a volta.

Para o jogo não ser injusto com o jogador:

6. **Na volta do tempo**, todo aviso com menos de 0,5 s restante volta para 0,5 s, e nenhum inimigo começa aviso novo por 0,3 s.
7. Projétil parado no ar volta piscando por 0,2 s antes de andar.
8. Nada fere o herói com o tempo parado, a não ser as exceções da seção 3, que são anunciadas.
9. Todas as regras de perigo que já existem continuam: área vermelha igual à área real, direção travada no fim do aviso, fichas de ataque.
10. **[GD] Golpes em sequência.** Depois de uma esquiva a próxima só sai 0,77 s depois (0,22 do movimento + 0,55 de recarga). Por isso dois golpes **em áreas diferentes** têm de ficar a **0,8 s ou mais** um do outro, e o aviso mostra as duas áreas desde o começo. Dois golpes na **mesma área** (ida e volta) podem ser mais rápidos, porque esquivar para fora resolve os dois.
11. **[GD] "Mais rápido" nunca encurta o aviso.** Óleo do Engraxador, marca Apressado e a pressa do Contratempo aceleram andar e recuperação; o aviso de golpe continua com o tempo da ficha (mínimo 0,5 s; guardião 0,7 s).
12. **[GD] "Lento" no herói** (areia da Ampulheta, poças) reduz a velocidade de andar, **não** a esquiva (distância, duração e invencibilidade ficam iguais).
13. **[GD] Empurrão do Estalo:** a soma dos empurrões de um inimigo tem teto de 4 U (um combo empurra 2,1 U; sem teto, 8 golpes jogariam o inimigo a 5,5 U).
14. **[GD] O herói nunca perde o controle.** Nenhum golpe, estado ou chefe o prende, congela ou tira o movimento por mais de 0,2 s (a recuperação dele depois de um golpe vale; puxão e empurrão o deslocam, mas ele pode esquivar durante). A Hora Dele do Relojoeiro muda o que o herói **pode fazer** (anda a 60%, não ataca), não **se** ele pode se mexer. Pergunta do Diretor de Arte, respondida: o herói anda.

### 2.4 O que muda no que já estava escrito

- **A Badalada (clique direito) fica.** A Hora Parada é um quarto botão (Q), com medidor próprio. **[GD] Concordo, por três motivos:** (1) 4 das 12 cartas (o chefe escreveu 5; a conta é Badalada Dupla, Badalada Muda, Corda Cheia e Badalada Oxidante) ficariam sem vaga; (2) a Badalada é a ferramenta de empurrar e cancelar aviso, sempre à mão, e a Hora Parada é a de ocasião, com Corda: uma não faz o papel da outra; (3) a Badalada tem recarga de 4 s e Corda leva uma sala, então não disputam o mesmo momento. Substituir só faria sentido se o usuário quiser o herói com 3 botões de poder a menos.
- **[GD] O que muda nas 12 cartas: nada no texto, uma regra a mais.** Tudo o que o herói **causa de dano** durante a parada (golpe, Badalada, eco da esquiva) deixa Marca. O que **depende de o tempo andar** espera o Estalo e depois corre normal: pilhas de Ferrugem (Lâmina Corroída, Badalada Oxidante) são aplicadas no Estalo, 1 por golpe guardado, com o teto de 5; Lento e Parado das cartas de Pausa (Golpe Arrastado, Badalada Muda, Instante Perfeito) valem a partir do Estalo; ecos (Golpe em Eco, Badalada Dupla, Passo em Eco) disparam 0,6 s depois do Estalo e não geram Marca nova. A recarga da Badalada e da esquiva do herói **continua andando** durante a parada (o herói não está parado).
- **[GD] Estado "Parado" e Hora Parada são coisas diferentes.** "Parado" (da carta) congela um inimigo e **não** deixa Marca: ele toma o dano normalmente. Só a Hora Parada (global) deixa Marca. Sem isso as cartas de Pausa tirariam o dano do jogo.
- **[GD] Tempo Guardado (Pausa + Eco) é reescrito:** "o Estalo causa +25% de dano". O efeito antigo (repetir 50% do dano quando o Parado acaba) não tem o que repetir, porque na Hora Parada o dano recebido é zero. Vale também a regra antiga para o Parado de carta. +25% sobre um Estalo de 280 a 650 em grupo dá +70 a +160, de 6% a 15% da vida de uma sala do nível 1: forte o bastante para ser um combo, sem quebrar.
- **[GD] Depois** (não agora): uma quinta vaga "Hora" com 4 cartas, uma por naipe (por exemplo Pressa: Corda sobe mais depressa; Pausa: +1,0 s de duração; Eco: o Estalo se repete com 50%; Ferrugem: cada Marca vira 2 pilhas). Não entra na primeira versão.
- **Gancho da história que já existe:** "o vidro do Vigia trinca cada vez que o herói dobra o tempo diante dele". Cada Hora Parada na luta trinca o vidro.

### 2.5 Quanto rende uma Hora Parada **[GD: contas, sem robô]**

Hipóteses: o herói bate 8 golpes (20, 20, 35 em repetição) sem andar; no grupo, cada golpe de 20 acerta 1,6 inimigos e o golpe 3 acerta 3 (arco de 160°, raio 2,0 U); bônus de corrente +25%. "Andando" são 5 golpes.

| Situação (sem cartas) | Dano do Estalo | Contra |
|---|---|---|
| 1 alvo, 8 golpes | 141 | Vigia: 4,7% da vida. Atacar normalmente 3 s renderia 195: aqui a Hora Parada serve de respiro, não de dano |
| Grupo junto, 8 golpes | **500** | Nível 1, onda 2 (4 Corda-Curta + 2 Atiradores = 400): **mata a onda inteira** se estiver junta; nível 4, onda de cerca de 540 de vida: **90%** |
| Grupo andando, 5 golpes | 290 | 25% da sala 1 (1100) |
| Grupo espalhado (1 alvo por golpe) | 280 | 25% da sala 1 |

Leitura: **não quebra o jogo, nem fica fraca**, se a Corda render uma por sala. Um Estalo é de 25% a 45% da vida de uma sala do nível 1 e de 50% a 90% de uma onda no nível 4, e custa 3 s em que o herói não toma dano. O que quebraria é a Corda do esboço (1,7 a 12 Horas por sala). Com cartas o Estalo cresce junto com a vida dos inimigos (Mão Ligeira N3 tem 12 golpes; Eco N3 soma +65%).

## 3. A escola de inimigos

Todos são **autômatos de corda do Relojoeiro**: latão, ferro escuro, engrenagem à mostra, chave de corda. A cor do perigo é vermelha; a do tempo, ciano.

### 3.1 Pesos

| Peso | Vida | Quantos vivos | Reage ao golpe | Custo |
|---|---|---|---|---|
| **Miúdo** | cai com 1 ou 2 golpes | bandos de 4 a 8 | voa longe | 1 a 2 |
| **Comum** | cai com 1 combo no nível 1 (até 1,5 combo: Escudeiro, Dá-Corda, Sineiro, Ampulheta); com a vida do nível, 1,5 a 2 combos **[GD]** | 3 a 6 | treme; o golpe 3 cancela o aviso | 3 a 8 |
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
| Bomba | matar antes ou sair do círculo | Cuco-Bomba |
| Salto **[GD]** | ler a sombra no chão e sair de onde ela cai | Mola |
| Escudo | dar a volta | Escudeiro, Couraça |
| Apoio | escolher o alvo certo primeiro | Engraxador, Dá-Corda |
| Zona | esquivar no tempo certo | Sineiro, Bate-Estaca, Carrilhão |
| Contra o tempo | pensar antes de parar o tempo | Ampulheta, Contratempo (no máximo 1 dos dois vivo por vez) |

**[GD] Lacunas encontradas e como ficaram:**
- **Ensino fora de ordem:** o anel do Sineiro (nível 4) é o golpe da Badalada do Vigia (nível 1) e da Sineira-Mor (nível 3). O jogador via o anel pela primeira vez no chefe. **Sineiro passa a estrear no nível 1, na sala 3**, com 1 vivo.
- **Papel repetido:** Traça (linha rápida) e Afiador (linha rápida) faziam o mesmo. Traça agora cruza 10 U e passa por cima dos pilares: obriga a olhar o salão inteiro; o Afiador corta de perto e flanqueia.
- **Mola e Cuco-Bomba** estavam os dois em "Bomba". Mola vira "Salto" (lê a sombra); só o Cuco é bomba.
- **Ampulheta não fazia nada** na Hora Parada (andava a 35% e não atacava). Agora tem uma bolha que mantém aliados andando (3.3).
- **Combinações injustas:** no máximo 2 inimigos de Zona vivos (Sineiro, Bate-Estaca, Carrilhão), 1 "Contra o tempo" e 2 de Apoio. Sineiro + Ampulheta + Contratempo na mesma sala não acontece mais: Ampulheta e Contratempo nunca vivem juntos.

### 3.3 Fichas: todos os inimigos

**[GD] Torre de 3 níveis:** ficam 10 dos 18 (Tique, Mola, Corda-Curta, Atirador, Cuco-Bomba, Escudeiro, Engraxador, Sineiro, Ampulheta, Pêndulo). **[FUTURO]**, guardadas: Traça, Lançador de Molas, Afiador, Dá-Corda, Bate-Estaca, Carrilhão, Couraça de Ferro, Contratempo (ver 8.3).

Distâncias em U, tempos em segundos, como em `combate-e-cartas.md`. "Nível" é o primeiro nível em que aparece. Vida e dano são do nível de estreia; a seção 5 diz como crescem.

**Miúdos**

| # | Boneco | Nível | Vida | Vel. | Golpe (dano · aviso) | Brecha | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|---|---|
| 1 | **Tique** (enxame) | 1 | 20 | 4,0 | Mordida em arco de 80°, alcance 1,0 · 4 · 0,45 s | 0,8 s | Para. É o alvo que mais rende | Besouro de latão do tamanho de um prato, chave de corda nas costas, 6 patinhas de arame |
| 2 | **Mola** (bomba que pula) | 2 | 35 | 3,0 | Salta até onde o herói está: círculo de raio 1,2 · 8 · 0,7 s (sombra no chão) | 1,0 s agachada | Para no ar, no meio do salto | Caixinha com uma mola no lugar das pernas e dois olhos de parafuso |
| 3 | **Traça de Latão** (enxame voador) | 3 | 25 | 4,5 | Rasante em linha de **10** × 0,8 (a linha toda aparece no aviso) · 6 · 0,6 s. Passa por cima de pilares **[GD: era 4 U, igual ao Afiador]** | 1,2 s pousada | Para no ar; dá para bater | Mariposa de folha de latão, asas de mostrador rachado |

**Comuns**

| # | Boneco | Nível | Vida | Vel. | Golpe (dano · aviso) | Brecha | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|---|---|
| 4 | **Corda-Curta** (perto) — já existe | 1 | 75 | 3,0 | Patada em arco de 100°, alcance 1,9 · 7 · 0,6 s | 0,9 s | Para | Barril de cobre com garra enorme e chave de corda |
| 5 | **Atirador de Ponteiros** (longe) — já existe | 1 | 50 | 2,2 | Projétil a 10 U/s · 8 · 0,8 s. Fica a 6–8 U | 3,0 s entre tiros | Para; o ponteiro para no ar | Autômato esguio com besta de ponteiros |
| 6 | **Cuco-Bomba** (bomba) — já escrito | 2 | 30 | 4,2 | Incha e explode, raio 2,2 · 25 · 0,9 s. Fere inimigos | Morto antes, não explode | **[GD] Morto pelo Estalo, explode** (a regra "morto antes não explode" vale para o golpe normal): 25 em raio de 2,2 U, **só em inimigos, nunca no herói**. A explosão não deixa Marca nem mata outro Cuco por reação em cadeia (25 < 30 de vida no nível 1) | Passarinho de cuco redondo, pavio de corda, portinha no peito |
| 7 | **Escudeiro de Mostrador** (escudo) | 2 | 110 | 2,4 | Pancada de escudo em arco de 120°, alcance 1,8 · 12 · 0,7 s. Escudo tapa 140° à frente: golpe ali não fere. A Badalada abre a guarda por 1,5 s | 1,0 s | Para. **Marca na frente não pega**; nas costas, sim | Corda-Curta mais alto, com um mostrador de relógio como escudo |
| 8 | **Lançador de Molas** (longe, zona) | 3 | 60 | 2,0 | Arremessa mola em arco: círculo de raio 1,6 · 12 · 1,0 s. A mola fica 4 s no chão e empurra 2 U quem pisa | 3,5 s entre arremessos | Para; a mola para no ar | Esguio corcunda com um cesto de molas nas costas |
| 9 | **Engraxador** (apoio) | 3 | 60 | 3,2 | Não ataca. Lança óleo num aliado a até 7 U: ele fica 25% mais rápido por 4 s, **só ao andar e na recuperação; o aviso do golpe não encurta** (fio de óleo visível, 0,8 s de aviso) | 5 s entre óleos; foge do herói | Para. Aliado com óleo perde o efeito no Estalo | Baixinho com almotolia gigante no lugar da cabeça |
| 10 | **Afiador** (investida, flanco) | 3 | 65 | 5,0 | Contorna e corta em linha de 5 × 1,0 · 14 · 0,5 s | 1,2 s cravado no chão | Para | Magro, dois ponteiros-lâmina, roda de amolar no peito |
| 11 | **Sineiro** (zona) | **1 (sala 3, 1 vivo)** | 90 | 1,8 | Badala: anel de 0,8 de largura que cresce a 6 U/s até 8 U · 10 · 1,0 s. O anel passa em menos tempo que a esquiva protege | 2,0 s | Para; **o anel para no ar** e dá para atravessar andando | Corpo fino com um sino no lugar da cabeça, badalo de pêndulo |
| 12 | **Ampulheta** (contra o tempo) | 4 | 80 | 2,4 | Bola de areia lenta (5 U/s, raio 0,4) · 10 · 0,8 s; onde cai, deixa areia que dá Lento 30% ao herói por 1,5 s | 3,0 s | **[GD] Ela para, mas cria uma bolha de 3 U de raio onde os aliados NÃO param**: andam e atacam normalmente (com a ficha de sempre) e não tomam Marca, só o dano normal. A bolha some quando ela morre; o que se marca nela só cai no Estalo, então a saída é sair da bolha ou matá-la com golpe normal antes de parar o tempo. Antes ela "andava a 35% sem atacar", o que não atrapalhava ninguém e não ensinava nada | Ampulheta de vidro com pernas de aranha; a areia é ocre (o ciano é só da Marca da Hora Parada) |
| 13 | **Dá-Corda** (apoio, invocador) | 4 | 100 | 2,6 | Canaliza 2,5 s para dar corda num aliado caído **há menos de 6 s** (o corpo fica 6 s no chão e some; volta com 50% da vida; **cada aliado só volta 1 vez**) **[GD: o esboço não dizia quanto o corpo dura]**; qualquer golpe interrompe. Sem aliado caído: solta 2 Tiques a cada 8 s (até 4 vivos dele) | Parado enquanto canaliza | Para; a canalização pausa | Barril com uma chave de corda enorme na mão, como uma lança |

**Pesados**

| # | Boneco | Nível | Vida | Vel. | Golpe (dano · aviso) | Brecha | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|---|---|
| 14 | **Pêndulo** (investida) — já escrito | 1 (sala 3 em diante) | 150 | 2,0 | Investida reta de 9 × 1,4 a 14 U/s · 22 · 1,0 s | Tonto 1,5 s se bate na parede | Para, mesmo no meio da investida | Bruto compacto com um peso de pêndulo no lugar da cabeça |
| 15 | **Bate-Estaca** (zona) | 3 | 260 | 1,6 | Pancada no chão: círculo de raio 3,0 · 20 · 1,1 s; 0,5 s depois, anel de 3 a 5 U · 12. **[GD]** O aviso mostra círculo e anel juntos (5 U); como o anel cai dentro da recarga da esquiva, a saída é correr para fora dos 5 U durante o aviso (6 U a 5,5 U/s) | 1,4 s | Para | Pistão a vapor sobre duas pernas curtas, braços de marreta |
| 16 | **Carrilhão** (artilharia) | 4 | 220 | 1,0 | Leque de 3 tiros (3 linhas no aviso) · 8 cada · 0,9 s | 4,0 s entre leques | Para; os tiros param no ar | Torre de sinos que anda devagar sobre rodas dentadas |
| 17 | **Couraça de Ferro** (escudo pesado) | 5 | 300 | 2,2 | Varredura de 150°, alcance 2,6 · 18 · 0,9 s. Pela frente toma só 50% do dano | 1,3 s | Para. **Marca nas costas vale 100%; na frente, 50%** | Cavaleiro de armadura com visor de mostrador e alabarda de ponteiro |
| 18 | **Contratempo** (contra o tempo) | 5 | 240 | 2,4 | Dois martelos em sequência: arco de 120°, alcance 2,2 · 14 e 14 · 0,8 s e 0,4 s | 1,2 s | Para. **Cada Hora Parada usada a até 8 U deixa ele 15% mais rápido ao andar e na recuperação, nunca no aviso** (até 3 vezes; perde uma a cada 6 s). **[GD]** Com uma Hora Parada por sala o efeito é fraco (+15% quase sempre); fica assim até uma pessoa jogar, porque forte demais frustra. Avisa com faíscas ciano | Autômato de dois braços-martelo e um metrônomo no peito, que acelera |

**Marcas douradas de elite** (um comum ou pesado com vida × 2,5 e uma destas):

| Marca | Efeito |
|---|---|
| Corda Dupla | Não treme nem é empurrado |
| Blindado | Ganha o escudo frontal de 140° |
| Apressado | 25% mais rápido ao andar e na recuperação (o aviso não encurta) |
| Ancorado | **Acorda no meio da Hora Parada** (depois de 40% da duração) e anda; só volta a atacar depois do Estalo |

### 3.4 Guardiões (um por nível)

Regras para todos: 3 fases por vida, aviso mínimo de 0,7 s, não são empurrados nem cancelados, teto de 12% da vida por Hora Parada, e golpes em áreas diferentes a 0,8 s ou mais um do outro (2.3, regra 10). **[GD] Duração-alvo da luta: 70 a 120 s; o Relojoeiro até 150 s** (final de verdade).

| Nível | Guardião | Vida | Golpes | Fases | Na Hora Parada | Desenho |
|---|---|---|---|---|---|---|
| 1 | **O Vigia da Quarta Hora** — já escrito (`combate-e-cartas.md`, seção 7) | 3000 | Varredura, Pêndulo, Badalada, Estocada de Ponteiros | 3; na 3ª, o Ponteiro do Chão gira | Para. O vidro trinca a cada uso | Autômato de ombros largos, cabeça de mostrador, braço de pêndulo |
| 2 | **O Ferreiro das Molas** | 3800 | **Marretada:** círculo de raio 3,5 · 22 · 1,1 s. **Chuva de Molas:** 6 círculos de raio 1,4 · 12 · 1,0 s. **Bigorna:** linha de 12 × 2 · 20 · 1,0 s | 2ª: solta 3 Molas a cada 12 s. 3ª: o chão em volta dele fica quente (anel de 4 U, 8 de dano por segundo) entre os golpes | Para; o chão quente apaga durante a parada | Gigante de avental de ferro, um braço é marreta, o outro é mola enrolada; forja acesa na barriga |
| 3 **[FUTURO]** | **A Sineira-Mor** | 4700 | **Badalada Tripla:** 3 anéis seguidos, **0,9 s** entre eles (era 0,7, menor que os 0,77 s da esquiva: o 2º anel era impossível de esquivar) · 12 cada · 1,2 s. **Sino que Cai:** 4 círculos de raio 2,0 · 18 · 1,1 s, e o sino fica como obstáculo por 8 s. **Corda:** puxa o herói 4 U na direção dela · 0 · 0,9 s | 2ª: os anéis vêm de dois sinos. 3ª: os anéis têm uma falha (um vão de 60°) e passam mais rápido | Para; **os anéis parados viram paredes de luz** que dá para atravessar | Figura alta de saia de sino, braços de corda, coroa de sininhos |
| 4 **[FUTURO]** | **Os Gêmeos do Escapamento** (Tic e Tac) | 2900 cada | Um só se mexe quando o outro para (como a âncora do relógio). **Tic:** estocada em linha de 8 × 1,2 · 18 · 0,8 s. **Tac:** arco de 180°, alcance 3,5 · 20 · 1,0 s. Trocam a cada golpe | 2ª: trocam mais rápido. 3ª: quando um cai, o outro age sem pausa e 20% mais rápido | Param os dois. O teto de 12% vale para **cada um** | Dois autômatos esguios espelhados, presos por uma haste de âncora no alto |
| 5 **[FUTURO]** | **O Mestre do Pêndulo** | **6000** (era 7000: luta de 118 s contra 100 s dos outros) | A sala tem um pêndulo gigante **[GD]** que corre numa fenda de 3 U de parede a parede (peso de 3 × 3 U · 18 · joga 3 U para fora da fenda · fenda marcada o tempo todo; período de 8 s). É ataque dele, não perigo de sala; vale a regra de `niveis-esboco.md` 6.1 (faixa parada de 3 U não se atravessa de esquiva, então o peso anda). O esboço dizia "cruza o chão a cada 6 s, faixa de 3 U, 20". **Corte Montado:** linha de 14 × 2 · 22 · 1,0 s. **Peso Solto:** círculo de raio 3,0 · 24 · 1,2 s. **Corrente:** arco de 200°, alcance 5 · 16 · 0,9 s | 2ª: período de 6 s **[GD: peso a 8,9 U/s no meio, reação de 0,75 s, acima do mínimo de guardião de 0,7 s]**. 3ª: duas fendas em cruz, **[GD]** defasadas para os dois pesos não passarem pelo cruzamento juntos; os quatro cantos ficam livres | Para tudo, **inclusive o pêndulo gigante**: é a hora de atravessar a sala | Cavaleiro magro montado no peso do pêndulo, lança de ponteiro |
| 6 (**nível 3 na torre de 3 níveis; vida 6500, ver 8.1**) | **O Relojoeiro** | 9000 (nos 6 níveis) | Usa os quatro naipes do herói. **Pressa:** 3 cortes em arco, **0,8 s entre um e outro**, os 3 arcos já aparecendo no aviso · 12 cada · 0,7 s no primeiro. **Ferrugem:** poças que ficam · 6 por segundo. **Eco:** repete o último golpe dele 1,0 s depois. **A Hora Dele [GD, regra nova]:** aviso de 1,0 s (ele ergue o relógio, a tela esfria para sépia). Depois, **2,0 s de tempo dele**: tudo congela menos ele e o herói. **O herói anda e esquiva, mas a 60% da velocidade ao andar (a esquiva não muda) e não ataca, não usa Badalada nem Hora Parada** (a Corda não enche). Nos primeiros 0,5 s aparecem **8 círculos de raio 1,6 U** (áreas vermelhas que não se sobrepõem) em anel de 3 a 7 U em volta de onde o herói estava, **sem nenhum em cima dele**, e **fixam onde estão** (não seguem). Quando o tempo volta, os que sobraram batem · **20 cada**. Dá para sair de qualquer posição: 2,0 s a 3,3 U/s são 6,6 U, e há vão de pelo menos 1,5 U entre círculos. Não começa com a Hora Parada do herói ligada, e o herói não pode ligá-la durante. **O herói nunca fica preso:** é a regra 14 de 2.3 | 1ª: Pressa e Ferrugem. 2ª: entra o Eco. 3ª: entra A Hora Dele | **Na 3ª fase a Hora Parada do herói dura só 40%** (ele "prendeu o dia"). Nas outras, vale inteira | Velho alto e curvo, casaco comprido cheio de relógios, uma lupa no olho, mãos de ferramenta |

## 4. O herói

| Item | Valor (já em `combate-e-cartas.md`, seção 1) |
|---|---|
| Vida | 100; +25 em cada subida de elevador |
| Ataque | Combo de 3 golpes: 20, 20 e 35 de dano em 1,15 s |
| Badalada (clique direito) | Círculo de raio 2,4: 40 de dano, recarga 4 s |
| Esquiva | 3,2 U, invencível por 0,18 s, recarga 0,55 s |
| **Hora Parada (novo)** | Seção 2 deste documento |
| Desenho | Cabelo branco, casaco claro, cinto de latão com engrenagem, lança de ponteiro com ponta ciano (já desenhado) |

## 5. Os 6 níveis **[FUTURO: a torre atual tem 3 níveis, ver seção 8]**

> **Mudança de 30/11/2026 (decisão do usuário):** o salão já pintado é o **nível 6, o do Relojoeiro**, e não o nível 1. O lugar de cada nível passou a ser o de `design/niveis-esboco.md` (1 Casa dos Pesos, 2 Casa das Molas, 3 O Carrilhão, 4 Oficina dos Autômatos, 5 Câmara do Pêndulo, 6 Salão da Meia-Noite). Na tabela da seção 5.3, as colunas "Hora" e "Lugar" foram trocadas pelo chefe em 30/11/2026 para as do [2] Diretor de Narrativa (`design/narrativa.md`, "Os seis níveis"); inimigos, guardiões e números continuam valendo.

### 5.1 Formato de cada nível (alvo: 7 a 9 minutos)

Andar A (3 salas) → subida de elevador → Andar B (3 salas; a última é de elite) → subida → guardião.

- 6 salas de 45 a 60 s, 2 subidas de 5 s e uma luta de guardião de 70 a 120 s.
- 6 escolhas de carta por nível (uma por sala); 36 na tentativa inteira.
- **Ritmo** (subir, pico, descanso): sala 1 apresenta o inimigo novo sozinho; sala 2 mistura; sala 3 é o pico; a subida é o descanso. Repete no andar B, com o elite como pico.
- Dentro da sala: onda 1 de sentinela, onda 2 é o pico, onda 3 mistura. A escolha de carta é o descanso.
- **Tentativa inteira: 6 níveis, 42 a 54 minutos** (a conta do Game Designer, seção 5.4, dá cerca de 45). O conceito falava em 20 a 30 minutos: é uma mudança, a confirmar com o usuário. **[OPÇÃO]** O padrão aqui é o pedido do usuário (6 níveis de 7 a 9 min). Se ele preferir uma tentativa mais curta, o corte limpo é 4 níveis (os guardiões 1 a 4 e o Relojoeiro no 4º), uns 30 minutos.
- **[GD] Estrutura nova contra a antiga.** `combate-e-cartas.md` (6.2 e 6.4) ainda descreve o bloco 1 com 3 andares de 3 salas (9 salas) e guardião perto de 10 min. Este documento troca isso por **2 andares de 3 salas (6 salas) e guardião perto de 7 min** no nível 1. Vale este, se o usuário aprovar; a seção 6.4 do outro arquivo ganhou uma nota apontando para cá.

### 5.2 Muitos inimigos sem virar injusto

- Vivos ao mesmo tempo: sobe de 8 para **14**, sendo no máximo 6 que não são miúdos e no máximo 2 pesados. **A conferir pelo Diretor Técnico** (teto de desenho e de tempo de quadro com 14 e com 20).
- Os miúdos têm ficha de ataque própria: no máximo 2 mordendo ao mesmo tempo.
- Ondas por sala: 3 nos níveis 1 e 2; 4 do nível 3 em diante.
- **[GD] Fichas dos outros (perto + longe) por nível:** N1 1+1 · N2 2+1 · N3 2+2 · N4 2+2 · N5 3+2 · N6 3+2. O esboço não dizia: com 14 vivos e fichas 1+1, 12 ficariam parados olhando.
- **[GD] Limites por papel, vivos ao mesmo tempo:** Zona 2 (Sineiro, Bate-Estaca, Carrilhão) · Contra o tempo 1 · Apoio 2 · Escudo 2 · Pêndulo e Afiador juntos 2.
- **[GD] Conta de "muitos":** com custo médio de 7, uma onda de 30 de orçamento tem só 4 a 5 inimigos. Para chegar a 14 vivos, 8 a 10 têm de ser miúdos (custo 1 a 2): bandos de Tique, Mola e Traça. A regra é de composição: **toda onda do nível 3 em diante leva pelo menos 1 bando de 6 miúdos**.

### 5.3 Custo e orçamento

Custo de cada inimigo: Tique 1 · Mola 2 · Traça 2 · Cuco-Bomba 3 · Corda-Curta 4 · Atirador 4 · Lançador 5 · Engraxador 5 · Afiador 6 · Ampulheta 6 · Escudeiro 7 · Sineiro 7 · Dá-Corda 8 · Pêndulo 10 · Carrilhão 14 · Bate-Estaca 16 · Contratempo 16 · Couraça 18.

A sala 1 de hoje (12 Corda-Curta e 4 Atiradores) custa 64. É a régua.

| Nível | Hora | Lugar | Orçamento por sala | Vida dos inimigos | Dano dos inimigos | Inimigos | Novos | Guardião |
|---|---|---|---|---|---|---|---|---|
| 1 | IV | Casa dos Pesos (era: Salão das Engrenagens) | 55–65 | × 1,0 | × 1,0 | Tique, Corda-Curta, Atirador, Pêndulo, Sineiro (sala 3) | 5 | O Vigia |
| 2 | VIII (era VI) | Casa das Molas (forja, luz laranja, vapor) | 75–90 | × 1,1 (era 1,25) | × 1,1 | Tique, Corda-Curta, Mola, Cuco-Bomba, Escudeiro, Pêndulo | 3 | O Ferreiro das Molas |
| 3 | XII, meio-dia (era VIII) | Casa dos Sinos (era: O Carrilhão; sinos, cordas, arcos abertos, vento) | 95–110 | × 1,2 (era 1,55) | × 1,1 **[GD: era 1,2; perigo de sala custa vida ao herói, ver `niveis-esboco.md` 6.3]** | Traça, Atirador, Afiador, Lançador, Engraxador, Bate-Estaca | 5 | A Sineira-Mor |
| 4 | III (era X) | A Oficina (bonecos pela metade nas bancadas) | 115–130 | × 1,2 (era 1,9) | × 1,3 | Mola, Escudeiro, Sineiro, Ampulheta, Dá-Corda, Carrilhão | 3 | Os Gêmeos do Escapamento |
| 5 | VI (era XI) | Câmara do Pêndulo (era: Poço do Pêndulo Maior) | 135–150 | × 1,2 (era 2,3) | × 1,3 **[GD: era 1,4; idem]** | Traça, Afiador, Cuco-Bomba, Engraxador, Ampulheta, Couraça, Contratempo | 2 | O Mestre do Pêndulo |
| 6 | XII, meia-noite | Salão da Meia-Noite: o salão já pintado (era: O Mostrador Maior) | 150–170 | × 1,2 (era 2,8) | × 1,5 | Todos, com marcas douradas mais frequentes; nenhum novo | 0 | O Relojoeiro |

**[GD] Por que a vida dos inimigos baixou.** O orçamento já cresce de 60 para 160 (×2,7) e a vida por inimigo crescia junto (×1,0 a ×2,8): os dois se multiplicavam e a vida total de uma sala ia de 1100 a **6400** (×5,9), enquanto o herói, com as cartas, rende só cerca de ×2 (quatro vagas, níveis 1 a 3, Eco N3 +65%, Mão Ligeira N3 −33% de tempo). Resultado da conta: sala de 85 s no nível 4 e de 129 s no nível 6, nível de 15 minutos. Com ×1,2 a vida total vai de 1100 a cerca de 2800 (×2,5) e o nível 6 fecha em 8,7 min. O que cresce é **a quantidade de gente na tela**, que era o pedido do usuário.

O dano dos inimigos cresce pouco **só se a vida do herói crescer**: ver 5.4. As horas dos níveis 2 a 6 são sugestão; quem fecha é o [2] Diretor de Narrativa.

### 5.4 Conta de tempo e de vida **[GD, sem robô]**

Hipóteses: o herói causa 27,5 de vida por segundo numa sala (1100 de vida em 40 s, mais 12 s de aproximação, ondas e avisos = 52 s, o alvo humano de 45 a 60); contra chefe, 32 por segundo; o ganho das cartas é ×1,0 · 1,25 · 1,5 · 1,7 · 1,85 · 2,0 do nível 1 ao 6. É palpite: **falta o robô jogar com as cartas e a Hora Parada**.

| Nível | Vida total da sala | Tempo da sala | Guardião (vida · tempo) | Nível inteiro | Com a conta do esboço |
|---|---|---|---|---|---|
| 1 | 1100 | 52 s | 3000 · 94 s | 6,9 min | 6,9 |
| 2 | 1470 | 55 s | 3800 · 95 s | 7,2 | 7,8 |
| 3 | 1560 | 50 s | 4700 · 98 s | 6,8 | 7,9 |
| 4 | 2150 | 58 s | 5800 · 107 s | 7,7 | 10,4 |
| 5 | 2210 | 55 s | 6000 · 101 s | 7,4 | 11,7 |
| 6 | 2770 | 62 s | 9000 · 141 s | 8,7 | 15,4 |

Cada nível inclui 2 subidas de 5 s. Soma da tentativa: cerca de 45 min. O nível 1 e o 3 ficam um pouco abaixo dos 7 min; se uma pessoa jogar mais rápido que a hipótese, sobe a vida dos inimigos (o botão é a coluna "Vida dos inimigos" de 5.3), não o número de salas.

**Vida do herói (o furo maior).** O robô de esquiva 70% perde cerca de 18 de vida por sala no nível 1 (medido) e o guardião tira uns 45 (estimativa). Com o dano dos inimigos crescendo, um nível custa **153 de vida no nível 1 e 230 no nível 6**. O herói começa com 100 e ganha **+25 em cada subida (2 por nível = 50)**: no nível 1 já faltam 3 de vida e o robô bom morre no guardião. Nos outros níveis a falta cresce; não há como chegar ao nível 6.

| | Cura da subida | Ao vencer o guardião | Vida do herói por nível (início + subidas) vs custo |
|---|---|---|---|
| Esboço | +25 | nada | N1: 150 contra 153 · N4: sem como |
| **[OPÇÃO] Padrão do GD** | **+40** | **cura total e +10 de vida máxima** | N1: 100+80 = 180 contra 153 · N2: 110+80 = 190 contra 168 · N3: 200 contra 184 · N4: 210 contra 199 · N5: 220 contra 214 · N6: 230 contra 230 |

No padrão do GD o robô de esquiva 70% sobra 27 de vida no nível 1 e chega a zero de folga no 6: o final é duro de propósito e o robô de 30% morre antes do nível 2. É o item que o usuário mais deve decidir: cura pesada deixa o jogo fácil, cura leve mata no nível 1.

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
4. Ordem de produção: os novos dos níveis 1 e 2 primeiro (Tique, Sineiro, Mola, Escudeiro; o Sineiro estreia no nível 1, ver 3.2); guardiões por último.

## 7. Em aberto

- Nada foi medido. O robô precisa jogar com 14 vivos e com a Hora Parada antes de qualquer número valer.
- **Decisões do usuário [OPÇÃO]:** (1) cura: padrão +40 por subida, cura total e +10 de vida máxima por guardião (5.4); (2) tentativa de 6 níveis e cerca de 45 min, contra os 20 a 30 do conceito; (3) Hora Parada em botão próprio com a Badalada mantida (padrão; trocar só se quiser 3 botões de poder a menos); (4) final mais duro que o resto (o Relojoeiro com até 150 s de luta e vida do herói sem folga).
- **Para o robô medir, por nível:** vitória e vida perdida do robô de esquiva 70% e 30% em sala isolada; duração; Horas Paradas usadas por sala (meta: cerca de 1); dano do Estalo (meta: 25% a 50% da sala no nível 1, 50% a 90% de uma onda no nível 4). Metas de vida perdida por sala: nível 1 conforme `combate-e-cartas.md` 6.2; nível N, a mesma × o dano do nível.
- Cartas: o texto das 12 não muda; Tempo Guardado foi reescrito (2.4); a quinta vaga "Hora" fica para depois.
- Nomes: todos provisórios.
- Licença e versão dos três projetos marcados "a conferir" na seção 1.2.


## 8. Torre de 3 níveis **[GD, conta de papel, 30/11/2026]**

**Decisão do usuário (30/11/2026):** "vamos nos limitar a 3 níveis". Os três são **1 Casa dos Pesos (o Vigia)**, **2 Casa das Molas (o Ferreiro das Molas)** e **3 Salão da Meia-Noite (o salão de hoje, o Relojoeiro)**. Esta seção vale no lugar da seção 5 e do que a seção 3 diz sobre quem entra em cada nível. O que é dos 6 níveis fica guardado como **[FUTURO]** (lista em 8.6). Nada aqui foi medido: o robô ainda não jogou com a Hora Parada nem com 14 inimigos. Referência de conta: a mesma da 5.4 (herói causa 27,5 de vida por segundo numa sala e 32 contra chefe; ganho das cartas ×1,0 · 1,25 · 1,5 nos níveis 1 a 3; 12 s de aproximação e avisos por sala).

### 8.1 A torre em números

**Continua 2 andares × 3 salas + subida + guardião, em cada nível.** Três níveis de 7 a 9 minutos já dão 21 a 27 minutos de luta; níveis mais longos passariam do alvo e deixariam menos cartas por nível de jogo. Mudou o que cada nível carrega, não a forma.

| | Nível 1 · Casa dos Pesos | Nível 2 · Casa das Molas | Nível 3 · Salão da Meia-Noite |
|---|---|---|---|
| Salas | 6 + guardião (o Vigia) | 6 + guardião (o Ferreiro) | 6 + guardião (o Relojoeiro) |
| Orçamento por sala | 55–65 | 75–90 | **115–135** (antes 150–170 no 6º nível) |
| Por sala (andar A · andar B) | 55, 58, 65 · 58, 60, 65 | 75, 80, 90 · 78, 82, 90 | 115, 120, **135** · 120, 125, **135** |
| Vida dos inimigos | × 1,0 | × 1,1 | × 1,2 |
| Dano dos inimigos | × 1,0 | × 1,1 | × 1,2 |
| Vida total da sala (média) | 1100 | 1470 | 2160 |
| Ondas por sala | 3 | 3 | 4 |
| Fichas de ataque (perto + longe) | 1 + 1 | 2 + 1 | 3 + 2 |
| Vivos ao mesmo tempo (teto) | 10 | 12 | 14 (a conferir pelo Diretor Técnico) |
| Elites | 1 (sala 6, marca Corda Dupla) | 1 (sala 6, Corda Dupla ou Blindado) | 2 (salas 3 e 6; as 4 marcas) |
| Perigo de sala | Contrapeso | Placa de mola e respiro de vapor | nenhum |
| Corda por custo (`corda_por_custo`, 2.2) | 1,3 | 1,0 | **0,65** (80 ÷ 125; era 0,5 no 6º nível) |
| Guardião (vida) | 3000 | 3800 | **6500** (era 9000) |

**Por que o nível 3 pede menos que o antigo nível 6.** Com 36 escolhas de carta o herói chegava ao fim com ganho de ×2,0; com 18 escolhas (6 por nível) ele chega ao Relojoeiro com ×1,5. Orçamento e vida do Relojoeiro caem na mesma proporção (150–170 → 115–135; 9000 → 6500), senão a sala passa de 85 s e o chefe de 180 s. Contas: sala do nível 3 = 12 + 2160 ÷ (27,5 × 1,5) = **64 s**; Relojoeiro = 6500 ÷ (32 × 1,5) = **135 s**, mais uns 10 s em que o herói não ataca (A Hora Dele): **uns 145 s, dentro do teto de 150**. Botão: a vida do Relojoeiro de 5500 a 7500.

### 8.2 Tempo da partida

| Nível | 6 salas | 2 subidas | Guardião | Nível inteiro |
|---|---|---|---|---|
| 1 | 6 × 52 s = 312 s | 10 s | 94 s | **6,9 min** |
| 2 | 6 × 55 s = 330 s | 10 s | 95 s | **7,3 min** |
| 3 | 6 × 64 s = 384 s | 10 s | 145 s | **9,0 min** |
| Soma | | | | **23,2 min** |

Mais 2 subidas entre níveis (10 s) e **18 telas de carta** (uns 5 s cada, 90 s): **cerca de 25 minutos** por tentativa que chega ao fim; uma pessoa 20% mais rápida faz uns 21, uma 20% mais lenta uns 30. **Dentro do alvo de 20 a 30 minutos do conceito.** Uma tentativa que morre no Relojoeiro dura os mesmos 25.

### 8.3 O elenco mínimo: 10 dos 18

Um por papel (a tabela de papéis em 3.2 tem 10), para a Hora Parada ter o que fazer em cada um. **Corpos novos de desenho: 8** (o Corda-Curta e o Atirador já têm desenho); se o Pêndulo e o Cuco-Bomba já tiverem desenho, são 6: confirmar com o Diretor de Arte. Custo no Tripo: **só 3 corpos de inimigo** (Pêndulo, Escudeiro, Sineiro: 45 créditos cada com esqueleto) e os 3 guardiões (45 cada): **uns 320 créditos em vez de 805**, mais a prova do Corda-Curta (até 55). Os 5 pequenos ficam em desenho: 0 crédito.

| Boneco | Papel | Estreia | Por que fica | Corpo novo |
|---|---|---|---|---|
| Corda-Curta | Perto | N1 sala 1 | é a régua de tudo e já existe | não |
| Atirador de Ponteiros | Longe | N1 sala 1 | obriga a fechar a distância; já existe | não |
| Tique | Enxame | N1 sala 2 | o alvo que mais rende na Hora Parada; é o que enche a tela com custo 1 | sim, desenho pequeno |
| Pêndulo (bruto) | Investida, pesado | N1 sala 3 | único pesado do elenco; ensina a usar a parede | sim, Tripo |
| Sineiro | Zona | N1 sala 3, 1 vivo | ensina o anel antes da Badalada do Vigia; estreia a reação ao tempo parado (o anel para e vira parede de luz) | sim, Tripo |
| Mola | Salto | N2 sala 1 | barata (desenho pequeno), ensina a ler a sombra no chão | sim, desenho pequeno |
| Cuco-Bomba | Bomba | N2 sala 2 | o Estalo o explode: é a combinação mais legível com o poder | sim, desenho pequeno |
| Escudeiro | Escudo | N2 sala 3 | ensina "dar a volta" e que a Marca não pega na frente | sim, Tripo |
| Engraxador | Apoio | N2 sala 4 | alvo prioritário barato; dá peso à escolha do alvo | sim, desenho pequeno |
| Ampulheta | Contra o tempo | N2 sala 5, 1 vivo | a única que responde à Hora Parada (a bolha de 3 U); estreia no 2 para o 3 não ter inimigo novo | sim, desenho pequeno |

**Onde entram os que reagem à Hora Parada:** o **Sineiro** no nível 1 (sala 3, 1 vivo; o anel é o mesmo do Vigia), a **Ampulheta** no nível 2 (sala 5, 1 vivo) e **nenhum Contratempo**: é pesado, de 45 créditos, e o efeito dele (+15% quase sempre) é o mais fraco; vai para "depois". Papel "Contra o tempo": no máximo 1 vivo (3.2), então a Ampulheta basta.

**Ritmo de estreias:** 5 no nível 1 (Corda-Curta e Atirador na sala 1, Tique na 2, Pêndulo e Sineiro na 3), 5 no nível 2 (uma por sala, da 1 à 5; a 6 é a do elite), 0 no nível 3. **Ordem de corte se o usuário quiser ainda mais barato:** Engraxador (a perda é só o papel de Apoio), depois Escudeiro (perde o "dar a volta"), depois Mola. Os outros sete não se tiram sem perder um papel.

**Fica para "depois" (8 corpos, nada se apaga):** Traça de Latão, Lançador de Molas, Afiador, Dá-Corda, Bate-Estaca, Carrilhão, Couraça de Ferro, Contratempo. Primeiro a voltar, se o robô achar o elenco monótono: o **Bate-Estaca** (pesado de Zona, preenche o único buraco: só há 1 pesado). Segundo: o **Dá-Corda**.

### 8.4 Guardiões, herói e cura

**Guardiões:** Vigia 3000 (94 s) · Ferreiro das Molas 3800 (95 s) · **Relojoeiro 6500, antes 9000** (uns 145 s). Os dois primeiros não mudam: a curva ×1,0 · 1,25 · 1,5 do herói segue a da vida (3000 · 3800 · 6500 ÷ 32 = 94 · 95 · 135 s). As fases e golpes do Relojoeiro não mudam.

**Herói: 100 de vida e a conta de cura.** Perda por nível do robô de esquiva 70% (sala 18 de vida × o dano do nível × 6 salas, mais o guardião estimado em 45 · 49 · 55): **153 · 168 · 185**, mais o perigo de sala (12 · 13 · 0).

| | Nível 1 | Nível 2 | Nível 3 |
|---|---|---|---|
| Vida de partida (100, +10 por guardião vencido, cura total ao vencer) | 100 | 110 | 120 |
| + 2 subidas de **+40** | 180 | 190 | 200 |
| Perda (salas + guardião + perigo) | 153 + 12 = 165 | 168 + 13 = 181 | 185 |
| **Folga** | **15** | **9** | **15** |

- **Padrão do GD mantido: +40 por subida, cura total e +10 de vida máxima ao vencer o guardião.** Sem a cura total a conta não fecha: o herói sairia do nível 1 com 15 e começaria o 2 com 15 + 80 = 95 contra 181 de perda.
- Com 3 níveis a cura pesada pesa menos: são só 2 chefes antes do final, e o herói chega ao Relojoeiro com 120 de vida máxima. **O final é justo no papel, não folgado**: 15 de folga para o robô de 70%; o de 30% morre no nível 2, como no desenho dos 6 níveis. Botão se ficar duro: **+45 por subida** (soma +10 por nível) ou o dano do nível 2 de × 1,1 para × 1,05 (a folga do nível 2 é a menor, 9).
- **Decisão do usuário, a mesma de antes (5.4):** cura pesada deixa fácil; leve mata no nível 1. O padrão vale até ele decidir.

### 8.5 O que torna o nível 3 o mais difícil, sem inimigo novo

O salão de hoje, sem perigo de sala: a dificuldade vem de **quantidade, mistura e marcas**, que não custam desenho.

1. **Quantidade.** Orçamento de 115 a 135 contra 55 a 65 no nível 1: **2160 de vida por sala contra 1100** e **14 vivos** contra 10, em 4 ondas. A sala 3 e a sala 6 são os picos (135).
2. **Marcas douradas, que estreiam em escada.** Nível 1: só Corda Dupla (não treme). Nível 2: Corda Dupla e Blindado. **Nível 3: as quatro, com o Ancorado (acorda no meio da Hora Parada)**, que é a marca que mais pune quem confia no poder. **2 elites** (salas 3 e 6, custo × 3 no orçamento).
3. **Misturas pensadas contra o jeito fácil** (cada onda do nível 3 tem pelo menos uma):
   - bando de 6 Tiques **dentro da bolha da Ampulheta** (a Marca não pega até sair da bolha);
   - **Escudeiro e Engraxador** juntos (óleo no escudo: andar mais rápido, o aviso não encurta);
   - **Cuco-Bomba no meio de Corda-Curta** (o Estalo explode o Cuco, 25 em raio de 2,2 U, mas só em inimigos);
   - **Sineiro mais Atirador** (anel e tiro de ângulos diferentes, 0,8 s uma da outra);
   - **Pêndulo** em sala com 4 pilares (a investida se cancela na parede, mas o bando se espalha).
4. **Fichas 3 + 2** (3 perto e 2 longe ao mesmo tempo), contra 1 + 1 no nível 1: ataques de mais gente ao mesmo tempo sem aumentar o dano de cada um.
5. **Pontos de surgimento.** O salão de hoje tem 15 e faltam **8** (23; regra M5 de `niveis-esboco.md` 7.1 pede 24): em 98 de 294 posições do piso há menos de 3 pontos a 8–14 U do herói, e o bando de 6 nasce quase sempre do mesmo lado: o jogador aprende de onde vem. Com 24, os bandos vêm de todos os lados. É de dados, não de arte.
6. **O Relojoeiro:** na 3ª fase a Hora Parada do herói dura 40% e entra A Hora Dele (8 círculos de 20, o herói anda a 60% e não ataca). É a dificuldade final de verdade; ela já estava escrita.
7. **Vida do herói sem folga** (15 de 200) e dano × 1,2: o erro se paga.

### 8.6 O que fica obsoleto (marcado, não apagado)

**Em `bonecos-e-niveis.md`:**
- **Seção 5 inteira** (os 6 níveis): **[FUTURO]**. 5.1 (formato 2 × 3 + guardião continua, é igual); 5.2 (vivos até 14 só no nível 3); 5.3 (a tabela dos 6 níveis, inclusive as linhas 3, 4 e 5 e o que mudei em × 1,1 e × 1,3 por causa dos perigos de sala); 5.4 (a tabela de tempo e de vida dos 6 níveis; a de 3 níveis é 8.2 e 8.4).
- **Seção 3.4:** linhas 3 (Sineira-Mor), 4 (Gêmeos) e 5 (Mestre do Pêndulo): **[FUTURO]**. A linha 6 (Relojoeiro) passa a ser o nível 3, com **vida 6500**.
- **Seção 3.3:** as fichas de Traça, Lançador de Molas, Afiador, Dá-Corda, Bate-Estaca, Carrilhão, Couraça e Contratempo: **[FUTURO]**, guardadas. As regras 3.2 que citam só os cortados (Dá-Corda, Bate-Estaca, Carrilhão: "Zona máximo 2"; "Contra o tempo, máximo 1") continuam valendo e ficam sem efeito prático por enquanto.
- **Seção 6** ("25 bonecos"): são 10 inimigos mais 3 guardiões. As famílias "Bruto" e "Torre" ficam com 1 e 3 bonecos.
- **Seção 7:** os itens (2) 6 níveis e 45 minutos e (4) "final mais duro" mudam: a tentativa é de 3 níveis e cerca de 25 minutos, dentro do conceito; a decisão de cura é a mesma.
- **Seção 7 (o que o robô mede):** a meta do Estalo "50% a 90% de uma onda no nível 4" vira "no nível 3".

**Em `niveis-esboco.md`:** a seção 6 (perigos): linhas **anel do sino (nível 3 antigo), esteira (4) e pêndulo na fenda (5): [FUTURO]**; valem o **contrapeso (N1)** e a **placa de mola e o vapor (N2)**. A **regra 6.3 sobre "vãos" no piso**: **obsoleta**, porque `hole_set.gd` não faz vão no piso (verificado pelo Diretor Técnico); só entra de novo se o sistema de buraco for escrito. A seção 7: as formas **L, I** e as salas com buraco **[FUTURO]**; para 3 níveis só pilares e obstáculos redondos (7.3 abaixo). A seção 8.3: o molde do salão se chama **`n3_a`** (nível 3), não `n6_a`; o resto fica.
- **Moldes (substitui 7.3 para os 3 níveis):** 12 moldes (4 por nível), mais 12 espelhados, **só com pilares** (e fornalhas e bigornas como pilares de raio maior, a confirmar se o dado de raio vale por pilar): **N1:** S com 5 pilares (o de hoje), G 56 × 22 com 4, S 40 × 32 com 6, S 44 × 30 com 4 em losango. **N2:** S com 3 fornalhas, G com 2 bigornas, S 40 × 32 com 4 pilares e 1 fornalha, G com 4 pilares. **N3:** o salão de hoje com 24 pontos de surgimento e 3 variações de pilares. Cenário novo: **11 desenhos** (N1 5, N2 6), não 28.

### 8.7 O maior risco e o que não foi medido

- **Maior risco: o ganho do herói.** Tudo no nível 3 (a vida do Relojoeiro, o orçamento de 115–135, a folga de 15 de vida) assume que o herói chega com ×1,5 depois de 12 a 18 cartas. Se o ganho real for ×1,3, o Relojoeiro passa de 150 s e a sala de 70 s. Botões: vida do Relojoeiro (5500–7500) e orçamento do nível 3 (105–135). Só o robô com cartas e com a Hora Parada mede.
- **Segundo risco:** o elenco tem **um só pesado**. O nível 3 depende de composição e de marcas para não ficar monótono; se o robô ou uma pessoa achar plano, o Bate-Estaca volta (8.3).
- **Terceiro:** a folga de vida do nível 2 é a menor (9) por causa do vapor e da placa; botão em 8.4.
- **Não verificado:** o que vem do robô (acerto dos perigos, tempo real de 14 inimigos, Estalo) e se o herói pega as cartas na taxa de 6 por nível; se o Pêndulo e o Cuco-Bomba já têm desenho; a conta de créditos do Tripo vem de `production/tripo-plano.md` (valores de referência).
