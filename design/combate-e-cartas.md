# Combate e cartas de poder (primeira versão jogável)

Base: `design/game-brief.md`. Cobre os passos 1 e 2 do Build order e adianta o passo 4. A seção 6 (arena, encontros, torre e câmera) é o retrabalho de 29/11/2026, pedido pelo usuário: arena maior que a tela, câmera seguindo o herói e cena de subida. A seção 7 é o guardião do Mostrador (30/11/2026). Todos os números são **botões de ajuste**: devem ficar em arquivos de dados (`assets/data/`), nunca fixos no código. Nomes são provisórios.

**Convenções.** Distâncias em U, medidas no plano do chão antes da projeção isométrica; `1 U = 64 px` (botão). Tempos em segundos. Dano final = dano base × multiplicadores das cartas, arredondado; sem defesa e sem crítico. Todo golpe tem três fases: preparo, ativo (acerta) e recuperação.

## 1. Combate base (passo 1)

**Herói:** vida 100 (faixa 80–150) · velocidade 5,5 U/s · invencível por 0,4 s depois de sofrer dano · sem cura nos passos 1 e 2.

**Ataque (clique esquerdo; segurar repete).** Combo de 3 golpes em arco, na direção do mouse lida no início de cada golpe. O herói não anda durante o golpe, só avança 0,4 U. Combo completo: 75 de dano em 1,15 s.

| Golpe | Dano | Alcance | Arco | Preparo | Ativo | Recuperação |
|---|---|---|---|---|---|---|
| 1 e 2 | 20 | 1,6 U | 120° | 0,07 | 0,08 | 0,15 |
| 3 | 35 | 2,0 U | 160° | 0,14 | 0,10 | 0,31 |

- O combo continua se o próximo comando chegar até 0,4 s depois do fim do golpe; senão volta ao golpe 1. Um comando dado até 0,15 s antes do fim fica guardado. **O passo do combo só avança quando o golpe chega à fase ativa:** cancelar o preparo com esquiva não avança o passo nem renova a janela de 0,4 s; cancelar durante o ativo ou a recuperação mantém a janela normalmente (decisão A5, 01/12/2026).
- Golpes 1 e 2 empurram 0,3 U; o golpe 3 empurra 1,5 U **e cancela o anúncio** de inimigos comuns.

**Especial, "Badalada" (clique direito).** Círculo de raio 2,4 U em volta do herói: dano 40, empurra 2,5 U, cancela anúncios de comuns. Preparo 0,18 · ativo 0,10 · recuperação 0,27. Recarga 4,0 s, contada do uso. Avança 0,4 U na direção da mira durante preparo e ativo (mesmo impulso do ataque, para acompanhar a animação sem o pé escorregar), mas **a caixa de acerto trava no ponto onde o ativo começa**, no mesmo centro do anel desenhado (decisão A6, 01/12/2026); a carta `Badalada Dupla` repete nesse mesmo centro. Papel: abrir espaço, enquanto o ataque é o dano em um alvo.

**Esquiva (espaço).** 3,2 U em 0,22 s, na direção do movimento (parado: na do mouse). Invencível nos primeiros 0,18 s. Recarga 0,55 s, contada do fim; 1 carga. Atravessa inimigos e projéteis, não atravessa paredes. **Cancela qualquer fase** do ataque e do especial.

**Resposta ao acerto:** inimigo comum treme 0,12 s (o anúncio dele não é cancelado) e o jogo pausa 0,04 s. Encostar em inimigo não causa dano: só golpes anunciados ferem.

## 2. Inimigos

Regras de anúncio para todos: pose + piscar + **área vermelha no chão igual à área real do golpe**; a direção trava no fim do anúncio, então a esquiva é sempre possível. Poucos inimigos anunciam ao mesmo tempo ("fichas de ataque"; quantas, na seção 6.2). Inimigo recém-surgido espera 1,0 s antes de agir.

