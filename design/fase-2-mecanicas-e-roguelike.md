# TIMERUSH, fase 2: mecânicas e fator roguelike

**[GD] 01/12/2026.** Pedido do chefe. Base: o código e os dados de hoje (`src/`, `assets/data/`), mais `design/versao-jam.md` e `design/versao-jam-dados.md`. Nada foi rodado; nenhuma pessoa jogou. Tamanhos: **pequeno** = até 1 dia, **médio** = 2 a 3 dias, **grande** = 4 a 5 dias (chute). A troca para ambiente 3D (arte) não mexe nestas regras: tudo é medido em U no plano do chão.

## 1. O que já é roguelike hoje (conferido no código e nos dados)

| Peça | Estado | O que tem de fato |
|---|---|---|
| Salas e ondas | **existe** | 4 salas (`casa_pesos_1` a `4`), 3 ondas cada, a onda seguinte entra por limiar, Tique em bando, elite na sala 4 (`combat_rooms.json`, `combat_room.gd`) |
| Variedade entre tentativas | **pela metade** | Só o ponto de surgimento é sorteado (`combat_room.gd`, `randi()` no conjunto de pontos). A ordem das salas é fixa (`tower.floors`), as ondas são fixas, o cenário usa semente fixa: **toda tentativa é a mesma partida** |
| Cartas | **pela metade (só o encaixe)** | Existem os ganchos (`CombatModifier`, `Hero.equip_modifier`, limpar ao morrer, `schedule_strike` para o Eco) e o `time_factor` do inimigo para Parado e Lento. **Não existem** `cards.json`, nenhuma carta, a tela de oferta nem as vagas no HUD |
| Hora Parada | **pela metade (só o visual)** | O visual está pronto (`src/vfx/hora_parada_*.gd`, trilha C), e os sons também (`sfx_hora_parada_*`). **Não existem** a regra (`hora_parada.gd`), os números (`hora_parada.json`) nem o medidor (`corda_meter.gd`) |
| Vigia (chefe) | **não existe** | Não há `src/boss/`, `boss_vigia.json` nem a arena `mostrador_iv`. Só a fala de morte para o Vigia está pronta (`jam.json`, `death_line_boss`) |
| Morte e recomeço | **existe** | Queda, véu, "Dia {n}.", fala por número de mortes, de pé em 3,5 s, cartas zeradas, mortes salvas (`jam_save.gd`, `run_screens.gd`, `jam.json`) |
| O que fica entre tentativas | **pela metade** | Só o contador do dia e a misericórdia escondida (−7% de dano por morte, até −21%). Nada que o jogador veja como "fiquei mais forte" |
| Elevador e subida | **existe** | Subida entre todas as salas, +20 de vida, dá para pular depois de ver uma vez (`tower_run.gd`) |
| Níveis | **existe 1 de 3** | Só a Casa dos Pesos. O Salão fica em `tower.variants.salao`, só para os testes |
| `time_effects` (som abafado no tempo parado) | **pela metade** | Descrito em `audio_events.json`, mas não está ligado em nada |

## 2. O que falta para "cada tentativa é diferente e eu fico mais forte ou mais esperto"

- **Variedade entre tentativas.** Hoje é zero. Com pouco trabalho, e só com dados:
  - a ordem das salas 2 e 3 é sorteada (a sala 1 é o tutorial e a 4 é a do elite, então essas ficam no lugar);
  - cada sala de 2 a 4 ganha uma 2ª composição de ondas, com o mesmo orçamento (parte 3.5);
  - o Vigia já sorteia os golpes (`versao-jam-dados.md` §4).
  - Isso dá **16 partidas diferentes**, antes mesmo das cartas.
- **Escolha com peso.** Depois de cada sala, o jogador escolhe 1 de 3 cartas com pesos (Nova 3, Melhoria 2, Troca 1, naipe já escolhido ×1,5), como já está escrito. **Risco × recompensa:** cada sala tem um relógio com tempo-alvo (parte 3.6). Quem limpa a sala dentro do tempo recebe a carta escolhida **1 nível acima**. Jogar com pressa arrisca vida e dá poder. É o nome do jogo virando regra.
- **Sinergia entre cartas.** Não entra sistema de combos no jam. A sinergia vem das próprias regras:
  - Mão Ligeira com a Hora Parada: mais golpes em 3 s, então mais Marca;
  - Passo Duplo com a Hora Parada: o jogador se reposiciona entre os parados;
  - Lâmina Corroída com a Badalada Muda: a ferrugem continua corroendo quem está Parado, porque a carta para o inimigo e não o tempo;
  - Badalada Dupla com o relógio: a sala acaba mais rápido.
  - O peso ×1,5 do naipe puxa a partida para um "estilo".
