# Herói 3D do Tripo, rodada 1: corrida em tiras, traço de nanquim, espada e opinião

[2] Artista Técnico, 01/12/2026. Pedido do chefe: mensagem 5adcd9bf. A prova parcial anterior está em `../prova1/`.

**Resumo:**
- **Corrida pronta:** a corrida está nas direções `se` e `ne`, no formato do jogo, com o mapa de relevo `_n_`. As duas tiras passam no `arte_qc`.
- **Fotos no jogo:** há fotos na Casa dos Pesos, nos dois drivers, do herói atual e do 3D correndo juntos no mesmo quadro, acesos pela lanterna.
- **Nada do jogo mudou:** as tiras novas entram só na memória, pelo roteiro de teste.
- **Opinião:** com este modelo (7 cabeças), o herói desenhado ainda é melhor. Não recomendo pôr este modelo no jogo. O caminho em si funciona; o que falta é um modelo com proporção de jogo e as animações. Veja a seção 5.

## 1. Arquivos

| Arquivo | O que é |
|---|---|
| `tiras/char_heroi_corrida_se_256.png` e `_ne_` | Corrida com 8 quadros de 256 px (2048×256, RGBA), pivô (128, 224), para tocar a 12 quadros por segundo. Têm o mesmo nome e o mesmo formato das atuais |
| `tiras/char_heroi_corrida_se_n_256.png` e `_ne_n_` | Mapa de relevo (RGB). É a normal de verdade da malha, na câmera do jogo, e segue a mesma convenção dos mapas atuais (verde para cima) |
| `folha_corrida_atual_vs_3d.png` | Folha com a corrida atual, a 3D e o relevo, nas duas direções |
| `lado_a_lado_casa_pesos_1_opengl3.png` e `_opengl3_angle.png` | Recortes ampliados 2× das fotos no jogo: herói atual à esquerda e 3D à direita. Duas posições: o meio da sala e na frente da lanterna |
| `fotos-<driver>-<centro\|luz>/` | Fotos inteiras de 1280×720 e `lado.json` com as posições |
| `testes/` | Os caminhos que testei (seção 2) |
| `ferramentas/` | Scripts do caminho escolhido: `toon_blender2.py` (no Blender), `pos_toon2.py`, `mapa_n.py`, `monta_tira*.py` |
| `antigo/` | A primeira versão da espada, com a lâmina longa, que reprovou no QC, e fotos de uma posição atrás do pilar. Foram movidas para cá, nada apagado |
| `tools/blender/boneco_3d_para_tiras.py` | A ferramenta ganhou `--clipe` (GLB só de animação) e `--osso-raiz Hip` (tira a deriva da corrida), mais as opções de acabamento testadas |
| `tests/playtest/heroi3d_lado_a_lado.gd/.tscn` | O roteiro das fotos no jogo. Lê as tiras de fora e põe um segundo boneco, com a mesma configuração e a mesma luz do herói |

**Como abriu:**
- O Blender 5.2.5, sem janela, abriu os GLB direto, com meshopt e quantização. Não precisei do gltf-transform.
- O esqueleto e o clipe da corrida têm os mesmos 78 ossos, com a mesma pose de descanso.
- O clipe se chama "run" e tem 30 quadros a 24 fps (1,25 s). Tirei dele 8 quadros, que no jogo tocam a 12 por segundo: o ciclo dura 0,67 s, como o da corrida atual.

**Três acertos:**
1. O modelo olha para +X, e eu giro −90°.
2. A corrida do Tripo anda para a frente, cerca de 3 alturas do boneco por ciclo. Tiro essa deriva e mantenho o balanço do quadril em cima do pivô.
3. A escala vem da pose de descanso: 144 px de figura, a mesma altura do herói atual parado.

## 2. Traço de nanquim: o que tentei e o que funcionou

Fiz o caminho mais simples primeiro, como foi pedido. Folhas em `testes/`.

