# Os seis níveis: cor, luz, lista de arte, regras de conferência e pedido do Tripo

**Situação: direção de arte do [2] Diretor de Arte, 30/11/2026, a pedido do chefe. Nada aqui foi para o jogo.** **Vale agora a seção 8 (Torre de 3 níveis: Casa dos Pesos, Casa das Molas e o Salão da Meia-Noite).** As seções 1 a 7 são da análise dos seis níveis e ficam como base: as paletas N1, N2 e N6 valem como estão (a parede do N2 foi amarronzada depois da prévia, ver 8.0), e os níveis 3, 4 e 5 ficam guardados, sem desenho. Parte do `design/niveis-esboco.md` (chefe), com as marcas `[NARRATIVA]` já aceitas: **salas fechadas em todos os níveis** (o vão só aparece pelas janelas e na subida), nível 3 chama **Casa dos Sinos**, nível 4 **A Oficina**, uma "descoberta" contada pelo cenário em cada nível.

Prova: `production/qa/arte-qc/niveis/niveis_tira_amostras_cor.png` (seis amostras feitas por código com as peças e os bonecos reais do jogo, não é captura do jogo nem arte final). Números: `production/qa/arte-qc/niveis/niveis_paleta.json` e `niveis_metricas.json`. Ferramenta: `tools/niveis_paleta.py`.

## 1. As seis paletas

Pedra, madeira e ferro de cada nível são pintados em Lab (L = luz, C = croma, h = matiz), porque é nesse espaço que o `arte_qc.py` mede. Todas ficam **escuras e pouco saturadas**: o salão azul de hoje mede croma 14 a 21 e luz 16 a 22, e é daí que vem a calma da tela. Cor viva é reservada ao que o jogador precisa ler (vermelho, ciano, naipes, marfim do herói).

| Nível | Hora | Dominante (parede) | Apoio (piso) | Madeira / metal | Luz-chave | Luz de apoio | Sombra (topo da tela) |
|---|---|---|---|---|---|---|---|
| 1 Casa dos Pesos | IV · madrugada | `#2C434B` (L 27, C 10, h 230) azul-acinzentado esverdeado | `#24353C` (L 21, C 8, h 234) | `#4C3A2C` madeira escura | `#A9BDD8` fresta fria | `#E6D5A0` ouro pálido (só nas frestas) | `#0E1320` |
| 2 Casa das Molas | VI · o dia inteiro, manhã e tarde (era VIII) | `#564031` (L 29, C 15, h 61) tijolo de forno (era `#5C3D32`, que na prévia lia rosado) | `#332D2B` (L 19, C 3, h 45) ferro quase neutro | `#814D23` cobre | `#F8D198` manhã | `#E39A6B` brasa da fornalha | `#14131C` |
| 3 Casa dos Sinos (guardado) | XII · meio-dia | `#857B6D` (L 52, C 9, h 82) pedra clara quente | `#413D36` (L 26, C 5, h 87) | `#7E5625` bronze dos sinos | `#FFF1D2` | `#BFD4EC` céu pálido | `#2A3040` |
| 4 A Oficina (guardado) | III · tarde | `#5D4E39` (L 34, C 15, h 79) madeira de bancada | `#312E28` (L 19, C 4, h 89) | `#6E4A36` | `#D9B771` âmbar de fim de tarde | `#C3A869` poeira | `#1B1620` |
| 5 Câmara do Pêndulo (guardado) | VI · crepúsculo | `#433859` (L 26, C 22, h 305) violeta de ferro | `#332D45` (L 20, C 17, h 302) | `#383B44` ferro | `#B8A6E0` | `#D98A4A` último ouro baixo (só nas bordas) | `#120E22` |
| 6 = nível 3 do jogo, Salão da Meia-Noite | XII · meia-noite | `#1D3651` (L 22, C 19, h 270) | `#192D47` (L 18, C 19, h 274) | `#A27F23` latão (já pronto) | `#C9D8FF` lua | `#FFE2A8` chama | `#0B0C16` |

O que separa um nível do outro à primeira olhada é o **matiz** (azul-verde, tijolo, areia, âmbar, violeta, azul-royal), não o brilho: os seis ficam entre L 18 e L 36 no piso e na parede, menos a parede do 3. A tinta `#0B0C16`, o marfim do herói `#F4EAD5`, o vermelho `#E5383B` e o ciano `#3FE0E8` **não mudam em nível nenhum**.

**Cor do herói em cada nível** (`ambient` do shader de ator, lado da sombra do casaco a cerca de 30 de L acima do piso): nível 1 `#4E7D9D`, 2 `#826B63`, 3 `#908377`, 4 `#7B6E5F`, 5 `#746F9B`, 6 `#5A6CAE` (o de hoje). O ciano e o fio de tinta não levam a cor do nível.

