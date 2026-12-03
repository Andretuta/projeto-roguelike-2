# Cartas e efeitos: direção de arte (02/12/2026)

Dono: [2] Diretor de Arte · pedido do chefe (msg d96d3e4a) · texto só: nada gerado, nada gasto. Moldura e medidas: `design/direcao-de-arte.md`, "Moldura das cartas". Dados: `assets/data/cards.json`, `design/combate-e-cartas.md` seções 3 e 4. As 7 cartas e os combos que faltam seguem `design/cartas-pacote-2.md` (do Game Designer); a encomenda das 7 está na seção (b2).

## (a) Estilo da ilustração (`ui_carta_arte_<naipe>_<vaga>_392x256.png`)

- **Gravura a tinta, cor chapada em 3 tons** (luz, base, sombra, borda dura, sem degradê, sem granulado), a mesma linguagem do herói. Contorno `#0B0C16` de **3 px finais** (mais grosso que o dos bonecos de propósito: a carta é lida a 1/4 do tamanho), nunca preto puro.
- **Um objeto ou um gesto só**, grande (50 a 70% da altura), no centro, lido em 98×64 px (o tamanho da carta na mão). Sem personagem inteiro; a espada é a da capa (lâmina longa e clara, guarda de latão `#B8862F` com motivo de relógio, empunhadura curta; **sem ciano na lâmina**, exceto Pausa).
- **Fundo:** azul-noite `#0E1430` a `#1E2A55`, liso, com no máximo 1 ou 2 engrenagens ao longe, escurecidas. Luz quente `#FFE2A8` de cima e da frente-esquerda.
- **Cor do naipe como acento** em 1,5 a 15% da arte: Pressa `#FF9F1C`, Pausa `#3FE0E8`, Eco `#9B6BFF`, Ferrugem `#5FBF7A`. Só o naipe da carta aparece; as outras três ficam fora. Latão e marfim à vontade; ouro `#F2C94C` só em brilho pequeno (≤ 4%).
- **Moldura:** a arte fica atrás da base em (44, 83); a janela visível é 376×240, então o assunto fica dentro de 360×224 centrado. **Os cantos de cima ficam livres e escuros:** o ícone do naipe cobre os 80×70 px do canto esquerdo e o da vaga os 60×60 do direito.
- **Proibido:** texto, letra, número, nenhum relógio com algarismos, XIII/data, porta (nem contorno), luz do dia, vermelho (é perigo), rosto de personagem em primeiro plano, pixel art, degradê de aerógrafo, brilho em volta.
- **Como se gera:** na proporção mais próxima que o modelo der (3:2), cortada para 392:256, a 4× (1568×1024), depois reduzida a 392×256 sem retocar o contorno (o contorno nasce com 12 px no grande).

## (b) Encomenda das 5 cartas de hoje (o que a ilustração mostra)

| id (arquivo) | Carta | O que mostra |
|---|---|---|
| `pressa_ataque` | Mão Ligeira | A espada cortando na diagonal, com **3 cópias-fantasma** em leque atrás da lâmina; só as cópias e 3 riscos de velocidade são laranja. |
| `ferrugem_ataque` | Lâmina Corroída | A ponta da lâmina de lado, **comida por ferrugem verde-azinhavre** (5 manchas de rebite carcomido, borda dura) com 2 gotas verdes pingando. |
| `eco_especial` | Badalada Dupla | Um sino pequeno de latão tocando; dois anéis de som concêntricos: o de dentro nítido (marfim), o de fora **roxo, mais fino e deslocado**, como um eco. |
| `pausa_especial` | Badalada Muda | O mesmo sino, visto de outro ângulo, com o **badalo suspenso e parado**, o som congelado em 5 gotas/cristais ciano pairando; nenhum anel de onda. |
| `pressa_esquiva` | Passo Duplo | Duas botas do herói em dois momentos do mesmo passo (uma nítida, uma meio passo atrás, a segunda transparente), sobre a laje, com **2 riscos paralelos laranja**. |

**Lote 2: as 7 cartas novas e os 4 combos (fechado em 02/12 sobre `design/cartas-pacote-2.md`, §4, "o que a ilustração mostra").** Ordem de geração: as 5 de hoje, depois as 7 novas, e **os combos por último** (a ordem de corte do Game Designer tira as ilustrações dos combos primeiro). Onde a linha do Game Designer fere uma regra da seção (a) eu troquei, marcado com (*).