| Inimigo | Sala | Vida | Vel. | Golpe | Dano | Anúncio | Brecha |
|---|---|---|---|---|---|---|---|
| **Corda-Curta** (perto) | 1 | 75 (cai com 1 combo completo) | 3,0 | A 1,5 U para e dá patada: arco 100°, alcance 1,9 U | 7 | 0,6 s: ergue o braço, arco no chão; trava nos últimos 0,15 s | Parado 0,9 s depois do golpe |
| **Atirador de Ponteiros** (longe) | 1 | 50 | 2,2 | Fica a 6–8 U, recua se o herói chega a 3,5 U. Projétil a 10 U/s, alcance 14 U, raio 0,25 U | 8 | 0,8 s: linha vermelha segue o herói; trava e pisca nos últimos 0,2 s | 3,0 s entre tiros |
| **Pêndulo** (bruto) | 3+ | 150 | 2,0 | Investida reta de 9 U × 1,4 U a 14 U/s. Não é cancelado por golpes | 22 | 1,0 s: recua, faixa no chão; trava nos últimos 0,3 s | Bateu na parede: tonto 1,5 s; senão 1,0 s |
| **Cuco-Bomba** | 4+ | 30 | 4,2 | A 1,5 U para, incha e explode: raio 2,2 U. Fere também inimigos | 25 | 0,9 s: círculo enchendo, tique-taque acelerando | Morto antes, não explode |

**Sala de combate:** a sala de teste de 20 × 12 U foi reprovada pelo usuário (pequena) e medida como curta demais (12 a 19 s). Vale a seção 6. Vida zero recomeça a sala nos passos 1 e 2.

## 3. Naipes e as 12 primeiras cartas

Os quatro naipes do brief ficam, com um ajuste: a lentidão passa a ser só do naipe de parar, e enferrujar vira dano contínuo, para os dois não se sobreporem.

| Naipe | Ideia | Jeito de jogar |
|---|---|---|
| **Pressa** (acelerar) | O herói fica mais rápido | Agressão e mobilidade |
| **Pausa** (parar) | O inimigo fica lento ou parado | Controle |
| **Eco** (voltar) | O que aconteceu acontece de novo | Dano atrasado, posicionamento |
| **Ferrugem** (enferrujar) | O tempo corrói | Dano contínuo que acumula |

**Vagas.** O herói tem 3 vagas: Ataque, Especial e Esquiva, uma carta por vaga. As 12 cartas são 4 naipes × 3 vagas. Cada carta tem níveis 1 a 3 (valores N1/N2/N3). Pegar outra carta para uma vaga ocupada **troca** a antiga.

**Estados.**
- **Lento X%:** movimento, anúncio e recuperação do inimigo ficam X% mais devagar. Não acumula: vale o maior e a duração renova.
- **Parado:** inimigo congela e o anúncio pausa (não cancela). Depois, 2 s imune a Parado. Elite e guardião: duração × 0,4.
- **Ferrugem:** até 5 pilhas; cada pilha causa 4 de dano/s, em pulsos a cada 0,5 s; dura 4 s e renova a cada pilha nova.
- **Eco:** repetição atrasada de um golpe. Só causa dano e empurrão: não ativa efeitos de cartas nem gera outro eco.

| # | Carta (id) | Naipe · Vaga | Efeito (N1/N2/N3) |
|---|---|---|---|
| 1 | Mão Ligeira (`pressa_ataque`) | Pressa · Ataque | Tempos dos golpes do ataque −20/−27/−33% |
| 2 | Lâmina Corroída (`ferrugem_ataque`) | Ferrugem · Ataque | Cada golpe aplica 1 pilha de Ferrugem; dano por pilha 4/5/6 por s |
| 3 | Golpe Arrastado (`pausa_ataque`) | Pausa · Ataque | Golpes deixam Lento 30/40/50% por 2 s; o golpe 3 deixa Parado 0,6 s |
| 4 | Badalada Dupla (`eco_especial`) | Eco · Especial | O especial se repete 0,8 s depois, no mesmo lugar, com 60/80/100% do dano |
| 5 | Badalada Muda (`pausa_especial`) | Pausa · Especial | O especial deixa Parado por 1,5/2,0/2,5 s quem ele acerta |
| 6 | Passo Duplo (`pressa_esquiva`) | Pressa · Esquiva | 2 cargas de esquiva, 0,9 s por carga / recarga 0,6 s / 3 cargas |
| 7 | Golpe em Eco (`eco_ataque`) | Eco · Ataque | Cada golpe se repete 0,6 s depois, no mesmo lugar, com 35/50/65% do dano |
| 8 | Badalada Rápida (`pressa_especial`) | Pressa · Especial | Cada golpe do ataque que acerta tira 0,4/0,55/0,7 s da recarga do especial |
| 9 | Badalada Oxidante (`ferrugem_especial`) | Ferrugem · Especial | O especial aplica 3/4/5 pilhas de Ferrugem |
| 10 | Instante Perfeito (`pausa_esquiva`) | Pausa · Esquiva | Golpe que atravessa o herói invencível deixa todos Lentos 50% por 2,0/2,5/3,0 s; recarga 4 s |
| 11 | Passo em Eco (`eco_esquiva`) | Eco · Esquiva | No ponto de partida, um eco golpeia 0,4 s depois: raio 1,8 U, dano 25/35/45 |
| 12 | Rastro de Ferrugem (`ferrugem_esquiva`) | Ferrugem · Esquiva | A esquiva deixa um rastro de 3,2 × 1,0 U por 2,5/3,5/4,5 s; quem pisa ganha 1 pilha a cada 0,5 s |