## 2. Sem briga com o vermelho de perigo, o ciano do tempo e os naipes

Medido em Lab (ΔE: acima de 30 se lê bem; abaixo de 20 se confunde). Perigo `#E5383B` = L 52, C 77, h 31. Pressa `#FF9F1C` = L 74, C 79, h 70. Eco `#9B6BFF` = L 57, C 84, h 307.

- **Área de perigo** (elipse de golpe, 45% de preenchimento mais borda de 3 px): contra o piso aceso, ΔE de 32 a 40 nos seis níveis. O pior caso são os níveis quentes (2 e 4: 32 a 33). Regra: em **qualquer nível**, a área de perigo leva borda de 3 px e **nunca** é pintada com pouco croma nem com fio fino. Nenhum piso, parede ou luz de nível usa matiz 20 a 40 com croma acima de 35.
- **Nível 2, laranja da fornalha: a cor muda, o nível não.** Eu tinha deixado a brasa em `#F0A858`, que cai em cima do naipe Pressa (ΔE 24, mesmo matiz 70). Fica `#E39A6B` (h 58): ΔE 47 do perigo e 39 da Pressa, e só como **luz aditiva suave e brasa pequena**, nunca como forma chapada de borda dura. Forma chapada e de borda dura com laranja saturado continua sendo Pressa e só Pressa. A fornalha de dentro (a boca) é `#E39A6B` com miolo `#F8D198`; a chama nunca encosta no vermelho.
- **Nível 5, violeta do crepúsculo: a cor muda, o nível não.** A parede de `#433859` tem croma 22 e o Eco `#9B6BFF` tem 84: ΔE de 69 contra a parede e de 77 contra o piso, folga grande, mas só porque o violeta do cenário **fica abaixo de croma 26** (regra do `--nivel 5`). Se um dia o cenário passar disso, o Eco ganha um miolo branco e borda de 2 px, antes de se mexer no cenário.
- **Nível 1, luz fria da fresta:** `#A9BDD8` está a ΔE 37 do ciano do tempo. Fica só como facho aditivo fraco (croma até 14, sem borda), nunca em forma recortada. O ciano do tempo mantém miolo claro `#C9FBFF` e o anel de pontos.
- **Ferrugem** (`#5FBF7A`, verde): nenhum cenário usa verde. Folga total.
- **Ouro `#F2C94C`** continua fora dos corpos de inimigo. As luzes de cenário dos níveis 4 e 6 são douradas, mas aditivas e fracas.

## 3. Herói e inimigos em todos os fundos, inclusive no nível 3 claro

Medido na amostra: o casaco do herói no lado da sombra fica a **+30 de L** acima do piso em todos os níveis (de 49 a 56), e o lado aceso a mais de 60. O inimigo de latão e cobre (`#A5522A`, L 45) fica a ΔE 49 a 69 do piso (o mais apertado é o nível 3, 49; depois 2 e 4, 52 a 53); o fio de tinta de 2 px e o brilho de borda cobrem o resto.

**O nível 3 pode ser claro, desde que:**
1. **o piso fique escuro** (L 26, no máximo 30). O claro vive na parede, no céu e nas peças; combate é no piso, e é onde o marfim do herói tem de ser o mais claro da tela;
2. **nada atrás do combate passe de L 68** (a parede de `#857B6D` mede L 52; lit, até 60). O marfim lit mede L 93: sempre mais claro que qualquer fundo;
3. **o céu das janelas/arcos não passe de L 74** (`#A6B9C7`), nunca branco, e o facho de luz no piso seja aditivo fraco;
4. no `--nivel 3`, no máximo **4%** dos pixels acima de L 82 (nos outros níveis, 2%).

Se a foto real do nível 3 mostrar o cobre do inimigo sumindo no piso, o piso desce para L 22 (receita de bancada, de graça). Se mostrar o herói sumindo na parede, a parede desce para L 46.

## 4. Lista de arte por nível (revisão da seção 4 do esboço)

Troca de cor é **de bancada** (`python -I tools/niveis_paleta.py --recolore N piso|parede ARQ --saida PASTA`: leva só a pedra, o latão fica; copia, não sobrescreve; `arte_qc.py` depois). Desenho novo é do Ilustrador. A coluna **descoberta** é o que o cenário conta ([NARRATIVA]); cada uma é um dos desenhos novos, não um extra.

