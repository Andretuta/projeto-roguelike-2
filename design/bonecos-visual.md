# Bonecos: leitura visual, famílias, Hora Parada e pedidos (v0)

Dono: [2] Diretor de Arte · 30/11/2026 · resposta ao esboço `design/bonecos-e-niveis.md` (do chefe).
**Só texto.** Nada foi gerado, nenhum crédito foi gasto, nada foi enviado ao Ilustrador. Tamanhos em px e contagens de imagem são **estimativas minhas, nada medido**; o número real vem do Corda-Curta em partes (lote 13) e do herói em partes (lote 14), que ainda estão na fila do Ilustrador.

## 1. Resumo

- **Trocar a silhueta:** Escudeiro (ficava um Corda-Curta mais alto) e a **elite** (friso dourado some em cima de bicho de latão).
- **Ajustar:** Mola, Traça, Lançador, Afiador, Ampulheta (areia não pode ser ciano), Dá-Corda, Pêndulo (mais baixo e largo), Contratempo (tronco triangular), e os guardiões Sineira-Mor, Gêmeos e Mestre (detalhes na seção 4).
- **Manter:** Tique, Cuco-Bomba, Engraxador, Sineiro, Bate-Estaca, Carrilhão, Couraça, Ferreiro, Relojoeiro.
- **Famílias:** de 5 para **3 famílias de esqueleto + os pequenos em tira + 1 solo** (seção 5). O Cuco-Bomba e a Mola saem do "inseto" e do "barril"; a Ampulheta entra no inseto (muitas pernas).
- **Desenhos novos:** 22 corpos (16 inimigos + 6 guardiões) = cerca de **66 imagens só na direção `se`** (22 modelos + 44 folhas). Se o teste 3D do Tripo passar, cai para **cerca de 22** (só os modelos).
- **Ordem:** a do chefe está certa nos três primeiros (Tique, Mola, Escudeiro); entra o Pêndulo no mesmo lote (a sala 3 do nível 1 já o pede) e cada guardião fecha o lote do seu nível (seção 7).

## 2. Regras de leitura (valem para todos)

1. **Quatro canais de silhueta:** altura (degraus: até 100 · 110–150 · 170–210 · 240 · 300 ou mais), massa (redondo, esguio, largo, rasteiro, triangular), topo (a coisa mais alta: cabeça lisa, cúpula, sino, funil, chave) e objeto de papel (garra, escudo, besta, lâmina, mola). **Dois bonecos que podem estar juntos na tela diferem em pelo menos 2 canais, um deles altura ou massa.** Cor sozinha não conta: a luz do jogo escurece e esfria tudo.
2. **O aviso muda a silhueta.** A pose de `aviso` ocupa pelo menos 15% a mais ou a menos de área que o `idle` (ergue o braço, incha, tomba a cabeça, agacha). Com 14 na tela, quem vai bater se lê pelo corpo antes de ler pelo desenho vermelho no chão.
3. **Teste do borrão:** cada figura reduzida a mancha chapada de tinta, a 1x, tem de ser reconhecível. Antes de aprovar um lote, a bancada monta uma prova com **as silhuetas do nível juntas no piso** (`prova_silhuetas_nivel_N.png`), até 14.
4. **Claridade:** o herói é a figura mais clara. Nenhum inimigo passa de `#B9B2A0` nos pontos mais claros (marfim `#F4EAD5` é do herói).
5. **Cor do corpo:** ferro `#4A4F5C` / ferro frio `#6B7285`, cobre queimado `#A5522A` (puxado para o marrom, nunca para o vermelho) e latão escuro `#8A6A2A` ou `#6B4A1E`. **Ouro `#F2C94C` nunca no corpo de inimigo**: é só da marca de elite e do cenário.
6. **Núcleo (olho) por papel:** quem ataca tem núcleo âmbar apagado que só vira vermelho no `aviso` (regra que já vale). **Quem é Apoio (Engraxador, Dá-Corda) tem núcleo verde-azinhavre `#5FBF7A` e nunca fica vermelho**: "este aqui eu mato primeiro" se lê pela cor do olho, de longe. Ciano é só poder de tempo (Marca, Estalo, herói).
7. **Vermelho só perigo, ciano só tempo:** vale também para brasa, vapor, areia e faíscas (ver o Ferreiro, a Ampulheta e o Contratempo).
8. **Grade de tamanhos (quadro e pivô nos pés, no pixel de contato com o chão):** corpo até 150 px em quadro de 256 (pivô 128,224); 170 a 210 px em quadro de 320 (pivô 160,288); 240 px em 384 (pivô 192,336); guardiões de 280 a 400 px em 512 (pivô 256,448). **O Diretor Técnico confirma os quadros.**