**Passo 2** usa só as cartas 1 a 6 (os quatro naipes e as três vagas já aparecem), sem combos. Depois da escolha, a sala 1 (seção 6.2) recomeça com +1 inimigo por onda (até +3); morrer zera as cartas.

## 4. Combos (passo 4)

Combo é uma carta que liga dois naipes. Fica numa quarta vaga, **Combo**, que guarda um só; pegar outro troca.

| Combo | Naipes | Efeito |
|---|---|---|
| **Estilhaço** | Pausa + Ferrugem | Golpear um inimigo Lento ou Parado consome as pilhas de Ferrugem dele e causa 15 de dano por pilha, de uma vez |
| **Tempo Guardado** | Pausa + Eco | Quando o Parado acaba, o inimigo sofre de novo 50% do dano que recebeu enquanto estava parado. *Se a Hora Parada entrar (`bonecos-e-niveis.md` 2.4): o Estalo causa +25% de dano, e o efeito acima continua valendo só para o Parado de carta.* |
| **Pós-imagem** | Pressa + Eco | Depois de esquivar, o próximo golpe do ataque em até 1,5 s se repete com 100% do dano |

**Quando aparecem:** um combo só entra no sorteio enquanto o herói tem equipada pelo menos uma carta de cada um dos dois naipes. Aí, cada oferta tem 25% de chance de trazer um combo no lugar da terceira carta; depois de 3 ofertas seguidas sem combo, a quarta traz um. No máximo 1 combo por oferta. Se uma troca tirar um dos naipes, o combo fica apagado até o naipe voltar.

## 5. Regras de oferta

1. Entram no sorteio todas as cartas liberadas, menos as que já estão no nível 3.
2. Cada carta tem um tipo e um peso: **Nova** (vaga vazia) 3 · **Melhoria** (carta que o herói já tem, sobe 1 nível) 2 · **Troca** (vaga ocupada por outra carta; entra no nível da que sai) 1.
3. Peso × 1,5 para naipes que o herói já tem; peso × 0,5 para carta mostrada e recusada na oferta anterior.
4. Sorteiam-se 3 cartas diferentes, com no máximo 1 Troca e no máximo 2 do mesmo naipe.
5. Primeira oferta da tentativa: 3 naipes diferentes e pelo menos uma carta de Ataque.
6. Se sobrarem menos de 3 cartas possíveis, mostram-se as que houver.
7. O sorteio usa uma semente por tentativa, para repetir uma tentativa em teste.

**Raridade:** não há na primeira versão. Os níveis 1 a 3 já fazem a carta crescer, e uma camada a menos deixa a escolha mais clara. Fica para depois: sala de elite dar a oferta com +1 nível.

## 6. Arena, encontros, torre e câmera

Com zoom 1,0 a tela mostra uma janela de **30 U de largura por 34 U de altura** de chão (1920 ÷ 64 e 1080 ÷ 32): 15 U para cada lado do centro e 17 U para cima e para baixo.

### 6.1 Salas

| Sala | Tamanho | Na tela (só o piso) | Quanto a câmera mostra | Uso |
|---|---|---|---|---|
| **Salão** (padrão) | 44 × 30 U | 3349 × 1674 px, 1,7 tela de largura | 68% do piso no centro, 43% nos cantos | Combate comum. 5,5 vezes a área da sala antiga |
| **Galeria** (comprida) | 56 × 22 U | 3530 × 1765 px | 61% no centro, 42% nos cantos | Combate em avanço: as ondas surgem sempre à frente |
| **Mostrador** (guardião) | círculo de raio 18 U | 2304 × 1152 px | inteiro com zoom 0,85 e a câmera no centro | O piso é um mostrador de relógio |
| **Antecâmara** | 20 × 12 U (a sala já pintada) | cabe na tela | 100% | Pé da torre, sem combate: a tentativa começa aqui |