| Nível | Só troca de cor (peças do kit de hoje) | Desenhos novos | Descoberta (dentro dos novos) |
|---|---|---|---|
| 1 Casa dos Pesos | parede alta a/b, pisos (piso, piso_b, laje), pilastra, corrente, guincho, contrapeso, caixote, viga do teto, rodapé, vista da janela (madrugada) | **5**: parede com vigas de madeira, peso grande de ferro, monte de corda, **riscos de contagem na parede** (folha de decalque: grupos de cinco, em 3 densidades, para crescer a cada tentativa), **mostrador redondo da arena do Vigia, com o IV** (no piso, pé da torre, sem vidro) | riscos na parede |
| 2 Casa das Molas | parede alta (tijolo à mostra já existe: serve de tijolo de forno), piso de chapa (já é ferro rebitado), pilar, canos, rodapé, engrenagens | **5**: fornalha, bigorna, placa de mola, molde, **mola-mestra remendada** (espiral grande com remendos de chapa) | mola-mestra remendada |
| 3 Casa dos Sinos | parede alta (pedra clara), laje, pilar, correntes, vista da janela (céu pálido) | **5**: janela de arco alto com céu, sino grande, sino pequeno, corda com nó, **livro de horas** (aberto, sobre um suporte, em letra de verdade) | livro de horas |
| 4 A Oficina | piso de madeira, trilho do poço, caixotes, autômato sentado e caído, engrenagens, parede alta | **5**: parede de prateleiras (com peças da torre), bancada, esteira, gancho com braço, **boneco pela metade feito de peças da torre** (peça de latão da corrente e da engrenagem, para o jogador reconhecer) | autômato feito de peças da torre |
| 5 Câmara do Pêndulo | parede alta (violeta), correntes, haste do pêndulo (o poço de hoje), pisos de chapa, grade de ventilação | **3**: peso do pêndulo, boca da fenda (no piso, com a borda que o `hole_set` já aceita), **correntes de freio** no pêndulo | pêndulo freado por correntes |
| 6 Salão da Meia-Noite | tudo pronto | **0** (acender os números do relógio é efeito da engine, com fonte de verdade) | — |
| **Total** | | **23 desenhos** (o esboço dizia 28) | 5 |

**O que mudei no esboço, e por quê:**
- **28 → 23.** Saem: piso de pedra bruta e guincho de chão (nível 1: a laje e o guincho de hoje trocam de cor), piso de chapa quente e parede de tijolo de forno (nível 2: já existem como chapa e tijolo), piso de pedra clara e passarela (nível 3: laje trocada e vãos do `hole_set`), piso de tábua com trilho (nível 4: madeira e trilho do poço), piso de grade, corrimão e parede com vão (nível 5: chapa trocada, a borda do vão é do `hole_set`, e **não há vão com sala fechada**). Entram as 5 descobertas.
- **Arena do Vigia:** redonda, no pé da torre, com mostrador no piso e o IV marcado, **sem "vidro gigante"**. Corrigido em `design/direcao-de-arte.md`, seção 6 (imagem-guia, ponto 2 e linha do Mostrador; as linhas 306 e 310 que o chefe citou subiram para 310 e 328 depois das edições do parapeito). A tabela "Progressão do primeiro bloco" ficou marcada como proposta antiga. O relógio grande visto por dentro fica só no nível 6.
- **Arenas dos outros quatro guardiões** (Ferreiro, Sineira-Mor, Gêmeos, Mestre do Pêndulo): **não estão nos 23.** Cada uma é provavelmente um desenho de piso (como o mostrador do Vigia). Decidir com o Diretor de Narrativa e o chefe quando o guardião entrar.
- **Peça grande em 3D** (fornalha, sino grande, peso do pêndulo): continua opcional; primeiro o desenho plano, e só se não convencer, 25 créditos cada, com limite dito pelo usuário.

## 5. Regras de conferência por nível (`arte_qc.py --nivel N`)

Dados em `tools/arte_qc_niveis.json` (o Diretor de Arte ajusta; não é código). Mede captura do jogo: a "pedra" é tudo o que tem croma Lab ≤ 32 e luz de 8 a 75 (pedra, madeira, ferro; sem latão vivo, fogo, vermelho, ciano nem branco). Regras de boneco e de peça **não mudam**.

| Nível | Matiz da pedra | Croma | Luz | Claro (L > 82) | Latão |
|---|---|---|---|---|---|
| 1 | 195 a 265 | 4 a 15 | 14 a 28 | ≤ 2% | — |
| 2 | 20 a 80 | 3 a 16 | 14 a 28 | ≤ 2% | — |
| 3 | 55 a 110 | 2 a 10 | 28 a 45 | ≤ 4% | — |
| 4 | 56 a 95 | 3 a 12 | 16 a 30 | ≤ 2% | — |
| 5 | 285 a 325 | 12 a 26 | 14 a 27 | ≤ 2% | — |
| 6 | 255 a 290 | 14 a 26 | 14 a 24 | ≤ 2% | ≥ 6% (como `--tela`) |

