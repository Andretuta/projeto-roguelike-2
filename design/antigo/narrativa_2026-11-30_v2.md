# Narrativa: Torre das Horas

Dono: [2] Diretor de Narrativa. Documento curto (rota leve). O que está aqui é decisão da narrativa; o que muda o conceito vai ao usuário pelo chefe. Versão anterior: `design/antigo/narrativa_2026-11-30_v1.md`.

## Premissa (provisória, a partir de `design/game-brief.md`)
- O Relojoeiro não parou o tempo: **prendeu o dia**. A torre vive o mesmo dia em laço, de meia-noite a meia-noite. Os ponteiros andam, mas quando chegam de novo à meia-noite, tudo volta ao começo. Por isso a morte do herói "volta o relógio" e o dia recomeça.
- **Quem faz o dia voltar é o Relojoeiro, à meia-noite, no topo.** Os guardiões não devolvem ninguém: cada um mantém a sua hora batendo igual, todo dia. (Corrige a versão 1, que punha o Vigia devolvendo o herói na quarta hora.)
- **Por que ele prendeu o dia (proposta, a confirmar com o usuário pelo chefe):** a corda da torre estava no fim. À meia-noite daquele dia o relógio ia parar para sempre, e o Relojoeiro, que é feito de corda como as suas máquinas, pararia junto. Ele preferiu viver o mesmo dia para sempre a ver aquele dia acabar.
- As cartas do herói usam o mesmo poder do Relojoeiro (acelerar, parar, voltar, enferrujar). Cada vez que o herói dobra o tempo, a máquina da torre sofre.
- Subir a torre é atravessar o dia: cada nível é uma parte do dia e termina numa hora, guardada por um guardião. Derrubar o guardião **solta** aquela hora: ela deixa de bater igual.

## Os seis níveis (30/11/2026; espinha do chefe em `design/niveis-esboco.md`)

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
- `design/combate-e-cartas.md`, linha 184: "quem chega até ali volta ao começo do dia" (texto que eu dei ao Game Designer). Trocar por: "Guarda a quarta hora, a do primeiro clarão: a cada clarão ergue de novo os pesos que dão corda à torre."
- `design/bonecos-e-niveis.md`, linhas 255 a 260: as horas IV, VI, VIII, X, XI, XII e os lugares (Salão das Engrenagens no nível 1; Poço do Pêndulo Maior; Mostrador Maior de céu aberto no nível 6) são de antes da decisão do usuário. Valem as horas e os lugares desta seção.
- `design/direcao-de-arte.md`, linha 310 (salas como plataformas penduradas sobre o vão), e `design/niveis-esboco.md`, linhas 23, 68 e 87: batem com a decisão do usuário de 30/11/2026 (sala fechada, chão até as paredes, nada flutuando). O vão da torre só aparece pelas janelas e na subida.
- `design/direcao-de-arte.md`, linha 306, e `production/TIME.md`, "Mostrador": a sala do guardião do bloco 1 fica "atrás do vidro gigante do relógio, com o bloco inteiro lá embaixo". Com o nível 1 no pé da torre, isso não cabe: a arena do Vigia é redonda, com um mostrador no piso e o IV marcado, mas embaixo, sem vidro gigante. O relógio grande visto por dentro é do nível 6.
- Nome "O Carrilhão" para o nível 3 repete o nome do inimigo Carrilhão (nível 4). Proposta: Casa dos Sinos.
