# Vigia: rig v2 (braços em dois ossos), 01/12/2026

Autor: [2] Animador Técnico 3D. Blender 5.2.5 sem janela, 0 créditos, sem commit. Malha e textura iguais às do `ajustado2` (nada mexido além dos novos cortes). O rig v1 continua na pasta. Pedido do chefe: dois ossos a mais; nomes dos outros ossos não mudam.

## Entrega (`production/qa/tripo-inimigos/vigia-multivista/`)
- `vigia_rig_v2.glb` (+ `vigia_rig_v2.blend`): 16 peças rígidas, **17 ossos**, peso 100% por peça (conferido reimportando: 0 de 100.511 vértices fora de 1 osso a 1,0).
- `vigia_rig_v2_com_poses.glb`: o mesmo com a ação `Vigia_poses_esforco` (20 poses, 1 por quadro, marcadores com o nome).
- `vigia_rig_v2_ossos_eixos.json` (pai, cabeça, cauda e eixos locais de cada osso), `vigia_rig_v2_partes.json`.
- `poses_esforco_v2/folha_v2_frente_3q.png` e `folha_v2_lado.png` (20 poses, cada uma com a folga da haste e das lâminas escrita), `poses_def2.json` (giros e medidas), zooms dos ombros e do agachado.

## O que mudou
| Antes (v1) | Agora (v2) |
|---|---|
| `Pendulo` = mão + haste + lente, pivô no corte do ombro (z 0,112) | **`Braco_D`** = manga do braço direito, pivô no ombro (borda de baixo da ombreira, z 0,163; cauda no ponto onde a haste sai, z 0,112). **`Pendulo`** = mão + haste + lente, filho de `Braco_D`, pivô onde a haste sai da manga (x 0,019, y -0,220, z 0,112). |
| `CuboLaminas` = braço esquerdo inteiro até o cubo, pivô no ombro | **`Braco_E`** = manga, pivô no ombro (z 0,163), cauda no punho. **`CuboLaminas`** = punho + cubo, filho de `Braco_E`, pivô no punho (0,021, 0,302, -0,068). `Lamina_hora` e `Lamina_minuto` iguais, filhos de `CuboLaminas`, pivô no centro do cubo. |
Cortes planos novos: z 0,163 (ombro) e z -0,068 (punho). A manga é só a faixa lateral (|y| > 0,176) entre z 0,112 e 0,163 mais o braço esquerdo abaixo; a ombreira fica no `Tronco`.

## Lista de ossos (pai; pivô = cabeça do osso; eixos locais no repouso)
| Osso | Pai | Pivô x, y, z | Cauda | Eixos locais |
|---|---|---|---|---|
| Raiz | — | 0,025, 0, -0,50 | z -0,44 | X=+X, Y=+Z, Z=-Y |
| Bacia | Raiz | 0,025, 0, -0,045 | z -0,003 | idem |
| Tronco | Bacia | 0,025, 0, -0,003 | z 0,19 | idem |
| Cabeca | Tronco | 0,075, 0, 0,262 | z 0,383 | idem |
| Chave | Tronco | -0,028, 0, 0,165 | x -0,238 | X=+Y, Y=-X, Z=+Z; giro livre em torno de Y local |
| **Braco_D** | Tronco | 0,024, -0,215, 0,163 | 0,019, -0,220, 0,112 | X=+X, Y quase para baixo, Z≈+Y |
| **Pendulo** | Braco_D | 0,019, -0,220, 0,112 | 0,022, -0,420, -0,311 | X=+X, Y=(0,-0,43,-0,90), Z=(0, 0,90,-0,43) |
| **Braco_E** | Tronco | 0,022, 0,226, 0,163 | 0,021, 0,302, -0,068 | X=+X, Y=(0, 0,31,-0,95), Z=(0, 0,95, 0,31) |
| **CuboLaminas** | Braco_E | 0,021, 0,302, -0,068 | 0,021, 0,340, -0,127 | X=+X, Y=(0, 0,54,-0,84) |
| Lamina_hora | CuboLaminas | 0,021, 0,340, -0,127 | 0,277, -0,294 | X=+X, Y para baixo e 21° para dentro |
| Lamina_minuto | CuboLaminas | 0,021, 0,340, -0,127 | 0,457, -0,324 | X=+X, Y para baixo e 31° para fora |
| Coxa_E / Coxa_D | Bacia | 0,035, ±0,07, -0,063 | z -0,225 | X=+X, Y=-Z, Z=+Y |
| Canela_E / Canela_D | Coxa | 0,035, ±0,07, -0,225 | z -0,44 | idem |
| Pe_E / Pe_D | Canela | 0,035, ±0,07, -0,44 | x 0,14 | X=-Y, Y=+X, Z=+Z |
Eixos do mundo: X frente, Y esquerda do boneco, Z cima; altura 1,0, pés em z -0,5. Como girar (em eixos do mundo/Global, em torno do pivô): osso que pende: X do mundo `-` abre para fora no lado D e `+` abre para fora no lado E (`+X` leva a ponta para +Y); Y do mundo `-` vai para frente, `+` para trás; Z = torção. Tronco/Bacia: Y `+` inclina para frente. Cabeca: Z `+` vira para a esquerda. Pe: Y `-` levanta a ponta.

