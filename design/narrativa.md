# Narrativa: Torre das Horas

Dono: [2] Diretor de Narrativa. Documento curto (rota leve). O que está aqui é decisão da narrativa; o que muda o conceito vai ao usuário pelo chefe. Versões anteriores em `design/antigo/`: `narrativa_2026-11-30_v1.md`, `_v2.md` (antes da torre de 3 níveis), `_v3.md` (antes da história do jam) e `_v4.md` (antes da v2 do jam).

## Premissa (provisória, a partir de `design/game-brief.md`)
- O Relojoeiro não parou o tempo: **prendeu o dia**. A torre vive o mesmo dia em laço, de meia-noite a meia-noite. Os ponteiros andam, mas quando chegam de novo à meia-noite, tudo volta ao começo. Por isso a morte do herói "volta o relógio" e o dia recomeça.
- **Quem faz o dia voltar é o Relojoeiro, à meia-noite, no topo.** Os guardiões não devolvem ninguém: cada um mantém a sua hora batendo igual, todo dia. (Corrige a versão 1, que punha o Vigia devolvendo o herói na quarta hora.)
- **Por que ele prendeu o dia (proposta, a confirmar com o usuário pelo chefe):** a corda da torre estava no fim. À meia-noite daquele dia o relógio ia parar para sempre, e o Relojoeiro, que é feito de corda como as suas máquinas, pararia junto. Ele preferiu viver o mesmo dia para sempre a ver aquele dia acabar.
- As cartas do herói usam o mesmo poder do Relojoeiro (acelerar, parar, voltar, enferrujar). Cada vez que o herói dobra o tempo, a máquina da torre sofre.
- Subir a torre é atravessar o dia: cada nível é uma parte do dia e termina numa hora, guardada por um guardião. Derrubar o guardião **solta** aquela hora: ela deixa de bater igual.

## Torre de 3 níveis (vale agora; decisão do usuário de 30/11/2026: "vamos nos limitar a 3 niveis")

Os níveis escolhidos pelo chefe: 1 Casa dos Pesos, 2 Casa das Molas, 3 Salão da Meia-Noite. A espinha é a mesma: subir a torre é atravessar o dia preso. O dia agora tem três partes: **madrugada, dia e noite**. As duas casas de baixo mostram a mesma coisa: a corda da torre está no fim. O final paga isso.

### As horas
| Nível | Lugar | Parte do dia | Hora | Guardião | Parte do Relojoeiro |
|---|---|---|---|---|---|
| 1 | Casa dos Pesos | madrugada (andar A noite funda, andar B perto do clarão) | **IV** (4h, o primeiro clarão) | o Vigia da Quarta Hora | **os olhos** |
| 2 | Casa das Molas | o dia inteiro (andar A manhã, andar B tarde) | **VI** (18h, o pôr do sol) | o Ferreiro das Molas | **o braço e o coração** |
| 3 | Salão da Meia-Noite | noite | **XII** (meia-noite) | o Relojoeiro | **a vontade** |

- **A Casa das Molas deixa de ser VIII e passa a VI.** Ela é o dia inteiro: a mola-mestra dá força ao dia do clarão ao pôr do sol, e quando a luz vai embora o Ferreiro a enrola de novo para a noite chegar. Assim a torre não pula o dia.
- **O crepúsculo e a noite passam na última subida de elevador:** a luz vai do âmbar ao violeta e chega ao azul do salão. É só cor na engine, sem nível nem desenho novo.
- **Cada andar ganha a sua luz** (troca de cor no cenário, sem arte nova): no nível 1, azul funda e depois cinza com fresta de ouro; no nível 2, dourado de manhã e âmbar de tarde.

### O que fica com cada guardião
- **Vigia, os olhos:** vigia o fim da noite e, a cada clarão (IV), ergue de novo os pesos que dão corda à torre.
- **Ferreiro, o braço e o coração:** a mola-mestra bate dentro da forja acesa no peito dele (a "forja na barriga" do desenho do [2] Game Designer). É a força que move o dia; quando a mola afrouxa ao pôr do sol (VI), ele a reforja. Ele absorve o coração; o ritmo do pêndulo fica de fora.
- **Relojoeiro, a vontade:** segura os ponteiros sobre o XII. Fica com a voz e as mãos que eram da Sineira e dos Gêmeos: ele mesmo bate a meia-noite e monta os autômatos. Nada disso pede golpe novo: é só história.
- **[Superado pela "História do jam": o sino distante virou a 13ª batida.]** **Gancho de continuação, sem promessa:** quando o Relojoeiro para e tudo cala, um sino distante bate uma vez, em algum lugar da torre que o herói não subiu. Custo: um som (decisão do [2] Diretor de Áudio). As casas guardadas (Sinos, Oficina, Pêndulo) continuam na seção "Os seis níveis".

### O que o herói descobre (uma por nível, contada pelo cenário)
| Nível | Descoberta principal | Enfeite pequeno a mais (no máximo 1 por nível; o custo quem decide é o [2] Diretor de Arte) |
|---|---|---|
| 1 Casa dos Pesos | os pesos quase no chão e as paredes com milhares de riscos iguais (decalques), que aumentam a cada tentativa | nenhum: os riscos já bastam |
| 2 Casa das Molas | a mola-mestra rachada e remendada mil vezes | **monte de pesos e sinos à espera do fogo**, ao lado da fornalha: a torre derrete as próprias peças para durar mais um dia (vem dos "autômatos feitos de peças da torre"). Pode reaproveitar o contrapeso que já existe |
| 3 Salão da Meia-Noite | o próprio Relojoeiro tem uma chave de corda nas costas, quase parada | **o livro de horas** aberto num atril, com a mesma data em todas as páginas (1 peça nova) |
| Última subida | — | **o pêndulo do poço parado, preso por correntes** (vem do "pêndulo freado"): o pêndulo da subida já existe, a engine só não o balança na última vez |