| id (arquivo) | Carta | O que mostra |
|---|---|---|
| `pausa_ataque` | Golpe Arrastado | A espada cortando um mostrador de vidro rachado (sem algarismos, só marcas) em cacos ciano, com 4 gotas de tempo paradas no ar em volta da lâmina. |
| `eco_ataque` | Golpe em Eco | Dois cortes paralelos da mesma espada: o da frente sólido em marfim, o de trás translúcido **roxo**, com uma espiral no cabo. |
| `pressa_especial` | Badalada Rápida (título a confirmar com a Narrativa/Localização) | Chave de corda de latão girando dentro de uma mola espiral tensa, com chispas **âmbar**. |
| `ferrugem_especial` | Badalada Oxidante | Sino de latão rachado e tomado por azinhavre **verde**, soltando uma onda circular de pó e lascas. |
| `pausa_esquiva` | Instante Perfeito | (*) Uma lâmina de ferro escuro raspando um aro de relógio **ciano**, com estilhaços e ponteiros parados no ar em volta (sem vermelho e sem pedaço do herói). |
| `eco_esquiva` | Passo em Eco | (*) Uma bota do herói no ponto de partida em **roxo** translúcido, cercada por um anel de estilhaços em espiral; a bota real nítida, já deslizando ao fundo. |
| `ferrugem_esquiva` | Rastro de Ferrugem | (*) Duas pegadas de bota seguidas sobre a laje, deixando uma faixa de engrenagens corroídas e névoa **verde** entre elas. |
| `combo_estilhaco` | Estilhaço (Pausa + Ferrugem) | Engrenagem verde-ferrugem presa em gelo **ciano**, partindo-se em cacos pontudos que voam para fora. |
| `combo_tempo_guardado` | Tempo Guardado (Pausa + Eco) | Ampulheta de vidro rachada com uma espiral **roxa** e faíscas **ciano** comprimidas, prestes a romper o vidro. |
| `combo_pos_imagem` | Pós-imagem (Pressa + Eco) | (*) Uma espada em movimento com rastro **âmbar** e, logo atrás, uma segunda espada **roxa** completando o mesmo golpe (sem o herói). |
| `combo_friccao` | Fricção (Pressa + Ferrugem) | Duas engrenagens corroídas atritando em alta velocidade, jorrando faíscas **âmbar** e pó **verde**. |

Os combos usam dois naipes: cada cor em 1,5 a 15% e o `arte_qc` aceita as duas (a regra "outro naipe ≤ 1,5%" não vale para o segundo naipe do combo; nome `ui_carta_arte_combo_<nome>_392x256.png`). **Decisão minha, avisada ao Game Designer:** o contorno da carta é de 3 px (e não 2 px) por causa da leitura a 1/4; e **nenhuma arte leva vermelho** (é perigo), mesmo para "lâmina inimiga".

**Montagem de prova (feita pelo Ilustrador):** arte em (44, 83); `ui_carta_moldura_base_480x720.png` por cima; a faixa pintada na cor do naipe; ícone do naipe 72×72 em (80, 110); ícone da vaga 46×46 em (407, 110) em marfim; título em Cinzel Bold 30 px `#0B0C16` centrado na faixa (x 70 a 410, y 356 a 402). Tudo em pasta de prova com `.gdignore`; nada em `assets/art/ui/` oficial sem o meu visto e o do usuário.

## (b2) Encomenda das 7 cartas do Lote 2 ao [2] Ilustrador (GPT Image), 02/12/2026 (pedido do chefe, mecânica = prioridade 1)

**Divisão:** o Ilustrador Gemini faz as 4 que faltam do lote 1 (`pressa_ataque`, `ferrugem_ataque`, `pausa_especial`, `pressa_esquiva`); o Ilustrador (GPT) faz estas 7. **Os 4 combos NÃO ganham ilustração** (decisão do chefe de 02/12: faixa bicolor), então a ordem "combos por último" acima não vale mais; as 4 linhas de combo ficam no texto só como registro. Meta: as 12 cartas com o meu visto até 07/12 (código não espera por elas).

**Regras:** todas da seção (a) (gravura a tinta, 3 tons, contorno de 3 px finais, um objeto, 50 a 70% da altura, fundo azul-noite liso `#0E1430` a `#1E2A55`, cantos de cima livres e escuros, só a cor do naipe da carta, **sem vermelho, sem texto, sem algarismo, sem porta, sem rosto, sem halo nem brilho em volta**). Referência de estilo já aprovada: `assets/art/ui/prova-cartas/ui_carta_arte_eco_especial_392x256.png` (o sino de latão; mesmo traço, mesmo fundo liso). A espada é a da capa (lâmina longa e clara, guarda de latão com motivo de relógio, sem ciano na lâmina, exceto em Pausa).

