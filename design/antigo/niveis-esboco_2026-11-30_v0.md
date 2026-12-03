# Os seis níveis da torre (esboço v0)

**Situação: esboço do chefe, de 30/11/2026, a pedido do usuário. Nada aqui está desenhado nem programado.** Base: `design/bonecos-e-niveis.md` (inimigos, guardiões e números do [2] Game Designer), `design/narrativa.md` e `design/direcao-de-arte.md`, seção 6.

## 0. O que o usuário decidiu (30/11/2026)

- **O salão que já existe (azul-noite, janelas com lua, o relógio grande no piso) é o último nível: o do Relojoeiro.**
- Os outros níveis precisam de esboço.
- Podem ser montados de forma procedural (o jogo sorteia) ou de outra forma, desde que conversem com a história.

Isso muda o esboço anterior, que punha o salão como nível 1. Os inimigos, os guardiões e os números de cada nível **não mudam**: só os lugares.

## 1. A ideia que amarra tudo: subir a torre é atravessar o dia

A história já diz: o Relojoeiro não parou o tempo, **prendeu o dia**; a torre vive o mesmo dia em laço, e quando o herói morre o relógio volta.

Proposta:

1. **Cada nível é uma parte do dia preso.** O herói entra de madrugada, pelo pé da torre, e sobe até a meia-noite, que é onde o Relojoeiro mora e onde o dia volta ao começo. O salão que já existe é azul-noite com lua nas janelas: já é a meia-noite.
2. **Cada nível tem a sua luz.** Madrugada cinza, manhã dourada, meio-dia claro, tarde âmbar, crepúsculo violeta, meia-noite azul. O jogo deixa de ser uma tela azul só, e o jogador sabe em que nível está sem ler nada.
3. **Cada guardião é uma peça do relógio** e guarda uma hora. Derrubar o guardião solta aquela hora.
4. **As horas soltas aparecem no salão do Relojoeiro.** O relógio grande do piso do último nível acende um número para cada guardião vencido naquela subida. O jogador chega lá e vê o que fez.
5. **Por que as salas mudam a cada tentativa:** cada sala é uma plataforma pendurada por correntes dentro da torre oca (isso já está no guia de arte). Quando o herói morre, o dia volta, a torre **dá corda de novo** e as plataformas trocam de lugar. O sorteio do jogo vira parte da história.

A ordem das peças do relógio, de baixo para cima, segue um relógio de torre de verdade: pesos embaixo, a mola, os sinos, o escape, o pêndulo pendurado lá do alto, e o mostrador no topo.

## 2. Os níveis

| Nível | Lugar | Parte do dia | Peça do relógio | Guardião | Existe? |
|---|---|---|---|---|---|
| 1 | **Casa dos Pesos** | madrugada, até o primeiro clarão | pesos, correntes e guinchos | o Vigia da Quarta Hora | Não. Reaproveita guincho, contrapeso e correntes já desenhados |
| 2 | **Casa das Molas** | manhã | a mola que dá força | o Ferreiro das Molas | Não |
| 3 | **O Carrilhão** | meio do dia | os sinos que batem as horas | a Sineira-Mor | Não |
| 4 | **Oficina dos Autômatos** | tarde | o escape (o tique-taque) | os Gêmeos do Escapamento | Não |
| 5 | **Câmara do Pêndulo** | crepúsculo | o pêndulo que marca o ritmo | o Mestre do Pêndulo | Não |
| 6 | **Salão da Meia-Noite** | meia-noite | o mostrador, visto por dentro | o Relojoeiro | **Sim: é o salão de hoje** |

Os nomes são provisórios. As horas de cada nível e a ligação de cada guardião com o Relojoeiro são do [2] Diretor de Narrativa.

### Nível 1: Casa dos Pesos

