# Plano do Tique 3D (01/12/2026, [2] Animador 3D de Inimigos). Prazo 06/12

Nada oficial é trocado (`assets/` e `actor_sprites.json` ficam como estão). Tudo em `production/qa/tripo-inimigos/tique/`. Blender só `-b`, Python `-I`, sem commit, 0 créditos, rascunho pesado em `E:\TIMERUSH-rascunhos-inimigos\tique\`.

## 1. O que o jogo define hoje
- `combat_enemies.json` bloco `tique`: telegraph 0,5 s, aim_lock 0,12 s, strike_time 0,10 s, recovery 0,8 s, arco 80°, alcance 1,0; hoje usa a arte do Corda-Curta a 55% (`art_scale`).
- **`actor_sprites.json` NÃO tem bloco do Tique.** Proposta (para o chefe aplicar; eu não mexo):

```json
"tique": { "art": "tique", "frame_px": 128, "pivot_px": [64, 92],
  "rim": { "color": "6fa8ff", "alpha": 0.35, "width_px": 2 },
  "animations": {
    "idle":   { "fps": 6,  "loop": true },
    "andar":  { "fps": 10, "loop": true },
    "aviso":  {},
    "ataque": { "phases": [0, 1, 2], "tail": 0.3 },
    "dano":   { "fps": 12 },
    "morte":  { "seconds": 0.5 } } }
```
Em `combat_enemies.json` o `tique` passa a `"art": "tique"` e `art_scale` 1.0 (a figura já sai com ~56 px de largura).

## 2. Quadros (21 por lado × 2 lados se/ne = 42)
| Animação | Q | Função de cada quadro |
|---|---:|---|
| idle | 4 | respira no casco; antenas e patas mexem de leve; **chave gira sempre** (meia volta no laço) |
| andar | 4 | tripé: q0 e q2 = um trio (E1, D2, E3) no chão, o outro trio no ar; troca em q2; casco sobe e desce; chave gira mais rápido |
| aviso | 3 | 0,5 s: q0 abaixa a frente e recua, q1 ergue as patas da frente, q2 (trava de mira, 0,12 s) = mandíbulas abertas, olhos âmbar, pontas das mandíbulas em `#E5383B` |
| ataque | 3 | q0 = bote (0,10 s, mandíbulas fechando na frente, corpo todo esticado, vermelho nas pontas); q1 = recuo; q2 = volta à guarda |
| dano | 2 | q0 tomba de lado/para trás, patas abertas; q1 voltando |
| morte | 5 | q0 vira de lado, q1 de costas, q2 a q4 patas encolhem, chave para; o último diferente do anterior |

## 3. Rig (Blender, sem janela)
O esqueleto automático do Tripo não serve (não é bípede). Faço o meu: osso `Corpo` (casco + cabeça rígidos), 6 patas de 2 ossos (coxa/tíbia; as patas são malhas separadas por ilha de vértices), osso `Chave` no eixo do pino da chave (gira sempre, parada só no fim da morte). Pesos por ilha de malha (sem difusão: cada pata é rígida por osso), conferidos em poses de esforço antes de animar. Andar em tripé com pés travados no chão (IK nas patas).

## 4. Acabamento e critérios do Diretor de Arte
Mesmo toon do herói e Corda-Curta (rampa quente de 3 tons, contorno de tinta 2 px, mapa de normal, teto de cor `#B9B2A0`). Atlas final: **0 pixel azul vivo (B−R > 40 e R < 60)**, olhos âmbar `#8A6A2A`, cobre só nos 2 rebites, nada mais claro que `#B9B2A0`, `arte_qc` passando. As patas cinza-azuladas do modelo (`#4A4F5C`) e a tinta `#0B0C16` ficam por conta de medir: conto e corrijo o azul no pós-processo, não no modelo.

## 5. Entregas e orçamento
Folha de poses (02–03/12), render 4x → atlas se/ne 128 px + `_n`, folha 1x, GIFs, `arte_qc`, medidas de luz e azul, relatório. Meta de memória de vídeo: **bem abaixo de 16 MB** (frame 128, 42 quadros recortados: estimativa < 1 MB em PNG).

## 6. Decisões que preciso do chefe
1. Aceitar o bloco proposto acima (frame 128, pivô [64,92]).
2. Vermelho de perigo nas pontas das mandíbulas em `aviso q2` e `ataque q0` (como o Corda-Curta). Se não, só o brilho do jogo.

## 7. Atualização 01/12 (noite) — render e correções
- **O modelo tem 8 patas (4 por lado), não 6.** Rig refeito: `Corpo`, `Chave`, `MandE/MandD`, `Coxa_/Tibia_` E1–E4 e D1–D4. Os 2 pés soltos que flutuavam atrás do corpo foram apagados no render (não existem no GLB oficial). Andar: marcha alternada de 8 patas (E1 D2 E3 D4 contra D1 E2 D3 E4).
- Render 4× (toon do herói, ferro #383C47/#4A4F5C/#6B7285 nas patas, latão oliva #54421A/#8A6A2A/#9D7D35 no casco), pós 128 px, atlas 416×400 + relevo meia resolução, 0,8 MB de vídeo, empacotamento 0,86. `arte_qc` passa (0 reprovados).
- Medidas: 0 px azul vivo, 0 px acima de L* 72,6, mediana L* 39,7. Vermelho (3 tons) só nas mandíbulas: aviso q2 se 20 px / ne 15 px; ataque q0 se 27 px / ne 5 px (as mandíbulas do modelo são pequenas). No ne o bicho gira 35° para a câmera no aviso e no ataque para a ponta vermelha aparecer.
- Cobre nos 2 rebites: o modelo não tem rebites separados; **não apliquei** cobre (pendente de decisão do Diretor de Arte).
- Pastas: `tique/render/atlas/` (atlas + `_n` + JSON), `tique/provas/` (folhas 1×/3×, medidas, `qc_tique`), `tique/ferramentas/` (rig, anim, render, pós, pipeline `roda_tudo_tique.ps1`).
