# Higgsfield: pedidos prontos para o jam (NADA GERADO)

Dono: [2] Diretor de Arte · 01/12/2026 · pedido do chefe (msg 2f36f97f). **Nenhuma imagem foi gerada e nenhum crédito foi gasto.** Só gerar quando o chefe avisar que o usuário liberou o gasto. A capa do jam NÃO está aqui: o chefe a gera por conta própria.

Receita de sempre (a mesma dos 12 quadros dos níveis, `production/CREDITOS.md`): `media_upload` das referências → `estimate_image_cost` → `generate_image` com o `quote_ref` → `jobs_wait` → baixar para `assets/art/concept/brutos-higgsfield/` → acabamento na bancada → `tools/arte_qc.py`. Modelo `gpt_image_2_6`, qualidade high, 2K. **2 créditos por imagem** (medido em 30/11). Máximo de 2 tentativas por imagem. Parar e avisar se uma estimativa passar de 2,5.

## Custo

| Pedido | Imagens | Custo | Teto com 1 repetição por imagem |
|---|---|---|---|
| H1 fundo da tela de título | 1 | 2 | 4 |
| H2 a H6 arte das 5 cartas | 5 | 10 | 20 |
| **Total** | **6** | **12** | **24** |

Pedido ao usuário (pelo chefe): liberar **até 24 créditos** (12 previstos; o resto só se uma imagem tiver de ser refeita). Os 24 que sobraram do teto dos níveis cobrem exatamente isso. O saldo da conta era 913,97 em 30/11, antes da capa.

## Texto comum a todos (entra no começo de cada prompt)

> Hand-inked 2D game illustration, heavy brush ink, thick dark-blue ink outline (#0B0C16, never pure black), three flat values per surface (light, base, shadow) with hard edges and solid ink-stain shadows, no soft airbrush gradients, no photo texture. Steampunk clockwork tower in deep midnight blue. Palette: night #0E1430 and #1E2A55, slate #3B4A7A, dark brass #6B4A1E and brass #B8862F, pale cold light #C9D6E8, copper #A5522A; **no gold #F2C94C**, no daylight, no sunrise. **No text, no letters, no numerals, no clock numbers, no logo, no watermark, no frame, no border, no doors.**

Referências para subir em todos: `assets/art/concept/concept_quadroestilo_b_tinta_1920x1080.png` (estilo B aprovado) e `assets/art/concept/alvo_salao_interior_2688x1520.png` (paleta e acabamento).

## H1: fundo da tela de título (16:9, 2K, 2 créditos)

Uso: fundo do título; a engine desenha "TIMERUSH" (Cinzel Bold, ouro) no terço de cima e "Clique para começar" embaixo. Por isso o terço de cima e a faixa de baixo ficam calmos e escuros.

Prompt: *[texto comum] Wide 16:9 night view from the foot of a colossal clockwork tower, looking up the tower's flank: enormous dark-brass gears half-sunk in the stone wall, thick chains and giant iron pendulum weights hanging down on both sides, tall arched windows glowing a dim cold blue, a few brass lantern points far up. Deep depth with three layers (near dark weights and chains in front, tower wall in the middle, faint tower top and moon-lit cloud far away). Cold moonlight rim light on edges. Empty dark calm area across the top third and across the bottom fifth. No character, no figure.*
Referências extras: `assets/art/environment/n1/env_pilar_torre01_192x448.png` e `env_contrapeso_torre01_94x120.png` (o peso e a corrente do jogo).
Acabamento: reduzir a 1920×1080, vinheta suave nas bordas, conferir que o ponto mais claro não passa de `#C9D6E8` (o marfim do herói é do herói), `tools/arte_qc.py` em `--tela`.

## H2 a H6: arte das 5 cartas (3:2, 1536×1024, 2 créditos cada)

Uso: `ui_carta_arte_[id]_392x256.png`, a janela da moldura (376×240 visíveis). Composição: um objeto central grande, bem legível a 1/4 do tamanho, fundo escuro azul-noite simples com poucas engrenagens ao longe, sem personagem inteiro. Cada carta destaca a cor do naipe só em um detalhe pequeno (Pressa laranja `#FF9F1C`, Pausa ciano `#3FE0E8`, Eco roxo `#9B6BFF`, Ferrugem verde-azinhavre `#5FBF7A`). Referências extras: `assets/art/ui/ui_carta_moldura_base_480x720.png` e o herói `assets/art/concept/prova_heroi_conjunto_se_folha.png` (para a lança e a luva).

| Id | Carta | Prompt (depois do texto comum) |
|---|---|---|
| H2 | `pressa_ataque` · Mão Ligeira | *A brown leather gloved hand gripping a golden-brass spear shaft, the spear shown three times in a fan of fast motion arcs (three overlapping slashes), small orange (#FF9F1C) speed streaks only on the arcs, dark blue background.* |
| H3 | `ferrugem_ataque` · Lâmina Corroída | *A diamond-shaped steel spear blade eaten by verdigris, green-teal (#5FBF7A) rust crawling up from the tip over dark brass, a few green drops falling, flaking metal, dark blue background.* |
| H4 | `eco_especial` · Badalada Dupla | *A large dark-brass bell struck once, with two concentric sound rings spreading out and a second fainter copy of the bell and rings behind it, only the rings tinted violet (#9B6BFF), dark blue background.* |
| H5 | `pausa_especial` · Badalada Muda | *A large dark-brass bell with its clapper held still by a clamp of gear teeth, a single ring of ice-cyan (#3FE0E8) light frozen mid-air around it, small suspended sparks that do not move, dark blue background.* |
| H6 | `pressa_esquiva` · Passo Duplo | *Two brown leather boots with small brass wings, one shown clearly in front and a second faded copy right behind it, as if stepping twice; orange (#FF9F1C) dust streaks on the floor, dark blue background.* |

Acabamento de todas: recorte 392×256 do centro, paleta puxada para a nossa (latão a 86%, sem ouro), nenhum claro acima de `#C9D6E8`, `tools/arte_qc.py` em modo de peça. Se uma carta vier com texto ou número desenhado, é a repetição desta imagem.

## Antes de gastar: o que tento sem custo

- **Cartas:** peço as 5 ao Ilustrador (GPT Image, sem custo) **depois do Vigia** (terceiro da fila, previsto 07/12). Se o Ilustrador estiver ocupado até 08/12, o Higgsfield é o que cabe no prazo de 12/12. Recomendo **liberar os 12 a 24 créditos já**, porque o Ilustrador é o gargalo.
- **Título:** a montagem que fiz com o Salão ficaria igual à capa que o usuário reprovou (boneco colado em cenário). **Não recomendo montar.** O Salão também não aparece no jam. O Higgsfield (H1, 2 créditos) é o caminho.
