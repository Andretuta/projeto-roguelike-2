# Plano de geração no Higgsfield: Torre de 3 níveis (Casa dos Pesos e Casa das Molas, mais o livro do Salão)

**Situação (30/11/2026): EXECUTADO com o teto de 48 créditos liberado pelo usuário; 12 imagens, 24 créditos, saldo 913,97. Registro em `production/CREDITOS.md`. O texto abaixo é o plano original (histórico); mudanças na execução: C2/C3/C4 usaram só as referências R1 + quadro A2 ou chapa do piso (sem as peças de kit de apoio), e D1 usou só R1.** Só entra em uso com o limite dito pelo usuário e o aviso do chefe. Análise e contas: `design/niveis-visual.md`, seção 8.

## Preço (consulta de custo, grátis, 30/11/2026)

Modelo `gpt_image_2_6` (GPT Image 2.6), qualidade `high`, resolução `2k`. A consulta `estimate_image_cost` deu **2 créditos por imagem** nas quatro combinações que o plano usa (16:9 opaco, 16:9 transparente, 1:1 opaco, 1:1 transparente). Saldo da conta: **937,97 créditos** (plano `ultra`). O preço não depende do número de referências (conferido na rodada anterior: as 14 imagens do Salão custaram 2 cada). Antes de cada geração, repetir a consulta com o pedido final e gerar com o `quote_ref` devolvido, para o preço pago ser o do orçamento.

## Resumo

| Etapa | Imagens | Créditos numa tentativa | Teto (2 tentativas por imagem) |
|---|---|---|---|
| A. Quadros de sala (N1 e N2) | 2 | 4 | 8 |
| B. Casa dos Pesos (N1) | 4 | 8 | 16 |
| C. Casa das Molas (N2) | 5 | 10 | 20 |
| D. Livro de horas (Salão) | 1 | 2 | 4 |
| **Total** | **12** | **24** | **48** |

A numeração do chefe era 13 imagens / 26 / 52 (sem o livro) ou 14 / 28 / 56 (com o livro). Mudo para **12 / 24 / 48** pelos motivos de `design/niveis-visual.md`, seção 8.5: o mostrador IV do Vigia sai do medalhão do Salão trocado de cor (sem imagem), e bigorna, molde e sinos pequenos vão numa folha só. Se o usuário preferir cada peça numa imagem (mais segura, mais cara): **15 / 30 / 60**.

Regra de tentativas: no máximo **2 por imagem** (a primeira e uma repetição, com o pedido corrigido). Uma terceira só com o aviso do chefe. Imagem que passa de primeira não gasta a repetição.

## O que vale para todos os pedidos

- Trecho comum a colar no fim de cada pedido (`ESTILO`): *"Same hand-drawn 2D illustrated game-art style as the reference images: bold dark ink outlines in deep blue-black, painted shading with three tone values per surface, hard shape edges, desaturated muted palette, aged brass accents. Original design. No characters, no people, no text, no letters, no numbers, no logos, no watermark."*
- **Texto e números nunca saem do Higgsfield.** Numerais romanos, letreiros e datas entram por código com fonte de verdade (`C:/Windows/Fonts/segoeui.ttf`, depois Cinzel).
- **Lista "Proibido mostrar" (`design/narrativa.md`) conferida em cada pedido:** nenhum pede o número treze nem um grupo de treze (riscos só em grupos de cinco); nenhum pede luz de dia depois da vitória; nenhum desenha o que há atrás da porta; nenhum tem outra pessoa; nenhum tem data legível.
- **Cores que não podem aparecer no cenário:** vermelho de perigo `#E5383B`, ciano `#3FE0E8`, laranja de Pressa `#FF9F1C`, roxo de Eco `#9B6BFF`, verde de Ferrugem `#5FBF7A`. A brasa da fornalha é `#E39A6B`, suave.
- Cada imagem vai para `production/CREDITOS.md` na hora (data, quem gerou, ajustes, imagem, créditos, aprovação com o teto), o bruto fica em `assets/art/concept/brutos-higgsfield/` e o acabamento (recorte, tamanho, `arte_qc.py`) é de bancada, sem custo.
- Referências: as imagens abaixo são **enviadas ao Higgsfield só na hora de gerar** (`media_upload` do arquivo local). Todas são nossas (imagem-alvo e quadro de estilo gerados antes, e peças do kit trocadas de cor na bancada).

