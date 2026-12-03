# História para o Vibe Jam: o meio, com gancho (proposta v0)

**Situação: proposta do chefe, de 30/11/2026, a pedido do usuário. Nada disto está no jogo.** Quem fecha o texto é o [2] Diretor de Narrativa. Base: `design/narrativa.md`, seção "Torre de 3 níveis".

**[NARRATIVA]** Aceita no essencial. O texto que vale (roteiro numerado, falas por número de mortes, lista do que é proibido mostrar, anúncio e tela final) está em `design/narrativa.md`, seção "História do jam". Mudanças: última fala, linha a mais da tela final e o fim do amanhecer depois da vitória. Versão anterior deste arquivo: `design/antigo/historia-vibejam_2026-11-30_v0.md`.

## 0. O que o usuário pediu (30/11/2026)

- O jogo é para o Vibe Jam: a história **tem de ter gancho**, "o gostinho de quero mais".
- Pesquisar técnicas (e skills) de contador de histórias e histórias de relojoeiros conhecidos.
- Algo **simples**, que mostre **o meio do jogo: nem o início nem o fim**.

## 1. O que a pesquisa diz (30/11/2026)

### Como se faz um gancho

| Técnica | O que é | Como usamos |
|---|---|---|
| Começar pelo meio (*in medias res*) | A história abre com a ação já andando; o jogador se pergunta "e agora?" em vez de ouvir explicação | O jogo abre no "Dia 4.381": o herói já subiu esta torre milhares de vezes. Nenhuma cena de origem |
| Cuidado do começo pelo meio | O jogador ainda precisa aprender os controles, e perde a chance de ver "o normal" antes da confusão | A primeira sala de cada nível continua sendo a que ensina (já era regra do Game Designer) |
| Acabar no pico, não no vazio | Demo boa termina quando o jogador está mais envolvido, com uma pergunta aberta | O jogo termina logo depois de vencer o Relojoeiro, com uma coisa nova acontecendo |
| Entregar antes de cortar | Jogadores reclamam de demo que prepara o chefe e corta antes da luta | A luta com o Relojoeiro acontece inteira. O corte vem **depois** da vitória |
| Gancho que parece falta de ideia irrita | O corte precisa parecer de propósito | Uma tela clara de "Continua", com o número XIII aceso |
| Uma pergunta só | Gancho simples é uma pergunta, não cinco | A pergunta é: **o que existe na décima terceira hora?** |

Regra que adotei: **o jogador ganha o que foi prometido (derrotar o Relojoeiro) e sai com uma pergunta nova que ele não sabia que tinha.**

### Relojoeiros conhecidos, e o que dá para aproveitar

| História | O que conta | O que aproveitamos |
|---|---|---|
| **Mestre Hanuš e o relógio de Praga** (lenda) | Os conselheiros da cidade mandam cegar o relojoeiro para ele nunca fazer outro relógio igual. Cego, ele sobe a torre, acha o mecanismo pelo tato e para o relógio. (É lenda: o relógio é de 1410, de Mikuláš de Kadaň; Hanuš o reformou por volta de 1490) | **O Relojoeiro é cego.** Os olhos dele são o Vigia, que já era "os olhos" na nossa história. Ele reconhece o herói pelo som dos passos. **[NARRATIVA]** Conflito: `bonecos-e-niveis.md`, linha 210, dá a ele "uma lupa no olho". Proposta: a lupa fica, com a lente rachada e escura e sem olho atrás. Sem tapa-olho, que lembraria o padrinho de *O Quebra-Nozes* |
| ***Tom's Midnight Garden*** (Philippa Pearce) | O relógio de pé bate **treze** vezes à meia-noite, e nessa hora existe um jardim que não existe em nenhuma outra | **O gancho.** Ao vencer, o relógio da torre bate treze. Abre-se um lugar que só existe nessa hora |
| ***Momo*** (Michael Ende) | Mestre Hora cuida do tempo de todos; os Homens Cinzentos roubam tempo. Para salvá-lo, Hora **para o tempo** | **O Relojoeiro não é vilão.** Ele parou o dia para proteger alguma coisa, não por maldade |
| **Autômatos de Jaquet-Droz** (reais, 1768 a 1774, Neuchâtel) | Um relojoeiro constrói um menino mecânico que escreve qualquer texto de até 40 letras, com cerca de 6.000 peças. Ainda funciona | Os riscos de contagem na parede do nível 1: alguém **escreve** os dias. Fica a dúvida de quem |
| **Drosselmeier**, de *O Quebra-Nozes* (Hoffmann) | Padrinho relojoeiro que faz brinquedos mecânicos; nunca se sabe se é bom ou sinistro | O tom: o Relojoeiro é ambíguo até a última fala |
| **John Harrison** (real) | Passou décadas refazendo o mesmo relógio para resolver um problema que ninguém mais resolvia | A obsessão: um homem só, segurando os ponteiros com as mãos |