## 3. Revisão boneco por boneco (os 18 inimigos)

Altura é o corpo em pé, na tela a 1x (herói 144, Corda-Curta 112, Atirador 136).

| # | Boneco | Corpo (px) | Veredito | Silhueta que vale e o que mudar |
|---|---|---|---|---|
| 1 | Tique | 56 de largura, 40 de altura | manter | Besouro achatado, 6 patas de arame, a chave de corda é o único espinho vertical. Latão escuro. Todos do bando com a mesma silhueta (±10% de tamanho): o bando tem de ler como uma mancha só |
| 2 | Mola | 96 (agachada 64, no ar 140) | ajustar | Cubo de ferro de cantos vivos sobre uma mola de cobre: é o único "cubo + espiral". Agachar e esticar já anunciam o salto. O aviso é o círculo vermelho do pouso; a sombra de contato dela fica pequena e preta |
| 3 | Traça de Latão | 64, voa 40 acima do chão | ajustar | Asas **pontudas em forma de folha**, não redondas: asa-mostrador redonda lê como dois escudos do Escudeiro. A rachadura do mostrador entra só como textura. Sombra de contato separada do corpo (a distância mostra que voa) |
| 4 | Corda-Curta | 112 | manter (feito) | Barril de cobre, garra enorme na horizontal |
| 5 | Atirador de Ponteiros | 136 | manter (feito) | Esguio em pé, cabeça de mostrador redonda, besta no braço |
| 6 | Cuco-Bomba | 80 | manter | Bola de cobre com bico e portinha no peito. O `aviso` é inchar: a silhueta cresce 25%, a mais legível de todas. Não se confunde com a Mola: redondo e cobre, não cubo e ferro |
| 7 | Escudeiro de Mostrador | 132 (escudo sobe a 150) | **trocar** | Como está (Corda-Curta mais alto com escudo) confunde com o Corda-Curta a 10 U. Fica: **cabeça de cúpula de latão** (nenhum outro tem cúpula), **escudo-mostrador redondo maior que o tronco e mais alto que a cabeça**, punho curto sem garra. O escudo é a peça mais clara dele (latão `#B8862F`): a parte "não bata aqui" é a que mais aparece. Costas nuas com a chave: onde bater se lê sozinho |
| 8 | Lançador de Molas | 128 (cesto sobe a 150) | ajustar | Dos esguios é o **corcunda**: cesto grande nas costas, molas saindo como cabelo, mais alto atrás que na frente. Cobre queimado |
| 9 | Engraxador | 88 | manter + núcleo verde | Almotolia gigante no lugar da cabeça, bico comprido que aponta para o aliado que ele vai azeitar |
| 10 | Afiador | 108 (inclinado) | ajustar | Dos esguios é o **baixo e inclinado para a frente**, com as duas lâminas na horizontal: uma linha deitada, enquanto Atirador e Lançador são linhas em pé. Ferro frio claro, roda de amolar (um círculo) no peito |
| 11 | Sineiro | 150 | manter | Corpo fino, sino como cabeça (bronze `#7A5A2A`): mais alto que todos os comuns. No `aviso` tomba o sino para trás |
| 12 | Ampulheta | 100 de altura, 130 de largura | ajustar | Silhueta única (duas bolhas e oito pernas de aranha). **A areia não é ciano**: ciano é a cor da Marca e um inimigo com ciano parece já marcado. Vidro fumê azul-ardósia com aro de latão, areia ocre `#CDB38A`. O Lento do herói aparece como poça de areia ocre no chão |
| 13 | Dá-Corda | 140 (chave-lança passa de 190) | ajustar | Barril como o Corda-Curta, mas com **funil de latão de chapéu** e a **chave-lança em pé, acima da cabeça**: a linha vertical fina o separa da garra horizontal. Núcleo verde (Apoio) |
| 14 | Pêndulo | 170 de altura, 200 de largura | ajustar | O **largo e baixo** (aríete). O peso é uma **esfera** no lugar da cabeça, sem haste visível: a haste longa e fina com lente é do braço do Vigia. O quadro de 320 e o pivô da spec ficam; muda só a proporção do corpo (antes "cerca de 200 de altura") |
| 15 | Bate-Estaca | 210 (pistão a 240 erguido) | manter | O único alto e vertical dos pesados. O vapor é partícula: pausa na Hora Parada |
| 16 | Carrilhão | 240 | manter | Três sinos empilhados em escala (pirâmide) sobre rodas dentadas. Os sinos são os do Sineiro em tamanho maior: **peça repetida de graça** |
| 17 | Couraça de Ferro | 200 (alabarda a 240) | manter | O único pesado **humanoide** (cavaleiro, visor de mostrador). Ferro claro-azulado: é o teto de claridade dos inimigos |
| 18 | Contratempo | 190 | ajustar | **Tronco triangular** de metrônomo (o único triângulo da tela), dois braços-martelo longos, a agulha do metrônomo passa acima dos ombros. As faíscas ciano saem só da agulha: é o tempo do herói sendo roubado, nunca espalhadas pelo corpo |

