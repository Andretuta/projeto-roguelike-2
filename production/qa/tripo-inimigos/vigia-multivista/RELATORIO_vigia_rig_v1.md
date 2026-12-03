# Vigia: malha ajustado2 + esqueleto próprio (peças rígidas), 01/12/2026

Autor: [2] Animador Técnico 3D. Blender 5.2.5 sem janela, 0 créditos, sem commit, sem Tripo auto-rig. Nada do jogo foi trocado (`assets/art/characters` intocado). O `..._ajustado.glb` (v1) continua onde estava.

## Entrega (pasta `production/qa/tripo-inimigos/vigia-multivista/`)
| Arquivo | O que é |
|---|---|
| `vigia_modelo_multivista_v1_ajustado2.glb` (cópia em `assets/art/concept/tripo-inimigos/`) | malha única consertada (cabeça, colar), 144.748 triângulos, textura 2048². Para ver e pintar. |
| `vigia_rig_v1.glb` / `vigia_rig_v1.blend` | boneco em 14 peças rígidas + 15 ossos, peso 100% por peça, tampas nos cortes. Repouso, sem animação. |
| `vigia_rig_v1_com_poses.glb` | o mesmo, com uma ação `Vigia_poses_esforco` (16 poses, 1 por quadro, marcadores com o nome) para o animador ver e copiar. |
| `vigia_rig_v1_ossos_eixos.json` | para cada osso: pai, cabeça, cauda, eixos X/Y/Z locais no repouso. |
| `poses_esforco/folha_esforco_frente_3q.png`, `folha_esforco_lado.png` | folhas de prova (16 poses × 2 vistas, com a folga do pêndulo escrita). `poses_def.json` = giros e medidas; PNG por pose/vista e zooms. |
| `provas/ajustado2_*.png`, `ajustado2_folha_6_lados_2700x630.png` (cópia em `modelos-2026-12-01/vigia_multivista_v1_ajustado2_folha_6_lados_2700x630.png`) | provas da malha nova. |
| `ferramentas/` | `geom.py` → `paint.py` → `monta.py` (malha); `partes.py` → `rig_vigia.py` (peças e esqueleto); `rigmath.py`, `mede_poses.py`, `poses_vigia.py`, `folha_poses.py`, `verifica_rig.py`, `verifica_poses.py`. Versões da v1 em `antigo_v1_ajustado/`. |

## 1. Malha ajustado2 (antes da v1 → agora)
- Cabeça: a caixa do relógio ficou com 0,069 de profundidade para 0,252 de diâmetro = **27%** (a v1 tinha o fundo preto fino atrás do anel). Com anel e rebites a caixa toda mede 0,089 = 35%. O fundo da caixa é latão ligado ao anel (bisel chanfrado, 6 rebites), não mais uma barra solta; o arco de cima que lia como alça não existe mais (a caixa de latão fecha o contorno).
- Colar: placa de ferro (anel de 0,15 de raio, bisel) fecha o vão atrás da cabeça visto de costas (`provas/ajustado2_colar_costas.png`). Fica plana e lisa (sem rebite).
- Mantido da v1: pêndulo em lente (38%), 2 lâminas, corpo 0,386 de profundidade, braços a 28/29°, 0% acima de #B9B2A0. 0 buracos, 0 arestas não-manifold.

## 2. Peças e cortes (cortes planos, nada de serrilhado)
Cortes em z (altura 1,0, pés em -0,5): pescoço 0,262; ombro 0,112; cintura -0,003; quadril -0,075; joelho -0,185; tornozelo -0,405; coxas separadas em y=0.
| Peça | Faces | O que contém |
|---|---|---|
| Tronco | 54.002 | casaco, ombreiras e manga acima do corte do ombro, cinto, placa do colar |
| Bacia | 9.097 | quadril abaixo do cinto |
| Cabeca | 17.881 | disco do relógio + coluna do pescoço |
| Chave | 9.460 | chave de corda inteira (eixo para dentro do casaco) |
| Pendulo | 5.270 | braço direito do boneco abaixo do ombro + mão + haste + lente |
| CuboLaminas | 7.721 | braço esquerdo abaixo do ombro + cubo |
| Lamina_hora / Lamina_minuto | 2.147 / 2.580 | cada lâmina solta, presa no cubo (raiz tampada) |
| Coxa / Canela / Pe (E e D) | 4.966–9.672 | coxa até o joelho; canela com a joelheira; bota (cano e bico) |
Tampas dos cortes: 3.871 faces de ferro liso (triangulação de laço não convexo no Blender). Total do rig: ~157,6 mil triângulos.