- **O que fica entre tentativas.** Hoje fica o dia, a fala nova do Relojoeiro e a misericórdia escondida. Proposta: a **Oferta da Porta**. A partir da 2ª tentativa, uma oferta de carta **antes** da sala 1, só com cartas Novas. O jogador vê que morrer lhe deu algo. Custa uma chamada da tela de oferta. É decisão do usuário (parte 5).
- **O tempo como identidade.** São três peças, e todas falam de tempo:
  - **Hora Parada:** parar, marcar e soltar;
  - **relógio da sala:** a pressa é recompensada, e **a Hora Parada também para o relógio da sala**;
  - **contador do dia:** morrer é mais um dia.

## 3. Mecânicas que faltam ou estão pela metade

### 3.1 Hora Parada (grande, Diretor Técnico, trilha B, prazo 06/12)
- **Regra:**
  - Com a Corda em 100, Q para o tempo por 3,0 s e gasta a Corda toda.
  - Inimigos, projéteis e avisos congelam; o aviso pausa, não é cancelado. O herói age normalmente e não leva dano. Cada golpe num parado dá 0 de dano e deixa uma Marca com o dano do golpe.
  - No fim (Q de novo ou 3,0 s), o Estalo passa pelos marcados na ordem em que foram marcados e solta todo o dano guardado. A Corda enche com 1,3 × o custo de cada inimigo morto, passa de sala para sala e volta a 100 ao morrer.
- **Dados:** `assets/data/hora_parada.json`, com o bloco já pronto em `versao-jam-dados.md` §5.
- **Aceite (teste automático):**
  - Durante os 3,0 s, nenhum inimigo nem projétil muda de posição, e o herói leva 0 de dano.
  - 8 golpes de combo num alvo, sem cartas, dão 0 de dano durante a parada e **190** no Estalo.
  - No Vigia, o Estalo não passa de **288**.
  - Na volta, nenhum aviso tem menos de 0,5 s, e nenhum aviso novo começa em 0,3 s.
  - Q com a Corda abaixo de 100 emite `denied` e não para nada.
  - Limpar a sala 2 inteira dá 80 ± 3 de Corda.
  - O relógio da sala (3.6) não anda durante a parada.

### 3.2 Cartas: 5 cartas, a tela de oferta e as vagas (médio + médio)
- **Regra:**
  - Há 3 vagas (Ataque, Especial, Esquiva), uma carta em cada. Uma carta nova numa vaga ocupada troca a antiga e entra no nível dela. Há 3 níveis.
  - Depois de cada sala, o jogador escolhe 1 de 3 cartas, pelas regras de oferta de `versao-jam-dados.md` §6.
  - As cartas são Mão Ligeira, Lâmina Corroída, Badalada Dupla, Badalada Muda e Passo Duplo. Morrer zera as cartas.
- **Dados:** `assets/data/cards.json` (novo; o bloco está em `versao-jam-dados.md` §6). Os textos vêm de `locales/`, pelas chaves `card.*`.
- **Donos sugeridos:**
  - **Programador de Gameplay:** os 5 efeitos e os estados Parado e Ferrugem, pelo `CombatModifier`.
  - **Programador Líder:** a tela de oferta, as vagas no HUD e a ligação com a subida.
- **Aceite:**
  - **Simulador:** 10 000 ofertas sorteadas por semente, nunca 2 cartas iguais, no máximo 1 Troca, no máximo 2 do mesmo naipe, nenhuma carta já no nível 3. A primeira oferta tem 3 naipes diferentes e pelo menos 1 de Ataque.
  - **Mão Ligeira N1:** o combo de 3 dura 0,92 s (1,150 × 0,80, com 1 quadro de folga).
  - **Passo Duplo N1:** 2 esquivas seguidas em menos de 0,3 s; a 3ª só depois de 0,9 s.
  - **Badalada Dupla N1:** um 2º acerto 0,8 s depois, no mesmo centro (A6), com 24 de dano. Não sai um 3º acerto.
  - **Badalada Muda N1:** um inimigo comum fica com `time_factor` 0 por 1,5 s, o elite por 0,6 s, e depois fica imune por 2 s. O aviso retoma de onde parou.
  - **Lâmina Corroída N1:** 1 golpe num boneco de teste dá 16 de dano de ferrugem em 4 s (2 a cada 0,5 s). A ferrugem anda no Parado e para na Hora Parada.
  - **Morte:** depois de morrer, `hero.modifiers` fica vazio.