**Elite (trocar):** friso dourado por shader some em cima de latão e cobre. Fica: **contorno de ouro de 2 px** (shader, usa a mesma leitura de vizinhos do contorno de luz), **escala 1,12** (corpo maior, de graça e de longe) e **um ícone pequeno da marca** acima da cabeça (4 formas: chave dupla = Corda Dupla, escudo = Blindado, raias = Apressado, âncora = Ancorado). O ícone sai numa folha única de 4 pequenos, desenhada uma vez. Sem anel no chão (o anel do chão é da Marca, seção 6).

## 4. Guardiões

Frame 512 para todos; só a direção `se` (o guardião sempre encara o herói; costas só se o teste mostrar que faz falta).

| Nível | Guardião | Corpo (px) | Veredito | Silhueta e o que mudar |
|---|---|---|---|---|
| 1 | Vigia da Quarta Hora | 300 | manter (já escrito) | Ombros largos, cabeça de mostrador com 3 estados de vidro, braço de pêndulo de haste longa e fina com lente; as duas mãozinhas do rosto sempre miram o herói; a chave de corda de trás gira solta ao cair. Mesmo esqueleto do herói em partes (26 imagens) |
| 2 | Ferreiro das Molas | 360 | manter | Gigante largo (260 de largura), braço-marreta de um lado e braço-mola do outro: a assimetria já o separa de tudo. A forja da barriga brilha em **âmbar fosco `#E8902A`** e só vira vermelho no `aviso`. **O chão quente da fase 3 tem borda vermelha** (é dano): brasa escura por dentro, fio vermelho por fora |
| 3 | Sineira-Mor | 380 | ajustar | Triângulo alto (saia de sino) com coroa de sininhos. **Braços de corda grossa** (14 px) com um contrapeso de bronze na ponta: corda fina some a distância. Anéis de som são vermelhos (dano); as paredes de luz da Hora Parada são ciano (seção 6) |
| 4 | Gêmeos (Tic e Tac) | 280 cada | ajustar | Dois esguios no mesmo corpo, **armas diferentes**: Tic com lança longa e fina (ferro frio), Tac com lâmina em arco larga (cobre). Assim se lê quem age. Quem está parado fica **apagado** (olho âmbar apagado, corpo 35% mais escuro); quem age acende. A haste de âncora no alto é um objeto à parte, desenhado uma vez |
| 5 | Mestre do Pêndulo | 400 | ajustar | Cavaleiro magro **montado** num disco de pêndulo pendurado por uma haste que sobe para fora da tela: linha vertical e disco, diferente do Vigia (que é em pé) e do Pêndulo comum (esfera sem haste). O pêndulo gigante da sala é do cenário (E), não do boneco |
| 6 | Relojoeiro | 240 | manter | Menor que todos os guardiões, e é de propósito: velho curvo de casaco comprido, parecido com o herói em proporção. Casaco escuro (tinta `#1E2A55`) cheio de pequenos mostradores de latão, nunca marfim (é do herói). **Cego (decisão da arte, 30/11/2026, a pedido da história do jam):** a lupa continua no rosto, no olho direito dele (a esquerda de quem olha), mas a lente está **rachada e escura**, sem reflexo âmbar e sem olho atrás: o aro de latão segura um vidro preto com uma rachadura em diagonal. **Sem tapa-olho** (é motivo de uma obra citada que a narrativa quer evitar). O outro olho é só uma pálpebra fechada em linha de tinta. A cabeça vira para o som, não para o herói: no aviso de golpe ele levanta o queixo, sem olhar. Os olhos do Relojoeiro são o Vigia, que enxerga por ele (por isso o Vigia leva o olho mais vivo do jogo). **A Hora Dele usa a mesma gramática de "parado" do herói, mas com a tela esfriando para sépia**: o jogador lê "é o tempo dele, não o meu". O Game Designer confirmou (30/11/2026): o herói anda a 60% da velocidade e esquiva, mas não ataca nem usa Badalada ou Hora Parada, então **herói e Relojoeiro ficam em cor cheia**, o resto em "parado" com véu sépia, e os ícones dos botões bloqueados escurecem |

