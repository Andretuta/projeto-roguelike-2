# HUD: letras (fontes, tamanhos, cores, contorno)

Dono: [2] Diretor de Arte · 30/11/2026 · pedido do chefe (msg 741b8148). **Revisado em 30/11/2026 (msg d4c975b2):** números em Alegreya Sans Bold, faixa de baixo medida fora do cenário, escolhas do Programador julgadas (seção 4). Complementa `design/direcao-de-arte.md` (linha das fontes na tabela de UI) e não muda nada do que já foi decidido: só põe número em cada texto.
Tudo em **1920x1080** (escala 1x). Cores são as de `src/core/palette.gd`. Nada aqui foi baixado nem instalado: só indicado.

## 1. Fontes (licença livre para jogo comercial)

| Uso | Fonte | Peso | Licença | Onde pegar |
|---|---|---|---|---|
| Títulos e palavras do HUD (nunca números) | **Cinzel**, de Natanael Gama | Bold (700) | SIL Open Font License 1.1 | Arquivo `ofl/cinzel/Cinzel[wght].ttf` em https://github.com/google/fonts (origem: https://github.com/NDISCOVER/Cinzel). Licença: `ofl/cinzel/OFL.txt` no mesmo repositório |
| Texto corrido, dicas e **todos os números** (mensagens, dicas, descrição de carta, vida, onda, andar, segundos, dano) | **Alegreya Sans**, de Juan Pablo del Peral (Huerta Tipográfica) | Regular (400) e Bold (700) | SIL Open Font License 1.1 | Arquivos `ofl/alegreyasans/AlegreyaSans-Regular.ttf` e `AlegreyaSans-Bold.ttf` em https://github.com/google/fonts (origem: https://github.com/huertatipografica/Alegreya-Sans). Licença: `ofl/alegreyasans/OFL.txt` |

- OFL 1.1 vale para jogo comercial e pode ser embutida no jogo. A única proibição é vender a fonte sozinha. Guardar o `OFL.txt` das duas ao lado dos arquivos em `assets/fonts/` e pôr o crédito em `production/CREDITOS.md`.
- Cinzel é variável (peso 400 a 900 num arquivo só). Pedir 700 no tema. Se a engine não trocar o peso do arquivo variável, usar uma instância estática Bold.
- **Regra dos números (nova, 30/11/2026): palavra em Cinzel, todo número em Alegreya Sans Bold.** Motivo: o algarismo 1 do Cinzel é desenhado como um I romano ("ONDA 1 / 1" lê "ONDA I / I", "100" lê "I00"); medi no arquivo e nas capturas. A Alegreya Sans, por padrão, traz algarismos de texto antigo (0 pequeno e redondo, 3, 4 e 5 descendo da linha: "100" lê "1oo"), então **é obrigatório ligar os recursos `lnum` (algarismos alinhados) e `tnum` (largura igual)**: os dois existem no arquivo Bold. Na engine: um recurso `FontVariation` em `assets/fonts/alegreya_sans/AlegreyaSans-Bold-numeros.tres` (base = `AlegreyaSans-Bold.ttf`, `opentype_features = {"lnum": 1, "tnum": 1}`). Palavra e número no mesmo rótulo: `RichTextLabel` com `[font=res://assets/fonts/alegreya_sans/AlegreyaSans-Bold-numeros.tres]`; ou dois rótulos na mesma linha de base. Vale também para número dentro de frase em Alegreya Regular (usar a variação Regular com os mesmos recursos). Decimal com **vírgula** ("28,4 s"), nunca ponto.
- O tamanho do número sobe 2 px sobre o da palavra ao lado (algarismo da Alegreya é um pouco mais baixo que a maiúscula do Cinzel: 28 de Cinzel pede 30 de Alegreya, mesma altura de 20 px).
- Cinzel só tem **maiúsculas bonitas**: as minúsculas dela são capitulares pequenas. Por isso ela fica só em palavras curtas ("ANDAR", "ONDA", "BADALADA", "ESQUIVA", "VIDA"). Frase comprida é Alegreya Sans.
- Os dois arquivos cobrem latim e latim estendido: ã, ç, õ, é, ê, á, í, ú entram. **Não testei na engine** (ver "O que não conferi").

## 2. Regras de todos os textos