### O relógio do piso do Salão
- **Na chegada:** os ponteiros estão juntos no XII, tremendo. Acendem, em ouro, o **IV** e o **VI**, um de cada vez, quando o herói pisa no salão. Entre eles, o arco do mostrador de IV a VI se enche de ouro: é o dia que o herói atravessou. O resto do mostrador fica escuro, porque a noite ainda é do Relojoeiro.
- **Durante a luta:** a cada fase vencida, o ponteiro dos minutos escorrega um traço além do XII e volta. Na 3ª fase (A Hora Dele) o mostrador esfria para sépia com a tela.
- **[Superado pela "História do jam": não amanhece, bate treze.]** **Na vitória:** os ponteiros passam do XII com um tique alto; é meia-noite e um minuto pela primeira vez. O ouro se apaga, a lua desce nas janelas e entra uma luz de amanhecer que não é o cinza da Casa dos Pesos. A chave do Relojoeiro gira solta para trás e ele para, sentado no meio do mostrador. Silêncio, e o sino distante bate uma vez.
- **Na morte:** o ouro se apaga de uma vez e os ponteiros correm de volta para a meia-noite de antes; o dia recomeça.

### O final
- **Continua valendo, e fica mais forte com 3 níveis:** as duas casas de baixo contam a mesma coisa (os pesos no chão, a mola remendada), e o salão revela por quê: a corda da torre, e a do Relojoeiro, acabaria naquela meia-noite. Segue à espera da resposta do usuário.
- **[Ajustado pela "História do jam"]** O motivo continua, com uma camada a mais: quando a corda acaba, o relógio não para, bate treze.

## História do jam (vale agora; pedido do usuário de 30/11/2026: gancho, "o meio do jogo, nem o início nem o fim")

Base: a proposta do chefe em `design/historia-vibejam.md`, aceita no essencial. Fica: começar no meio ("Dia 4.381"), os riscos feitos pelo próprio herói, um dia a mais a cada morte, as duas casas mostrando que a torre está acabando, o Relojoeiro cego (os olhos dele são o Vigia), "De novo você.", a luta inteira e o relógio que bate **treze** ao vencer, com o XIII aceso e uma porta que não existia. Troca: a última fala e a linha a mais da tela final.

### Fecha com a torre de 3 níveis e com o motivo?
Sim, com três ajustes:
- **O motivo fica de pé e ganha uma lógica interna (só para o time):** o Relojoeiro sabia que, quando a corda da torre acabasse, o relógio não pararia: bateria uma hora a mais. Por isso ele segurou os ponteiros no XII e repetiu o dia. A corda dele acabaria junto; vencê-lo é soltar a hora que ele segurava.
- **O amanhecer da vitória sai** (linhas 44 e 70 desta página, marcadas). Depois da vitória a luz não muda para dia: o salão fica no azul da meia-noite e a única luz nova é a da porta.
- **O sino distante (linha 31) é a 13ª batida.** Não há outro sino depois.
- **Contradição em outro arquivo:** `design/bonecos-e-niveis.md`, linha 210, descreve o Relojoeiro com "uma lupa no olho". Cego e com lupa só fecha se for de propósito: a lupa continua no rosto, com a lente rachada e escura, sem olho atrás. Decisão de desenho do [2] Diretor de Arte. Sem tapa-olho (ver "Obras citadas").

### Decisões
- **O herói não fala.** Nenhuma fala, nenhum nome. A voz dele são os riscos na parede; quem fala com ele é o Relojoeiro. Menos texto, menos tradução, e o "De novo você." pesa mais sobre um herói calado.
- **O dia inicial é 4.381.** Fica o número do chefe: 12 anos de 365 dias são 4.380, então o dia 4.381 é o primeiro dia do 13º ano. É segredo do time; o jogo nunca explica.
- **O contador:** um número por save. Começa em 4.381 na primeira partida e sobe 1 a cada morte, junto com um risco novo na parede do pé da torre. Vencer não zera.
- **A última fala é "Eu segurava a porta. Agora é você."** Troquei "Eu não prendia o dia. Eu segurava a porta." por dois motivos. Dentro do jogo ninguém diz que ele "prendia o dia", então negar isso responde a uma pergunta que o jogador não fez. E "Agora é você" deixa uma pergunta nova (segurar o quê? contra o quê?) e liga o herói calado ao que vem depois.
- **Os guardiões não falam.** O Vigia e o Ferreiro são máquinas sem boca. Aparecem só com o letreiro e contam pelo corpo (o Vigia espera o herói parado, como quem já o conhece).

### O que acontece na vitória
1. O Relojoeiro cai de joelhos junto do XII, de costas para a parede lisa, e solta a ponta dos ponteiros. **(v2: era "no meio do mostrador"; ver "v2 do jam".)**
2. Os ponteiros passam do XII. O relógio bate, sem texto na tela: dez, onze, doze... e uma batida a mais.
3. Entre o XII e o I do piso acende, em ouro frio, um número que nenhum relógio tem: **XIII**. Na parede lisa, para onde o XIII aponta, uma linha de luz fria desenha uma porta que não estava lá. Pelo vão sai só luz fria, sem forma nenhuma.
4. A chave de corda nas costas do Relojoeiro gira solta para trás. Ele diz a última fala (F8) e para.
5. Tela: F9 e F10.
- Porta e XIII como efeito da engine ou desenho: [2] Diretor de Arte. As 13 batidas: [2] Diretor de Áudio.

### Roteiro do jam (bloco para a [2] Líder de Localização)
`{n}` é o número do dia, com separador de milhar do idioma (4.381 em português, 4,381 em inglês). Os letreiros dos guardiões já são nomes definidos (`design/narrativa.md`, níveis); repito aqui para entrarem na tabela de texto.

**Falas e textos de tela (10):**

| Id | Onde aparece | Texto | Letras |
|---|---|---|---|
| F1 | Abertura (tela preta, uma badalada) e depois de cada morte | Dia {n}. | 8 |
| F2 | Letreiro ao entrar na Casa dos Pesos | Casa dos Pesos · IV | 19 |
| F3 | Letreiro do guardião do nível 1 | O Vigia da Quarta Hora | 22 |
| F4 | Letreiro ao entrar na Casa das Molas | Casa das Molas · VI | 19 |
| F5 | Letreiro do guardião do nível 2 | O Ferreiro das Molas | 20 |
| F6 | Letreiro ao entrar no Salão (e do guardião) | O Relojoeiro · XII | 18 |
| F7 | Relojoeiro, ao começar a 3ª fase (A Hora Dele) | Esta hora ainda é minha. | 24 |
| F8 | Relojoeiro, última fala, na vitória | Eu segurava a porta. Agora é você. | 34 |
| F9 | Tela final, linha 1 | Continua. | 9 |
| F10 | Tela final, linha 2 | Dia {n}. A porta está aberta. | 29 |