## 5. Famílias de esqueleto (refeitas) e o que se repete

O gargalo do Ilustrador está nas **imagens**. A repetição economiza pouco em número de folhas (uma estimativa de 4 a 6 de 44), mas muito em **consistência e em animação**: um esqueleto por família, animado uma vez.

| Família | Quem | Peças que se repetem | Peças novas por boneco |
|---|---|---|---|
| **Barril** (tronco redondo, pernas curtas, chave nas costas) | Corda-Curta (feito), Escudeiro, Dá-Corda | tronco, quadril, pernas, botas, chave (do rig do Corda-Curta, lote 13) | Escudeiro: cúpula, escudo, punho. Dá-Corda: funil, chave-lança, lanterna verde, braço |
| **Esguio** (tronco fino, pernas longas) | Atirador (feito em quadros, fica), Afiador, Lançador, Sineiro | pelve, pernas longas, tronco fino (desenhados na folha do Afiador) | cabeça e o objeto de papel (lâminas, cesto, sino) |
| **Bruto** (ombros largos, braços grossos) | Pêndulo, Bate-Estaca, Couraça, Contratempo | só punhos e pés (pouco) | quase tudo: são 4 corpos próprios, e é a família mais cara |
| **Pequenos** (≤ 100 px) | Tique, Traça, Ampulheta, Mola, Cuco-Bomba, Engraxador | pernas de arame do Tique e da Ampulheta | **em tira, quadro a quadro, sem esqueleto**: nesse tamanho o esqueleto custa mais que desenhar |
| **Solo** | Carrilhão | os sinos do Sineiro | corpo-torre e rodas |

3 + 4 + 4 + 6 + 1 = 18. A **elite** não é família: é shader mais um ícone.

### 5.1 Quantos desenhos novos (estimativa, só direção `se`)