Teto de design: largura + fundo ≤ 90 U. Não é mais limite de textura (o piso virou textura que se repete, ADR-0002); serve para a sala não virar corrida. O herói entra pelo canto da frente (embaixo na tela) e as saídas ficam nas paredes do fundo: **avançar é sempre subir na tela**.

### 6.2 Encontros

- **Três ondas por sala.** A onda 1 já está na sala, de sentinela. A seguinte surge quando sobra 1 inimigo ou menos (não se caça o último pela sala). No máximo 8 inimigos vivos.
- **De onde surgem:** cada sala tem 12 a 16 pontos de surgimento, pelo menos 3 por quadrante e a 2 U ou mais de pilares. Cada inimigo usa um ponto entre 8 e 14 U do herói, de preferência dentro da tela, e a onda se divide em 2 ou mais pontos. Aviso de 0,8 s no chão; fora da tela, seta na borda.
- **Orçamento de vida por sala** (soma da vida dos inimigos), dividido nas ondas em cerca de 25%, 35% e 40%:

| Andar | Orçamento | Fichas (perto + longe) | Inimigos |
|---|---|---|---|
| 1 | 1050–1250 | 1 + 1 | Corda-Curta, Atirador; 1 Pêndulo na sala 3 |
| 2 | 1200–1400 | 2 + 1 | entram Cuco-Bomba (até 3 vivos) e 1 Pêndulo por onda |
| 3 | 1400–1600 | 2 + 2 | até 2 Pêndulos vivos |

- Depois de um golpe, a ficha descansa **1,0 s** antes de passar a outro inimigo. Pelo menos metade do orçamento é de inimigos de perto; no máximo 3 Atiradores vivos.
- **Sala 1 (Salão):** onda 1, 3 Corda-Curta de sentinela a 16 U da entrada; onda 2, 4 Corda-Curta + 2 Atiradores; onda 3, 5 Corda-Curta + 2 Atiradores. Total 1100 de vida.
- **Sala 2:** como a sala 1, mais 1 Atirador de sentinela (1150). **Sala 3:** como a sala 2, com 1 Pêndulo no lugar de 2 Corda-Curta da onda 3.
- **Sala 5:** elite, um Pêndulo com vida × 2,5 mais duas ondas comuns (800 de vida).
- **Ajuste de 30/11/2026** (medido pelo robô, sem janela, 24 salas por caso): mais inimigos só não alongava a sala, porque golpes em área matam vários juntos; a duração segue a vida total. E a vida perdida vinha de muitos golpes de 10 e 12. Por isso: mais vida por inimigo (o Corda-Curta ainda cai com um combo completo, 20 + 20 + 35), menos dano por golpe, ficha descansando mais e Atirador atirando menos.

| Medida no robô (sala 1) | Antes | Depois |
|---|---|---|
| Esquiva 70%: tempo / vida perdida | 26,8 s / 21 | 32,3 s / 18 |
| Esquiva 30%: tempo / vida perdida | 25,9 s / 55 (máx. 100, 1 derrota) | 29,9 s / 37 (máx. 67) |

- **Alvos** (uma pessoa: sala de 45 a 60 s). A morte vem da soma do andar, não de uma sala só: não há cura entre as salas do mesmo andar.

| Robô | Sala 1 | Sala 2 | Sala 3 | Andar 1 inteiro (3 salas seguidas) |
|---|---|---|---|---|
| Tempo, qualquer esquiva | 30–40 s | 32–42 s | 35–45 s | — |
| Esquiva 70%: vida perdida | 10–20 | 12–22 | 15–25 | vence 90% ou mais |
| Esquiva 30%: vida perdida | 25–40 | 28–42 | 30–45 | vence 30 a 60% (morre em geral na sala 3) |
| Vitória numa sala isolada, começando com 100 | 100% / 95% ou mais | igual | igual | — |

- Se passar disso, ajustar nesta ordem: descanso da ficha, número de fichas, intervalo de tiro do Atirador, vida total da sala; o dano dos inimigos é o último recurso.

### 6.3 Regras de espaço