Referências recorrentes (caminhos a partir de `C:\Users\andre\OpenBot\Shared\projeto-roguelike-2\`):
- `R1` = `assets/art/concept/alvo_salao_interior_2688x1520.png` (o interior aprovado do Salão: câmera, escala, traço).
- `R2` = `assets/art/concept/concept_quadroestilo_b_tinta_1920x1080.png` (quadro de estilo B aprovado).
- `R3` = `production/qa/arte-qc/niveis/n1_ref_limpa_1920x1080.png` e `n2_ref_limpa_1920x1080.png` (a sala do nível montada por código só com peças trocadas de cor, sem rótulo: dá a cor, a câmera e onde ficam as coisas).
- `R4` = a tira de cor `production/qa/arte-qc/niveis/niveis_tira_amostras_cor.png` (só quando o pedido depende da paleta).
- `K` = a peça do kit trocada de cor em `production/qa/arte-qc/niveis/n1/` ou `n2/` (citada em cada pedido).

## Etapa A: quadros de sala (o que o usuário vê primeiro)

São **arte de conceito para aprovar**, como a imagem-alvo do Salão: não entram no jogo. Servem de referência para as peças das etapas B e C.

### A1. `n1_sala_quadro_2688x1520.png` (em `assets/art/concept/brutos-higgsfield/`)

- **Formato:** 16:9, `2k`, `high`, **opaco** (saída 2688×1520). Preço 2 créditos. Tentativas: 2.
- **Referências:** R1 (estilo e câmera), R3 de N1 (cor e disposição).
- **Pedido:**
  > Redraw the second reference as a finished 2D isometric game screenshot of the room in the first reference style: a fully ENCLOSED interior of a stone building at the foot of a giant clock tower, called the House of Weights, at four in the morning. Same camera angle as the reference (high isometric 2:1 looking into the back corner), no characters, no interface. The floor is dark cold teal-grey flagstone running all the way to the walls on every side, with a worn lighter path. The two back walls are teal-grey stone blocks reinforced with heavy dark oak timber posts and beams, riveted iron straps, tall narrow arched windows with brass mullions letting in thin pale blue-grey light shafts that fall diagonally across the floor. Hanging from the ceiling and standing against the walls: giant iron counterweights on thick chains, a hoisting winch, coils of heavy rope on the floor, one iron weight sitting on the floor. Thousands of tiny scratched tally marks cover a patch of the back wall. A large round brass clock-dial is inlaid in the floor, without numbers. The mood is a cold, dim, sleepy cellar-workshop before dawn; stone and iron dominate, brass is sparing. Palette: wall teal-grey #2C434B, floor #24353C, dark timber #4C3A2C, pale cold light #A9BDD8, deepest shadow #0E1320; no pure red, no cyan, no orange glow. [ESTILO]

### A2. `n2_sala_quadro_2688x1520.png`

- **Formato:** 16:9, `2k`, `high`, **opaco**. 2 créditos. Tentativas: 2.
- **Referências:** R1, R3 de N2.
- **Pedido:**
  > Redraw the second reference as a finished 2D isometric game screenshot of the room in the first reference style: a fully ENCLOSED forge hall inside a giant clock tower, called the House of Springs, in the morning. Same camera angle as the reference (high isometric 2:1 looking into the back corner), no characters, no interface. The floor is dark near-neutral riveted iron plate and slate running to the walls on every side, with square ventilation grates. The two back walls are warm reddish-brown kiln brick with brass-bound pilasters and tall arched windows with golden morning light falling in soft diagonal shafts. Against the back wall a squat brick-and-iron furnace with an arched mouth glowing a soft salmon-orange ember light (never saturated red, never bright orange). Around it: a heavy anvil on a timber stump, a split iron casting mould shaped like a bell, a pile of old iron counterweights and two small bronze bells waiting to be melted, and on the side wall a gigantic clock mainspring coil mounted on a bracket, cracked and patched with many mismatched riveted plates. Two square brass spring plates and a round iron steam grate are set flush into the floor. Palette: wall brick #564031, floor #332D2B, copper #814D23, morning light #F8D198, ember #E39A6B, deepest shadow #14131C; no pure red, no cyan. [ESTILO]

## Etapa B: Casa dos Pesos (N1), 4 imagens

### B1. `n1_parede_vigas_2688x1520.png` → `env_n1_parede_vigas_tile_1152x1152.png`

- **Formato:** 16:9, `2k`, `high`, **opaco**; a tira sai com emenda nos lados. 2 créditos. Tentativas: 2.
- **Referências:** A1 aprovado (se existir) ou R3 de N1; `K` = `n1/env_torre01_parede_alta_a_tile_1152x1152.png` (a textura de parede de hoje na cor do nível).
- **Pedido:**
  > Seamless horizontally tileable TEXTURE of a tall interior wall, flat orthographic FRONT elevation (no perspective, no vanishing point), same hand-drawn 2D illustrated style as the reference. Fill the whole frame. A half-timbered cellar wall: teal-grey stone infill blocks with variation in tone and size, between heavy dark oak vertical posts and horizontal cross beams, riveted iron straps and bolts, worn plaster patches, cracks, rope scuffs and old stains. Bottom 12%: dark stone plinth with a plain baseboard. Even soft light from above, no cast shadows from objects. No windows, no doors, no lamps, no pipes, no people, no text. The left and right edges must match so the picture repeats sideways. Palette: stone #2C434B, timber #4C3A2C, no brass except a few small iron rivets. [ESTILO]

### B2. `n1_peso_grande_2048.png` → `env_n1_peso_grande_*.png`

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. Em jogo mede de 3 a 4 U de largura (cerca de 200 px). 2 créditos. Tentativas: 2.
- **Referências:** R1; `K` = `n1/env_contrapeso_torre01_94x120.png` (o contrapeso pequeno de hoje, para casar material e escala de traço).
- **Pedido:**
  > A single huge iron counterweight block resting on the ground, seen from the same high isometric camera angle as the reference (three-quarter view, slight top-down), game sprite. Heavy trapezoid block of dark riveted cast iron with two brass-free iron bands, a thick iron ring on top with a short heavy chain link hanging from it, chipped corners, a little dust at the base. Slightly teal-grey cold tint in the shadows. It must look very heavy and solid, with a flat bottom edge sitting on the ground. Transparent background, no ground shadow, nothing else in the image. [ESTILO]

### B3. `n1_monte_corda_2048.png` → `env_n1_monte_corda_*.png`

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. 2 créditos. Tentativas: 2.
- **Referências:** R1; `assets/art/environment/env_torre01_mec_guincho_tambor_corrente_tile_135x84.png` (o guincho é de latão e fica como está; serve só para a grossura da corrente).
- **Pedido:**
  > A pile of thick coiled hemp rope with a few rusted iron chain links and an iron hook lying on top, seen from the same high isometric camera angle as the reference, game sprite for a floor prop about two metres wide. Heavy fibrous rope in dull grey-brown tones, tied ends, dust. Transparent background, no ground shadow, nothing else in the image. [ESTILO]

### B4. `n1_riscos_folha_2688x1520.png` → decalques `env_n1_decal_riscos_*.png` (grupos) e `env_n1_decal_risco_fresco_*.png` (traços soltos)

- **Formato:** 16:9, `2k`, `high`, **fundo transparente**. 2 créditos. Tentativas: 2.
- **Referências:** R3 de N1 (a pedra da parede); nenhuma outra.
- **Pedido:**
  > A decal sheet on a fully transparent background of hand-scratched tally marks engraved by the tip of a blade into dark stone, flat front view. Top two thirds: eight separate clusters of exactly five marks each (four vertical strokes struck through by one diagonal stroke), old and worn, pale grey-teal scratches with a dark shadow line inside each groove, slightly different spacing and slant in each cluster, clusters spaced widely apart. Bottom third: five separate single vertical scratches, each different in length and angle, much fresher, sharper and brighter than the old ones, spaced far apart. Only scratches, no stone surface, no wall, no background, no letters, no numerals, and never a cluster of thirteen marks: clusters of five only. [ESTILO]
- **Uso:** a engine escolhe os grupos e os traços soltos por código e acrescenta **um traço fresco por morte** (o herói é quem risca). Os grupos antigos viram milhares por repetição. Cuidado com o treze: `design/niveis-visual.md`, seção 8.8.

## Etapa C: Casa das Molas (N2), 5 imagens

### C1. `n2_fornalha_2048.png` → `env_n2_fornalha_*.png`

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. Em jogo mede de 5 a 6 U de largura. 2 créditos. Tentativas: 2.
- **Referências:** R1; A2 aprovado; `K` = `assets/art/environment/env_braseiro_torre01_78x128.png` (o braseiro de hoje: casar o brilho do fogo).
- **Pedido:**
  > A single large forge furnace seen from the same high isometric camera angle as the reference (three-quarter view), game sprite, intended to stand against a wall. A squat furnace built of reddish-brown kiln brick with riveted iron bands, a heavy iron hood, a thick iron chimney pipe going up and out of the top of the frame, a wide arched mouth glowing with a soft salmon-orange ember light (#E39A6B) with a pale warm core, scorched soot above the mouth, copper fittings, an iron door ajar, a stack of coal at the base. The glow must be soft and warm, never saturated red and never bright orange; no cartoon flames leaving the mouth. Transparent background, no ground shadow, nothing else in the image. [ESTILO]

### C2. `n2_forja_folha_2048.png` → `env_n2_bigorna_*`, `env_n2_molde_sino_*`, `env_n2_sino_pequeno_a/b_*`

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**; a folha é recortada por código. 2 créditos. Tentativas: 2.
- **Referências:** R1; A2 aprovado; `K` = `n2/env_contrapeso_torre01_94x120.png` (os pesos velhos que vão ao lado, sem redesenhar).
- **Pedido:**
  > A prop sheet of four separate forge objects on a fully transparent background, each drawn in the same high isometric three-quarter camera angle as the reference, spaced widely apart so they do not touch: (1) a heavy black iron anvil on a thick scarred timber stump; (2) a large split casting mould in the shape of a bell, two hinged halves of dark iron, one half open showing the empty bell-shaped hollow; (3) a small unpolished bronze bell standing upright, dull and dented; (4) a second small bronze bell lying tipped on its side. Soot, hammer marks, chipped edges. Warm copper and iron tones; no glow, no fire, no red. Nothing else in the image. [ESTILO]

### C3. `n2_placa_respiro_folha_2048.png` → `env_n2_placa_mola_*`, `env_n2_respiro_vapor_*` (decalques de piso, vistos de cima)

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. 2 créditos. Tentativas: 2.
- **Referências:** R1; `K` = `n2/env_torre01_piso_chapa_tile_1024.png` (a chapa do piso do nível, para o material casar).
- **Pedido:**
  > A top-down flat decal sheet on a fully transparent background, two separate floor pieces spaced widely apart, strictly straight-down orthographic view: (1) a square spring plate set flush into a floor, pressed bronze-brass with a heavy beveled frame, four rivets, a coiled-spring emblem pressed in the middle, and one bold arrow engraved in dark ink pointing to the right, the plate must read as a launch pad and look clearly non-harmful; (2) a round steam vent: a circular iron grate disc with radial slots, a dark heavy ring, rivets and soot stains, no steam drawn. No red, no orange, no cyan, no glow, no shadows outside the pieces, no floor around them. [ESTILO]
- **Uso:** a seta gira de 90 em 90 graus por código; o vapor é efeito da engine (branco, translúcido).

### C4. `n2_mola_mestra_2048.png` → `env_n2_mola_mestra_*` (a descoberta do nível)

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. Em jogo mede cerca de 6 U de altura, na parede de lado. 2 créditos. Tentativas: 2.
- **Referências:** R1; A2 aprovado.
- **Pedido:**
  > A gigantic clock mainspring, flat front elevation (no perspective), game sprite meant to hang on a stone wall: a wide flat steel ribbon wound into a large spiral coil on a heavy iron axle with a bolted iron bracket, the steel is dull blue-grey with warm copper tarnish. The ribbon is cracked in many places and has been patched many, many times with riveted iron plates, wire bindings and mismatched brass and copper patches of different sizes, some patches on top of older patches, showing years of desperate repair. Chipped, oily, tired, but still wound tight. Transparent background, no wall, no ground shadow, nothing else in the image. [ESTILO]

### C5. `n2_arena_ferreiro_piso_2048.png` → `env_n2_arena_ferreiro_*` (decalque de piso redondo, visto de cima)

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. Cerca de 14 U de diâmetro. 2 créditos. Tentativas: 2. **Cortável:** se o usuário quiser gastar menos, este é o primeiro a sair (a arena sai da chapa do piso com o aro do medalhão trocado de cor, e perde só a identidade própria).
- **Referências:** R1; `K` = `n2/env_torre01_piso_chapa_tile_1024.png` e `n2/env_torre01_decal_medalhao_640.png`.
- **Pedido:**
  > A top-down flat circular arena floor decal, strictly straight-down orthographic view, on a fully transparent background outside the circle. A forge arena: an outer ring of heavy iron plates with brass rivets, a middle ring inlaid with a repeating coiled-spring pattern in dull bronze, and a large scorched anvil-shaped iron plate in the centre with soot and hammer dents. Dark near-neutral iron and slate, bronze accents, subtle heat discolouration toward the centre. No numerals, no letters, no red, no cyan, no glow, no shadow outside the circle, nothing around it. [ESTILO]

## Etapa D: livro de horas (Salão)

### D1. `n3_livro_horas_2048.png` → `env_n3_livro_horas_*`

- **Formato:** 1:1, `2k`, `high`, **fundo transparente**. Cerca de 2 U de largura. 2 créditos. Tentativas: 2.
- **Referências:** R1 (a cor do Salão); `assets/art/environment/env_torre01_lustre_283x320.png` (o latão do Salão).
- **Pedido:**
  > A large open book of hours resting on an ornate lectern, seen from the same high isometric three-quarter camera angle as the reference, game sprite. A heavy dark midnight-blue leather binding with brass corner guards and a brass clasp, thick pages with worn edges, the lectern in dark wood with brass fittings and a carved clock-gear motif. IMPORTANT: both open pages show only identical ruled horizontal lines and, in the same position on each page, one identical small circular clock-face stamp. Absolutely no readable text, no letters, no numbers and no dates anywhere on the pages: the pages must look the same, repeated, which is the point. Transparent background, no ground shadow, nothing else in the image. [ESTILO]
- **Ilustrador (grátis):** é a única peça da lista que eu entregaria ao Ilustrador sem perda de qualidade (objeto isolado, sem emenda, sem textura que repete).

## O que NÃO precisa de Higgsfield

- **Mostrador IV do Vigia (N1):** o medalhão do Salão (`env_torre01_decal_medalhao_640.png`) trocado de cor, com o IV aceso por código (fonte de verdade). Está na prévia do nível 1.
- **XIII e porta da vitória (N3):** efeito da engine; ver `design/niveis-visual.md`, seção 8.7.
- **Monte de pesos do N2:** o contrapeso que já existe (trocado de cor) empilhado por código.
- **Pêndulo parado e acorrentado (última subida):** o pêndulo do poço que já existe, mais a corrente em tira que já existe, por código.
- **Janelas, vistas, pisos, paredes altas, pilar, pilastra, parapeito, caixote, viga do teto, medalhão, elevador:** troca de cor feita (31 peças por nível, em `production/qa/arte-qc/niveis/n1/` e `n2/`).

## Registro em `production/CREDITOS.md`

Quando o chefe liberar o limite, cada imagem entra na hora com: data, [2] Diretor de Arte, Higgsfield (MCP), `gpt_image_2_6` + ajustes (qualidade, resolução, proporção, fundo), o que foi, créditos, aprovação (limite dito pelo usuário, via chefe), arquivo bruto e arquivo final. Parar no teto e avisar o chefe se uma consulta de custo vier acima de 2 créditos.
