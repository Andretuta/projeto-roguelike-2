# Plano do Corda-Curta 3D (01/12/2026, [2] Animador 3D de Inimigos)

Dono: [2] Animador 3D de Inimigos. Prazo do plano: 03/12. Nada oficial é trocado por mim (`assets/art/characters/` e `assets/data/actor_sprites.json` ficam intactos); tudo em `production/qa/tripo-inimigos/cordacurta/`. Blender só com `-b`, Python com `-I`, sem commit, 0 créditos. Rascunhos pesados em `E:\TIMERUSH-rascunhos-inimigos\cordacurta\`.

## 1. O que o jogo lê (para não mudar o tempo do golpe)

Fontes: `assets/data/actor_sprites.json` (`corda_curta`, art `cordacurta`, quadro 256, **pivô [128, 238]**), `assets/data/combat_enemies.json` (`corda_curta`: telegraph 0,6 s, aim_lock 0,15 s, strike_time 0,12 s, recovery 0,9 s) e `src/gameplay/actor_sprite.gd` + `src/ai/enemy.gd` (como cada animação é tocada). Contagens iguais às tiras de hoje (`char_cordacurta_*_se_256.png`).

| Animação | Quadros | Como o jogo toca | Tempo de cada quadro | Função de cada quadro (o que o 3D tem de mostrar) |
|---|---:|---|---|---|
| `idle` | 4 | laço, `fps` 6 | 0,167 s (ciclo 0,667 s) | respira, balança de leve; chave gira; braço grande pendurado, garra perto do chão |
| `andar` | 4 | laço, `fps` 8 | 0,125 s (ciclo 0,5 s) | q0 e q2 = pé toca o chão (passada curta e pesada, corpo sobe e desce, balança de lado); chave gira mais rápido |
| `aviso` | 4 | `play_span` sobre o anúncio de 0,6 s | 0,15 s | q0 recua o tronco e o braço começa a armar; q1 braço sobe; q2 braço no alto; **q3 = braço no ponto mais alto, treme, olho e garras vermelhos `#E5383B`** (é o quadro da trava de mira, 0,15 s finais). O jogo ainda pisca por cima (brilho de perigo) |
| `ataque` | 4 | `play_phases` `[0, 1, 3]`, `tail` 0,3 s | q0 = 0,12 s (`strike_time`, o quadro que acerta); q1 a q3 = 0,1 s cada | **q0 = braço desceu, garra no chão à frente, vermelha**; q1 = rebote (garra levanta um pouco, corpo ainda inclinado); q2 e q3 = volta à guarda do idle. Sem quadro de preparo: o preparo é o `aviso` |
| `brecha` | 3 | laço, `fps` 5 | 0,2 s (ciclo 0,6 s) | "sem corda": corpo caído para a frente, braço arrastando, **chave PARADA** (direção de arte); cor apagada vem do jogo (`INK` 0,3) |
| `dano` | 2 | `play_clock`, `fps` 12, dura o tremor de 0,12 s | q0 = 0,083 s, q1 = 0,037 s | q0 = pico do golpe recebido (tronco para trás, braço balança); q1 = já voltando (o jogo pisca branco por cima) |
| `morte` | 6 | `play_span` em 0,6 s (`seconds`) | 0,1 s | q0 tomba, q1 a q3 desmonta e cai (chave solta gira e para), q4 e q5 no chão, o último diferente do anterior |

Lados: `se` e `ne` (o herói tem os dois; o jogo espelha o resto). Total **27 quadros × 2 lados = 54**.
O tempo do golpe (`telegraph` 0,6 / `aim_lock` 0,15 / `strike_time` 0,12 / `tail` 0,3) **não muda**: o `ataque q0` é a pose do acerto e o `aviso q3` é a pose da trava.

## 2. Pontos de atenção medidos nas tiras de hoje
- Altura do idle de hoje: **108 px** (linhas 133 a 241 no quadro 256), pés um pouco abaixo do pivô 238 (240 a 241). A direção de arte diz 112 px e pivô 224; **o que o jogo lê é o JSON (238)**. Vou renderizar o idle com ~108 a 112 px de altura e pés na linha 240, e gravar `pivot_px [128, 238]` no JSON do atlas. Peço ao chefe a confirmação de que vale o JSON.
- Ataque de hoje ocupa de y 89 a 246 (garra vai até 246, perto da borda de baixo) e x 61 a 178: nenhum quadro pode ficar a menos de 3 px da borda.
- Vermelho (olho e garras) em `aviso q3` e `ataque q0`: o 3D tem de repetir (regra da direção de arte, seção do Corda-Curta). Plano: material de render com o olho e as pontas das garras em `#E5383B` só nesses quadros.
- Brecha tem 3 quadros (o JSON não pede 4); a direção de arte falava em 4 em laço, vale o JSON.