| Item | Imagens |
|---|---|
| Modelos (uma folha por boneco: figura em pé e pose de `aviso`) | 22 (16 inimigos + 6 guardiões; os Gêmeos numa só) |
| Folhas de peças: Barril 1 · Esguio 2 · Bruto 8 · Carrilhão 2 · guardiões 19 | 32 |
| Tiras dos 6 pequenos (2 imagens cada: idle, andar e aviso; ataque, dano e morte) | 12 |
| **Total, rota esqueleto 2D** | **cerca de 66** |
| Se o teste 3D do Tripo passar (só os modelos; o resto sai do 3D e do Blender) | cerca de 22, mais créditos do Tripo (o chefe falou em ~25 por figura: não conferi) |
| Costas (`ne`) | + até 44 se todos precisarem. **Recomendo costas só dos do nível 1 e 2**, depois da `se` passar |

Já está na fila e não entra na conta: herói em partes (4 folhas) e Corda-Curta em partes (3 folhas).

## 6. A Hora Parada: como fica a tela

Gramática única: **cor cheia = o tempo corre para aquele boneco; cinza-azulado = parado.** O herói fica sempre em cor cheia. A Ampulheta (anda a 35%) fica a meio caminho (60% da cor). O elite **Ancorado**, quando acorda, volta à cor cheia com um estalo de luz: o jogador lê "este aqui está andando" sem ler número.

### 6.1 Tempo parado (até 3 s)

- **O mundo esfria e perde a cor:** cenário e inimigos com saturação em ~45% e um tom azul-ardósia por cima, mais um escurecimento só nas bordas da tela (vinheta, centro limpo). **Sem véu ciano na tela inteira.**
- **O vermelho do perigo fica de fora do cinza:** áreas de golpe, projéteis e núcleos âmbar/vermelhos continuam na cor cheia. Com todo o resto cinza, **o vermelho fica mais legível que de costume**: é isso que protege o aviso. As áreas **pausam sem pulsar** (congeladas no ponto em que estavam).
- **Inimigos:** a animação para no quadro atual (a Mola congelada no meio do salto é uma boa imagem). Parâmetro `frozen` de 0 a 1 no shader de ator: tira a saturação, mistura 20% de `#3B4A7A`, e não toca no olho.
- **Herói:** cor cheia, mais um **anel ciano fino no chão** (elipse 2:1 de 1,2 U de raio, 3 px) que diz "o meu tempo corre". Mecha e ponta da arma continuam sem sombra (regra do herói).
- **Partículas do cenário** (poeira, brasa, vapor, faíscas) **pausam**: de graça e fala mais que qualquer filtro.
- **Custo:** em vez de um passe de tela cheia (que exige copiar a tela no Compatibility), recomendo **um uniforme global `time_stop`** lido pelos shaders do cenário e do ator, cada um com um `mix` a mais. **O Artista Técnico decide e mede** (hoje 82 a 102 chamadas de desenho).

### 6.2 A Marca (o corte de luz pendurado no inimigo)

- **Traço:** a cada golpe, um corte reto de luz, núcleo `#C9FBFF` de 3 px e halo `#3FE0E8` de 8 px a 55%, **no ângulo em que o herói bateu**, com 60% da largura do boneco, preso ao corpo. Vê-se de onde vieram as pancadas.
- **No máximo 3 traços por inimigo**; do 4º golpe em diante o conjunto só **fica mais grosso e mais claro** (a intensidade segue o dano guardado em relação à vida do inimigo).
- **Pulsa devagar** (alfa de 70% a 100%, 1 vez por segundo): é energia viva, e o pulso ciano nunca se confunde com o pulso vermelho do aviso.
- **Contador no chão:** um **anel de 12 marcas de relógio** sob os pés do inimigo, 3 px, ciano; cada golpe acende uma marca (8 golpes = 8 marcas). Fica **por baixo** da área vermelha de golpe: o vermelho sempre vence.
- **Teto na tela:** pool de **30 traços** no total. Com mais de 8 inimigos marcados, cada um mostra 2 traços e o anel apaga a 60%.
- **Escudo (Escudeiro, Couraça):** golpe na frente do escudo **não deixa traço**: uma faísca cinza e o escudo estala. Na Couraça pela frente (50%), o traço sai com metade do comprimento e da luz. Pelas costas: traço normal. Assim o jogador vê, sem texto, onde a Marca pega.
- **Elite e guardião:** a mesma Marca. O teto de dano (35% e 12%) aparece como o anel enchendo até o limite e travando.