- **Cor de letra:** só marfim `#F4EAD5` (padrão), ouro `#F2C94C` (andar e título), ciano do tempo `#3FE0E8` (Badalada) e perigo `#E5383B` (só em número grande e em aviso, nunca em texto pequeno). Nunca cinza claro puro, nunca branco puro.
- **O marfim do herói continua o ponto mais claro da tela:** os textos de marfim ficam em `#F4EAD5` ou menos (o texto de dica fica a 75%, ver abaixo). Nada de brilho aditivo nem de `#FFFFFF` em letra.
- **Contorno:** tinta `#0B0C16` (a mesma caneta do jogo), por fora da letra. Título e número grandes: 6 px (como o `_make_label` já faz). Texto de 22 a 28 px: 5 px. Sombra solta (deslocada) não usar: o contorno já resolve e combina com o traço do jogo.
- **Fundo sob texto:** texto sobre piso claro ou sobre cenário com luz (poças de luz, medalhão) pede painel `#0E1430` a 88% atrás, com borda latão `#B8862F` de 2 px. Texto só com contorno vale apenas sobre as áreas escuras da tela (cantos e rodapé).
- **Mínimo legível:** **22 px em Bold, 24 px em Regular**, a 1080p. Abaixo disso a Alegreya Sans Regular afina demais com o contorno de 5 px. Se uma tela for reduzida (janela menor que 1080p), o texto mínimo continua 22 px físicos: a interface escala por inteiro, nunca fica menor.
- **Contraste (letra sobre `#0B0C16`):** marfim 16,3:1; ouro 12,3:1; ciano 12,1:1; latão 6,0:1; perigo 4,6:1 (o único abaixo de 7, por isso só em tamanho grande ou com painel). Marfim a 75% sobre o painel `#0E1430`: 8,6:1.

## 3. Texto por texto

| Texto | Fonte e peso | Tamanho | Cor | Contorno | Onde (1920x1080) |
|---|---|---|---|---|---|
| **Vida** (número, "73 / 100") | **Alegreya Sans Bold** (lnum, tnum) | 30 | marfim `#F4EAD5` | 5 px tinta | à direita da barra de vida (40,70, 440x30): x 496, centro na altura da barra. **Nunca em vermelho:** o vermelho é a barra, a letra é marfim |
| Rótulo "VIDA" | Cinzel Bold | 22 | marfim a 85% | 5 px tinta | acima da barra, x 40, y 40 |
| **Badalada** (rótulo "BADALADA PRONTA") | Cinzel Bold | 24 | ciano do tempo `#3FE0E8` quando carregada; marfim a 85% quando carregando | 5 px tinta | acima da barra do especial (40,146, 300x16): x 40, **y 114** (4 px acima do que eu tinha pedido; aceito) |
| Badalada pronta | Cinzel Bold | 24 | `#C9FBFF` só por 0,4 s ao completar, depois volta ao ciano | 5 px tinta | mesmo lugar |
| **Esquiva**: palavra | Cinzel Bold | 24 | marfim a 85%; pronta em ouro `#F2C94C` | 5 px tinta | ao lado da bolinha de ciano (x 372), **x 392**, y 146 (aceito) |
| **Esquiva**: segundos de recarga ("28,4 s") | Alegreya Sans Bold (lnum, tnum) | 26 | marfim a 85% | 5 px tinta | logo depois da palavra, mesma linha de base; só aparece recarregando; o bloco todo não passa de x 640 |
| **Andar** ("ANDAR 3") | palavra Cinzel Bold 32 + número Alegreya Sans Bold 34 | 32 / 34 | ouro `#F2C94C` | 6 px tinta | canto superior direito, alinhado à direita em x 1880, y 36 |
| **Onda** ("ONDA 2 / 4") | palavra Cinzel Bold 26 + números Alegreya Sans Bold 28 | 26 / 28 | marfim `#F4EAD5` | 5 px tinta | logo abaixo do andar, alinhado à direita em x 1880, y 82 |
| Aviso de golpe, de inimigo ou de perigo (palavra curta) | Cinzel Bold | 40 | perigo `#E5383B` | 6 px tinta + painel escuro atrás se cair sobre piso claro | centro da tela, y 200 |
| Título de painel (mensagem, carta, fim de sala) | Cinzel Bold | 46 | ouro `#F2C94C` | 6 px tinta | topo do painel, centralizado |
| **Painel de mensagem** | (caixa) | 640x250 | painel `#0E1430` a 88%, borda latão 2 px | | **x 640 a 1280, y 30** (era 560 a 1360: invadia o número da vida, que termina em x 616). Texto que não couber quebra em duas linhas |
| Placa do andar (pintada na torre) | Cinzel Bold | 46 | ouro `#F2C94C` | 6 px tinta | `plaque_text_px` em `assets/data/scenery_kits.json`; fica como está |
| Texto corrido do painel (mensagem, descrição de carta) | Alegreya Sans Regular | 26 (nunca menos de 24) | marfim `#F4EAD5` | 5 px tinta, sobre o painel a 88% | dentro do painel, margem de 24 px. Números dentro da frase: variação Regular com lnum e tnum |
| Destaque dentro do texto corrido (nome de carta, número) | Alegreya Sans Bold | 26 | ouro `#F2C94C` | 5 px tinta | no meio da frase |
| **Dica solta** (fora de painel: "Pressione E", aviso curto sobre o piso) | Alegreya Sans Bold | 26 | marfim `#F4EAD5` | 5 px tinta, sem painel | só sobre áreas escuras; sobre piso claro ou latão vai com painel. Escolha do Programador, aceita |
| **Linha de comandos de baixo** | Alegreya Sans Bold | 22 | marfim a 75% | 5 px tinta | x 40, y 1026, sobre a **faixa** `#0E1430` a 70% de 1920x44 (y 1010 a 1054). A faixa fica como está |
| Número de dano que sobe da cabeça do inimigo | Alegreya Sans Bold (lnum, tnum) | 30 (golpe forte: 38) | marfim; crítico em ouro; dano que o herói leva em perigo `#E5383B` | 6 px tinta | sobe 40 px em 0,6 s e some |
| Título de tela (menu, fim de jogo) | Cinzel Bold | 64 | ouro `#F2C94C` | 6 px tinta | centro, y 300 |