| Caminho | Resultado |
|---|---|
| A. Minha ferramenta (luz em Python sobre a textura) | O marfim queima para creme, a calça fica azul forte e a textura do Tripo vira chuvisco. O QC reprova: nitidez 3500 a 5300, faixa de 1300 a 2900. Com paleta chapada, reprova pelo outro lado: pouca borda dura (23 a 30%, mínimo 38%) |
| B. Toon por material no Blender + casco invertido (Solidify com as normais viradas) | É o mais bonito no Blender. Mas, a 1×, o casco não segura a largura: sai com 1 px num lugar e 3 ou 4 em outro, e enche o cabelo e o rosto de linhas (nitidez 5000). O QC reprova |
| C. Toon + Freestyle | Linhas demais no rosto e no cabelo, e escuras: o rosto some. Descartei |
| **D. Toon por material no Blender, sem casco, + acabamento curto em Python (escolhido)** | Veja abaixo |

**Como é o D:**
- **No Blender:** Diffuse → Shader to RGB → ColorRamp constante com 3 valores (sombra azulada, base e claro quente `#FFE2A8`, a mesma luz da ferramenta), vezes a textura. Render direto a 1×, sem suavizar.
- **Em Python:**
  - contorno de 2 px `#0B0C16` exato, com a mesma regra da ferramenta;
  - piso de luz L* ≥ 20 (a calça escura não vira tinta);
  - degraus de L* de 4 em 4, que acabam com o degradê.
- **Resultado:** três valores por superfície com borda dura, sem degradê e sem brilho.

**QC (`python -I tools/arte_qc.py`):**

| Tira | Contorno | Borda dura | Nitidez | Margem | Veredito |
|---|---|---|---|---|---|
| 3D `se` | 2 px | 51,8% | 2373 | 25 px | passa |
| 3D `ne` | 2 px | 40,5% | 1409 | 14 px | passa |
| atual `se` (referência) | 2 px | 58,2% | 1856 | 27 px | passa |
| atual `ne` (referência) | 2 px | 50,1% | 1623 | 27 px | passa |

O `ne` passa perto do limite. A borda dura fica em 40,5% (o mínimo é 38%), porque as costas do casaco são uma área grande e lisa.

## 3. Espada (primeira versão)

O modelo não tem espada. Fiz uma no Blender, com formas simples, a partir do desenho do herói atual (`toon_blender2.py`, `espada=1`):
- cabo de couro;
- guarda de engrenagem dourada;
- lâmina de ponteiro de relógio, azul-aço escura, com o anel do contrapeso dourado;
- ponta em losango ciano. A ponta é só cor, sem luz, porque o ciano é a cor do tempo.

Ela fica presa ao osso `R_Hand`, com o cabo no eixo Z do osso, e acompanha qualquer animação.

**Ajustes:**
- A lâmina de 0,46 (do tamanho do herói desenhado) passava da borda do quadro no `ne` e engrossava o contorno. Ficou com 0,34 (cerca de 30% da altura do corpo).
- A versão longa está em `antigo/`.

**Problema:** na corrida do Tripo a mão está aberta e solta, então a espada balança muito. Ela fica atrás do corpo como um risco preto comprido.

**Conserto (cerca de 2 h, só Blender):** uma pose de punho fechado, nos ossos dos dedos, por cima de toda animação, e o braço da espada um pouco mais preso. Outro caminho: a espada vai nas costas durante a corrida.

## 4. No jogo (Casa dos Pesos, `casa_pesos_1`)

O roteiro `heroi3d_lado_a_lado`:
- roda escondido (as duas saídas: `janelas_na_tela=0 pegou_foco=nao`);
- deixa os inimigos da sala parados;
- põe o herói e o 3D lado a lado, a 1 U, correndo no mesmo relógio, nas duas direções.

**O que se vê:**
- **Luz:** a luz da sala e o relevo do Blender funcionam. Na frente da lanterna, os dois clareiam do mesmo jeito, e o lado da luz bate com a lanterna.
- **Leitura:** o 3D é mais escuro (L* médio de 35 a 39 nas tiras, contra 47 a 51 do atual) e puxa para lilás no ambiente frio. Com 7 cabeças, a cabeça tem uns 20 px e o rosto não se lê.
- **Pose:** a corrida do Tripo é um sprint inclinado. A figura correndo fica cerca de 25% mais baixa que a desenhada.
- **Contraste:** o herói desenhado chama mais o olho. Ele tem os olhos, as dobras e as linhas de dentro. O 3D tem só o contorno de fora e as faixas de luz.

## 5. Opinião honesta