- **Pilares:** colisão circular de raio 0,8 U (o pilar de 128 px já especificado). Salão: 4 a 6. Galeria: 6 a 8, em duas fileiras. Mostrador: nenhum. Não se quebram na primeira versão.
- Param movimento, esquiva, projéteis e a investida do Pêndulo (que fica tonto 1,5 s, como na parede). Não param golpes em área (arcos do herói, Badalada, patada, explosão) nem a visão dos inimigos.
- Vão mínimo de 4 U entre pilares e entre pilar e parede. O Salão guarda um miolo livre de 16 × 12 U. Nenhum pilar a menos de 6 U da entrada, das saídas e do elevador.
- **Bordas:** duas paredes ao fundo e duas bordas abertas na frente, que dão para o vão da torre. **Não há queda** na primeira versão: uma barreira invisível segura herói e inimigos, e o empurrão para ali.
- **Percepção:** a sentinela nota o herói a 12 U, quando sofre dano ou quando um aliado a até 6 U é alertado. Alertado, não esquece. As ondas 2 e 3 já surgem alertadas.
- **Inimigo fora da tela não ataca:** só recebe ficha quem está dentro da tela com 1,5 U de folga; os outros se aproximam.

### 6.4 Torre

> **Nota (30/11/2026):** o usuário pediu 5 a 6 níveis de 5 a 10 min e o poder de parar o tempo. O esboço `design/bonecos-e-niveis.md` troca este bloco por níveis de 2 andares de 3 salas, com cura e vida máxima novas (seção 5.4 de lá). **Vale o que o usuário aprovar;** até lá, esta seção segue como está.

- **Bloco 1:** Antecâmara → 3 andares de 3 salas (2 Salões e 1 Galeria, em ordem sorteada; a sala 1 é sempre Salão) → Mostrador com o guardião. São 9 salas de combate e 9 escolhas de carta; elite na sala 5 (perto de 5 min), guardião perto de 10 min.
- **Entre salas do mesmo andar:** porta e corte rápido, no máximo 1 s sem controle.
- **Cena de subida:** acontece 4 vezes: da Antecâmara ao andar 1 (nos primeiros 10 s de jogo) e depois da terceira sala de cada andar. Um elevador de 8 × 8 U, encostado na parede do fundo, liga quando a sala está limpa e a carta foi escolhida; o herói sobe nele e aperta interagir.
  - **Dura 5 s** (faixa 4 a 6; 7 s na subida final, que revela o Mostrador por baixo). A câmera sobe junto: a sala some embaixo, passam o poço da torre, engrenagens e pêndulos, e o andar seguinte chega por cima.
  - **Não é espera:** o herói anda, ataca e esquiva no elevador; a vida sobe **+25** aos poucos (é a cura da primeira versão); o HUD mostra o número do andar e o ponteiro da torre avançando uma hora.
  - **Pular:** depois de vista uma vez na sessão, segurar esquiva por 0,5 s leva direto à chegada, assim que a sala seguinte estiver carregada. A cura vale do mesmo jeito.
  - **Chegada:** nenhum inimigo age nos primeiros 1,5 s.

### 6.5 Câmera

1. **Herói primeiro:** ele nunca passa de 20% da tela a partir do centro (384 px para os lados, 216 px para cima e para baixo), nem na esquiva. Atraso suave de 0,12 s.
2. **Mira depois:** o alvo da câmera é o herói mais 20% da distância até o cursor, até 3 U (no controle, 2,5 U na direção da mira).
3. **Inimigos não puxam a câmera** nas salas comuns, para ela não balançar. Só no Mostrador: zoom 0,85 e alvo 70% herói + 30% guardião.
4. **Limite:** o centro da câmera fica a 7 U ou mais das bordas do piso. Nos cantos a regra 1 vence: a câmera chega mais perto da borda e mostra mais vão da torre.
5. **Nunca sai da tela:** o herói, a vida dele e toda área vermelha de golpe que pode acertá-lo (garantido pela regra de 6.3). O que está fora ganha seta na borda: onda surgindo, os 2 últimos inimigos, e portas ou elevador com a sala limpa.
6. Pilar ou objeto de frente fica meio transparente quando cobre herói, inimigo ou aviso.

## 7. Guardião do Mostrador

Chefe do bloco 1, na sala Mostrador (6.1), perto de 10 min. Será animado com **esqueleto 2D** (desenho cortado em partes, movido por ossos). Regras de perigo da seção 2 valem inteiras: área vermelha igual à área real, direção travada no fim do aviso, e todo golpe é esquivável.

