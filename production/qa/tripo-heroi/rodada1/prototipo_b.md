# Protótipo B (3D ao vivo dentro do jogo 2D), para registro

[2] Artista Técnico, 01/12/2026. Pedido do chefe: f95c939f, item 2. Condições do [2] Diretor Técnico: `production/decisao-bonecos-3d.md`.

**Veredito seco:** B **não volta**. Das três condições, passou em duas:
- 1 boneco e 20 bonecos atrás e na frente do mesmo pilar, no mesmo quadro: **passou**;
- acesos pela lanterna da sala: **passou**, mas fraco;
- custo de 20 bonecos até 2 ms por quadro: **reprovou no ANGLE** (+4,2 ms) e ficou no limite no opengl3 (+2,1 ms).

Além disso, o boneco ao vivo fica pior que a tira do Blender: contorno fino e falhado, manchas da textura e tom mais azul que o herói atual. O caminho A (tiras) continua o certo para a jam.

## Como foi feito

- **Modelo:** o herói do Tripo (7 cabeças), reduzido por mim no Blender. Tem 9.999 triângulos, textura 1024 e a corrida com a deriva do quadril tirada. Arquivo de 0,79 MB: `tests/playtest/prototipo_b/heroi_10k.glb`, feito com `ferramentas/reduz_glb.py`.
- **Atlas ao vivo:** UMA SubViewport de 1280×1024, com 5 × 4 células de 256 px e mundo 3D próprio.
  - A câmera é ortográfica, na vista do jogo: 30° de elevação, 0,01 unidade por px.
  - Cada boneco ocupa uma célula, com o pé no mesmo pivô das tiras (128, 224).
  - O centro médio do quadril na corrida vai para cima do pé, como faz a ferramenta das tiras.
- **No jogo:** cada boneco é um Sprite2D que mostra a sua célula, posto no `_actors` (y_sort) como os outros atores. Assim a ordem atrás/na frente dos pilares fica 2D, sem nada novo.
- **Luz** (`toon_b.gdshader`):
  - toon de 3 valores, de borda dura: claro quente, base e sombra azulada;
  - o mesmo ambiente da sala que o herói recebe;
  - as lanternas da sala, até 4 por boneco, na mesma conta do `actor_sprite.gdshader` (a posição relativa ao pé, em px).
- **Contorno** (`contorno_b.gdshader`): casco invertido, #0B0C16, com 1,2 px.
- **Medida:** `tests/playtest/prototipo_b/prototipo_b.gd`, jogo escondido, Casa dos Pesos, vsync desligado.
  - Liga 0, 1 e 20 bonecos, alternando 5 vezes por rodada, com 150 quadros cada.
  - Foram 4 rodadas por driver: são 20 pares "com e sem" por driver.
  - A máquina tinha ruído (outros trabalhos rodando). Por isso conto a diferença de cada par, não a média solta.

## Custo (mediana dos 20 pares, 1280×720)

| Driver | Quadro sem 3D | +1 boneco | +20 bonecos | Faixa dos pares (+20) | CPU do desenho (+20) | GPU (+20) | Chamadas de desenho |
|---|---|---|---|---|---|---|---|
| opengl3 | 5,0 ms | +0,4 ms | **+2,1 ms** | −0,7 a +4,6 ms | +0,5 ms | +0,2 ms | 129–133 → +3 → +44 |
| opengl3_angle | 7,2 ms | +0,85 ms | **+4,2 ms** | +2,2 a +4,9 ms | **+2,55 ms** | não mede | 129–133 → +3 → +44 |

- **Onde dói:** no ANGLE, o custo está na CPU do desenho (+2,55 ms para 20). Os 20 pares passaram de 2 ms, todos. O navegador no Windows também desenha por ANGLE: é o caso que mais importa para a jam.
- **Travada ao nascer:**
  - criar o 1º boneco custa 36 a 52 ms;
  - o 1º quadro depois dele leva 83 a 144 ms (shader novo e esqueleto). Sem aquecer antes, é um soluço visível a cada tipo novo de inimigo;
  - os outros 19 bonecos juntos custam mais 40 a 51 ms.
- **O que B ganha (para o registro):**
  - memória: o atlas ao vivo inteiro gasta cerca de 5 MB de vídeo, contra 96 a 315 MB das tiras na tabela do `fluido_memoria.md`;
  - download: cerca de 0,8 MB por modelo com uma animação;
  - movimento: liso em qualquer fps, sem quadros desenhados.
  - Se um dia o ANGLE ficar barato (por exemplo, com menos ossos: o modelo do Tripo tem 78; não testei), B volta a ser assunto. Isso fica para depois da jam.

## As três condições do Diretor Técnico

| Condição | Resultado | Evidência |
|---|---|---|
| 20 bonecos ≤ 2 ms a mais por quadro, em gl_compatibility | **Não**: +4,2 ms no ANGLE; +2,1 ms no opengl3, no limite | `prototipo-b-v4-<driver>/b.json`, rodadas antigas em `antigo/prototipo-b-tentativas/` |
| Um atrás e um na frente do mesmo pilar, no mesmo quadro (atlas ao vivo, y_sort 2D) | **Sim**: o de trás aparece só pelo lado do fuste; o da frente cobre a base | 2º recorte de `prototipo_b_recortes_v4_<driver>.png` |
| Aceso pelas lanternas da sala | **Sim, fraco**: a lanterna clareia o ombro e as costas da camisa, em faixa dura. Comparação com e sem a luz dela | 3º e 4º recortes da mesma folha |

## Lado a lado com o herói atual (1º recorte)

- O 3D ao vivo sai **mais escuro e mais azul** que o herói desenhado:
  - recebe o ambiente da sala (0,9 de força);
  - mas não recebe a luz-chave quente nem o realce de borda que o `actor_sprite.gdshader` dá ao herói.
- **Contorno:** o casco de 1,2 px some em partes (braços, nas pontas). A tira do Blender tem o contorno exato de 2 px, feito no pós.
- **Textura:** a do Tripo, vista em "vizinho mais próximo" a 1x, vira manchas. A tira passa pela redução de tons (L* em passos de 4) e lê limpa.
- **Proporção:** a de 7 cabeças continua sendo o maior problema, igual nas tiras.

## Arquivos

- **Folhas de recortes (zoom 3x):** `prototipo_b_recortes_v4_opengl3.png`, `prototipo_b_recortes_v4_opengl3_angle.png`.
- **Fotos inteiras:** `prototipo-b-v4-<driver>/`:
  - `b-00` a `b-03`;
  - `c-lanterna`, `c-lanterna-sem-luz-no-3d`;
  - `atlas.png`, a SubViewport;
  - `b.json`, todos os números.
- **Código:** `tests/playtest/prototipo_b/` (fora do pacote: o export exclui `tests/*`).
- **Folha:** `ferramentas/folha_prototipo_b.py`.

## O que não conferi

- **Navegador:** o WebGL 2 de verdade. O ANGLE do Windows é o mais perto que medi.
- **GPU no ANGLE:** a Godot não dá o tempo de GPU nesse driver.
- **Outros bonecos:** com inimigos de verdade, os outros 3 modelos e o Vigia, que é maior, o custo de cada modelo novo e o soluço ao nascer se somam.
- **Ajuste fino da luz** para o 3D casar com o herói desenhado. Não fiz, porque B não volta para a jam.