**Falas do Relojoeiro ao ver o herói chegar (8; uma por chegada, pela contagem de mortes no save):**

| Id | Mortes no save | Texto | Letras |
|---|---|---|---|
| R1 | 0 | De novo você. | 13 |
| R2 | 1 a 2 | Seus passos estão mais pesados hoje. | 36 |
| R3 | 3 a 5 | Você risca a parede. Eu escuto daqui. | 37 |
| R4 | 6 a 9 | Mais um dia. Eu também estou cansado. | 37 |
| R5 | 10 a 14 | Os pesos quase no chão. Você viu? | 33 |
| R6 | 15 a 24 | Você nunca pergunta o que eu seguro. | 36 |
| R7 | 25 ou mais | Um dia você vai vencer. Tenho medo disso. | 41 |
| R8 | Logo depois de morrer para ele (vale sobre as outras) | Quase. Você sempre chega quase. | 31 |

- R1 vale também para quem nunca morreu: o jogo começa no meio, então "de novo" é verdade mesmo na primeira vez.
- Ele é cego: as falas falam de som e de cansaço, nunca do que ele vê.
- Todas têm até 60 letras e nenhuma usa gíria ou trocadilho; dá para traduzir palavra por palavra.

### Proibido mostrar no jam (cenário, texto, HUD, loja, trailer)
- O nome, o rosto descoberto e a origem do herói; por que ele começou a subir.
- O dia 1: como e por que o dia foi preso, e qualquer data do calendário.
- O que há atrás da porta. Pelo vão, só luz fria sem forma.
- O número XIII, ou qualquer coisa com treze, antes da vitória (nem decalque, nem HUD, nem anúncio).
- Amanhecer ou luz do dia depois da vitória.
- A explicação de que 4.381 é o primeiro dia do 13º ano.
- Outra pessoa além do herói e do Relojoeiro; os lugares guardados (Sinos, Oficina, Pêndulo) como lugar aonde se vai.
- Qualquer texto que diga que o Relojoeiro "prendeu o dia" ou que a corda dele está acabando: isso o jogador junta sozinho, pelo cenário.

- **(v2)** Antes da vitória: nenhuma emenda, fresta ou contorno de porta na parede lisa; e o som grave da 13ª batida não toca em menu, trailer nem abertura.
- **(v2)** Nenhuma consequência de jogo pelos pesos baixos: eles nunca tocam o chão, nunca encerram a partida, nunca mudam regra.

### Anúncio e tela final
- **Anúncio (83 letras):** "Dia 4.381. Suba a torre do Relojoeiro e faça a meia-noite passar. Ela nunca passou."
- **Tela final:** "Continua." e, embaixo, "Dia {n}. A porta está aberta." (o número do dia dá ao jogador algo para mostrar e comparar).

### Obras citadas: só ideias (conferido em 30/11/2026)
- Nenhum nome, personagem ou frase de *Tom's Midnight Garden*, *Momo* ou *O Quebra-Nozes* está no texto acima. Não usamos jardim, "Mestre Hora", homens cinzentos, tempo roubado, padrinho, brinquedo de Natal, quebra-nozes, nem o tapa-olho do padrinho relojoeiro.
- Também evitado: a frase "os relógios batiam treze", que é a primeira linha de um romance famoso (*1984*). No jogo, as treze batidas são só som.
- Relógio que bate treze e relojoeiro cego são motivos antigos, de domínio comum. Não citamos Praga nem o nome do relojoeiro da lenda.

### v2 do jam (30/11/2026; revisão da proposta do chefe em `design/historia-vibejam-v2.md`, feita com a skill `storyteller`)
Nenhuma fala muda: F1 a F10 e R1 a R8 continuam como acima. Entra o que segue.

**(a) Os pesos descem a cada morte: fica, com limite.**
- Na primeira partida do save, os contrapesos da Casa dos Pesos pendem a dois palmos do chão. A cada morte descem um pouco, até a 10ª morte (quando entra a fala R5). Daí em diante param **a um dedo do chão** e só tremem quando a torre range.
- Nunca tocam o chão, nunca encerram a partida, nunca mudam regra, e vencer não os ergue: é só cenário. Quem segura o último dedo é o Vigia, que a cada clarão os ergue de novo, cada vez menos.

**(b) A parede lisa e o Relojoeiro de costas para ela: fica, com ajuste de lugar.**
- A câmera só mostra janelas nas duas paredes do fundo; as da frente são cortadas e não têm janela (`production/TIME.md`, "Sala fechada"). Por isso, a parede lisa é **um trecho largo de uma parede do fundo**, sem janela nem enfeite, e o XII do relógio do piso aponta para ela.
- O Relojoeiro segura **a ponta** dos dois ponteiros, que se encontram no XII, na borda do mostrador, junto da parede lisa. É ali que ele começa cada fase. Isso resolve uma falha do meu roteiro: ele não podia segurar os ponteiros no meio do mostrador e ficar de costas para a parede ao mesmo tempo.
- Antes da vitória, a parede lisa não tem nenhuma emenda nem contorno de porta.

**(c) Mostrar em vez de dizer: fica, com duas mudanças.**
- **Riscos em duas letras: fica.** Embaixo, os antigos, retos e de cinco em cinco; em cima, os recentes, arranhões tortos. Mostra o cansaço do herói sem número nenhum.
- **O prego muda de lugar:** o herói não acorda com o prego na mão (pediria uma pose ou animação nova do herói). O prego fica **cravado na parede, ao lado do último risco**. Mesmo efeito, sem custo no herói.
- **O Vigia virado para a entrada: fica**, mas a palavra é "entrada", não "porta". "A porta" no jam é só a da décima terceira hora.

**(d) As treze batidas: fica.** Doze iguais, um silêncio comprido, a última mais grave. A badalada da abertura (F1) tem o timbre das doze, nunca o da 13ª: o som grave é ouvido pela primeira vez na vitória.

**(e) Ficha dos personagens: fica, só para o time.** Ajuste: "o que precisa" do Relojoeiro é *alguém que entenda o que ele segura*, e não "descansar": descanso seria resposta ao gancho.