- **Onde:** o pé da torre. Pedra bruta, vigas de madeira, cordas e correntes grossas subindo para o escuro. Parece porão.
- **Luz:** cinza-azulada e fria, com frestas de ouro pálido vindo do alto. No fim do nível, o primeiro clarão.
- **O que a sala faz:** **contrapesos que descem.** Uma sombra redonda aparece no chão, cresce por 1,2 s e o peso bate (raio 1,6 U, 15 de dano, fere inimigos também). O peso fica 4 s no chão como obstáculo e sobe.
- **Com o tempo parado:** o peso para no ar. Dá para passar por baixo, ou para empurrar inimigo para a sombra.
- **Inimigos:** Tique, Corda-Curta, Atirador, Pêndulo, Sineiro.
- **Guardião:** o Vigia, numa sala redonda com o mostrador da quarta hora (a sala já escrita).
- **História:** é o primeiro autômato que o Relojoeiro deu corda. Quem chega à quarta hora é devolvido ao começo do dia: é ele que faz isso.
- **Arte:** a mais barata. Paredes e pisos do kit de hoje com outra cor, mais 5 desenhos novos (piso de pedra bruta, parede com vigas, peso grande, guincho de chão, monte de corda).

### Nível 2: Casa das Molas

- **Onde:** a forja onde se enrola a mola-mestra. Bigornas, moldes, fornalhas, vapor.
- **Luz:** dourada de manhã pelas janelas, com o laranja das fornalhas. Cuidado para o laranja não se confundir com o vermelho de perigo: decisão do [2] Diretor de Arte.
- **O que a sala faz:** **placas de mola** no chão (quem pisa é jogado 4 U na direção da seta, herói ou inimigo, sem dano) e **respiros de vapor** que ligam e desligam (aviso de 1,0 s, 8 de dano por segundo).
- **Com o tempo parado:** placas e vapor param. O inimigo marcado em cima de uma placa é lançado quando o tempo volta.
- **Inimigos:** Tique, Corda-Curta, Mola, Cuco-Bomba, Escudeiro, Pêndulo.
- **Guardião:** o Ferreiro das Molas.
- **História:** é ele quem dá força ao relógio. Enquanto a mola estiver enrolada, o dia não acaba.
- **Arte:** 6 desenhos novos (piso de chapa quente, parede de tijolo de forno, fornalha, bigorna, placa de mola, molde).

### Nível 3: O Carrilhão

- **Onde:** a casa dos sinos. Arcos abertos para o céu, sinos de todos os tamanhos pendurados, cordas, passarelas de pedra.
- **Luz:** a mais clara do jogo. Céu pálido atrás dos arcos, vento, poeira no ar.
- **O que a sala faz:** **o sino grande bate a hora.** A cada 12 s um anel sai do sino e atravessa a sala (igual ao do Sineiro: passa rápido, pede esquiva no tempo certo). O badalo balança antes: é o aviso.
- **Com o tempo parado:** o anel para no ar e vira uma parede de luz que se atravessa andando.
- **Forma das salas:** compridas e com vãos no piso (passarelas). É onde os inimigos de longe mais incomodam.
- **Inimigos:** Traça, Atirador, Afiador, Lançador de Molas, Engraxador, Bate-Estaca.
- **Guardião:** a Sineira-Mor.
- **História:** é ela que anuncia as horas. Enquanto ela bater sempre as mesmas, ninguém percebe que o dia se repete.
- **Arte:** 6 desenhos novos (piso de pedra clara, arco aberto com céu, sino grande, sino pequeno, corda com nó, passarela).

### Nível 4: Oficina dos Autômatos