## 3. Por que o movimento é à mão

O esqueleto de 78 ossos do Tripo é de gente (clavículas, dedos); o Corda-Curta é um barril com um braço enorme. Nada de captura de movimento: tudo procedural em Blender (rotações de mundo, osso a osso), como o Atirador, com estes ossos de verdade:
- **Chave**: osso novo `Chave` no eixo do pino (malha separada por posição e cor do latão; peso 1). Gira sempre, em todas as animações menos a `brecha` (parada) e o fim da `morte`. Como a chave é simétrica a 180°, o laço de 4 quadros fecha com meia volta (45° por quadro no idle, mais rápido no andar e no aviso); se o desenho a 1x parecer hélice, troco por oscilação.
- **Corpo**: barril e cúpula numa peça só (pesos do Tripo dividem em Head, Waist e Spine01; vou unir em um osso rígido para não dobrar o barril).
- **Braço grande (direito, `R_Upperarm`, `R_Forearm`)**: o golpe. Garra e dedos presos ao antebraço (como a besta do Atirador): rígidos.
- **Braço pequeno e pernas**: balanço e passos curtos; pés com piso e sem escorregar, desta vez com trava de pé por IK (o Atirador ficou sem).
- Endireitar o tronco 15 a 20° (pedido do Diretor de Arte: o Tripo veio inclinado para a frente) e escurecer o latão da chave 8%.

## 4. Passos e entregas (tudo em `production/qa/tripo-inimigos/cordacurta/`)
1. Fotos de 6 lados do GLB com esqueleto, contagem de malha (80.320 vértices no GLB de esqueleto, 148.154 triângulos no de modelo) e redução com `reduz_malha.py` só se o render passar de ~30 s por quadro. `exame_cordacurta.json` já feito (78 ossos, 1 malha grande + 2 pequenas "Cube" e "Icosphere").
2. Conferência dos pesos em poses de esforço (braço no alto, passo fundo, tronco para trás) antes e depois; conserto em cópia (`conserta_pesos_cordacurta.py`). O GLB original do Tripo não é mexido.
3. Animações procedurais (`anim_cordacurta.py`) com os 27 quadros da tabela acima, para `se` e `ne`; prévia em folha antes de renderizar.
4. Render com o mesmo toon do herói (`render_v2_r2.py` do herói e `render_atirador.py` como base; rampa quente de 3 tons, luz do jogo, câmera 2:1 a 30°, 4x), acabamento `pos_r3.py` (contorno de tinta de 2 px, relevo em meia resolução, atlas recortado, `trimmed_atlas_v1`).
5. Teto de cor igual ao do Atirador (cobre não passa de `#B9B2A0` fora do latão; latão da chave até ~`#A8803A`).
6. `python -I tools/arte_qc.py` no atlas (2 px de contorno, nitidez 1300 a 2900, preto puro ≤ 5%) antes de qualquer folha ir ao chefe.
7. Provas: `provas/folha_1x_todas.png`, `folha_3x_<anim>.png` (hoje se / novo se / novo ne), `provas/comp/` (comparação com o desenho de hoje), `provas/gifs/<anim>_hoje_x_novo.gif`.
8. Atlas: `render/atlas/char_cordacurta_atlas_unico.{png,json,_n.png}`, 54 quadros, orçamento de vídeo até 16 MB (meta ~3 a 4 MB). **O oficial não é trocado por mim**: o chefe copia, com o `antigo/` (como em `RELATORIO_atirador.md`, seção 8).
9. Depois: o Tique (mesma rotina; hoje usa o Corda-Curta a 55% como provisório).

## 5. Riscos
- Tripo deu pesos de gente; o barril pode amassar com o braço no alto. Conserto de pesos é o passo 2.
- Chave presa à malha do corpo: se não separar limpo por cor, uso máscara por posição 3D.
- Costas (`ne`): o desenho de origem é de cima e de frente; as costas vêm da textura do Tripo (no Atirador saíram quase pretas). Medir L* das costas e levantar se ficar abaixo de ~18 (meta do Diretor de Arte).
- Não conferido ainda: o atlas dentro do jogo e a luz real da sala; só o chefe e o Artista Técnico fazem.