### 6.3 O Estalo (o clarão que passa por todos)

Dura no máximo 0,6 s e segue a ordem em que foram marcados, 0,05 s por inimigo:
1. O herói faz a pose de puxar e o anel do chão dele **se abre e vai a branco** em 0,08 s.
2. Um **ponto de luz** (núcleo `#F4EAD5`, halo ciano) corre por **todos os marcados, na ordem**, com uma cauda de 0,25 s: é uma linha só (um Line2D), não um enfeite por inimigo.
3. Em cada inimigo atingido, no mesmo instante: todos os traços dele viram **branco** por 2 quadros, o piscar branco de dano (o `flash` que o shader já tem), **um número só** com a soma do dano guardado (marfim, contorno de tinta; nunca N números), e o empurrão somado.
4. **O inimigo volta à cor cheia no instante em que a luz o atravessa**: a cor "corre" pela tela junto com o ponto de luz. Quem não foi marcado volta à cor cheia no fim, em 0,3 s.
5. **Sem clarão de tela cheia.** Só clarões locais de menos de 5% da tela cada, mais **um único** realce de vinheta (no máximo 10% de luminância). Acessibilidade: nunca mais de 3 clarões globais por segundo; deve haver a opção "reduzir clarões" (os locais caem para 40%).
6. **Não tapar o perigo:** a linha de luz tem 4 px e passa por cima das áreas vermelhas (poucos px de cobertura); as áreas ficam congeladas e totalmente visíveis durante todo o Estalo.

### 6.4 A volta do tempo

- Todo aviso que ficou com menos de 0,5 s volta a 0,5 s (regra do chefe): **a área vermelha dá um pulso único mais claro** no instante da volta, e o projétil parado pisca por 0,2 s. É o sinal de "o relógio voltou, olhe de novo".
- Efeitos que **não** podem ser ciano: tudo que for de dano continua vermelho.

### 6.5 HUD

- **Barra "Corda"** logo abaixo da Esquiva: enchimento em latão `#B8862F`; **quando cheia, a borda fica ciano pulsando a 1 Hz**, com o texto "Hora Parada pronta" e a tecla Q. Durante a Hora Parada a barra esvazia (o tempo restante) e **não se enche** (regra do chefe). Desenho do ícone da chave de corda: 1 ícone de 64 (branco com contorno, a engine pinta), no pedido P-19.
- Poças e áreas de dano de guardião (Ferrugem do Relojoeiro, chão quente do Ferreiro) **sempre com borda vermelha**: verde e laranja por dentro, vermelho por fora.

## 7. Ordem de produção recomendada

Princípio: **pedir o modelo (a referência) cedo, porque vale nas duas rotas; pedir as folhas só depois da rota decidida.** Cada lote de modelos passa pelo teste do borrão e pela prova de silhuetas do nível antes de abrir folhas.

| Lote | Modelos | Por quê |
|---|---|---|
| M1 (nível 1 e 2) | Tique, Pêndulo, Mola, Escudeiro, Cuco-Bomba | Tique é o melhor teste de 14 na tela com Marcas; o Escudeiro testa "marca na frente não pega"; a Mola testa o vermelho do pouso; o Pêndulo já é pedido pela sala 3 do nível 1 |
| M2 (nível 3) | Traça, Afiador, Lançador, Engraxador, Bate-Estaca | |
| M3 (nível 4) | Sineiro, Ampulheta, Dá-Corda, Carrilhão | |
| M4 (níveis 5 e 6) | Couraça, Contratempo | os dois mais caros; só depois de os brutos anteriores passarem |
| G | Guardiões: Vigia, Ferreiro, Sineira-Mor, Gêmeos, Mestre, Relojoeiro | **cada guardião fecha o lote do seu nível.** O Vigia só depois de o rig do herói passar (é o mesmo esqueleto) |