### 3.3 Vigia, o chefe (grande, Diretor Técnico, trilha B, prazo 11/12)
- **Regra:**
  - Tem 2400 de vida e 2 fases. Na fase 1 (de 100% a 50%) usa os golpes A, B e C, com pausa de 2,0 s. Na fase 2 entra o golpe D e a pausa cai para 1,5 s.
  - Sorteia o golpe entre os que servem pela distância e nunca repete o mesmo duas vezes seguidas. Na virada para a fase 2, fica 2,0 s parado.
  - Todo aviso dura pelo menos 0,7 s. A Hora Parada congela o Vigia, com o Estalo limitado a 12% da vida. Ao cair, abre "Continua.".
- **Dados:** `assets/data/boss_vigia.json`, com a ficha golpe a golpe em `versao-jam-dados.md` §4. A arena `mostrador_iv` entra em `combat_rooms.json`, e a chave de ligar é `tower.floors`.
- **Aceite:**
  - Nenhum aviso tem menos de 0,7 s.
  - Em 200 golpes sorteados, nenhum se repete em seguida.
  - Na virada, 2,0 s sem nenhum golpe.
  - O robô de esquiva 70% vence em 80 a 120 s, perdendo de 40 a 60 de vida.
  - `boss_defeated` abre a tela final.
- **Queda segura:** a sala 4 é o final.

### 3.4 `time_effects`, o som do tempo parado (pequeno, Diretor Técnico no bloco B de `audio_director.gd`, com o Diretor de Áudio conferindo)
- **Regra:**
  - Quando a Hora Parada começa, a música e o ambiente ficam abafados: passa-baixa de 900 Hz e tom 0,85, entrando em 0,08 s.
  - Quando ela termina, o som volta em 0,08 s.
  - Os avisos e os efeitos sonoros nunca são abafados. O estado Parado da carta não abafa nada, porque é só um alvo.
- **Dados:** `audio_events.json`, bloco `time_effects` (já existe).
- **Aceite:**
  - No sinal `started`, o efeito dos barramentos Music e Ambience liga em até 0,1 s. No sinal `ended`, desliga.
  - O barramento Warnings não tem efeito nenhum o tempo todo.

### 3.5 Sorteio da tentativa: semente, ordem e variantes (pequeno, Programador Líder; semente e teste com o Programador de Ferramentas e Testes)
- **Regra:**
  - Cada tentativa nasce com uma semente. Tudo o que a partida sorteia sai dela: a ordem das salas, a variante de ondas, as ofertas de carta e os pontos de surgimento.
  - As salas 2 e 3 trocam de lugar com 50% de chance.
  - Cada sala de 2 a 4 usa a composição A ou a B, com 50% de chance cada.
- **Dados:**
  - Em `combat_rooms.json`: `tower.shuffle: [[1, 2]]` (os índices de `floors` que podem trocar) e, em cada sala, `wave_variants: [ <ondas B> ]`. Sem esse campo, a sala usa `waves`, como hoje.
  - A semente fica no log, e `--seed=N` repete a partida.
  - A onda 1 (as sentinelas) é sempre a da variante A, com as mesmas posições; as variantes mudam só as ondas 2 e 3.

  | Sala | Variante B: ondas 2 e 3 | Orçamento |
  |---|---|---|
  | 2 ("atiradores") | 2 CC + 2 At + 6 T · 2 CC + 3 At + 8 T | 12 + 22 + 28 = **62** |
  | 3 ("enxame") | 3 CC + 1 At + 8 T · 2 CC + 2 At + 6 T + 8 T | 12 + 24 + 30 = **66** |
  | 4 ("elite") | 2 CC + 3 At + 6 T · elite + 1 CC + 2 At + 6 T | 12 + 26 + 30 = **68** |

  Custos: CC (Corda-Curta) 4, At (Atirador) 4, T (Tique) 1, elite 12.
- **Aceite:**
  - A mesma semente gera a mesma partida (ordem, variantes e as 4 ofertas) em 2 rodadas.
  - Em 1000 sementes, cada ordem e cada variante sai entre 45% e 55% das vezes.
  - A sala 1 é sempre a primeira e a sala 4 a última.

### 3.6 Relógio da sala, "Na hora" (pequeno, Programador de Gameplay; HUD com o Programador Líder)
- **Regra:**
  - O relógio de cada sala começa quando os inimigos são soltos (fim do `arrival_hold`), para durante a Hora Parada e termina com o último inimigo morto.
  - Se terminar dentro do tempo-alvo, a carta escolhida na oferta seguinte entra **1 nível acima** (no máximo 3), e a tela de oferta mostra "Na hora".
  - Fora do tempo não há castigo nenhum.
