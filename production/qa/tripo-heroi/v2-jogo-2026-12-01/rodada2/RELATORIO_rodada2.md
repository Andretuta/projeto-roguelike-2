# HERÓI v2 — Rodada 2 (2026-12-01)

Tudo em cópia na subpasta `production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada2/`. Nenhum arquivo oficial (`assets/art/characters/`, `src/`, `tests/`, `actor_sprites.json`) foi alterado. Sem commit, sem créditos, sem ComfyUI, sem G:, sem janela na tela (Blender `-b`, Godot `--headless`). Rascunhos pesados em `E:\TIMERUSH-rascunhos-chefe\v2-rodada2\`.

## 1. Retarget osso a osso em espaço de mundo
- **Causa raiz do defeito da R1:** na pose de descanso do v2 contra o v1, `R_Clavicle` tinha `179,6°` de roll invertido, braços diferiam `27,5°` (`32°` vs `58°`) e a palma das mãos (`Index1–Pinky1`) diferia `~130°`. A compensação única `rest_braco=26` deixava `IDLE_ROT["R_Hand"]` fora de fase, fazendo o SLERP de recuperação (`ataque1 q10`, `ataque3 q12`) girar a espada por cima da cabeça (desvio de `154,5 px` em `a1 q10` e `79,8 px` em `a3 q1`).
- **Solução (`rodada2/ferramentas/render_v2_r2.py`):** retarget osso a osso em espaço de mundo via pose T canônica com `arm_v1` de referência (`R_v2[b] = R_v1[b] @ (D_T_v1[b]^-1 @ D_T_v2[b])`) nos 24 ossos principais (incluindo clavículas, braços, antebraços, mãos alinhadas ao `handslot` do Mixamo, tronco, cabeça e pernas), mais `lamina=0.468` (comprimento da lâmina na tela: `99,8 px` vs `99,5 px` do oficial).
- **Arco do golpe 1 (`ataque1`):** `q2..q6` soma de azimute = **`176,6°`** (direto `175,23°`) em `se` e `ne` — **idêntico (`0,0°` de desvio)** aos **`176,6°`** (`175,23°`) do herói oficial.
- **Medidas em todos os 176 quadros (`rodada2/provas/medidas_rodada2.json`):**

| Animação | Dir | Máx. ponta rel. ombro | Máx. mão R rel. ombro | Máx. ponta abs. | Máx. mão R abs. | Máx. ângulo lâmina 3D |
|---|---:|---:|---:|---:|---:|---:|
| `ataque1` (12q) | `se` | **3,6 px** (q4) | **0,5 px** | 5,7 px | 4,7 px | 0,23° |
| `ataque1` (12q) | `ne` | **3,7 px** (q2) | **0,5 px** | 8,3 px | 6,3 px | 0,26° |
| `ataque2` (12q) | `se` | **3,7 px** (q8) | **0,5 px** | 7,0 px | 4,9 px | 0,19° |
| `ataque2` (12q) | `ne` | **3,6 px** (q4) | **0,5 px** | 8,7 px | 7,1 px | 0,24° |
| `ataque3` (16q) | `se` | **4,8 px** (q5) | **1,8 px** | 8,3 px | 5,0 px | 0,24° |
| `ataque3` (16q) | `ne` | **5,1 px** (q4) | **1,9 px** | 10,6 px | 7,7 px | 0,26° |
| `idle` (12q) | `se` | **1,3 px** (q0) | **0,5 px** | 5,1 px | 4,9 px | 0,24° |
| `idle` (12q) | `ne` | **3,3 px** (q1) | **0,6 px** | 5,7 px | 5,6 px | 0,25° |
| `corrida` (10q) | `se` | **3,5 px** (q5) | **0,6 px** | 10,5 px | 7,6 px | 0,00° |
| `corrida` (10q) | `ne` | **3,7 px** (q1) | **0,5 px** | 11,0 px | 7,7 px | 0,00° |
| `esquiva` (6q) | `se` | **2,6 px** (q2) | **0,5 px** | 7,5 px | 7,2 px | 0,23° |
| `esquiva` (6q) | `ne` | **1,8 px** (q3) | **0,6 px** | 10,6 px | 9,0 px | 0,27° |
| `morte` (20q) | `se` | **3,6 px** (q2) | **0,5 px** | 7,2 px | 5,5 px | 0,21° |
| `morte` (20q) | `ne` | **3,8 px** (q0) | **0,6 px** | 9,2 px | 7,5 px | 0,25° |

Todos os 176 quadros ficam abaixo da meta de `6,0 px` relativo ao ombro (fora a diferença de largura/altura de ombro do corpo 4,8 cabeças). Pé de trás nos golpes (`PE_3D`): `0,00 px` (exceto `0,76×0,37 px` em `ataque1 se`); emenda com o idle: `0,3–1,5 px`.

## 2. Parado de frente
- Conferido em `provas/folha_1x_idle.png` e `provas/folha_3x_idle.png`: o braço livre voltou para a guarda dobrada igual ao herói oficial, sem braço duro nem luva pendurada.

## 3. Mecha ciano (`heroi_v2b_frente_gemini.png` + `heroi_v2b_costas_gemini.png`)
- `idle se` (frente): **29,5%** do cabelo (`218 px` ciano, `521 px` branco — dentro da faixa de 25–30%).
- `idle ne` (costas): **9,7%** (`64 px`) apenas no topo natural da mecha frontal visto pela câmera 30°; **0 ciano na nuca**.
- Ressalva: em `ataque3 ne q6–q9` (herói mergulhado de cabeça para longe da câmera), a ponta visível do topo cai para `9–25 px` por não haver ciano pintado na nuca.

## 4. Casaco marfim (igualado ao atlas oficial, mantendo 3 tons)
- `idle se`: oficial média RGB `(228,7; 202,0; 180,8)` (`R-B=48,0`, `G-B=21,2`) vs v2 R2 **`(228,3; 201,0; 181,3)`** (`R-B=47,0`, `G-B=19,7`), com 3 tons preservados (`p15=[197,172,159]`, `p50=[243,210,188]`, `p85=[255,224,198]`).
- `idle ne`: oficial `(244,8; 220,7; 197,2)` (`R-B=47,6`, `G-B=23,4`) vs v2 R2 **`(238,0; 210,5; 189,8)`** (`R-B=48,2`, `G-B=20,7`). Costas do casaco lisas com fenda central.

## 5. Costas do cabelo (`heroi_v2b_costas_gemini.png`)
- Riscos pretos grossos removidos na textura (`rodada2/ferramentas/retoca_textura_r2.py`): cabelo traseiro branco limpo com sombra azul-acinzentada suave e fios finos azul-escuros. Conferido em `folha_1x_idle.png` e `folha_3x_idle.png`.

## 6. Engrenagem dourada do cinto
- Realçada e recortada na fivela sem vazar para o casaco: `idle se` = **`46 px`**, média RGB **`(215,1; 152,3; 37,6)`** (oficial: `38 px`, `(210,7; 139,2; 50,2)`). Lê nítida de frente a 1×.

## 7. Atlas final, provas, arte_qc, VRAM e suíte em cópia
- **Atlas final:** `rodada2/render/atlas/char_heroi_atlas_unico.{png,json,_n.png}` (`1276×2836`, normal `638×1418`).
- **VRAM final:** **`17,26 MB`** sem mipmaps (**`23,01 MB`** com mipmaps) — **menor que o oficial** (`17,67 MB` / `23,55 MB`). PNGs: `3,58 MB` vs `3,66 MB`.
- **Bordas 256 px:** 0 quadros perto da borda em `idle`, `corrida`, `ataque1`, `ataque2`, `ataque3` e `esquiva`; apenas 4 quadros de `morte` (`se/ne q14–q15`) encostam em `y=253` (semelhante ao oficial, sem cortes).
- **`tools/arte_qc.py`:** **PASSA (1/1, 0 reprovados)** — `rodada2/provas/qc_v2/arte_qc.json` (`contorno=2,0 px`, `fecha=99,6%`, `preto_puro=0,0%`, `borda_dura=52,9%`, `nitidez=1877,2`).
- **Suíte em cópia (`E:\TIMERUSH-rascunhos-chefe\v2-rodada2\copia_projeto`, `--headless`):**
  - `--import`: exit `0`
  - **GUT completo (`tests/unit`):** **270/270 passam** (`24` scripts, `169.840` asserts, `0` falhas)
  - **`combat_sim_check.gd`:** **217/217 passam** (`0` falhas)
- **Provas:** `rodada2/provas/folha_1x_*.png`, `rodada2/provas/folha_3x_*.png`, `rodada2/provas/comp/folha_comp_*.png`, `rodada2/provas/comp/gifs/{combo,corrida,esquiva,morte}_hoje_x_v2{,_lento4x}.gif`, `rodada2/provas/medidas_rodada2.json`.

## Como refazer
`powershell -NoProfile -ExecutionPolicy Bypass -File production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada2/ferramentas/roda_tudo_r2.ps1`

## Não conferido
- Foto/vídeo do v2 dentro da sala real na Godot (com luz, sombra, shader e inimigos ao lado).
- Inspeção animada em reprodução dos GIFs (foram conferidas as folhas quadro a quadro de todas as 7 animações).
- Parecer final do `[2] Diretor de Arte`.

## Veredito honesto
**Sim, o v2 da rodada 2 ganha do herói de hoje.** Os defeitos da rodada 1 foram resolvidos com margem: golpes, arco (176,6°), parado e queda agora batem com o oficial (≤ 5,1 px relativo ao ombro, ≤ 0,27° de lâmina), a identidade visual (mecha ciano 29,5%, casaco marfim, engrenagem dourada, costas do cabelo limpas) está alinhada aos desenhos frente e costas, a VRAM caiu abaixo do oficial (`17,26` vs `17,67 MB`) e toda a suíte passou (`arte_qc` 1/1, GUT 270/270, `combat_sim_check` 217/217). A única ressalva menor é o ciano de costas cair para `9–25 px` em `ataque3 ne q6–q9` (efeito natural de manter a nuca branca como no desenho de costas). Recomendo um olhar no jogo real e ok do Diretor de Arte antes de autorizar a troca oficial pelo `[2] Artista Técnico`.