| | O herói | O Relojoeiro |
|---|---|---|
| Quer | Fazer a meia-noite passar | Segurar o XII por mais um dia |
| Precisa | Saber o que a meia-noite segura | Alguém que entenda o que ele segura |
| Ferida | 4.380 dias iguais; já não lembra do primeiro | É cego; os olhos dele viraram o Vigia (a causa é segredo) |
| Defeito | Conta os dias em vez de perguntar (por isso a fala R6) | Nunca contou a ninguém o que segura |
| Voz | Nenhuma. Ele risca a parede | Frases curtas, sobre som e cansaço |

**As três cenas (texto de tom para o time e o usuário; não entra no jogo).** Revisadas com a skill: espaço que a câmera mostra de verdade, nenhuma explicação, o silêncio antes da 13ª.

> **Cena 1: o pé da torre**
>
> Uma badalada no escuro.
>
> *Dia 4.381.*
>
> Ele acorda de frente para a parede. Riscos do chão até onde o braço alcança. Os de baixo são retos, de cinco em cinco, feitos com cuidado. Os de cima são arranhões. Ao lado do último, um prego cravado, e pó ainda caindo.
>
> Ele pega a espada e sobe o degrau gasto de sempre.
>
> Lá no alto, alguma coisa de latão range e continua.

> **Cena 2: as duas casas**
>
> Na Casa dos Pesos, os contrapesos pendem a um palmo do chão. Ontem estavam a dois.
>
> O Vigia espera no meio do mostrador, já virado para a entrada. Não corre. Os ponteiros dos olhos acham o herói antes dos pés.
>
> Na Casa das Molas, o calor. A mola-mestra ocupa a sala e tem mais remendo do que mola. O Ferreiro bate o ferro devagar: uma batida, um silêncio comprido, outra. Não perde o ritmo nem quando a espada o alcança.
>
> A torre inteira range como coisa que quer parar.

> **Cena 3: o Salão da Meia-Noite**
>
> Azul. Lua nas janelas, menos num trecho de parede lisa, sem nada.
>
> É de costas para ele que o velho está, curvado sobre a borda do mostrador do chão, as duas mãos na ponta dos ponteiros. Os dois ponteiros no XII.
>
> Ele não vira o rosto. Inclina a cabeça. Escuta os passos.
>
> — De novo você.
>
> *(A luta acontece inteira. A cada fase, ele volta para junto da parede lisa.)*
>
> Ele cai de joelhos. As mãos se abrem.
>
> Os ponteiros andam. O relógio bate. Dez. Onze. Doze.
>
> Silêncio.
>
> E mais uma, mais grave.
>
> Entre o XII e o I, onde nunca houve número, acende um: **XIII**. Na parede lisa, uma linha de luz fria desenha uma porta.
>
> A chave nas costas do velho gira solta, para trás, cada vez mais devagar.
>
> — Eu segurava a porta. Agora é você.
>
> *Continua.*
> *Dia 4.381. A porta está aberta.*

O que troquei na prosa do chefe: "uma janela em cada parede, menos numa" (a câmera não mostra janela nas paredes da frente); o herói "não olha para trás" estando de frente para a parede; "Ninguém diz nada. Não precisa." (explica o que a cena já mostra); "virado para a porta" do Vigia (confunde com a porta da 13ª hora); a lente "escura e rachada" que "não adiantaria" (explica a cegueira; a cabeça inclinada já mostra); entrou o silêncio antes da 13ª.

**Para repassar depois do sim do usuário (não enviado):**
- **[2] Diretor de Arte:** um trecho largo de parede lisa numa das paredes do fundo do Salão, sem janela, enfeite nem emenda, com o XII do relógio do piso apontado para ele (confirmar se o salão pronto permite, ou se o relógio do piso gira); a porta da vitória como linha de luz fria nesse trecho; a folha de riscos em duas "letras" (retos de cinco em cinco embaixo, arranhões em cima) e um prego cravado ao lado do último; a lupa do Relojoeiro com lente rachada e escura.
- **[2] Game Designer:** altura dos pesos por número de mortes (dois palmos na 1ª partida, um dedo do chão na 10ª morte, depois parados e tremendo; sem efeito de jogo); o Relojoeiro começa cada fase junto do XII, de costas para a parede lisa; o Vigia começa parado no meio do mostrador, virado para a entrada, e não ataca antes de o herói entrar.
- **[2] Diretor de Áudio:** treze batidas, doze iguais (o mesmo timbre da badalada da abertura), um silêncio comprido e a 13ª mais grave, que não toca em nenhum outro lugar do jogo.
- **Sorteio:** o parecer A continua (as casas giram como o tambor de uma caixinha de música).

## Versão do jam: TIMERUSH, só a Casa dos Pesos (vale agora; 01/12/2026)

Corte aceito pelo chefe em `design/versao-jam.md`: só o nível 1 (4 salas, subida, o Vigia no fim), sem Relojoeiro de corpo, sem XIII, sem porta. A "História do jam" e a "v2 do jam" acima continuam como o roteiro do jogo inteiro; para o jam vale esta seção.

### O que muda
- **O final do jam é a queda do Vigia.** É a quarta hora que passa pela primeira vez. A pergunta que fica: *se a quarta hora passou, o que vem depois?*
- **O Relojoeiro só fala, sem corpo:** a voz dele aparece em texto na parte de cima da tela, sem retrato. Ele é cego e o Vigia são os olhos dele: fala do que ouve.
- **Quem fala ao morrer:** o Relojoeiro. A tela de morte mostra "Dia {n}." e, embaixo, uma fala dele, escolhida pelo número de mortes no save (tabela abaixo). Na abertura da primeira partida, ainda sem morte, aparece "Dia 4.381." e "De novo você." Na entrada da arena do Vigia aparece só o letreiro: a voz fica guardada para a morte e para o fim.
- **O gancho, sem arte nova:** quando o Vigia cai, o vidro da cabeça estilhaça e os dois ponteiros-olhos giram soltos e param **apontando para cima**, para o alto da torre. Uma batida de sino (timbre das doze, nunca o grave da 13ª). A voz do Relojoeiro diz a última fala. Tela: "Continua." e "Dia {n}. A quarta hora passou."
- **A última fala do jam:** "Ele era os meus olhos. Agora só escuto você." Diz, sem explicar, que alguém maior está lá em cima, que é cego e que agora vai ouvir o herói chegar. "Eu segurava a porta. Agora é você." fica para o jogo inteiro.
- **O que sai do texto do jam:** meia-noite como promessa, porta, treze, XIII, a 13ª batida, o Relojoeiro de corpo.