- **Dados:** em `combat_rooms.json`, cada sala tem `par_seconds`: sala 1 com **45**, salas 2 e 3 com **45**, sala 4 com **50**. É um botão de ±10 s. Com o relógio de hoje, o robô de esquiva 60% e sem cartas fez de 22 a 36 s; quem nunca jogou deve levar uns 60 s.
- **Aceite:**
  - O relógio não anda no `arrival_hold` nem na Hora Parada.
  - Com 44,9 s a carta escolhida sobe 1 nível; com 45,1 s, não sobe.
  - Mão Ligeira N2 (porque escolhida "na hora") também respeita o máximo N3.
  - **Meta de jogo a medir:** quem joga pela 1ª vez bate o tempo em 0 ou 1 sala; na 3ª tentativa, em 2 ou mais.

## 4. Prioridade para o jam (envio 15/12; hoje é 01/12)

★ marca as 3 coisas que mais aumentam o fator roguelike com menos trabalho.

| # | Item | Tamanho | Dono sugerido | Prazo | Se o tempo acabar |
|---|---|---|---|---|---|
| 1 | Hora Parada (3.1) + `time_effects` (3.4) | grande + pequeno | Diretor Técnico | 06/12 | Plano B: 2 s parado, sem Marca. Nunca sai inteira |
| 2 | ★ **Sorteio da tentativa: semente, ordem e variantes** (3.5) | pequeno | Programador Líder (código) · Programador de Ferramentas e Testes (semente, `--seed`, teste de 1000 sementes) | 05/12 | Fica só a troca de ordem das salas 2 e 3 |
| 3 | ★ **Cartas: 5 efeitos + oferta 1 de 3 com pesos + vagas** (3.2) | médio + médio | Programador de Gameplay (efeitos e estados) · Programador Líder (tela e HUD) | 10/12 | Ficam 3 cartas (saem Lâmina Corroída e Badalada Muda). A oferta nunca sai |
| 4 | ★ **Relógio da sala "Na hora"** (3.6) | pequeno | Programador de Gameplay · Programador Líder (HUD) | 11/12 | Fica só o relógio na tela, sem recompensa; ou sai inteiro |
| 5 | Robô que usa Q e escolhe cartas, e o simulador de ofertas | médio | Programador de Ferramentas e Testes | 09/12 | Fica só o simulador de ofertas |
| 6 | Vigia (3.3) | grande | Diretor Técnico | 11/12 (aviso em 08/12) | Sai a fase 2; depois, o Vigia inteiro (a sala 4 vira o final) |
| 7 | Oferta da Porta (parte 2, se o usuário disser sim) | pequeno | Programador Líder | 12/12 | Sai |
| 8 | Se sobrar tempo: 6ª carta (Golpe Arrastado), contrapeso, Sineiro | médio cada | — | — | Fora |

**Ordem de corte se atrasar:** 8 → 7 → a recompensa do 4 → as variantes B do 2 → 2 cartas do 3 → a fase 2 do Vigia → o Vigia. **Nunca cortar:** a Hora Parada (no mínimo o plano B), a oferta de carta (no mínimo 3 cartas), a semente e o contador do dia.

**Divisão de arquivos:** `production/versao-jam-trilhas.md` continua valendo. O Programador de Gameplay grava `src/cards/*` e `cards.json` dentro da trilha A, com o Programador Líder dizendo onde.

## 5. Decisões do usuário (com a minha recomendação)

**Decidido pelo chefe em 01/12, pelo pedido do usuário de "fator roguelike"** (o usuário pode mudar depois):
- O sorteio da tentativa, a Oferta da Porta e o relógio "Na hora" **entram**.
- O corte entre o Vigia e as cartas **só vai ao usuário se faltar tempo**, com a recomendação de manter as cartas.

As regras foram passadas para `versao-jam.md` (partes 1, 2, 5 e 6). Os dados e os testes estão em `versao-jam-dados.md`, §2.1 e §6 (regras 7 e 8).

1. **O que fica entre tentativas:** a Oferta da Porta (uma carta antes da sala 1 a partir da 2ª tentativa) ou nada visível. **Recomendo a Oferta da Porta:** custa pouco e mostra que morrer rende algo.
2. **Relógio da sala com tempo-alvo** (pressa dá a carta 1 nível acima, sem castigo): sim ou não. **Recomendo sim:** é o "RUSH" do nome e cria risco × recompensa. Fica com a Hora Parada parando o relógio.
3. **Se faltar tempo, o que sai primeiro: o Vigia ou as cartas.** **Recomendo manter as cartas e cortar o Vigia:** sem cartas o jogo não é roguelike; sem o Vigia, a sala 4 com o elite vira o final.

## 6. O que não conferi

- Nada disto foi rodado. Os tempos-alvo vêm do robô de esquiva 60% sem cartas, não de pessoas.
- Não conferi se 16 partidas diferentes mais 4 ofertas *parecem* diferentes para quem joga. Isso precisa das 3 pessoas de teste.
- Os tamanhos e prazos são chute. A capacidade dos 2 programadores novos é desconhecida.