**O que o jogo ganha com o 3D:**
- **Direções:** as 8 direções saem do mesmo modelo, sem desenhar. Hoje o jogo usa `se` e `ne`.
- **Fluidez:** quantos quadros quiser, porque o custo é só o de render.
- **Relevo:** o mapa vem da forma de verdade, e a luz das lanternas cai certo.
- **Movimentos novos:** custam animação, não desenho.
- **Os outros bonecos:** usam o mesmo caminho. A ferramenta já faz tudo sozinha em menos de 1 minuto por direção.

**O que perde:**
- **Personagem:** o rosto e a expressão do herói desenhado não aparecem com 7 cabeças. Isso o modelo novo de 4 a 4,5 cabeças resolve.
- **Traço:** o 3D não tem as linhas de dentro do desenho (olhos, dobras, costuras), e o caminho de linhas por geometria (casco ou Freestyle) suja a figura a 1×.
- **Estilo:** o traço passa no QC, mas raspando no `ne`.
- **Mistura:** até os inimigos irem para 3D, o herói 3D fica diferente dos inimigos desenhados.
- **Animações do Tripo:** chegam "de catálogo", sem o tempo do jogo, como o sprint inclinado e a mão aberta.

**Tempo de cada movimento que falta** (meu trabalho no Blender, com a ferramenta pronta: render, acabamento e QC levam cerca de 30 min por movimento):

| Movimento | Com clipe pronto do Tripo (10 créditos cada; só o chefe pede) | Animado por mim no esqueleto do Tripo |
|---|---|---|
| idle | 0,5 h (`idle`) | 2 a 3 h |
| ataque1 | 1 a 2 h, para ajustar o `slash` aos tempos (preparo, ativo, recuperação) | 4 a 6 h |
| ataque2 | não há segundo golpe no catálogo; seria o `slash` espelhado ou acelerado (2 h) | 4 a 6 h |
| ataque3 (e especial, que usa o mesmo) | idem (2 h) | 5 a 7 h |
| esquiva | o `jump` não serve para rolar; animo eu | 3 a 4 h |
| morte (o jogo usa) | o `hurt` serve só para dano | 3 h |
| mão fechada na espada | — | 2 h, uma vez |

**Total:**
- **Com 3 clipes do Tripo (`idle`, `slash`, `hurt`, 30 créditos):** cerca de 2 dias.
- **Só eu animando:** cerca de 3,5 a 4 dias.
- **Mais em qualquer caso:** cerca de meio dia para encaixar no jogo (dados de `actor_sprites.json`, conferência de tempos) e o QC de cada tira.

**Detalhe importante:** os modelos do Tripo vêm todos com o mesmo esqueleto de 78 ossos. As animações que eu fizer agora devem passar para o modelo novo de 4 a 4,5 cabeças sem refazer. Não conferi: falta ver se a pose de descanso do modelo novo bate com esta.

**Dá para estar no jogo até 08/12?**
- **Este modelo (7 cabeças): não recomendo.** Mesmo com todas as animações, ele fica pior que o herói desenhado na tela do jogo.
- **Com o modelo novo:** dá só se ele chegar até 04/12, com rig e um conjunto enxuto: idle, corrida, 1 golpe variado 3 vezes, esquiva, e morte simples.
  - Isso é cerca de 3 dias meus.
  - Concorre com a Hora Parada (06/12), que vem antes.
  - Risco alto; fica no limite.
- **Se o modelo novo chegar depois de 04/12:** o herói desenhado fica no jam e o 3D vai para depois.

## 6. O que não conferi

- **No jogo de verdade:** as tiras não estão em `assets/` e o herói não as usa. Só o roteiro de teste as põe na memória. Não testei os golpes, a esquiva nem a parada de impacto com o 3D.
- **Animação no jogo:** as fotos são quadros soltos. Não vi o 3D correndo em movimento (sem vídeo).
- **Olhos de pessoas:** o Diretor de Arte ainda não viu, e o QC passou raspando no `ne`.
- **Navegador:** o WebGL 2 de verdade; só os dois drivers do Windows.
- **Cabeça:** a faixa de sombra da cabeça do shader (`head_px` 98 a 110) é a do herói desenhado. No 3D a cabeça fica em outra altura, e eu não ajustei.
- **O gltf-transform** não foi preciso. Não o instalei.
- **Gastos:** nada foi gerado nem gasto no Tripo ou no Higgsfield, e nada foi apagado.