### Proibido mostrar no jam (acrescenta ao de "História do jam")
- O Relojoeiro de corpo dentro do jogo, nas capturas ou no vídeo: no jam ele é só voz. **Exceção, decisão do usuário (01/12): na capa ele aparece de corpo**, atrás do herói, à frente do relógio, segurando os dois ponteiros no XII; velho digno, lupa de lente escura com aro de latão, casaco azul-escuro com friso dourado, **sem a chave de corda nas costas** (ver "Contradições em aberto"). Sem XIII e sem porta.
- O Salão da Meia-Noite (o salão azul) em captura, capa ou vídeo: ele não está no jogo do jam.
- A palavra "meia-noite" como meta que o jogador alcança: o jogo do jam termina na quarta hora. Como fato do mundo ("A meia-noite nunca passou.", que saiu da capa em 01/12 e pode ficar no texto do cadastro), pode.
- O rosto do herói deixou de ser proibido em 01/12: a capa o mostra de frente. Nome e origem continuam proibidos.
- Qualquer número da misericórdia (o dano que cai a cada morte): nunca aparece na tela.

### Textos de tela do jam (tabela única para a [2] Líder de Localização e o [2] Programador Líder)
As chaves são propostas minhas; quem fixa o formato é a Líder de Localização. `{n}` é número com separador de milhar do idioma. As linhas marcadas "código" já estão em `src/ui/combat_hud.gd` com `tr()`: entram na tabela com o texto de hoje ou trocadas como indicado. Efeitos das cartas: valores N1/N2/N3 de `design/combate-e-cartas.md`, seção 3; **o [2] Game Designer confere os números** antes de a tabela ir para o jogo.

| # | Chave | Onde | Português |
|---|---|---|---|
| 1 | `titulo_nome` | título | TIMERUSH |
| 2 | `titulo_carregando` | tela de carregamento | Carregando a torre... |
| 3 | `titulo_clique` | título | Clique para começar |
| 4 | `titulo_controles_1` | título, linha 1 | WASD: mover · Mouse: mirar |
| 5 | `titulo_controles_2` | título, linha 2 | Clique esquerdo: atacar · Clique direito: Badalada |
| 6 | `titulo_controles_3` | título, linha 3 | Espaço: esquiva · Q / LB: Hora Parada · E: elevador |
| 7 | `titulo_som` | título, botão | Som |
| 8 | `titulo_mudo` | título, botão | Mudo |
| 9 | `hist_dia` | abertura, morte, tela final | Dia {n}. |
| 10 | `hist_abertura` | abertura, só na primeira partida do save | De novo você. |
| 11 | `hist_morte_01` | morte: 1ª | Eu ouvi você cair. De novo. |
| 12 | `hist_morte_02` | morte: 2ª | Seus passos estão mais pesados hoje. |
| 13 | `hist_morte_03` | morte: 3ª e 4ª | Você risca a parede. Eu escuto daqui. |
| 14 | `hist_morte_05` | morte: 5ª a 7ª | Os pesos estão descendo. Você viu? |
| 15 | `hist_morte_08` | morte: 8ª a 11ª | Mais um dia. Eu também estou cansado. |
| 16 | `hist_morte_12` | morte: 12ª a 19ª | Você nunca pergunta o que eu seguro. |
| 17 | `hist_morte_20` | morte: 20ª em diante | Um dia você vai passar. Tenho medo disso. |
| 18 | `hist_morte_vigia` | morte para o Vigia (vale sobre 11 a 17) | Quase. Você sempre chega quase. |
| 19 | `hist_morte_depois` | morte depois de já ter vencido o Vigia uma vez (vale sobre todas) | A quarta hora já passou uma vez. Eu ouvi. |
| 20 | `letreiro_nivel` | entrada do nível 1 | Casa dos Pesos · IV |
| 21 | `letreiro_vigia` | entrada da arena | O Vigia da Quarta Hora |
| 22 | `hist_fim_fala` | queda do Vigia, voz do Relojoeiro | Ele era os meus olhos. Agora só escuto você. |
| 23 | `fim_continua` | tela final, linha 1 | Continua. |
| 24 | `fim_dia` | tela final, linha 2 | Dia {n}. A quarta hora passou. |
| 25 | `fim_jogar_de_novo` | tela final, botão | Jogar de novo |
| 26 | `carta_titulo` | tela de oferta | Escolha uma carta |
| 27 | `carta_nivel` | carta | Nível {n} |
| 28 | `carta_vaga_ataque` | carta | Ataque |
| 29 | `carta_vaga_especial` | carta | Especial |
| 30 | `carta_vaga_esquiva` | carta | Esquiva |
| 31 | `naipe_pressa` | carta | Pressa |
| 32 | `naipe_ferrugem` | carta | Ferrugem |
| 33 | `naipe_eco` | carta | Eco |
| 34 | `naipe_pausa` | carta | Pausa |
| 35 | `carta_mao_ligeira` | carta | Mão Ligeira |
| 36 | `carta_mao_ligeira_efeito` | carta (N1 20, N2 27, N3 33) | Seus golpes saem {p}% mais rápidos. |
| 37 | `carta_lamina_corroida` | carta | Lâmina Corroída |
| 38 | `carta_lamina_corroida_efeito` | carta (N1 4, N2 5, N3 6) | Cada golpe enferruja: {d} de dano por segundo, até 5 vezes. |
| 39 | `carta_badalada_dupla` | carta | Badalada Dupla |
| 40 | `carta_badalada_dupla_efeito` | carta (N1 60, N2 80, N3 100) | A Badalada se repete no mesmo lugar, com {p}% do dano. |
| 41 | `carta_badalada_muda` | carta | Badalada Muda |
| 42 | `carta_badalada_muda_efeito` | carta (N1 1,5, N2 2,0, N3 2,5) | A Badalada deixa parado quem ela acerta por {s} s. |
| 43 | `carta_passo_duplo` | carta | Passo Duplo |
| 44 | `carta_passo_duplo_efeito` | carta (N1 2 e 0,9; N2 2 e 0,6; N3 3 e 0,6) | {c} esquivas seguidas; cada uma volta em {s} s. |
| 45 | `hud_vida` | HUD (código) | Vida |
| 46 | `hud_badalada` | HUD (código) | Badalada |
| 47 | `hud_esquiva` | HUD (código) | Esquiva |
| 48 | `hud_corda` | HUD, medidor da Hora Parada | Corda |
| 49 | `hud_hora_parada_pronta` | HUD, medidor cheio | Hora Parada pronta |
| 50 | `hud_estalo` | HUD, durante a Hora Parada | Q / LB: Estalo |
| 51 | `hud_andar` | HUD (código) | Andar |
| 52 | `hud_onda` | HUD (código) | Onda |
| 53 | `hud_sala_vencida` | HUD (código) | Sala vencida! |
| 54 | `hud_suba_elevador` | HUD (código) | Suba no elevador e aperte E |
| 55 | `hud_subindo` | subida (código) | Subindo para o andar {n} |
| 56 | `hud_pular` | subida (código) | Segure Espaço para pular |
| 57 | `hud_pausado` | pausa (código) | Pausado |
| 58 | `hud.relogio` | HUD, relógio da sala; o código põe ao lado "0:38 / 0:45" (tempo / alvo). Não aparece no Vigia | Relógio |
| 59 | `oferta.na_hora` | tela de oferta, nas 3 cartas, antes da escolha, só depois de sala limpa no tempo-alvo | Na hora: +1 nível |
| 60 | `oferta.porta.titulo` | tela de oferta, só na Oferta da Porta (2ª tentativa em diante); no lugar de `carta_titulo` | Ontem você aprendeu algo. |
| 61 | `hora.pesada.nome` | faixa de chegada (1,5 s), salas 2–4; Ferrugem | Hora Pesada |
| 62 | `hora.pesada.regra` | faixa e linha abaixo do relógio | Inimigos com 30% mais vida. |
| 63 | `hora.ligeira.nome` | idem; Pressa | Hora Ligeira |
| 64 | `hora.ligeira.regra` | idem | Inimigos andam 20% mais rápido. |
| 65 | `hora.cheia.nome` | idem; Eco | Hora Cheia |
| 66 | `hora.cheia.regra` | idem | 25% mais inimigos. |
| 67 | `hora.surda.nome` | idem; Pausa | Hora Surda |
| 68 | `hora.surda.regra` | idem | A Badalada demora 50% mais para voltar. |
| 69 | `carga.titulo` | tela de carregamento (os 3 pontos são do código) | Carregando |
| 70 | `carga.dica.1` | tela de carregamento, dica que troca | Sala vencida na hora: a carta escolhida sobe 1 nível. |
| 71 | `carga.dica.2` | idem | Espaço esquiva. Clique esquerdo ataca. Clique direito, a Badalada. |
| 72 | `carga.dica.3` | idem | Q / LB: Hora Parada. Os inimigos congelam; o tempo é seu. |
| 73 | `carga.dica.4` | idem | As cartas têm quatro naipes: Pressa, Pausa, Eco e Ferrugem. |
| 74 | `carga.dica.5` | idem | Dois naipes certos nas 3 vagas acendem a 4ª: o combo. |
| 75 | `carga.dica.6` | idem | Cada Hora da sala garante uma carta do naipe dela, 1 nível acima. |
| 76 | `carga.dica.7` | idem | Caiu? Na próxima tentativa, uma carta espera antes da primeira sala. |
| 77 | `carga.dica.8` | idem | A Ferrugem acumula até 5 pilhas. Parado para o relógio do inimigo. |
| 78 | `fim.vitoria` | tela final, linha 1, só na vitória sobre o Vigia (`boss_win`); no lugar de `fim_continua`, que fica só para a torre sem chefe | O Vigia caiu. A torre é sua, por hoje. |