Conferido hoje na pesquisa: Hanuš, *Tom's Midnight Garden*, *Momo* e Jaquet-Droz. **Drosselmeier e Harrison estão de memória, não conferidos hoje.** Nenhum nome, personagem ou texto dessas obras entra no jogo: só as ideias (relógio que bate treze e relojoeiro cego são motivos antigos, de domínio comum).

### Skills de contar história

Existem skills prontas da comunidade (formato SKILL.md): `storyteller`, de NickCrew/Claude-Cortex (licença MIT, pouco usada), e o pacote `danjdewhurst/story-skills`. **Não instalei nenhuma:** são instruções de terceiros que não li por inteiro, e o estúdio já tem as suas (`team-narrative`, o [2] Diretor de Narrativa). As técnicas que elas trazem (jornada do herói, três atos, gancho de capítulo) estão aplicadas na tabela acima. Se o usuário quiser, instalo uma para o Diretor de Narrativa.

## 2. A história, em uma frase

**É o dia 4.381. Você sobe a torre de novo para fazer a meia-noite passar. Quando consegue, o relógio bate treze.**

## 3. A história em três tempos (o jogo inteiro do jam)

Tudo se conta pelo cenário e por, no máximo, **10 frases curtas**. Nenhuma cena de abertura, nenhum texto longo.

### Abertura: já no meio

- Tela preta. Uma batida de sino. Aparece só: **"Dia 4.381."** O herói acorda no pé da torre, já de espada na mão.
- Atrás dele, a parede coberta de riscos de contagem. O último risco ainda está fresco. **Foi ele que fez.**
- Não se explica quem ele é nem por que o dia se repete. Quem joga entende que isso já aconteceu muitas vezes.
- A cada morte: o contador vira **"Dia 4.382"**, e nasce mais um risco na parede. É o gancho de "só mais uma tentativa".

### Meio: as duas casas

- **Casa dos Pesos (hora IV):** os pesos que dão corda à torre estão quase no chão. O Vigia, os olhos do Relojoeiro, não ataca de surpresa: ele espera o herói, como quem já o conhece.
- **Casa das Molas (hora VI):** a mola-mestra remendada mil vezes. O Ferreiro, o braço e o coração, bate o ferro no ritmo de um coração cansado.
- O que o jogador junta sozinho: **a torre está acabando.** Alguém está segurando um relógio que quer parar.

### Fim do jam: o gancho

- **Salão da Meia-Noite (hora XII).** O Relojoeiro é cego. Ouve os passos e diz: **"De novo você."**
- A luta acontece inteira. Ao vencer, ele solta os ponteiros.
- O relógio bate. O jogador conta: dez, onze, doze... **e treze.**
- No relógio do piso acende um número que nenhum relógio tem: **XIII**. Acima do mostrador, abre-se uma porta que não estava lá.
- A última fala do Relojoeiro, já parando: **"Eu não prendia o dia. Eu segurava a porta."**
  - **[NARRATIVA]** Troca para **"Eu segurava a porta. Agora é você."** No jogo ninguém diz que ele "prendia o dia", então a negação responde a uma pergunta que o jogador não fez. "Agora é você" deixa uma pergunta nova e liga o herói calado ao que vem depois.
- Tela: **"Continua."**
  - **[NARRATIVA]** Com uma linha a mais embaixo: "Dia {n}. A porta está aberta." O número do dia dá ao jogador algo para mostrar e comparar.
- **[NARRATIVA]** Depois da vitória não amanhece: o salão fica no azul da meia-noite e a única luz nova é a da porta. Pelo vão, só luz fria sem forma. Não usar a frase "os relógios batiam treze", que é a primeira linha de *1984*: as treze batidas são só som.

A pergunta que fica: o que existe na décima terceira hora, e por que ele preferiu repetir o mesmo dia 4.381 vezes a deixar aquilo entrar?

## 4. Por que isto é "o meio"

| Parte da história completa | Está no jam? |
|---|---|
| **Início:** quem é o herói, quem prendeu o dia, por que ele começou a subir | Não. Só os riscos na parede e o "De novo você" sugerem |
| **Meio:** a subida que finalmente dá certo, e a descoberta de que o Relojoeiro não era o problema | **Sim. É o jogo do jam** |
| **Fim:** a décima terceira hora | Não. É o gancho |

## 5. O que muda no que já estava escrito