## 3. Esqueleto (15 ossos; nomes são os do pedido)
Eixos do mundo: **X = frente, Y = esquerda do boneco (lado das lâminas), Z = cima**. Pêndulo no lado -Y, lâminas no lado +Y. Unidades: altura do boneco = 1,0 (pés em z = -0,5).
| Osso | Pai | Pivô (cabeça do osso) x, y, z | Cauda | Eixos locais no repouso |
|---|---|---|---|---|
| Raiz | — | 0,025, 0, -0,50 | z -0,44 | X=+X, Y=+Z, Z=-Y |
| Bacia | Raiz | 0,025, 0, -0,045 | z -0,003 | idem |
| Tronco | Bacia | 0,025, 0, -0,003 | z 0,19 | idem |
| Cabeca | Tronco | 0,075, 0, 0,262 (pescoço) | z 0,383 | idem |
| Chave | Tronco | -0,028, 0, 0,165 | -0,237 (para trás) | X=+Y, Y=-X, Z=+Z; **giro livre = girar em torno de Y local (eixo X do mundo)** |
| Pendulo | Tronco | 0,020, -0,217, 0,112 (ombro direito) | 0,022, -0,420, -0,311 | X=+X, Y=(0,-0,43,-0,90), Z=(0, 0,90,-0,43) |
| CuboLaminas | Tronco | 0,023, 0,245, 0,112 (ombro esquerdo) | 0,021, 0,340, -0,127 (centro do cubo) | X=+X, Y=(0, 0,37,-0,93), Z=(0, 0,93, 0,37) |
| Lamina_hora | CuboLaminas | 0,021, 0,340, -0,127 | ponta 0,277, -0,294 | X=+X, Y para baixo e 21° para dentro |
| Lamina_minuto | CuboLaminas | 0,021, 0,340, -0,127 | ponta 0,457, -0,324 | X=+X, Y para baixo e 31° para fora |
| Coxa_E / Coxa_D | Bacia | 0,035, ±0,07, -0,063 (quadril) | z -0,225 | X=+X, Y=-Z, Z=+Y |
| Canela_E / Canela_D | Coxa | 0,035, ±0,07, -0,225 (joelho) | z -0,44 | idem |
| Pe_E / Pe_D | Canela | 0,035, ±0,07, -0,44 (tornozelo) | x 0,14 (para frente) | X=-Y, Y=+X, Z=+Z |

Como girar (rotações em torno do pivô do osso, no Blender com rotação em eixos do mundo/Global; as poses prontas na ação mostram cada caso):
- Osso que pende (Pendulo, CuboLaminas, lâminas, coxas, canelas): rotação em torno de **X do mundo** abre/fecha para o lado (`+` leva a ponta para a esquerda do boneco, +Y; no pêndulo, que fica no lado direito, `+` aproxima do corpo); em torno de **Y do mundo** balança para frente/trás (`-` = para frente, `+` = para trás); em torno de Z do mundo = torção.
- Cabeca: Z do mundo `+` = vira para a esquerda do boneco; Tronco/Bacia (ossos que apontam para cima): Y do mundo `+` = inclina para frente, X do mundo `+` = inclina para a direita do boneco.
- Pe: Y do mundo `-` levanta a ponta do pé, `+` a abaixa. Para manter o pé reto no chão, gire o Pe pelo oposto da soma dos giros de Coxa e Canela (as poses 07, 10 e 11 fazem isso). Chave: X do mundo, qualquer ângulo.
- Os ossos de membro ficam no plano YZ, então o eixo X local é o X do mundo; nos braços (inclinados ~26°) o eixo Z local fica a ~26° do Y do mundo.
- **Pesos: 100% por peça, um osso por vértice.** Conferi reimportando o GLB: 0 vértices de 94.323 fora disso. Girar `Pendulo` 60° moveu a malha (verificado), as 16 poses da ação reproduzem a pose (quadros 1, 2, 3, 6 e 14 conferidos pelo corpo ocupado).
- O pivô do pêndulo é o ombro direito (centro do corte do ombro), o da chave é o eixo dela, o do cubo é o ombro esquerdo e as lâminas pivotam no centro do cubo. Cotovelo: não criei (cada braço é uma peça só); se o animador precisar dobrar, divido a manga no punho em um passo.