A ordem do chefe (Tique, Mola, Escudeiro; guardiões por último) fica de pé; ajustei dois pontos: o Pêndulo entra no M1 e o Vigia não espera pelos outros quatro guardiões, espera pelo herói.

### 7.1 O que depende do teste do Tripo (Corda-Curta em 3D)

- **Independe do teste:** os 22 modelos, a lista de silhuetas, a Hora Parada, o ícone da elite.
- **Depende:** as 44 folhas e as tiras dos pequenos (rota esqueleto) contra nenhuma folha (rota 3D), e a direção `ne`, que no 3D sai de graça.
- **O que eu avalio no teste (critério de estilo, proposta):** (1) a silhueta bate com o Corda-Curta 2D da mesma direção; (2) contorno de tinta `#0B0C16` de 2 px, uniforme, sem preto puro; (3) três valores por superfície com borda dura, **sem degradê suave**; (4) luz pintada de cima como a do herói; (5) quanto ele aguenta o `aviso` (pose própria, não uma pose genérica de biblioteca); (6) o mapa de normais do render (que o shader de ator usa) sai junto. Se falhar em (2) ou (3), a rota 3D só serve de referência de pose e não de arte final.

## 8. Lista de pedidos ao Ilustrador (**não enviada**, o chefe decide a ordem com o usuário)

### 8.1 Texto-base (vai em todo pedido de modelo)

> Folha de modelo de um inimigo do jogo "Torre das Horas": 1 imagem de 1536×1024, fundo liso de uma cor só, **duas figuras do mesmo boneco na mesma escala**: à esquerda em pé, olhando para a câmera na diagonal inferior direita (direção `se`, o mesmo ângulo do herói em `ref_heroi_proporcao_nova_1536x1024.png`); à direita na **pose de aviso** (golpe anunciado: ela tem de mudar a silhueta, veja a nota de cada boneco). Estilo B, acabamento único (`design/direcao-de-arte.md`, seção 1.1): contorno de tinta azul-escura `#0B0C16`, nunca preto puro e nunca marrom, que **depois de reduzir a figura para a altura final fique com 2 px** (4 a 5 px na imagem quando a figura está desenhada com cerca de 2,2 vezes a altura final), e linhas de detalhe de 1 px por dentro; três valores por superfície com borda dura e manchas de tinta, **sem granulado fino no sombreado**, sem degradê; luz de cima. Sem brilho em volta, sem halo, sem sombra no fundo. Autômato de corda do Relojoeiro: latão, ferro, cobre, engrenagem à mostra. Nada de vermelho no corpo (só no núcleo, apagado) e nada de ciano nem ouro. Tamanho de referência: o herói mede 144 px; a figura deve respeitar a altura indicada abaixo.

Nome: `char_<id>_modelo_r1.png` em `assets/art/concept/brutos-ilustrador/`. Se a ferramenta misturar a proporção entre as duas figuras: duas imagens (a pose de aviso feita com a primeira como referência).

### 8.2 O que muda em cada pedido (um por boneco)