- **Onde:** onde os inimigos são feitos. Bancadas com bonecos pela metade, braços pendurados em ganchos, esteiras levando peças.
- **Luz:** âmbar de fim de tarde, cortada por poeira. Sombras compridas.
- **O que a sala faz:** **esteiras** no chão (carregam quem está em cima a 2 U por segundo) e **bonecos de bancada** que o Dá-Corda pode acordar no meio da luta.
- **Com o tempo parado:** as esteiras param. O herói anda livre, e os inimigos marcados em cima delas são carregados quando o tempo volta.
- **Inimigos:** Mola, Escudeiro, Sineiro, Ampulheta, Dá-Corda, Carrilhão.
- **Guardião:** os Gêmeos do Escapamento.
- **História:** o escape é a peça que faz o tique-taque: um lado solta, o outro prende. Os Gêmeos são isso em forma de gente. É aqui que o herói vê de onde vêm os autômatos.
- **Arte:** 6 desenhos novos (piso de tábua com trilho, parede de prateleiras, bancada, esteira, boneco pela metade, gancho com braço).

### Nível 5: Câmara do Pêndulo

- **Onde:** logo abaixo do salão do Relojoeiro, onde o pêndulo gigante está pendurado. As salas são plataformas estreitas sobre o vão da torre.
- **Luz:** violeta de crepúsculo, com o último ouro baixo nas bordas.
- **O que a sala faz:** **o pêndulo cruza a sala** a cada 6 s, numa faixa de 3 U marcada o tempo todo por uma sombra (20 de dano, joga longe, fere inimigos).
- **Com o tempo parado:** o pêndulo para. É a hora de cruzar a sala ou de deixar os inimigos marcados na faixa.
- **Inimigos:** Traça, Afiador, Cuco-Bomba, Engraxador, Ampulheta, Couraça de Ferro, Contratempo.
- **Guardião:** o Mestre do Pêndulo.
- **História:** o pêndulo é o que marca o ritmo do dia preso. Aqui o tempo do herói começa a falhar: o Contratempo fica mais rápido quando ele para o tempo.
- **Arte:** 5 desenhos novos (piso de grade de ferro, haste do pêndulo, peso do pêndulo, corrimão, parede com o vão atrás).

### Nível 6: Salão da Meia-Noite (o que já existe)

- **Onde:** o topo. O salão azul-noite, com a lua nas janelas e o relógio grande no piso.
- **O que a sala faz:** nenhum inimigo novo, todos os anteriores, mais marcas douradas. O relógio do piso mostra as horas que o herói soltou.
- **Guardião:** o Relojoeiro. Na última fase ele para o tempo do herói.
- **Arte:** pronta. Falta só acender os números do relógio do piso (efeito da engine).

## 3. Sorteado ou feito à mão: os dois

Proposta: **as formas das salas são feitas à mão; a ordem, os inimigos e os enfeites são sorteados.** É o jeito do Hades (citado de memória, não conferido) e é o que o nosso jogo já está pronto para fazer.

### O que já existe e se reaproveita

- As salas já são **dados**, não cenas: `assets/data/combat_rooms.json` guarda tamanho, pilares, pontos de surgimento, ondas, cor e **semente** de cada sala.
- Os enfeites já são espalhados por semente (`assets/data/scenery_kits.json`, um kit por tipo de torre).
- O piso já aceita **vãos** (`src/gameplay/hole_set.gd`): dá para fazer passarela e sala em L sem arte nova.
- A compra de inimigos por orçamento já está escrita em `bonecos-e-niveis.md`, seção 5.

### O que falta escrever (código nosso, em cima do que existe)

| Peça | O que faz | Tamanho estimado |
|---|---|---|
| Moldes de sala | Arquivo de dados com 4 formas por nível: tamanho, vãos, pilares, lugares de perigo, portas. Cada molde também serve espelhado | 24 moldes (20 novos) |
| Sorteador da subida | Com uma semente, escolhe os moldes de cada andar, espelha ou não, e monta o registro da sala no formato que o jogo já lê | cerca de 150 linhas |
| Diretor de ondas | Compra inimigos com o orçamento do nível e as regras de composição do Game Designer | cerca de 150 linhas |
| Perigos de sala | Peso, placa de mola, vapor, anel do sino, esteira, pêndulo. Todos andam no relógio `cenario` do ADR-0004, por isso param com o tempo | um por nível |
| Portas com prêmio | Duas saídas por sala, cada uma mostrando o naipe da próxima carta | depois |