## Folga (6 cm = 0,033 da altura, supondo 1,80 m; vértice a vértice, exata)
Haste + lente (abaixo da mão) contra todo o resto, inclusive a manga `Braco_D`:
| Pose | Haste | Passa? |
|---|---|---|
| Repouso | 13,2 cm | sim |
| Haste balança ±90° com o braço parado: frente / trás | **3,8 / 5,0 cm** | não |
| mesmo com abertura lateral extra 14° (frente) / 9° (trás) | 6,3 / 6,2 cm | sim |
| Braço D aponta para frente 70°, haste pendurada | 7,9 cm | sim |
| Braço D 70° para frente e haste balançando 80° para trás (10° atrás da vertical) | 6,6 cm | sim (acima de 80° não passa: 90° = 5,0 cm, 110° = 2,4 cm, bate na manga) |
| Braço D para fora 50°, haste pendurada | 11,7 cm | sim |
| Estocada, varredura, cabeça ±40°, agachado, passo, chave, lâminas | 8,6 a 13,2 cm | sim |
Limites a partir do repouso com folga ≥ 6 cm: **haste (Pendulo) sozinha**: frente 77°, trás 83°, fora 92°, dentro 23° (as medidas do v1 eram 78/82/88/23: mudam ±4° porque agora a manga é peça própria). **Braço D inteiro com a haste rígida**: frente 81°, trás 79°, fora 132°, dentro 21°. Sugestão de regra de animação (a mais restritiva das duas medições): frente 77°, trás 79°, fora 88°, dentro 21°; para ±90° da haste, abrir ≥ 14° na frente e ≥ 10° atrás.
Lâminas (informativo, não era pedido): ao corpo/pernas, 11,8 cm abertas e 23,7 a 38,9 cm nas poses de varredura/estocada; no repouso 21,4 cm.

## Poses refeitas (folha)
01/01b/02/02b haste balançando com o braço parado (puro e com abertura); 03 braço D 70° para frente com a haste pendurada; 04 mesmo com a haste balançando 80°; 05 braço D para fora 50° com a haste pendurada; 06/07 lâminas abertas/fechadas; **08 estocada com punho** (braço E 55° + punho 35° + lâminas fechadas + passada); **09a/09b/09c varredura das duas lâminas** (braço E 75° para frente, giro horizontal +35°/0°/-30°, lâminas abertas); 10/11 cabeça ±40°; 12 agachado (joelho 70°, o limite que o chefe pediu); 13 passo; 14 chave 90°; 15 esforço (haste atrás, tronco torcido, cabeça contra-girada). Cada pose é aterrada (pé mais baixo em z -0,5).

## Imperfeito / não conferi
1. Cortes novos (ombro z 0,163, punho z -0,068) mostram o disco de ferro liso quando o braço gira muito; não olhei a 300 px nem a 136 px. A regra do chefe (joelho até ~70°, animador confere o tamanho do jogo) continua valendo; no agachado usei 70°.
2. A manga D é curta (~5 cm): é só a faixa entre a ombreira e a saída da haste. Não há "braço" longo no lado direito para dobrar.
3. A ombreira (Tronco) atravessa a manga nos giros grandes do ombro; não medi.
4. O contorno da manga, junto da axila, ficou irregular em um trechinho (restos de triângulos do corte), visível só de perto.
5. A folga é por vértice e o 1,80 m é suposição. Lâminas: não é regra do chefe, só medi.
6. Textura ainda é a v1 (latão amarelo); nada renderizado com contorno, `arte_qc`, nem no Godot.

## Textura oliva + regra do ferro (01/12/2026, para o 04/12)
Arquivos: `vigia_rig_v2_oliva.glb` (+ `.blend`), `vigia_rig_v2_oliva_caixa_ferro.glb`, `vigia_modelo_multivista_v1_ajustado2_oliva.glb` (malha inteira), `textura_oliva/tex_oliva.png`, `tex_oliva_caixa_ferro.png` e `medidas_cor_*.json`; prova: `provas/oliva_3linhas_antes_oliva_caixaferro.png` (linhas: antes, oliva, oliva com caixa de ferro; frente, lado, costas). Ossos, pesos, peças e eixos idênticos ao `vigia_rig_v2.glb` (o `_ossos_eixos.json` é igual byte a byte); o v2 original continua como está. Ferramenta: `ferramentas/paint_olive.py` (variável `FERRO_CAIXA=1` faz a variante da caixa).
- **Latão → oliva:** base #8A6A2A, sombra #6B4A1E, realce #A8803A só no topo; #B8862F deixou de ser usado e nenhum latão passa de L 59,4 (3.327 texels de borda cortados). Mediana do latão (134,103,42), p99 (168,132,95); era (134,103,43) e (174,138,97): a base é a mesma, só o realce baixou. Isto muda pouco o olho no modelo cru: o amarelo que o chefe viu no perfil da cabeça vem do realce e da luz do acabamento; não rendi com o toon do jogo, então o quanto sai do amarelo lá é **não conferido**.
- **Caixa da cabeça:** padrão = latão oliva (como pedido). `..._caixa_ferro`: lado da caixa em ferro escuro (#4A4F5C, filete da frente #3A3E4A), com aro da frente, rebites das costas e peso do pêndulo em oliva. Qual fica depende do Diretor de Arte.
- **Regra do ferro** (todo o ferro não-latão, fora o mostrador): base #4A4F5C, sombra #3A3E4A, luz #6B7285 no ~20% mais claro da textura (a regra pede ~15%; não afinei), linhas internas do desenho em #22252E (sem preto puro). Mediana de L do ferro na TEXTURA 32,6; a mediana ~36 ±3 e o piso 24 são do render: **não conferi**. Contorno de 2 px #0B0C16 é do acabamento.
- Pendulo (peso), chave, joelheiras, aro e rebites: oliva. Ponteiros e olhos: como estavam. Mostrador marfim ≤ #B9B2A0 (0% acima). Nada além da textura mudou: mesma UV, mesma malha.