Testado nos seis recortes da tira: cada um passa na sua regra e os cruzados (nível 1 contra a regra do 2, por exemplo) reprovam pelo matiz. **Limite:** as faixas saem da amostra por código, não do jogo. Na primeira captura real de cada nível o Diretor de Arte confere e ajusta o número, ou manda a receita de luz.

## 6. Pedido de desenho para o Tripo (fechado; **ainda não enviado ao Ilustrador**)

Texto pronto para o chefe liberar. Vale para cada boneco que vai ao 3D (os 17 do `production/tripo-plano.md`, seção 5), um pedido por boneco.

> **Pedido ao Ilustrador: entrada para o modelo 3D de [NOME DO BONECO]**
>
> **O que é:** duas imagens do mesmo boneco, **frente em três quartos** e **costas**, em **pose neutra**, no acabamento único do guia de arte (`design/direcao-de-arte.md`, seção 1.1). Elas viram a entrada do modelo 3D; o jogo mostra a imagem tirada do modelo.
>
> **Arquivos:** `modelo_[id]_frente_1536.png` e `modelo_[id]_costas_1536.png`, PNG, 1536 × 1536 px cada.
>
> **Fundo:** liso e branco `#FFFFFF`, igual nas duas, sem degradê, sem cenário, sem sombra de chão. O boneco ocupa de 75 a 80% da altura, centrado, com 8% de folga embaixo e nos lados; **os pés e o topo ficam exatamente na mesma altura nas duas imagens** (mesma escala).
>
> **Vista:** frente girada 35° (três quartos), câmera 15° acima, a mesma de todos os bonecos do jogo. Costas = o oposto exato (215°), mesma câmera e mesma escala.
>
> **Pose neutra:** em pé, peso igual nos dois pés, tronco reto, cabeça de frente para onde o corpo olha, braços um pouco afastados do corpo (cerca de 25°) com as mãos visíveis e abertas ou na posição de repouso da máquina; pernas na largura dos ombros. Corpo simétrico: a diferença entre os lados só vem do desenho do próprio boneco.
>
> **Luz e acabamento:** luz difusa e chapada, sem brilho forte, sem sombra projetada, a mesma de cima nas duas imagens (o jogo põe a luz depois). Contorno de tinta `#0B0C16` **fino** (cerca de 3 px a 1536), porque o contorno do jogo é refeito depois no Blender. Cores e materiais do guia (latão, cobre, ferro; ouro `#F2C94C` fora do corpo do inimigo).
>
> **Proibido:** sombra no chão ou sob os pés; pose torta, inclinada, em ação ou com o peso num pé só; **parte solta escondida** (braço atrás do corpo, mão no bolso, chave de corda coberta, arma colada ao corpo, cauda dobrada fora de vista): tudo que se move no jogo tem de aparecer inteiro em pelo menos uma das duas imagens, e a chave de corda e as peças das costas têm de aparecer nas costas; brilho de efeito, ciano, vermelho, partículas, texto, cenário, moldura, cortes na borda; uma terceira vista; desenhar de novo a frente em vez de girá-la (as duas imagens têm de ser o mesmo objeto, com os mesmos parafusos e dentes).
>
> **Pronto é:** duas imagens; passam no `arte_qc.py` (nitidez e tinta; o contorno de 2 px não vale aqui, vale o de 3 px a 1536); a altura do boneco é igual nas duas; e eu (Diretor de Arte) conferi lado a lado antes de ir ao Tripo.

Para o **Corda-Curta da prova** a imagem de entrada do chefe (`cordacurta_entrada_1536.png`) já vale como frente; falta só confirmar que ela cumpre "sem sombra no chão" e "chave de corda visível", e fazer as costas.

## 7. O que não foi verificado

- A tira é amostra por código com as peças reais, não captura do jogo. A cor do herói por nível (`ambient`) está calculada pelo modelo do shader, **não testada** na engine. Nenhuma peça nova foi para o jogo.
- Os ΔE são de cor parada. Efeitos animados (brasa, Eco em movimento) só valem depois de ver no jogo.
- As faixas do `--nivel` são da amostra; falta a captura real de cada nível.
- O custo do Tripo e se a imagem de entrada com contorno fino dá boa textura: é a prova do Corda-Curta que responde.

## 8. Torre de 3 níveis (vale agora)