**Entrega:** uma imagem por carta, **392×256 exatos, opaca (sem alfa, sem transparência)**, em pasta nova de prova `assets/art/ui/prova-cartas/lote-2-gpt-r1/` com `.gdignore` (nada em `assets/art/ui/` oficial). Nome `ui_carta_arte_<naipe>_<vaga>_392x256.png` (os ids abaixo). Gerar em 3:2, cortar para 392:256 e trabalhar a 4× (1568×1024), reduzindo com Lanczos sem retocar o contorno. **Rode `python -I tools/arte_qc.py <arquivo>` (grupo `carta-arte`) antes de me chamar e mande os números**; reprovada, refaça uma vez e diga o que não passou. Sem créditos OpenBot nem Higgsfield. Ordem: Golpe em Eco, Badalada Rápida, Passo em Eco, Instante Perfeito, Golpe Arrastado, Badalada Oxidante, Rastro de Ferrugem. Prazo: as 7 até 05/12, para eu ver até 07/12.

| id (arquivo) | Carta | O que a ilustração mostra (cor do naipe em 1,5 a 15%) |
|---|---|---|
| `eco_ataque` | Golpe em Eco | **A espada em dois cortes paralelos na mesma diagonal** (de baixo-esquerda a cima-direita). O da frente é sólido: lâmina clara marfim, guarda de latão. Logo atrás, deslocado para cima-esquerda e uns 12° diferente, o mesmo golpe só como **contorno translúcido roxo `#9B6BFF`** (sem preenchimento), com uma **espiral roxa enrolada na empunhadura**. Sem herói. |
| `pressa_especial` | Badalada Rápida | **Chave de corda de latão em "8" girando dentro de uma mola espiral de ferro tensa** (4 a 5 voltas apertadas), grande e centrada (55% da altura). **3 a 5 chispas âmbar `#FF9F1C`** saltando da mola e 2 riscos curtos de rotação em arco, também âmbar. Sem ciano, sem sino. |
| `eco_esquiva` | Passo em Eco | **Uma bota do herói** (couro marrom, fivela de latão) **nítida e já deslizando** à direita, com um risco de movimento marfim atrás dela; no ponto de partida, à esquerda, a **mesma bota como fantasma roxo `#9B6BFF` translúcido** (só contorno e 30% de preenchimento), cercada por **um anel de estilhaços roxos em espiral**. Sem perna, sem herói, sem chão desenhado. |
| `pausa_esquiva` | Instante Perfeito | **Uma lâmina de ferro escuro** (`#4A4F5C`/`#383C47`, lâmina de inimigo, **nunca vermelha**) **raspando a borda de um aro de relógio ciano `#3FE0E8`** (aro de latão com 12 marcas, **sem algarismos**), com **estilhaços e 2 ponteiros parados no ar** em volta do ponto de contato. Sem herói nem pedaço dele. |
| `pausa_ataque` | Golpe Arrastado | **A espada cortando em diagonal um mostrador de vidro rachado** (aro de latão, só 12 marcas, **sem algarismos**), que se parte em **cacos ciano `#3FE0E8`**; **4 gotas de tempo ciano paradas no ar** em volta da lâmina. Pode ter um fio ciano fino na lâmina (única exceção da regra). |
| `ferrugem_especial` | Badalada Oxidante | **O sino de latão da `eco_especial` (mesmo desenho)**, agora **rachado por uma fenda em zigue-zague e tomado por azinhavre `#5FBF7A`** em 4 a 5 manchas de borda dura, soltando **uma onda circular quebrada em arcos** feita de pó e lascas verdes. Sem anel roxo nem ciano. |
| `ferrugem_esquiva` | Rastro de Ferrugem | **Duas pegadas de bota seguidas sobre a laje** (pedra azul-noite com 2 juntas), e **entre elas uma faixa de 3 a 4 engrenagens corroídas** (ferro `#4A4F5C` com azinhavre verde `#5FBF7A`) com **névoa verde de borda dura**. Só as pegadas, sem pé nem perna. |

**Combos (sem ilustração, só registro do que o Game Designer fixou):** Estilhaço, Tempo Guardado, Pós-imagem e Fricção usam faixa bicolor e não entram na encomenda.

## (c) Efeitos no jogo por naipe (para o Artista Técnico)

Base que já existe e não muda: corte marfim `#F4EAD5` com fio ciano, anel da Badalada ciano, anel de chão ciano contínuo do herói, teto de luz `#C9D6E8` nos clarões, vermelho só para perigo, **inimigo parado = cinza-azulado e Lento = poça de areia ocre** (`design/bonecos-visual.md`). Números do corte e do anel: `assets/data/vfx_jam.json`, bloco `combat_fx_suave`. Regra de cada naipe: **muda só a cor da borda e uma forma própria, nunca o tamanho nem o tempo** (são do Game Designer).

