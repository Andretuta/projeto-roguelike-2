# Game Brief: TIMERUSH
*(Nome decidido pelo usuário, jam e itch.io. "Torre das Horas" era o título de trabalho e fica só como nome do cofre de controle e da pasta de dados. Ajustado pelo Diretor Criativo em 01/12/2026.)*

## In your words
- "QUERO QUE SEJA UM ROGUE LIKE QUE NEM HADES"
- "QUERO ROGUE LIKE HACK N SLASH COM CARTINHAS E NIVEIS TIPO UMA TORRE DO PODER ALGO ASSIM"
- "TORRE DO PODER COM A PREMISSA DO RELOJOEIRO E O TEMPO"
- Cartas: escolheu "Cartas de poder" (depois de cada sala, 1 de 3 cartas que mudam os golpes; naipes formam combos; a luta fica 100% ação).
- "DESENHO A MAO ISOMETRICA COM 2D ILUSTRADO E UM EFEITO 3D BEM DEFINITO E NAO VAI SER NAVEGADOR NAO POSSO PORTAR PARA NAVEGADORES PARA A GALERA TESTAR MAS DE INICIO NAO VAI SER NAVEGADORES"

**Pitch:** Suba a Torre do Poder do Relojoeiro no hack and slash, montando a cada sala um baralho de cartas que dobram o tempo, e quando você morre o dia recomeça. *(guessed)*

**Genre:** roguelike de ação hack and slash, isométrico.

**Controls:** teclado e mouse: WASD move, mouse mira, clique esquerdo ataca, clique direito ataque especial, espaço esquiva, E interage; controle também. *(guessed)*

**Question:** o combate com esquiva diverte por 10 minutos, e escolher cartas muda de verdade o jeito de lutar? *(guessed)*

**Hooks:** cartas de tempo em naipes que se combinam (acelerar, parar, voltar, enferrujar); a torre repete o mesmo dia, e cada morte volta o relógio. *(guessed)*

**Intent:**

## Look and references
- Look: desenho à mão 2D ilustrado, com luz e sombra bem marcadas para dar efeito 3D. Contorno forte; latão e dourado na torre, azul-noite nas sombras, ciano para o tempo, vermelho para o perigo; engrenagens e ponteiros gigantes se movendo no cenário. *(guessed, do contorno em diante)*
- References: Hades (combate, poderes que se combinam, visual ilustrado).
- View: 2.5D · Camera: isométrica fixa.

## First minute
O herói acorda ao pé da torre com as badaladas. A primeira sala tem três inimigos fracos, que ensinam ataque e esquiva sem texto. Vencida a sala, o relógio oferece três cartas. Ele escolhe uma (por exemplo, golpes deixam o inimigo lento) e a sala seguinte já mostra a carta funcionando. *(guessed)*

## Challenge
Entre 3 e 5 minutos chega uma sala com inimigo de elite; por volta de 8 a 10 minutos, o guardião do bloco. Morrer acaba a tentativa: as cartas somem e o dia recomeça. Depois, os andares misturam tipos de inimigo e armadilhas de tempo. *(guessed)*

## Core loop
- Entrar na sala e vencer os inimigos com ataque e esquiva.
- Escolher 1 de 3 cartas de poder.
- Escolher a próxima porta pelo prêmio que ela mostra.
- Subir até o guardião; vencer ou morrer, e recomeçar o dia.

## Goal & fail state
- Subir o primeiro bloco de andares e derrotar o guardião. Vida em zero acaba a tentativa: as cartas somem e o herói volta ao pé da torre. *(guessed)*

## Features
- [ ] Combate hack and slash: ataque, ataque especial e esquiva
- [ ] 3 ou 4 tipos de inimigo com golpes anunciados *(guessed)*
- [ ] Salas em sequência, com portas que mostram o prêmio *(guessed)*
- [ ] Cartas de poder: 1 de 3 depois de cada sala, em naipes de tempo
- [ ] Combos entre dois naipes
- [ ] Guardião no fim do bloco *(guessed)*
- [ ] Morte e recomeço do dia, com resumo da tentativa *(guessed)*

## Your systems
- hack n slash · in the slice
- cartinhas · in the slice
- níveis da torre · in the slice
- o tempo · thin stand-in *(guessed)*

## Keep
-

## Avoid
- "de início não vai ser navegadores"

## Out of scope
- Versão de navegador (fica para depois, para a galera testar)
- Multiplayer *(guessed)*
- Base entre tentativas e melhorias permanentes *(guessed)*
- História com diálogos e personagens *(guessed)*
- Mais de um bloco de andares *(guessed)*
- Mão de cartas na luta e cartas que montam o andar (opções não escolhidas)

## Build order
1. Combate: herói com ataque e esquiva contra dois tipos de inimigo numa sala; vida em zero recomeça.
2. Cartas: 1 de 3 depois da sala, com seis cartas que mudam os golpes.
3. Sequência de salas e portas com prêmio.
4. Naipes e combos.
5. Guardião.
6. Laço do dia: morte, resumo e recomeço.

---
**Kill condition:** se depois de duas rodadas de ajuste o combate sem cartas ainda não divertir, parar e repensar. *(guessed)*

**Who it's for / what they feel:** fãs de roguelike de ação que querem sentir o personagem ficar absurdo em 20 a 30 minutos. *(guessed)*

**Games you love / don't:** Hades ("que nem Hades").