### 7.1 Quem é
- **Nome: o Vigia** (letreiro do chefe: "o Vigia da Quarta Hora"; o Mostrador é a hora IV da direção de arte). Definido pelo [2] Diretor de Narrativa (`design/narrativa.md`). Ligação: é o primeiro autômato a que o Relojoeiro deu corda, posto no Mostrador para que ninguém passe da quarta hora: guarda a quarta hora, a do primeiro clarão: a cada clarão ergue de novo os pesos que dão corda à torre. (Quem faz o dia voltar é o Relojoeiro, à meia-noite; correção do [2] Diretor de Narrativa, 30/11/2026.) O vidro da cabeça trinca cada vez que o herói dobra o tempo diante dele, porque aquele mostrador só aguenta uma hora, a do Relojoeiro. (O Relojoeiro não parou o tempo: ele prendeu o dia.)
- **Aparência:** autômato de latão e aço escuro, ombros largos, corpo de caixa de engrenagens aberta, chave de corda gigante nas costas. Cabeça é um mostrador de relógio com vidro, os dois ponteiros são os olhos. Braço direito é um pêndulo; o esquerdo termina num cubo de onde saem dois ponteiros-lâmina.
- **Tamanho:** 3 U de largura na base (colisão: círculo de raio 1,5 U), 5 U de altura (320 px) com os ponteiros recolhidos. Alcances abaixo são medidos do centro do corpo.

| Vida | Velocidade | Parado / Lento | Cancelável por golpe |
|---|---|---|---|
| 3000 (faixa 2400–3600) | 2,0 U/s, fica a até 9 U do centro | Parado × 0,4 (regra da seção 3); Lento e Ferrugem valem | Não. O empurrão do herói não o move |

### 7.2 Golpes

| Golpe | Aviso | Área | Dano | Recuperação (brecha) |
|---|---|---|---|---|
| **A. Varredura** (ponteiro-lâmina) | 1,0 s; trava nos últimos 0,25 s | Setor de 100°, raio 6,5 U, na direção do herói | 20 | 1,2 s |
| **B. Pêndulo** | 1,1 s; trava nos últimos 0,3 s | Semicírculo de 180°, raio 5,5 U. Ida e volta na mesma área, 0,9 s entre as duas | 22 na ida, 14 na volta | 1,3 s depois da volta |
| **C. Badalada** (cabeça) | 1,2 s: a cabeça incha e um círculo de 2,5 U pulsa no chão | Anel de 1,0 U de largura que sai do corpo a 7 U/s até a borda (18 U). A passagem dura 0,14 s, menos que a invencibilidade da esquiva (0,18 s) | 18 | 1,0 s |
| **D. Estocada de Ponteiros** (fase 2 em diante) | 0,9 s em cada círculo; cada um trava 0,25 s antes de bater | 5 círculos de raio 1,4 U, um a cada 0,4 s, cada um onde o herói está na hora de travar | 18 cada | 1,5 s depois do último |

- **Escolha:** sorteia um golpe que sirva (A e B só se o herói estiver a até 2 U do alcance; senão C ou D), nunca o mesmo golpe duas vezes seguidas. Entre golpes ele anda até o herói.
- **Aviso mínimo** de qualquer golpe novo: 0,7 s. Não se corta aviso para dificultar; dificulta-se com a pausa e a mistura.

### 7.3 Fases por vida

| Fase | Vida | O que muda | Pausa entre golpes |
|---|---|---|---|
| 1 | 100–65% | A, B e C. Vidro inteiro | 2,0 s |
| 2 | 65–30% | Entra D. Vidro trincado. Na virada ele se encolhe por 2,0 s sem agir e leva dano normal | 1,5 s |
| 3 | 30–0% | Entra o **Ponteiro do Chão**: faixa de 2 U de largura, do centro à borda, gira 20°/s (uma volta em 18 s) e **inverte o sentido a cada Badalada**. Aviso de 2,0 s (sombra, depois vermelha). Toque causa 15, uma vez a cada 0,4 s. Não fere o guardião. Vidro quebrado | 1,2 s |

Sem lacaios na primeira versão, para a luta ficar legível; candidato para depois.

### 7.4 Partes do corpo e ossos (lista para o Diretor de Arte)

Cada parte é uma imagem solta, com pivô na junta. Hierarquia: `pelve` é a raiz.

