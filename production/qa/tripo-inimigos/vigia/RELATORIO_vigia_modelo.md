# Relatório — Vigia 3D: Reparo da malha base (itens a–e)

Data: 01/12/2026 · Responsável: [2] Animador Técnico 3D  
Modelo bruto preservado: `assets/art/concept/tripo-inimigos/vigia_modelo_tripo_texto_v2_meshopt.glb`  
Modelo entregue (Entrega 1): `assets/art/concept/tripo-inimigos/vigia_modelo_texto_v2_ajustado.glb` (6,0 MB; 1 malha, 98.411 triângulos, 49.512 vértices, textura 2048×2048 embutida, 0 ossos)

## Arquivos de entrega e provas
- **GLB ajustado:** `assets/art/concept/tripo-inimigos/vigia_modelo_texto_v2_ajustado.glb`
- **Folha de 6 lados (2700×630):**
  - `production/qa/tripo-inimigos/modelos-2026-12-01/vigia_texto_v2_ajustado_folha_6_lados_2700x630.png`
  - cópia em `production/qa/tripo-inimigos/vigia/provas/vigia_texto_v2_ajustado_folha_6_lados_2700x630.png`
- **Comparativo antes × depois (2700×1316):** `production/qa/tripo-inimigos/vigia/provas/comparacao_antes_depois_2700x1316.png`
- **Medidas JSON:** `production/qa/tripo-inimigos/vigia/medidas_vigia_ajustado.json`
- **Roteiros reproduzíveis (Blender 5.2.5 sem janela):**
  - `production/qa/tripo-inimigos/vigia/ferramentas/gera_patches.py`
  - `production/qa/tripo-inimigos/vigia/ferramentas/ajusta_vigia.py`
  - `production/qa/tripo-inimigos/vigia/ferramentas/fotos_modelo.py`
- **Rascunhos intermediários (no disco E:, nada pesado no C:):** `E:\TIMERUSH-rascunhos-anim3d\vigia\`

## Consertos aplicados (ordem do Diretor de Arte)
- **(a) Braço direito = Pêndulo (lado esquerdo de quem olha de frente):** removido o braço antigo, o escudo de aro de latão e a lâmina (corte cirúrgico abaixo da ombreira preservando 100% da perna e do pé). Instalados soquete/junta de latão sob a ombreira, haste longa e fina de ferro (`0,450` da altura total) com dois colares de latão caindo a **20,0°** para fora, e peso em forma de lente biconvexa (`0,186` de diâmetro) com aro chanfrado de latão escuro `#8A6A2A` / `#6B4A1E` e miolo de ferro `#4A4F5C`. Folga medida até a perna direita: `0,096` (não toca o corpo nem a perna); base da lente a `0,043` acima do chão.
- **(b) Braço esquerdo = Cubo + 2 ponteiros-lâmina em V:** removido o punho torto e as faquinhas antigas abaixo do cotovelo. Instalados junta de latão, cubo mecânico chanfrado em ferro `#4A4F5C` com friso de latão, e **exatamente dois** ponteiros-lâmina com raízes separadas e guardas de latão abrindo em **V de 41,7°** para baixo e para fora (sem cruzar o corpo):
  - **Minuto (externo):** longo e fino (`0,360` da altura total), ferro `#4A4F5C` / `#6B7285` com espinha central.
  - **Hora (interno):** curto e grosso (`0,206` da altura total; razão hora/minuto = `0,574`), formato largo de ponteiro de hora em ferro `#4A4F5C` / `#6B7285`.
- **(c) Cabeça (caixa de relógio grande com vidro):** removida 100% da cabeça original acima do pescoço (eliminando o arco-halo, os resquícios laterais e o mostrador antigo que marcava 12:10) e construída caixa fechada de relógio (estanque, sem buracos em nenhum ângulo) com tambores laterais, tampa traseira com aro e 4 rebites, aro frontal chanfrado de latão `#8A6A2A` com 8 rebites e mostrador levemente convexo com reflexo discreto de vidro (`#AEA793`, **apenas as 12 marcas** de tinta escura, sem algarismos nem hora legível). Diâmetro da cabeça: **27,9% da altura total** (`0,2792`, bem dentro de 1/4 a 1/3).
- **(d) Costas (chave de corda gigante):** removida a ilha solta da haste que subia pelas costas (`2.174` vértices). Instalada chave de corda gigante em borboleta vazada de latão `#8A6A2A` / `#6B4A1E` no meio das costas: largura **`0,3405`** (**1,22× maior que a cabeça**), altura `0,2136`, totalmente escondida atrás do torso na vista frontal e bem legível de costas, perfil e 3/4.
- **(e) Paleta de cor:** a textura 2048×2048 original (77,7% azul-marinho saturado `S_med = 0,50`) foi recolorida para ferro `#4A4F5C` / `#6B7285` (`S_med = 0,19`, `medRGB = [60, 64, 75]`) e latão `#8A6A2A` / `#6B4A1E` (`medRGB = [118, 95, 43]`), combinada à tira de patches (`2048×256`) mantendo textura final `2048×2048`. Auditoria da textura final:
  - `maxRGB = [181, 174, 156]`, `maxL = 71,19` (< `72,7` de `#B9B2A0`);
  - Pixels acima de `#B9B2A0`: **0,0000%**;
  - Vermelho: **0,00%** · Ciano: **0,00%** · Ouro brilhante: **0,00%**.