- **Vitória do jam (02/12, `design/corte-do-jam.md` §2):** a tela fica "O Vigia caiu. A torre é sua, por hoje." / "Dia {n}. A quarta hora passou." / "Jogar de novo". "O Vigia caiu" diz sem dúvida que o jogador venceu; "por hoje" casa com o "Dia {n}" e com o laço do dia (amanhã a torre recomeça), e dá o motivo para "Jogar de novo" sem prometer nada que o jam não tem. Nada do "Proibido mostrar". Inglês proposto: "The Watcher has fallen. The tower is yours, for today."

- **Dicas de carregamento (02/12, pedido do Programador Líder):** só regras que o jogo faz hoje, sem número fora da lista dele; até 68 caracteres em pt e 64 em en. A dica 7 fala da Oferta da Porta **sem a palavra "porta"** (Proibido mostrar). A tecla E do elevador ficou de fora: o HUD já a mostra na hora certa. Inglês proposto: Loading; Room cleared on time: your chosen card rises 1 level.; Space dodges. Left click strikes. Right click rings the Toll.; Q / LB: Still Hour. Enemies freeze; the time is yours.; Cards come in four suits: Haste, Pause, Echo and Rust.; The right two suits in your 3 slots light up the 4th: the combo.; Each room's Hour promises a card of its suit, 1 level higher.; Fell? Next attempt, a card awaits before the first room.; Rust stacks up to 5. Stopped halts the enemy's clock.

- **Hora da Sala (02/12, `design/roguelike-variedade-jam.md` §2):** os 4 nomes do Game Designer ficam. Pesada ecoa a Casa dos Pesos; Ligeira usa a palavra da Mão Ligeira (mesmo naipe); Cheia é também "hora cheia" do relógio; Surda é sino abafado, par da Badalada Muda (mesmo naipe). Regras com o número, porque o jogador precisa medir o risco em 1,5 s; "andam" na Ligeira porque só o passo acelera, não o golpe; "demora para voltar" na Surda, como "cada uma volta em" do Passo Duplo. Inglês proposto: Heavy Hour / Enemies have 30% more health.; Swift Hour / Enemies move 20% faster.; Full Hour / 25% more enemies.; Muffled Hour / The Toll takes 50% longer to come back. Risco a observar no teste: "Hora X" pode soar como poder do herói, por causa da Hora Parada; a regra logo abaixo do nome resolve; se alguém confundir no teste, a faixa ganha "A torre bate:" antes do nome.
- **Textos das regras novas (01/12):** as linhas 58 a 60 usam o formato de chave do CSV (com ponto), como o chefe pediu. Inglês proposto: Clock; On time: +1 level; Yesterday taught you something. O título da linha 60 **não usa a palavra "porta"**: a porta é o fim do jogo completo e está no "Proibido mostrar"; o nome "Oferta da Porta" fica só dentro da equipe. "Ontem" casa com "Dia {n}": cada tentativa é um dia. "Aprendeu" e não "guardou", para ninguém achar que recebe de volta uma carta da tentativa anterior (são só Novas). O "+1 nível" usa a mesma palavra de `carta_nivel`.