Decisão do usuário e do chefe, 30/11/2026: **1 Casa dos Pesos** (IV, madrugada, o Vigia), **2 Casa das Molas** (VI, o dia inteiro, o Ferreiro das Molas) e **3 Salão da Meia-Noite** (XII, o salão de hoje, o Relojoeiro). Casa dos Sinos, Oficina e Câmara do Pêndulo ficam guardadas: nada delas é desenhado. Provas desta seção em `production/qa/arte-qc/niveis/`: `n1_previa_sala_1920x1080.png`, `n2_previa_sala_1920x1080.png` (cada uma só com peças trocadas de cor; tracejado = peça que falta), a tira `niveis_tira_amostras_cor.png` e as pastas `n1/` e `n2/` (as peças trocadas, cópias; nada foi para `assets/`). Plano do Higgsfield, com o pedido escrito de cada imagem: `production/higgsfield-plano-3-niveis.md`.

### 8.0 O que mudou na paleta

- N1, N2 e N3 (o salão de hoje) usam as paletas das seções 1 a 3, com **um ajuste**: a parede do N2 passou de `#5C3D32` para **`#564031`** (L 29, C 15, h 61). Com h 45 a parede lia **rosada** na prévia (e as janelas, salmão); com h 61 lê tijolo de forno. As janelas do N2 usam uma vista dourada (L 62, C 22, h 82).
- O N2 ficou mais castanho e mais quente que o N1 (azul-esverdeado frio) e que o salão (azul-royal): os três se separam num relance **pelo matiz**, como nos seis níveis.

### 8.1 Sala típica do nível 1, Casa dos Pesos (madrugada, IV)

**Câmera do jogo** (a mesma do Salão: isométrica 2:1, sala fechada, chão até as paredes, sem vão). A sala-molde A é a geometria do salão de hoje (44 × 30 U); as outras três formas do `niveis-esboco.md`, seção 7, usam as mesmas peças.

| Onde | O que está lá |
|---|---|
| **Fundo** (as duas paredes de trás) | Pedra azul-esverdeada fria `#2C434B` com vigas e postes de carvalho escuro (peça nova B1) por cima da parede alta do kit trocada de cor; pilastras de pedra com cintas de latão (kit); 2 a 3 janelas altas por parede, com vista de céu de madrugada (andar 1: noite funda, ambiente `#B4C6E0`; andar 2: fresta cinza com ouro pálido `#E6D5A0`); na parede de trás, um **trecho cheio de riscos de contagem** (a descoberta, peça nova B4). |
| **Laterais** | Pesos de ferro pendurados por correntes e encostados nas paredes (contrapeso e guincho do kit, trocados de cor), 1 ou 2 pesos grandes no chão (peça nova B2), montes de corda (B3), caixotes. No miolo só decalque. |
| **Piso** | Lajes frias e escuras `#24353C` (piso, piso_b e laje do kit trocados), com a trilha clara da laje. Na sala do guardião: o **mostrador redondo do Vigia**, o medalhão do Salão trocado de cor, com o **IV** aceso em ouro pálido por código. |
| **Frente** | O parapeito do kit (tampo e arcos) trocado de cor, cortado a 160 px; sem enfeite. |
| **Luz** | Fachos frios e fracos descendo diagonais das janelas (aditivos, `#A9BDD8` a 34%), sem poça quente: só as lanternas do kit dão luz amarela, pequena. Latão pouco (menos de 4% da tela; o Salão tem 8,5%). |

**Perigo de sala: o contrapeso** (números do Game Designer, `niveis-esboco.md`, seção 6.2). Uma **sombra redonda** escura nasce no chão e cresce por **1,2 s**; ao fim o peso bate no ponto (raio **1,6 U**, **12 de dano**, fere inimigo também: 25), fica **4 s** no chão como obstáculo sólido de raio 1,2 U e sobe em 0,6 s. Como se lê:
- **Aviso:** elipse da área (raio 1,6 U = 145 × 72 px na tela) com **preenchimento vermelho de 45% e aro de 3 px** (a área vermelha é igual à área real), e dentro dela a sombra escura crescendo. É o único vermelho do nível.
- **Peso:** cinza de ferro, sem vermelho; o obstáculo de 1,2 U (109 × 54 px) não leva aro.
- **Tempo parado:** o peso fica parado no ar e **perde a cor** (cinza-azulado, gramática de Hora Parada de `bonecos-visual.md`, seção 6); o aro vermelho do aviso fica, porque o perigo continua real quando o tempo voltar.
- Nunca mais de **3 por sala** (2 na primeira), com 8 s ou mais entre dois.

**O que o diferencia do salão azul num relance:** o azul é esverdeado e cinza (h 232, croma 8, contra h 274, croma 19); madeira escura e corda no lugar do latão; luz fria e fraca (a do salão é lua e chama); pesos grandes de ferro em vez de relógio e lustres. Medido: `--nivel 1` reprova o recorte do salão e `--nivel 6` reprova o do N1.