## O que ficou imperfeito (para o olho do Diretor de Arte)
1. **Peito frontal:** mantive o pequeno adorno/argola original do Tripo no centro do peito (recolorido em latão escuro `#8A6A2A`, não estava na lista a–e). O texto de origem cita "peito liso, sem chave de corda à vista": a chave gigante nas costas não aparece de frente, mas se o Diretor de Arte achar que esse relevo no peito lembra chave ou polui o torso, posso aplainá-lo em 1 rodada curta.
2. **Textura das peças novas vs corpo:** as peças construídas por geometria (caixa da cabeça, chave nas costas, cubo, lâminas e haste do pêndulo) usam tons sólidos/chanfrados da paleta (`#4A4F5C`, `#6B7285`, `#8A6A2A`, `#6B4A1E`) sem a mancha pintada de pincel que o torso/ombreiras do Tripo têm. Na escala de jogo (300 px) e depois do shader toon/contorno do Blender isso tende a homogeneizar bem, mas de perto em `Flat/Texture` há leve diferença de acabamento entre o torso do Tripo e a caixa da cabeça/chave.
3. **Lâmina do minuto em 3/4 frente (`5_tres_quartos_A`):** nesse ângulo específico a face larga do ponteiro de minuto fica quase de perfil, lendo bem fina (como agulha). De frente, costas e 3/4 costas lê com largura e espinha claras.
4. **Rosto sem olhos-ponteiros:** segui o critério literal do pedido ("só 12 marcas, sem algarismo nem hora legível"), deixando apenas o pino central discreto e as 12 marcas. Se o Diretor de Arte quiser dois tracinhos curtos apagados representando olhos sem formar hora, basta atualizar o patch em `gera_patches.py`.

## O que não conferi
- Render no estilo final do jogo (EEVEE toon + contorno 2 px `#0B0C16` + `tools/arte_qc.py`), pois esta entrega é do modelo base para visto de forma e cor em 6 lados (Workbench `FLAT`/`TEXTURE`, igual às demais folhas de `modelos-2026-12-01/`).
- Deformação sob esqueleto / poses de combate (Entrega 2, após o visto).
- Leitura em tamanho real (300 px) sobre o chão da Casa dos Pesos dentro da Godot.

## Recomendação para a Entrega 2 (Esqueleto)
**Recomendo esqueleto próprio simples feito por mim no Blender (0 créditos), em vez do esqueleto automático do Tripo (20 créditos).**
- **Por quê:** o Vigia é um autômato de caixas metálicas rígidas e fortemente assimétrico: o braço direito é um **pêndulo rígido de 1 eixo no ombro** (sem cotovelo nem mão), o braço esquerdo termina em **cubo rígido + 2 lâminas-ponteiro**, e há uma **chave de corda gigante nas costas** que precisa girar livremente no eixo `-X`.
- O auto-rig do Tripo (20 créditos) sempre tenta ajustar um esqueleto humanoide de 78 ossos (incluindo dedos), costuma deformar caixas metálicas como borracha, prende a chave das costas na coluna/ombros e exige retrabalho pesado de pintura de pesos depois.
- No Blender, como as peças novas já estão em coordenadas exatas no roteiro, monto um rig mecânico limpo de **~15–17 ossos** (`Root`, `Pelvis`, `Torso`, `Head`, `BackKey`, `Shoulder_R`, `Pendulum`, `Shoulder_L`, `UpperArm_L`, `BladeCube_L`, `Blade_Hour`, `Blade_Min`, `Thigh_L/R`, `Shin_L/R`, `Foot_L/R`) com **pesos rígidos por peça** (zero deformação de borracha nas placas de ferro, balanço de pêndulo exato no pivô do ombro, giro contínuo da chave nas costas, e abertura/fechamento opcional das duas lâminas em V), com **0 créditos** gastos.