## 4. Folga do pêndulo × corpo (haste e lente contra todo o resto da malha, menos o próprio braço direito)
Medida exata (distância mínima entre vértices, árvore KD, todos os vértices). Assumi o boneco com 1,80 m para converter: **6 cm = 0,0333 de altura**.
| Pose | Folga | Passa? |
|---|---|---|
| Repouso | 13,2 cm | sim |
| Pêndulo ±90° puro (frente / trás) | **4,0 / 4,8 cm** | **não** (passa no ombreira/casaco) |
| Pêndulo 90° com abertura lateral extra de 14° (frente) / 10° (trás) | 6,3 / 6,2 cm | sim |
| Pêndulo fora 45° / dentro 20° | 9,5 / 11,0 cm | sim |
| Estocada com cubo, passo, agachado, cabeça ±40°, chave 90°, lâminas | 11,6–13,2 cm | sim |
| Esforço (pêndulo atrás 70° + tronco torcido 25°) | 7,8 cm | sim |
Limites a partir do repouso com folga ≥ 6 cm: balanço para frente até 78°, para trás até 82°, para fora até 88°, para dentro até 23°. **Regra para o animador:** para chegar a ±90° é preciso abrir o braço pelo menos 14° (frente) e 10° (trás) além do repouso, ou ficar nos limites acima. Se o chefe preferir, deixo o repouso mais aberto (28° → 40°) e o ±90° puro passa sem regra.

## 5. Poses de esforço (folha) e o que cada uma mostra
00 repouso; 01/01b/02/02b pêndulo ±90° puro e com abertura; 03 pêndulo fora 45°; 04 dentro 20°; 05 lâminas abertas (-22°/+20°); 06 lâminas fechadas; 07 estocada com cubo para frente 75° e lâminas fechadas (tronco 18°, passada longa); 08/09 cabeça +40°/-40°; 10 agachado (quadril 55°, joelho 95°); 11 passo; 12 chave 90°; 13 esforço (pêndulo atrás 70° com tronco torcido 25° e cabeça contra-girada). Cada pose é aterrada (pé mais baixo em z = -0,5).

## 6. O que ficou imperfeito (para o chefe e o animador)
1. **Pêndulo ±90° puro não passa nos 6 cm** (4,0 e 4,8 cm); passa com a abertura extra da seção 4.
2. **Joelho e ombro girados mostram a tampa do corte** (disco de ferro liso) entre as peças; no agachado de 95° ela fica feia de perto (não achei o ângulo em que começa a aparecer) (`poses_esforco/zoom_10_agachado__joelhos.png`). A 136 px talvez não apareça; **não conferi nessa escala**.
3. Nos giros grandes a ombreira (Tronco) atravessa a manga do braço; é um encaixe rígido, não medi quanta penetração.
4. A chave girando 90° pode atravessar as ombreiras e o colar; não medi.
5. A folga é por vértice, não por superfície, e o 1,80 m é suposição (a escala do jogo é outra: a regra vale em altura 1,0, 6 cm = 0,033).
6. Lâminas a 1,6 cm da perna esquerda no repouso (0,009 de altura); não medi nas outras poses.
7. O colar fechado é plano e liso (sem textura de rebite); a coluna do pescoço fica escondida atrás do disco.
8. A textura ainda é a da v1 (latão amarelo; a rodada oliva fica para depois do esqueleto, como combinado). Nada renderizado com contorno/EEVEE nem `arte_qc`; nenhuma leitura a 136 px; não testei no Godot.
9. Esticamento de triângulos da v1 continua (1.066 faces > 2,2× no pescoço e na lâmina de fora).