| Pedido | id | Altura | Nota |
|---|---|---|---|
| P-01 | `tique` | 40 (56 de largura) | besouro achatado de latão escuro, 6 patas de arame, chave de corda vertical nas costas. Aviso: levanta a frente e abre as mandíbulas |
| P-02 | `pendulo` | 170 × 200 | aríete largo e baixo, esfera de pêndulo de latão escuro como cabeça, sem haste. Aviso: recua o corpo e baixa a esfera |
| P-03 | `mola` | 96 | cubo de ferro de cantos vivos sobre mola de cobre. Aviso: a mola se encolhe, agachada |
| P-04 | `escudeiro` | 132 (escudo a 150) | cúpula de latão, escudo-mostrador maior que o tronco, punho curto, costas nuas com a chave. Aviso: o escudo recua e o punho sobe |
| P-05 | `cucobomba` | 80 | bola de cobre, bico, portinha no peito, pavio de corda. Aviso: inchado 25% |
| P-06 | `traca` | 64 (voa) | asas pontudas em folha, rachadura de mostrador só como textura. Aviso: mergulha com as asas coladas |
| P-07 | `afiador` | 108 inclinado | magro, duas lâminas na horizontal, roda de amolar no peito. Aviso: se crava no chão |
| P-08 | `lancador` | 128 (cesto a 150) | esguio corcunda, cesto grande de molas nas costas. Aviso: o braço ergue uma mola |
| P-09 | `engraxador` | 88 | almotolia gigante como cabeça, **núcleo verde `#5FBF7A`**. Aviso: aponta o bico |
| P-10 | `batestaca` | 210 | pistão vertical sobre duas pernas curtas, braços de marreta. Aviso: o pistão sobe a 240 |
| P-11 | `sineiro` | 150 | corpo fino, sino de bronze como cabeça. Aviso: tomba o sino para trás |
| P-12 | `ampulheta` | 100 × 130 | duas bolhas de vidro fumê, aro de latão, 8 pernas de aranha, **areia ocre, nunca ciano**. Aviso: se levanta nas pernas |
| P-13 | `dacorda` | 140 (chave a 190) | barril de cobre, funil de latão de chapéu, chave-lança em pé, **núcleo verde**. Aviso: ergue a chave |
| P-14 | `carrilhao` | 240 | três sinos escalonados sobre rodas dentadas. Aviso: os sinos se alinham para o leque |
| P-15 | `couraca` | 200 (alabarda a 240) | cavaleiro de ferro claro-azulado, visor de mostrador. Aviso: abre a varredura |
| P-16 | `contratempo` | 190 | tronco triangular de metrônomo, dois braços-martelo, agulha acima dos ombros. Aviso: um martelo ergue |
| P-17 | `guardioes_ferreiro` etc. | 280 a 400 | só depois do M1 e do teste; texto à parte para cada guardião (seção 4) |
| P-18 | `elite_icones` | 24 cada | folha com 4 ícones brancos de contorno de tinta (chave dupla, escudo, raias, âncora); a engine pinta de ouro |
| P-19 | `ui_corda_chave` | 64 | ícone da chave de corda, branco com contorno |

Cada modelo aprovado abre as folhas de peças (seção 5.1) conforme a rota.

## 9. Em aberto

- **Chefe e usuário:** a rota 3D (créditos do Tripo, o teste do Corda-Curta); costas (`ne`) só para o nível 1 e 2; mudar o Pêndulo de "200 de altura" para "170 × 200".
- **Game Designer:** respondido em 30/11/2026: o herói anda na Hora Dele (60% da velocidade, só esquiva) e os 4 ícones de elite batem com as 4 marcas.
- **Diretor Técnico:** quadros de 320, 384 e 512; limite de 30 traços de Marca e 14 anéis (decalques, limite de 48) com 14 inimigos; uniforme global `time_stop`.
- **Artista Técnico:** o parâmetro `frozen` no shader de ator; o contorno de ouro da elite; a Marca e o anel como efeitos pequenos; as medidas de custo.
- **Diretor de Áudio:** o abafar da Hora Parada e o tique da torre já estão no esboço do chefe; a volta e o Estalo precisam de som próprio.
- **Relojoeiro, rosto aprovado pelo usuário como direção (01/12/2026, via chefe, na capa do jam; ainda não é desenho do jogo):** velho digno, barba branca aparada, cabelo penteado para trás, lupa de lente escura com aro de latão, casaco azul-escuro com friso dourado e poucos mostradores, **sem chave de corda nas costas**. Quando ele for desenhado (depois do jam): (a) "sem chave de corda" contradiz a narrativa ("chave de corda nas costas, quase parada"); o conflito vai para o Diretor de Narrativa resolver depois de 15/12; (b) "poucos mostradores" muda a linha da tabela acima ("cheio de pequenos mostradores"); (c) o friso dourado é novo: pela regra de cor dos inimigos (ouro só no friso de elite), decidir então se o Relojoeiro, que é guardião, ganha o friso como elite. Nada disso muda o jam. O pedido ao Ilustrador sai só depois de 15/12.