**A descoberta:** os **riscos de contagem** (peça B4) no trecho de parede do pé da torre onde o herói acorda. Aparecem em milhares de grupos de cinco, e a cada morte nasce **um risco fresco** (mais claro) ao fim do último grupo. É também a cena de abertura do jam.

### 8.2 Sala típica do nível 2, Casa das Molas (o dia inteiro, VI)

| Onde | O que está lá |
|---|---|
| **Fundo** | Tijolo de forno marrom-avermelhado `#564031` (a parede alta do kit trocada de cor), pilastras e cintas de latão, 2 a 3 janelas altas com vista dourada (andar 1: manhã `#F8D198`; andar 2: tarde, âmbar `#F2C48C`). **Encostada na parede do fundo, a fornalha** (C1), com a boca acesa em brasa `#E39A6B`. |
| **Laterais** | Na parede de lado, a **mola-mestra remendada** (C4, a descoberta, 6 U de altura). No chão, perto da fornalha: bigorna e molde de sino (C2); ao lado, o **monte de pesos e sinos à espera do fogo**: os contrapesos de hoje trocados de cor, empilhados por código, e os dois sinos pequenos da folha C2. Pilares e o braseiro do kit. |
| **Piso** | Chapa de ferro rebitada escura e quase neutra `#332D2B` (a chapa do kit) com as grades de ventilação; lajes na trilha. Na sala do guardião: a arena redonda do Ferreiro (C5, cortável). |
| **Frente** | O parapeito do kit, trocado de cor. |
| **Luz** | Facho dourado das janelas e uma **poça de brasa** em volta da fornalha (aditiva, `#E39A6B` a 25%, só em torno dela). O resto da sala é escuro: o contraste entre o brilho da fornalha e o piso escuro é o que faz o nível. |

**Perigos de sala:**
- **Placa de mola:** quadrado de **1,6 U** (losango 102 × 51 px) no chão, **latão com uma seta de tinta**. Não fere, **não usa vermelho nem laranja**, e está sempre à vista, sem aviso. Lança 4 U em 0,25 s; pronta de novo em 1,5 s. Lê-se pela forma (placa quadrada com seta) e pelo latão. Com o tempo parado, o inimigo em cima fica marcado.
- **Respiro de vapor:** disco de grade de ferro de raio **1,4 U** (127 × 63 px) no piso, pontadas de 4 de dano a cada 0,5 s (no máximo 3). **Aviso de 1,0 s** com chiado e vapor branco subindo, mais a **área vermelha** (aro de 3 px, preenchimento 45%) igual à área real; enquanto o vapor está ativo (1,5 s) o aro vermelho fica e um vapor branco-azulado fraco enche o círculo. Ciclo de 6 s, os dois respiros defasados em 3 s. O vermelho do nível aparece só nele.
- Placa e respiro a 3 U ou mais um do outro.

**O que o diferencia num relance:** é o único nível **marrom quente**; tem uma **fornalha acesa** como foco de luz (o salão e o N1 não têm fogo grande); o piso é de chapa rebitada, não de laje; as janelas são douradas, não azuis.

**A descoberta:** a **mola-mestra remendada** (C4) na parede lateral e, no mesmo canto da fornalha, o monte de pesos e sinos (a torre derrete as próprias peças para durar mais um dia).

**Luz ao longo do dia do nível:** andar 1 manhã dourada, andar 2 tarde âmbar (8.4). O pôr do sol passa só na última subida de elevador, só em cor.

### 8.3 Nível 3, Salão da Meia-Noite (o que já existe)

Nada de cenário muda. Entram: o **livro de horas** aberto num atril (D1, a única peça nova do Salão), o **IV e o VI acesos** no relógio do piso na chegada, e o **XIII com a porta** na vitória (8.7). Para o Relojoeiro, ver `design/bonecos-visual.md` (cego, lupa de lente rachada).

### 8.4 Uma luz por andar, só com cor

**Sim, a paleta dá isso com um ajuste de luz por andar**, sem desenho novo. O ajuste é um **multiplicador de cor no ambiente da sala** (`ambient_color` do `light_map`, hoje branco), por cima das peças trocadas de cor; o herói e o inimigo seguem pelo `ambient` do shader de ator, que não muda. Testado na prévia de cada nível com `arte_qc.py --nivel N --andar K`:

| Nível | Andar | Luz | Multiplicador do ambiente | Pedra medida (matiz · croma · luz) | Passa na regra do andar |
|---|---|---|---|---|---|
| 1 | 1 | noite funda | `#B4C6E0` | 253 · 10,4 · 17,9 | sim |
| 1 | 2 | perto do clarão (cinza com fresta de ouro) | `#FFF1DC` | 205 · 6,3 · 21,9 | sim |
| 2 | 1 | manhã | `#FFF0D2` | 68 · 8,3 · 21,8 | sim |
| 2 | 2 | tarde | `#F2C48C` | 66 · 13,4 · 18,2 | sim |
| 2 | subida de elevador | pôr do sol (âmbar a violeta) | `#C8B6F0` | 335 · 9,0 · 17,0 | sim, na regra do andar 3 |
| 3 | sempre | meia-noite azul | sem multiplicador | matiz 273, luz 17,7 a 18,7 | sim (regra do salão de hoje) |

As regras de `tools/arte_qc_niveis.json` ganharam **faixas por andar** (`--andar K`) e faixas-base mais largas (N1 matiz 195 a 265, N2 matiz 20 a 80); o andar 3 do nível 2 (elevador do pôr do sol) só passa na faixa violeta. Cruzando (o andar 1 do N1 contra a regra do andar 2, a tarde do N2 contra a manhã) as regras reprovam, que é o que se quer. Limites: a prévia tem poças de luz e figuras que a engine pode pôr de outro jeito, e o crepúsculo do elevador (do âmbar ao violeta) só foi medido no ponto final; **as faixas viram definitivas na primeira captura real**.

### 8.5 O que sai de graça e o que pede imagem

**Troca de cor (de bancada, feita):** `python -I tools/niveis_lote.py` gerou as cópias em `production/qa/arte-qc/niveis/n1/` e `n2/`, **31 peças por nível**: parede alta a e b, parede lisa, friso, pilastras (alta e de tile), moldura e janela alta, porta, portão do elevador, estandarte, mecanismo b, massa, tampo de blocos, face do parapeito com arcos, quina, pilar, os seis pisos (piso, piso_b, piso_c, laje, chapa, madeira), viga do teto, medalhão, decalque do elevador, caixote, contrapeso, trilho do poço, lateral de ferro e a vista da janela. O latão **não muda** (é o fio comum dos três níveis). **Ficam como estão** (menos de 30% de pedra azulada): rodapé, placa, mecanismo a, ralo e o poço do pêndulo. Todas passaram em `arte_qc.py` (N1 31 de 31, N2 31 de 31). Duas coisas que achei e corrigi no caminho: a mediana da cor contava os pixels transparentes (lixo) e jogava a luz de algumas peças para o claro, e agora só conta o que se vê; e o portão do elevador do N2 reprovou por vermelho de perigo no cenário, então só ele usa croma menor.

**Imagem nova (Higgsfield), 12:**

| Etapa | Imagens | Créditos (1 tentativa) |
|---|---|---|
| A: quadro de sala do N1 e do N2 | 2 | 4 |
| B: N1 (parede com vigas, peso grande, monte de corda, folha de riscos) | 4 | 8 |
| C: N2 (fornalha, folha bigorna-molde-sinos, folha placa-e-respiro, mola-mestra, arena do Ferreiro) | 5 | 10 |
| D: livro de horas do Salão | 1 | 2 |
| **Total** | **12** | **24, teto 48 com 2 tentativas por imagem** |

**Concordo com a conta do chefe, com duas trocas que a deixam em 12:** (1) o mostrador IV do Vigia não vira imagem (medalhão trocado de cor mais o IV por código, já na prévia); (2) bigorna, molde e sinos pequenos vão numa **folha** só (recorte por código), o que também cobre os "sinos à espera do fogo". Em contrapartida entram os **riscos** (que o chefe já tinha) e o **livro de horas** (aceito). Se o usuário quiser cada peça separada, a conta sobe para **15 imagens, 30 créditos, teto 60**. Se quiser gastar menos, **a arena do Ferreiro (C5) é a primeira a cortar** (11 imagens, 22 créditos, teto 44).

### 8.6 Descobertas a mais (o chefe pediu para aprovar ou cortar)

| Descoberta | Parecer | Custo |
|---|---|---|
| (a) N2, monte de pesos e sinos à espera do fogo | **Aprovada.** Pesos: o contrapeso que já existe, trocado de cor, empilhado por código. Sinos: os dois sinos pequenos da folha C2 (que já tem a bigorna e o molde). | 0 imagem a mais |
| (b) N3, livro de horas | **Aprovado, com um corte:** as páginas **não** mostram data legível (a lista do jam proíbe "qualquer data do calendário"). A "mesma data em todas as páginas" vira **a mesma página**: as mesmas linhas e o mesmo carimbo de mostrador repetidos. Quem mostra "4.381" é o contador do HUD, não o livro. | 1 imagem (D1, 2 créditos) |
| (c) última subida, pêndulo do poço parado e acorrentado | **Aprovada.** O poço do pêndulo e a corrente em tira já existem; a engine só não balança o pêndulo e põe duas ou três tiras de corrente nele. | 0 |