- O final proposto em `narrativa.md` ("entra um amanhecer novo e ele para") era um **fim**. Para o jam vira gancho: não amanhece; bate treze. A ideia do Diretor de Narrativa de "um sino distante bate uma vez" depois de tudo calar **é a mesma batida**: a décima terceira.
- O motivo do Relojoeiro continua de pé, com uma camada a mais: ele sabia que a corda dele acabaria naquela meia-noite, **e sabia o que vinha depois**.
  - **[NARRATIVA]** Fecha. Lógica interna, só para o time: quando a corda da torre acaba, o relógio não para, bate uma hora a mais. Por isso ele segurou os ponteiros no XII. O jogo nunca explica isso.
- O Relojoeiro passa a ser cego (o Vigia já era "os olhos"). Muda a arte dele, que ainda não foi desenhada: custo zero.
- Custo de produção: um contador de dias na tela, cerca de 10 falas, o número XIII e a porta no salão final (1 desenho ou efeito), e 13 batidas de sino. Sem cena animada.

## 6. Em aberto

- Texto final das falas, o número do dia e se o herói fala: [2] Diretor de Narrativa.
- Se a porta e o XIII saem só com efeito da engine ou pedem 1 desenho: [2] Diretor de Arte.
- As 13 batidas: [2] Diretor de Áudio (há sino na biblioteca?).
- Se este gancho fica, ou se o usuário prefere outro: usuário.

## 7. Fontes (abertas em 30/11/2026)

- Lenda de Hanuš: https://en.wikipedia.org/wiki/Prague_astronomical_clock e https://prague.eu/en/about-the-old-town-astronomical-clock/
- *Tom's Midnight Garden*: https://en.wikipedia.org/wiki/Tom%27s_Midnight_Garden e https://en.wikipedia.org/wiki/Thirteenth_stroke_of_the_clock
- *Momo*: https://en.wikipedia.org/wiki/Momo_(novel)
- Autômatos de Jaquet-Droz: https://en.wikipedia.org/wiki/Jaquet-Droz_automata
- Gancho e começo pelo meio: https://en.wikipedia.org/wiki/Narrative_hook e https://filmstories.co.uk/features/in-media-res-beginning-in-the-middle/
- Fim de demo: https://presskit.gg/field-guides/how-to-build-game-demo e https://bugnet.io/blog/demo-design-what-to-include-and-what-to-hold-back (blogs de divulgação; os números deles não são confiáveis, a ideia geral sim)
- Regras do Vibe Jam: https://vibejam.com/ e https://www.summerengine.com/blog/cursor-vibe-jam-2026-guide

Li os resumos devolvidos pela busca, não cada página inteira.

## 8. Vibe Jam: o que as regras de 2026 pedem (e onde o nosso jogo esbarra)

A edição de 2026 (Cursor Vibe Jam, do levelsio) **fechou em 1º de maio de 2026**. O site fala na próxima para **abril de 2027**, ainda sem datas nem regras. Se as regras se repetirem:

| Regra de 2026 | Como estamos |
|---|---|
| Só jogo **novo, feito durante o jam** (nada que existia antes do início) | **Risco alto.** O nosso jogo já existe desde novembro de 2026 |
| Jogar **no navegador**, de graça, sem cadastro | Hoje o jogo roda só no PC. A Godot exporta para navegador; **não foi testado** |
| **Sem tela de carregamento nem download pesado**: entrar quase na hora | **Risco alto.** Jogo de Godot no navegador baixa dezenas de MB antes de abrir, e a nossa arte é pesada. Não medido |
| 90% do código escrito por IA | Atendemos |
| Um trecho de código do jam dentro do jogo | Fácil |
| Uma inscrição por pessoa; multiplayer preferido, não obrigatório | Somos um jogador só |

### Medido pelo [2] Release Manager em 30/11/2026 (`production/release/vibejam-viabilidade.md`)

- Jogo exportado para navegador, sem publicar: **65 MB** para baixar (comprimido). Cortando as imagens de conceito e peças grandes: **39 MB**.
- Tempo até a primeira tela numa internet de 20 Mb/s: cerca de **24 s** inteiro, **14 s** com o corte. É estimativa: o jogo **não foi aberto num navegador**.
- Não testado na Web: sombreadores, som e leitura de arquivos. A exportação foi feita sem threads.
- Regra do "jogo novo": a de 2026 recusa jogo que existia antes de 1º/4/2026. O nosso nasceu em 29/11/2026; se a regra se repetir com início em abril de 2027, **seria recusado**.
- Correções ao resumo do chefe: o texto da regra diz "sem telas de carregamento nem downloads pesados", sem número e sem a expressão "quase instantâneo"; pede também um domínio próprio e o trecho de código do jam dentro do jogo.