## 4. O que o Programador aplicou e o que eu decidi (30/11/2026, msg d4c975b2)

Aceitos como estão: rótulo da Badalada em y 114; Esquiva em x 392 ao lado da bolinha, mostrando os segundos (agora em Alegreya e com vírgula); dica solta em Alegreya Bold 26; faixa de baixo a 70%.
Muda: (1) todo número passa a Alegreya Sans Bold com `lnum` e `tnum`; (2) o painel de mensagem sai de x 560 a 1360 para x 640 a 1280 (o número da vida, que vai até x 616, não pode ficar sobre a borda do painel); (3) segundos com vírgula.

## 5. Como a faixa de baixo é medida

A régua de tela do `arte_qc` (`--tela`) mede o **cenário da sala**, não a tela de comandos. A partir de 30/11/2026 ela ignora os retângulos do HUD (`HUD_RETANGULOS` em `tools/arte_qc.py`, em 1920x1080 e escalados para outros tamanhos): faixa de baixo (0,1008 a 1920,1080), bloco de vida/Badalada/Esquiva (0,30 a 640,175) e andar/onda (1700,30 a 1900,125). Motivo: a faixa escura tirava cerca de 0,4 de luz da pedra e as barras e letras douradas contavam como latão. `--com-hud` mede a tela inteira, como antes. Se o HUD mudar de lugar, esta lista muda junto.
O latão da régua do Salão: **piso de 4% em cada foto e média de 6% no passeio** (o alvo do Salão tem 8,5%). Motivo no relatório ao chefe de 30/11/2026.

## 6. O que não conferi

- Não rodei o jogo: os tamanhos e as posições vêm do código (`combat_hud.gd`) e das capturas, não de um teste na tela.
- Conferi nome, autoria e licença só nos metadados do repositório `google/fonts`. Falta testar na engine o ã, ç, õ e se o peso Bold do Cinzel variável sai certo.
- `lnum` e `tnum` existem no arquivo Alegreya Sans Bold (li a tabela de recursos), mas não vi o resultado na engine. A comparação de algarismos (Cinzel x Alegreya) foi desenhada fora da engine.
- O contraste do texto sobre cada piso real (N1 a N3) não foi medido; só sobre a tinta e o painel.