### 8.7 O XIII e a porta da vitória: só engine, sem desenho

- **XIII:** um numeral entre o XII e o I do mostrador do piso, **em ouro frio** `#E4D8A6` (mais claro e menos amarelo que o ouro `#F2C94C` dos outros numerais). Sai **só com a engine**: texto com fonte de verdade (Cinzel, quando entrar em `assets/fonts/`; hoje Segoe UI Bold) no mesmo anel e no mesmo tamanho dos outros, aparecendo com um fade e um brilho aditivo fraco. **Nada de XIII existe no cenário antes da vitória**, nem escondido em decalque (o medalhão de hoje só tem do I ao XII).
- **Porta:** a **peça de porta que o kit já tem** (`env_torre01_parede_porta_*`), na parede do fundo, para onde o XIII aponta, **só no momento da vitória** (a engine a faz aparecer com um fade, como se a pedra se abrisse). **Pelo vão sai só luz fria sem forma**: um preenchimento aditivo `#C9D8FF` com bordas suaves, sem desenhar nada atrás. O salão fica no azul da meia-noite: **sem luz quente nem de dia** (o amanhecer saiu).
- Resultado: **zero imagem para o XIII e a porta**. Não entra na conta do Higgsfield. Se o usuário achar a porta fraca na tela, vira uma etapa E à parte (1 imagem, 2 créditos: porta de pedra aberta em luz fria, sem nada atrás), mas **não recomendo antes de ver o efeito**.

### 8.8 Conferência contra a lista "Proibido mostrar no jam"

| Item proibido | Os meus pedidos |
|---|---|
| nome, rosto e origem do herói | nenhum pedido tem personagem |
| o dia 1, qualquer data | o livro de horas não tem data legível (8.6); nenhum calendário |
| o que há atrás da porta | só luz fria sem forma, sem imagem (8.7) |
| XIII ou treze antes da vitória | nenhum pedido pede treze; os riscos são grupos de cinco; o medalhão só tem I a XII. **Atenção ao contador:** a engine nunca deve mostrar um conjunto isolado de **13 traços** (por exemplo 13 riscos frescos); o total na parede já passa de 4 mil, então o 13º risco nunca aparece sozinho |
| amanhecer depois da vitória | a luz da porta é fria e sem forma; nada quente entra no Salão |
| outra pessoa além do herói e do Relojoeiro | nenhum pedido tem pessoa |
| lugares guardados (Sinos, Oficina, Pêndulo) como lugar aonde se vai | só aparece o sino pequeno, como sucata de fundição, e o molde de sino na forja; o pêndulo é o do poço, já existente |
| texto sobre "prender o dia" ou a corda acabando | nenhum texto em imagem |

Nota de arte dos riscos: devem parecer **feitos com a ponta da lâmina** do herói (arranhão claro com sombra na ranhura), não escritos nem pintados.

### 8.9 O Ilustrador (grátis) em uma linha

O Ilustrador (ChatGPT, sem custo) faria bem o **livro de horas** (objeto isolado, sem emenda); as peças que repetem (parede com vigas) e as de leitura de perigo (placa de mola, respiro) eu mantenho no Higgsfield pelo controle de traço e cor com referência.

### 8.10 O que eu mudaria na escolha dos 3 níveis

**Nada na escolha.** Duas observações: (1) o jogo faz azul, marrom, azul: o N1 e o N3 **precisam** ficar separados pelo matiz (N1 195 a 265, salão 255 a 290, que se tocam entre 255 e 265); se a foto real os mostrar parecidos, o N1 desce para h 220 e croma 7. (2) O N2 é o nível mais caro em arte (5 das 12 imagens); para economizar, a arena do Ferreiro (C5) é a primeira a sair.

### 8.11 O que não foi verificado

- As duas prévias são montagem por código com peças trocadas de cor, **não captura do jogo**; as figuras (herói e Corda-Curta) são as reais, sombreadas pelo `ambient` calculado, não testado na engine.
- Nenhuma imagem do Higgsfield foi gerada nem enviada: os pedidos estão **escritos, não testados**; o resultado do Higgsfield (traço, emenda, fundo transparente) só se sabe gerando. As quatro consultas de custo (2 créditos) valem para as combinações do plano; o preço final de cada pedido é conferido de novo antes de gerar.
- As faixas de `--nivel` e `--andar` vêm da prévia.