| Osso / parte | Pai | Mexe em |
|---|---|---|
| `pelve` (base do corpo, sobe e desce quando ele anda) | raiz | caminhada e peso de todos os golpes |
| `perna_esq_coxa`, `perna_esq_canela`, `perna_esq_pe` e as três de `perna_dir_` (6 partes) | pelve | caminhada; o pé bate no chão na Estocada |
| `torso` (caixa de engrenagens, abre e fecha) | pelve | respira; abre mais na Badalada e na virada de fase |
| `chave_de_corda` (nas costas) | torso | gira sempre; gira rápido na fase 3 |
| `cabeca_aro` e `cabeca_face` (moldura e mostrador) | torso | Badalada: incha e balança para trás e bate para a frente |
| `cabeca_vidro` em 3 estados: inteiro, trincado, quebrado | cabeca_aro | troca de imagem a cada fase |
| `cabeca_olho_hora` e `cabeca_olho_minuto` (ponteiros pequenos no rosto) | cabeca_face | olham o herói; giram sozinhos no aviso |
| `braco_d_ombro`, `braco_d_haste` e `braco_d_peso` (pêndulo, lente de peso) | torso | Pêndulo: sobe no aviso, balança 180° |
| `braco_e_ombro` e `braco_e_antebraco` | torso | Varredura e Estocada |
| `braco_e_cubo` (eixo) | braco_e_antebraco | gira os ponteiros |
| `ponteiro_hora` (curto, grosso, 4 U) e `ponteiro_minuto` (longo, fino, 6,5 U) | braco_e_cubo | Varredura: giram juntos; Estocada: apontam para baixo e batem |
| `corrente_pendulo` (2 pedaços, secundária) | braco_d_haste | só balança, sem golpe |

Total: 23 partes, mais o vidro em 3 imagens: 26 imagens. Poses de **aviso** de cada golpe (para o desenho): A, braço esquerdo erguido de lado, ponteiros abertos; B, braço-pêndulo recuado no alto; C, cabeça inchada, torso aberto; D, os dois ponteiros erguidos acima da cabeça. Ganchos da narrativa: os dois `cabeca_olho_*` sempre miram o herói, e na derrota a `chave_de_corda` gira solta para trás. O braço-pêndulo precisa de **silhueta diferente** da do inimigo Pêndulo (haste longa e fina de relógio de pêndulo, peso em lente, preso ao ombro; o inimigo é um bruto compacto). Ficam fora da lista: o piso e os ponteiros do chão (decalques do cenário, item 22 da arte).

### 7.5 Como usa o Mostrador
- Círculo de raio 18 U, sem pilares, sem queda (barreira invisível, 6.3). O herói entra pela borda da frente, a cerca de 16 U do centro. O guardião fica no centro, parado, e acorda 2,0 s depois da chegada; a barra de vida dele aparece na tela.
- Ele **não sai de 9 U do centro**, então o herói sempre tem o anel de fora (de 9 a 18 U) para correr em círculo. O cerco é pelos golpes: A e B obrigam a entrar e sair do alcance; C obriga a esquivar no tempo certo, de qualquer lugar; D obriga a correr; o Ponteiro do Chão faz o herói trocar de lado.
- Zoom 0,85 mostra a sala inteira; câmera 70% herói e 30% guardião (6.5). Toda área vermelha cabe na tela; seta na borda só se o herói passar de 16 U do centro.
- **Alvos (estimativa, nada medido):** luta de 70 a 120 s. Robô com esquiva 70%: vence 85% ou mais, perde de 35 a 55 de vida. Robô com 30%: vence 20 a 40%, perde de 70 a 100. Ajuste, nesta ordem: vida do guardião, pausa entre golpes, dano do golpe D, dano do Ponteiro do Chão.

## Em aberto
- Cura: por enquanto só os +25 de cada subida. Rever no passo 3, com as portas e os prêmios.
- Queda de inimigos pelas bordas (empurrados pela Badalada): candidata para depois.
- Alvos da seção 6.2: medidos só pelo robô e só na sala 1. Falta uma pessoa jogar, e faltam as salas 2 e 3 para medir o andar inteiro.
- Nomes de inimigos, cartas e naipes: provisórios, a narrativa pode trocar.
- Faltam combos para Pressa + Pausa, Pressa + Ferrugem e Eco + Ferrugem.