### O que é sempre igual (feito à mão)

- A primeira sala de cada nível: apresenta o inimigo novo e o perigo da sala, sozinhos.
- A sala do guardião.
- A subida de elevador, onde a luz troca para a da próxima parte do dia.

### Código aberto olhado

| Projeto | Licença | Serve? |
|---|---|---|
| [Gaea](https://github.com/gaea-godot/gaea) | MIT, GDScript, ativo em 2026 | Feito para mapa de quadradinhos gerado por ruído. As nossas salas são pintadas à mão e montadas por peças. **Só a ideia** de gerador com semente e etapas em fila |
| [godot-constraint-solving](https://github.com/AlexeyBond/godot-constraint-solving) (WFC) | MIT, GDScript | Monta mapa de quadradinhos por regras de vizinhança. **Não serve** para sala de arena; pode servir um dia para espalhar enfeites |
| [SmartShape2D](https://github.com/SirRamEsq/SmartShape2D) | MIT, GDScript, ativo em 2026 | Desenha chão e borda ao longo de uma forma livre. **A avaliar** pelo Diretor Técnico para as passarelas e bordas de vão |

Licenças e datas vistas no GitHub em 30/11/2026. Não li o código nem testei na nossa versão do Godot: isso é do [2] Diretor Técnico.

### Duas formas de sortear, as duas ligadas à história

- **A. A torre dá corda de novo (recomendada):** cada tentativa tem uma semente nova. Mesmo jogo, salas em outra ordem.
- **B. O mesmo dia:** a semente só muda quando o herói derruba um guardião pela primeira vez. Até lá, o dia se repete igual, e o jogador aprende o caminho como quem revive o mesmo dia. Mais forte na história, menos variado.

É a mesma máquina; muda uma linha. Dá para lançar com A e ter B como modo.

## 4. Quanto de arte isso pede

| Nível | Peças do kit de hoje com outra cor | Desenhos novos | Peça grande em 3D (opcional) |
|---|---|---|---|
| 1 Casa dos Pesos | paredes, pilar, correntes, guincho, contrapeso | 5 | não precisa |
| 2 Casa das Molas | pilar, canos, rodapé | 6 | fornalha |
| 3 O Carrilhão | pilar, correntes | 6 | sino grande |
| 4 Oficina | caixotes, autômato sentado e caído, engrenagens | 6 | não precisa |
| 5 Câmara do Pêndulo | parede alta, correntes, o pêndulo do poço do elevador | 5 | peso do pêndulo |
| 6 Salão da Meia-Noite | tudo pronto | 0 | — |
| **Total** | | **28 desenhos** | até 3 (75 créditos do Tripo, da reserva) |

- Os 28 desenhos são do Ilustrador, sem custo, e passam pelo `arte_qc.py`.
- A troca de cor das peças de hoje é de bancada, com a ferramenta que já regradeou o salão (`tools/arte_conserta.py`).
- Ordem sugerida: nível 1 primeiro (o mais barato, e é o que o jogador vê primeiro), depois 2, e assim por diante.

## 5. Em aberto

- Nomes dos lugares e a hora de cada nível: Diretor de Narrativa.
- Cor de cada nível sem brigar com o vermelho de perigo e o ciano do tempo: Diretor de Arte.
- Números dos perigos de sala (dano, tempo, alcance): Game Designer. Os deste arquivo são chute do chefe.
- Se os perigos e os moldes cabem no que o jogo aguenta: Diretor Técnico.
- Semente nova a cada tentativa (A) ou o mesmo dia (B): usuário.
- O nível 1 de hoje, em `combat_rooms.json`, é o salão azul. Quando o nível 1 novo existir, o salão passa a ser o nível 6 nos dados.