- **Saem da tela no jam** (estão no código hoje): "O dia recomeça...", "Você caiu na onda %d do andar %d depois de %s s" (a morte passa a ser `hist_dia` + uma fala), "Topo da torre!" e "Aperte E para recomeçar do andar 1" (viram a tela final 23 a 25), a linha longa de controles do HUD (vira 4 a 6 no título) e "Tempo: %s s · Vida perdida: %d" (número de teste; se ficar, a Líder de Localização decide).
- **Se o corte tirar algo:** sem riscos na parede, a fala 13 vira "Você conta os dias. Eu também conto."; sem os pesos que descem, a fala 14 vira "Ouça a torre. Ela range mais a cada dia."; sem o Vigia (queda segura da sala 4), as falas 18, 21 e 22 saem, a 24 vira "Dia {n}. A torre continua." e a tela final vem depois do elite.
- **Nomes em inglês propostos** (a Líder de Localização decide): TIMERUSH; Casa dos Pesos = House of Weights; O Vigia da Quarta Hora = The Watcher of the Fourth Hour; Badalada = Toll; Hora Parada = Still Hour; Estalo = Snap; Corda = Mainspring (era Wind; troca da Líder de Localização, 01/12); Continua. = To be continued.; Mão Ligeira = Quick Hand; Lâmina Corroída = Rusted Blade; Badalada Dupla = Double Toll; Badalada Muda = Silent Toll; Passo Duplo = Double Step; naipes Haste, Rust, Echo, Pause.

## Os seis níveis (ideia completa para o futuro; não vale agora, ver "Torre de 3 níveis")

Cada guardião é uma parte do corpo do Relojoeiro posta em máquina: olhos, braço, voz, mãos, coração. Ele mesmo é a vontade que segura os ponteiros. A hora de cada nível é a hora **em que aquela parte do dia acaba**, num relógio de 12 números, como o do piso do último salão.

| Nível | Lugar (provisório) | Parte do dia | Hora | Guardião | O que ele é para o Relojoeiro, e por que guarda essa hora | O que o herói descobre ali |
|---|---|---|---|---|---|---|
| 1 | Casa dos Pesos | madrugada | **IV** (4h, o primeiro clarão) | o Vigia da Quarta Hora | **Os olhos.** O primeiro autômato que ele fez. Vigia o fim da noite e, a cada clarão, ergue de novo os pesos que dão corda à torre | Os pesos estão quase no chão e as paredes têm milhares de riscos iguais: alguém conta os mesmos dias |
| 2 | Casa das Molas | manhã | **VIII** (8h, a hora em que a forja abria) | o Ferreiro das Molas | **O braço.** Reforja a mola-mestra toda manhã, porque ela não aguenta um dia de verdade | A mola-mestra está rachada e remendada mil vezes: a torre está sem força |
| 3 | Casa dos Sinos | meio do dia | **XII** (meio-dia) | a Sineira-Mor | **A voz.** Bate as doze ao meio-dia e as mesmas doze à meia-noite: ninguém sabe qual das duas ouviu, e ninguém percebe o laço | O livro de horas da Sineira tem a mesma data em todas as páginas |
| 4 | A Oficina | tarde | **III** (15h) | os Gêmeos do Escapamento, Tic e Tac | **As mãos.** Um solta, o outro prende: contam cada segundo do dia e montam os autômatos que repõem as peças gastas | Os autômatos são montados com peças arrancadas dos pesos, molas e sinos lá de baixo: a torre se desmonta para durar mais um dia |
| 5 | Câmara do Pêndulo | crepúsculo | **VI** (18h, o pôr do sol) | o Mestre do Pêndulo | **O coração.** Marca o ritmo; quando a luz vai embora, segura o pêndulo para esticar a última tarde | Pela fresta do alto o herói vê a meia-noite parada, e o pêndulo freado por correntes |
| 6 | Salão da Meia-Noite (o salão pronto) | meia-noite | **XII** (meia-noite) | o Relojoeiro | **A vontade.** Segura os ponteiros com as próprias mãos sobre o XII | O próprio Relojoeiro tem uma chave de corda nas costas, quase parada: se a meia-noite passar, ele para |

- O XII aparece duas vezes de propósito: meio-dia e meia-noite têm o mesmo número no mostrador, e é assim que a Sineira esconde o laço.
- No relógio do piso do nível 6, as horas soltas formam IV, VIII, XII, III e VI. Lidas em volta do mostrador, são o dia inteiro que o herói atravessou.

### O relógio do piso do nível 6
- **Quando o herói chega:** os dois ponteiros estão juntos no XII, tremendo, presos pelas mãos do Relojoeiro. As cinco horas soltas acendem uma a uma, em ouro, quando o herói pisa no salão (IV, VIII, XII, III, VI, na ordem da subida). É o único momento em que o jogo mostra, sem texto, o caminho inteiro.
- **Durante a luta:** a cada fase vencida, o ponteiro dos minutos escorrega um traço para além do XII e volta. Na 3ª fase (A Hora Dele) o mostrador esfria para sépia junto com a tela.
- **Quando o herói vence:** o Relojoeiro solta os ponteiros, que passam do XII com um tique alto. Pela primeira vez é meia-noite e um minuto. As horas acesas se apagam, a lua desce nas janelas e entra uma luz de amanhecer que não é o cinza da Casa dos Pesos: é a cor de um dia novo. A chave de corda do Relojoeiro gira solta para trás e ele para, sentado no meio do mostrador.
- **Quando o herói morre:** as horas acesas se apagam todas de uma vez e os ponteiros voltam correndo para a meia-noite de antes: o dia recomeça.