| Naipe | Rastro do golpe | Anel / especial | Marca no inimigo |
|---|---|---|---|
| **Pressa** `#FF9F1C` | mesmo corte marfim, fio **laranja** em vez de ciano, mais 2 cópias finas atrás (35% e 15%, defasadas 0,06 s) | anel com 3 a 4 riscos de velocidade radiais; a esquiva, faixa dupla de 2 riscos laranja (2 a 3 pips por carga) | nenhuma (o efeito é do herói) |
| **Pausa** `#3FE0E8` | fio ciano de sempre, sem cópia | anel ciano inteiro, com 6 marcas de relógio (sem números) | **Parado** (`pacote-2` §3): sprite congela, verniz ciano na borda do corpo, ícone "pausa num aro" de 18 px sobre a barra de vida; **sem anel no chão** (o ponteiro parou). **Lento** `#8BEBF0`: anel de chão de **12 marcas de relógio** (tracejado, nunca linha fechada), elipse 2:1 menor que o anel do herói, 2 px; nunca confundir com o anel contínuo do herói. A poça ocre é só do Lento que a Ampulheta causa no herói |
| **Eco** `#9B6BFF` | o segundo corte é a **cópia do primeiro**, só contorno roxo de 2 px, sem preenchimento e sem núcleo marfim, mesmo lugar e ângulo | anel/círculo roxo **que se fecha** até o instante do golpe (0,35 / 0,4 / 0,6 / 0,8 s), mesmo raio do golpe real | nenhuma até o eco bater; no impacto, estilhaços roxos pequenos e número roxo `#C4A6FF` |
| **Ferrugem** `#5FBF7A` | fio **verde-azinhavre**, com 3 a 5 lascas verdes caindo | anel verde só nas pilhas do especial (3 a 5 pilhas) | **pilhas = até 5 pinos verdes de 6 px (rebites quadrados)** em arco sobre a cabeça, sem numeral e nunca no lugar do olho (o Engraxador e o Dá-Corda têm núcleo verde redondo, que significa "apoio"); a cada pulso de 0,5 s (0,33 s com Fricção), clarão verde de 120 ms no corpo e 2 gotas; o rastro da esquiva é uma faixa 3,2×1,0 U com manchas verdes de borda dura a 45% |

**Chão limpo (risco apontado pelo Game Designer: Golpe em Eco + Pós-imagem + Rastro de Ferrugem):** efeito de naipe no chão com alfa ≤ 45%, traço de 2 a 3 px e **sem preenchimento** no eco; **o aviso vermelho (preenchimento 45% e aro de 3 px) fica sempre por cima**, e onde um efeito de naipe cruza a área de um aviso ele cai para 50% do alfa; no máximo 2 fantasmas de eco visíveis ao mesmo tempo (o mais antigo some); faixas de ferrugem como o Game Designer fixou (3 no máximo); nada de efeito de chão dentro do anel contínuo do herói.

Limites: clarão nunca acima de `#C9D6E8`; nada de tela cheia; nenhum efeito de naipe em vermelho nem ouro `#F2C94C`; o aviso vermelho do inimigo fica sempre por cima; marca de 6 px no mínimo e legível a 1x contra o piso.

## (d) Aceite

**Ilustração (`python -I tools/arte_qc.py ui_carta_arte_<naipe>_<vaga>_392x256.png`, grupo novo `carta-arte`):** 392×256 exatos, opaca; preto puro ≤ 5% da tinta; degradê ≤ 40% e borda dura em ≥ 45% das transições (borda dura ÷ (borda dura + degradê); calibrado na 1ª carta, porque o fundo liso ocupa ~80% da imagem); cor do naipe em 1,5 a 15% da arte e as de outro naipe ≤ 1,5%; vermelho ≤ 1%; ouro ≤ 4%; luz média 10 a 40; **lê a 1/4 do tamanho** (contraste L p95 − p5 ≥ 40 e desvio ≥ 14 em 98×64). Limites provisórios: calibro com a primeira carta aprovada. A olho, uma lista curta: um objeto só, cantos de cima livres, sem texto/número/porta/XIII/luz do dia, mesmo estilo nas 5 (folha lado a lado).

**Efeitos (fotos de robô, pasta nova):** a cor do efeito dentro de ±15° do matiz do naipe; `tools/arte_qc.py --tela --nivel 1 --andar 1` passa (vermelho do aviso igual ao de hoje, clarão ≤ `#C9D6E8`); `tools/porta3_ruido.py` não piora a leitura do herói; marca legível a 1x. **Não conferido:** nenhuma carta nem efeito existe ainda; os limites da carta são palpite até a primeira.
