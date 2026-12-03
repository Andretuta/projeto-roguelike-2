# Vigia pelos desenhos (Tripo multivista v1): conserto de malha e textura, 01/12/2026

Autor: [2] Animador Técnico 3D. Blender 5.2.5 sem janela, 0 créditos, sem commit.
Base (intocada): `assets/art/concept/tripo-inimigos/vigia_modelo_tripo_multivista_v1_meshopt.glb`.

## Entrega
- GLB consertado: `assets/art/concept/tripo-inimigos/vigia_modelo_multivista_v1_ajustado.glb` (8,1 MB, 1 malha, 144.268 triângulos, textura 2048×2048 embutida; o bruto tinha 146.748).
- Folha de 6 lados: `production/qa/tripo-inimigos/modelos-2026-12-01/vigia_multivista_v1_ajustado_folha_6_lados_2700x630.png`.
- Antes × depois: `provas/comparacao_antes_depois_2700x1300.png`; zooms em `provas/zoom_*.png`.
- Medidas: `medidas_geom_final.json` e `medidas_cor.json`. Textura nova: `tex_new.png`.
- Reprodução (um comando por etapa, rascunho no `E:\TIMERUSH-rascunhos-anim3d\vigia_mv\`): `ferramentas/dump.py` (Blender: malha bruta para .npz) → `geom.py` (deforma por vértice, numpy) → `paint.py` (recolore a textura por posição 3D) → `monta.py` (Blender: monta e exporta o GLB) → `mide.py`. `roda.sh` junta fotos e folha.

## Antes × depois (medido, altura = 1,0, pés em z = -0,5, frente = +X)
| Pedido | Antes | Depois |
|---|---|---|
| a) cabeça: profundidade | 0,235 (tambor) | 0,085 = 36% da original (disco) |
| a) cabeça: tamanho | 0,222 (22% da altura) | 0,252 (25%), crescimento 1,15× |
| a) fundo do disco | preto liso (L 16) | ferro #4A4F5C/#3A3E4A, luz #6B7285 só na borda de cima, 6 rebites de latão; mínimo #2B2E38, sem preto puro |
| b) peso do pêndulo: espessura / diâmetro | 0,086 / 0,12 = 72% | 0,048 / 0,126 = 38%, em lente (borda mais fina que o centro) |
| b) peso: cor | latão pálido | latão #8A6A2A, filete #A8803A só no lado de fora e de cima |
| c) lâminas | 3 (duas de fora espelhadas, 0,021 cada) | exatamente 2, em V, espessura ~0,012 (cerca de 55%) |
| c) lâminas: cor | marrom com borda de latão | ferro #4A4F5C, luz #6B7285, entalhe #33373F |
| d) corpo: profundidade total (com chave) | 0,304 | 0,386 (alvo 0,38–0,40). Laterais do tronco 0,253 → 0,331 |
| e) braços: ângulo com o tronco | 14° (pêndulo 12°) | 28° e 29° (alvo 25–30°) |
| e) pêndulo × corpo | sem contato | folga mínima 0,096 |
| f) cor | latão acima de L 59, mostrador L 63 | latão ≤ #B8862F, mostrador #AEA793, 0% acima de #B9B2A0 (L máx 72,3) |
Largura total da figura: 0,753 → 0,933 por causa dos braços abertos (pêndulo a 29°).

## Como foi feito (sem refazer a malha do Tripo)
- Só se mexe em posição de vértice e em pixels da textura; as UVs não mudam.
- As três lâminas eram: uma interna (x 0,02) e duas externas espelhadas (x -0,04 e 0,08). Apaguei a de trás, tampei o corte com um leque de triângulos e movi a da frente para o centro, com a espessura a 50%.
- Braços: rotação rígida em torno do ombro com ângulo suave na junta (z 0,085–0,125), por componente conexa da malha (braço, peso e lâminas viajam juntos).
- Torso: escala em X com peso por altura e por |y| (os braços abaixo do ombro ficam fora; a chave de corda anda junto com o dorso).
- Textura: classificação por cor + posição 3D por pixel (rasterização das UVs), então o filete, os rebites e o ferro aparecem no lugar certo sem pintar à mão.

## O que ficou imperfeito
1. Esticamento de triângulos: 1.079 faces (0,7%) ficaram com área acima de 2,2× o original (no pescoço sob o disco e na curva da lâmina de fora). Sem buraco: 0 arestas de borda, 0 não-manifold. Maior aresta nova 0,117 (de 1,0 de altura).
2. A lâmina de fora tem uma curva suave perto do cubo (a lâmina foi deslocada de x 0,08 para 0,02), visível no três-quartos; no de frente e de costas não aparece.
3. Os dois suportes do eixo do cubo ficaram sem lâmina; no corte da lâmina de trás sobrou uma aba pequena no suporte (visível só de perto).
4. O colar de ombros continua oco por dentro, atrás do disco (como no desenho de frente); no três-quartos de costas aparece um vão escuro em volta da coluna do pescoço. Posso tampar com uma tampa de ferro se o Diretor de Arte pedir.
5. O latão lê mais amarelo que o desenho (o desenho é oliva): segui a paleta #8A6A2A/#B8862F do pedido. Se o Diretor de Arte quiser mais oliva, é uma linha em `paint.py`.
6. Ponta das lâminas: já eram em losango no bruto; não refiz a ponta.
7. O mostrador ficou com as 12 marcas e os dois ponteiros do bruto (sem algarismo). A hora do desenho (10h08) é legível; não mexi.
8. Nada conferido: render com contorno/EEVEE, `arte_qc`, leitura a 136 px no jogo, esqueleto.

## Esqueleto (Entrega 2): recomendo o meu, no Blender
- O auto-rig do Tripo (20 créditos) espera humanoide. Aqui um braço é pêndulo, o outro é cubo com lâminas, a cabeça é um relógio e a chave gira nas costas: ele ia gerar 70+ ossos, pesos moles nas armaduras e nada para o pêndulo ou a chave.
- Esqueleto próprio de ~16 ossos, peças rígidas (cada peça a um osso, sem mistura): pelve, tronco, pescoço, cabeça, chave de corda, ombro/pêndulo (2 ossos, para o balanço), ombro/braço/cubo, 2 ponteiros, coxa, canela e pé (×2). 0 crédito, e pêndulo, chave e lâminas ficam animáveis em separado.