### Sorteio (parecer da narrativa; a escolha é do usuário)
- **Recomendo A** (semente nova a cada tentativa), com a explicação: quando o dia volta, a torre leva corda de novo e as casas de cada nível giram como o tambor de uma caixinha de música, ligando cada porta a outra sala. As salas continuam fechadas, com chão e paredes (decisão do usuário de 30/11/2026); nada fica pendurado no vazio.
- "O mesmo dia" aparece sem travar a variedade: a primeira sala de cada nível, a sala do guardião e as horas são sempre iguais; os riscos na parede da Casa dos Pesos aumentam a cada tentativa.
- B é mais forte na história, mas a tentativa dura cerca de 45 min: repetir o mesmo caminho até vencer cada guardião cansa num roguelike. Fica bom como modo extra.

## Personagens

### O Vigia (guardião do nível 1)
- **Nome em jogo:** Vigia. **Título no letreiro do chefe:** o Vigia da Quarta Hora. Substitui o provisório "Ponteiro-Mor" (30/11/2026).
- **Ligação com o Relojoeiro:** é o primeiro autômato a que o Relojoeiro deu corda, os olhos dele. Guarda a quarta hora, a do primeiro clarão: vigia o fim da noite e, a cada clarão, ergue de novo os pesos que dão corda à torre. (Na versão 1, "quem chega lá é devolvido ao começo do dia": superado, quem devolve é o Relojoeiro à meia-noite.)
- **O vidro que racha:** a cabeça é um mostrador. O vidro trinca a cada vez que o herói dobra o tempo diante dele, porque o mostrador do Vigia só aguenta uma hora, a do Relojoeiro.
- **Aparência** (fixada pelo [2] Game Designer, sem conflito com a história): autômato de latão e aço escuro, ombros largos, corpo de caixa de engrenagens aberta, chave de corda gigante nas costas; cabeça de mostrador com vidro, os dois ponteiros são os olhos; braço direito é um pêndulo; o esquerdo termina num cubo com dois ponteiros-lâmina.
- **Ganchos para design e arte (sugestão, não decisão):** os ponteiros-olhos sempre apontam para o herói; ao ser derrotado, a chave de corda gira solta para trás e os ponteiros caem para o seis.

## Contradições em aberto (achadas em 30/11/2026; cada dono decide no seu arquivo)

- **Nome "Corda Cheia" (Pacote Roguelike 2, achado em 01/12):** "Corda" já é o medidor da Hora Parada no HUD (`hud.corda`; EN Mainspring). A carta Corda Cheia (Pressa · Especial) encurta a recarga da Badalada, não mexe na Corda. Quem lê "Corda Cheia" na tela de oferta vai esperar o medidor cheio. Sugestão: **Pressa Cheia** ou **Badalada Pressa** (EN Quick Toll). Decide o Game Designer. Os outros 10 nomes e as 11 descrições não citam meia-noite, porta, XIII nem a 13ª batida: sem problema de tom.

- **[Resolver depois de 15/12; não mexe nos textos do jam] A chave de corda nas costas do Relojoeiro.** Em 01/12, na capa do jam, o usuário aprovou como direção do rosto e do figurino um Relojoeiro "mais apresentável" (velho digno, barba branca aparada, cabelo penteado para trás, lupa de lente escura com aro de latão, casaco azul-escuro com friso dourado e poucos mostradores) e pediu **sem a chave de corda nas costas** ("sem esse negócio atrás dele que dá corda"). A história do jogo inteiro usa essa chave em três lugares:
  - nesta página: a descoberta do Salão na torre de 3 níveis ("o próprio Relojoeiro tem uma chave de corda nas costas, quase parada"); o passo 4 da vitória em "História do jam" ("a chave de corda nas costas do Relojoeiro gira solta para trás"); a cena 3 da "v2 do jam" ("a chave nas costas do velho gira solta");
  - o motivo dele: "a corda dele acabaria naquela meia-noite";
  - `design/bonecos-visual.md`: a linha do Relojoeiro.
  - **O que não muda:** o jogo do jam (ele é só voz) e o motivo em si. A corda dele pode acabar sem uma chave à vista.
  - **Opções para decidir com o usuário depois do jam:** (a) a corda fica por dentro: um tique-taque que o jogador ouve no peito dele, cada vez mais lento, e na vitória o som para (só som, nada no desenho); (b) a corda fica num dos relógios do casaco, o maior, no peito, cujo ponteiro anda para trás na vitória (cabe no figurino aprovado); (c) a chave volta, pequena e escondida sob o casaco, só na cena final. **Recomendo a (b)**: respeita o desenho aprovado e mantém a imagem de "a corda dele acabando" à vista.
  - Quem fecha: o usuário, pelo chefe; o desenho é do [2] Diretor de Arte; o texto, meu.
- `design/combate-e-cartas.md`, linha 184: "quem chega até ali volta ao começo do dia" (texto que eu dei ao Game Designer). Trocar por: "Guarda a quarta hora, a do primeiro clarão: a cada clarão ergue de novo os pesos que dão corda à torre."
- `design/bonecos-e-niveis.md`, linhas 255 a 260: as horas IV, VI, VIII, X, XI, XII e os lugares (Salão das Engrenagens no nível 1; Poço do Pêndulo Maior; Mostrador Maior de céu aberto no nível 6) são de antes da decisão do usuário. Valem as horas e os lugares desta seção.
- `design/direcao-de-arte.md`, linha 310 (salas como plataformas penduradas sobre o vão), e `design/niveis-esboco.md`, linhas 23, 68 e 87: batem com a decisão do usuário de 30/11/2026 (sala fechada, chão até as paredes, nada flutuando). O vão da torre só aparece pelas janelas e na subida.
- `design/direcao-de-arte.md`, linha 306, e `production/TIME.md`, "Mostrador": a sala do guardião do bloco 1 fica "atrás do vidro gigante do relógio, com o bloco inteiro lá embaixo". Com o nível 1 no pé da torre, isso não cabe: a arena do Vigia é redonda, com um mostrador no piso e o IV marcado, mas embaixo, sem vidro gigante. O relógio grande visto por dentro é do nível 6.
- Nome "O Carrilhão" para o nível 3 repete o nome do inimigo Carrilhão (nível 4). Proposta: Casa dos Sinos.
