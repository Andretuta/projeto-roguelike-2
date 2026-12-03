# HERÓI v2 — Rodada 3 (2026-12-01)

Tudo em cópia em `production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/`. O retarget da rodada 2 foi mantido sem alteração (`render_v2_r2.py`, mesmos desvios ≤ 5,1 px e arco do golpe 1 em 176,6°). Nenhum arquivo oficial (`assets/art/characters/`, `src/`, `tests/`, `actor_sprites.json`) foi mexido. Sem commit, 0 créditos, sem ComfyUI, sem G:, sem janela na tela (Blender `-b`, Python `-I`). Rascunhos pesados em `E:\TIMERUSH-rascunhos-chefe\v2-rodada3\`.

## 1. Mecha ciano de costas (todos os 88 quadros `ne`)
- **Textura (`rodada3/ferramentas/retoca_textura_r3.py`):** estendida a mecha pelo topo para trás e para o lado direito anatômico da cabeça (`-Y`, metade traseira `cx < -0.008` e alta `cz > 0.886–0.948`), mantendo a nuca inferior 100% branca e a frente igual ao desenho (`idle se q0`: **30,5%**, `244 px` ciano / `557 px` branco).
- **Tabela de ciano nos 88 quadros `ne` (`rodada3/provas/medidas_rodada3.json`):**

| Animação (`ne`) | Quadros | Mín. (px) | Quadro do mín. | Máx. (px) | Média (px) | Média (% cabelo) | Abaixo de 28 px |
|---|---:|---:|---:|---:|---:|---:|---|
| `idle` | 12 | **236** | q01 | 241 | 239,5 | 30,3% | 0 |
| `corrida` | 10 | **286** | q09 | 314 | 299,1 | 34,7% | 0 |
| `ataque1` | 12 | **232** | q00 | 354 | 297,0 | 35,4% | 0 |
| `ataque2` | 12 | **196** | q05 | 235 | 218,8 | 28,2% | 0 |
| `ataque3` | 16 | **142** | q06 | 317 | 199,4 | 25,1% | 0 |
| `esquiva` | 6 | **189** | q05 | 227 | 218,0 | 29,2% | 0 |
| `morte` | 20 | **21** | q19 | 367 | 139,4 | 19,8% | 3 (`q16=24`, `q17=27`, `q19=21`) |

- **Resumo:** **85 de 88 quadros `ne` ≥ 28 px** (100% das 6 animações vivas: `idle`, `corrida`, `ataque1`, `ataque2`, `ataque3` e `esquiva` têm mínimo de **`142 px`** em `ataque3 ne q6`, que antes era `9 px`). Apenas 3 quadros finais deitado no chão (`morte ne q16=24, q17=27, q19=21`, onde o braço tampa quase toda a cabeça) ficaram 1–7 px abaixo de 28 px (ainda acima do oficial, cujo mínimo em `morte ne` é `13 px`). Nuca inferior limpa sem ciano.

## 2. Remoção dos riscos escuros dentro do cabelo de costas
- **Causa raiz:** na rodada 2 a textura já não tinha preto atrás; os fragmentos pretos ("pimenta") dentro do branco vinham de `linha_z` e `linha_n` do acabamento `pos_e3.py` nos vales pontudos da malha 3D do cabelo.
- **Correção (`rodada3/ferramentas/pos_r3.py`):** tinta `#0B0C16` mantida 100% no contorno externo (`2,0 px`, `99,5%` fechado) e no rosto/corpo, mas suprimida (`linha_int = 0`) dentro da máscara do cabelo branco/ciano, mais filtro de ruído pontual (`< 45 px` a 4×) no `linha_n`.
- **Conferência:** conferido a 3× em `provas/folha_3x_idle.png`, `provas/folha_3x_corrida.png` e `provas/folha_3x_ataque3.png` — zero fragmentos pretos dentro do branco do cabelo de costas (no contador automático de miolo `idle ne q0/q6`, caiu de `49/46 px` para `17/14 px`, restando apenas a borda natural do pescoço/orelha dentro do raio de 30 px).

## 3. Medida de luz `L*` (CIELAB) do cabelo branco e do casaco (v2 R3 × oficial — sem alterar o branco do cabelo)

| Recorte | Parte | Oficial `L*` média (p50) | Oficial RGB médio | v2 R3 `L*` média (p50) | v2 R3 RGB médio | Δ `L*` (v2 − of.) |
|---|---|---:|---|---:|---|---:|
| `idle se` (frente) | Cabelo branco | 82,51 (77,69) | (215,6; 204,6; 188,5) | **87,51** (92,45) | (225,3; 218,6; 214,1) | **+5,00** |
| `idle ne` (costas) | Cabelo branco | 86,70 (88,80) | (226,4; 216,0; 203,8) | **87,08** (88,29) | (219,2; 218,1; 218,6) | **+0,38** |
| Geral `se` (6 anims) | Cabelo branco | 84,92 (86,71) | (221,4; 211,3; 197,4) | **88,57** (93,72) | (226,8; 221,9; 218,5) | **+3,65** |
| Geral `ne` (6 anims) | Cabelo branco | 86,18 (88,20) | (225,0; 214,5; 202,8) | **87,56** (89,83) | (221,1; 219,4; 219,2) | **+1,38** |
| `idle se` (frente) | Casaco marfim | 83,41 (82,67) | (230,2; 203,4; 181,9) | **83,40** (86,64) | (230,6; 203,1; 183,2) | **−0,01** |
| `idle ne` (costas) | Casaco marfim | 89,94 (91,54) | (246,6; 222,4; 198,7) | **86,87** (86,85) | (240,4; 212,7; 191,8) | **−3,07** |
| Geral `se` (6 anims) | Casaco marfim | 84,31 (84,40) | (230,8; 206,3; 187,3) | **83,65** (85,96) | (228,7; 204,3; 187,9) | **−0,66** |
| Geral `ne` (6 anims) | Casaco marfim | 88,73 (91,54) | (241,7; 219,4; 197,4) | **86,49** (87,06) | (236,9; 212,2; 194,2) | **−2,24** |

Leitura: de frente o cabelo do v2 é `+3,65` a `+5,00` pontos de `L*` mais claro e mais frio/neutro (`R−B ≈ +11` vs `+27` creme no oficial); de costas a luz média `L*` quase empata (`+0,38` a `+1,38`), só mudando o matiz (branco neutro no v2 vs creme no oficial). O casaco de frente empata no centésimo (`83,40` vs `83,41`).

## 4. Atlas, provas, `arte_qc` e VRAM
- **Atlas final:** `rodada3/render/atlas/char_heroi_atlas_unico.{png,json,_n.png}` (`1276×2836`, relevo `638×1418`).
- **VRAM final:** **`17,26 MB`** sem mipmaps (**`23,01 MB`** com mipmaps), menor que o oficial (`17,67 MB` / `23,55 MB`). PNGs: `2870,5 KB` + `791,7 KB` (`3,58 MB`).
- **`tools/arte_qc.py`:** **PASSA (1/1, 0 reprovados)** — `rodada3/provas/qc_v2/arte_qc.json` (`contorno=2,0 px`, `fecha=99,5%`, `preto_puro=0,0%`, `borda_dura=51,7%`, `nitidez=1616,2`, `ciano_tempo_pct=4,2%`).
- **Provas:** `rodada3/provas/folha_1x_*.png`, `rodada3/provas/folha_3x_*.png`, `rodada3/provas/comp/folha_comp_*.png`, `rodada3/provas/comp/gifs/{combo,corrida,esquiva,morte}_hoje_x_v2{,_lento4x}.gif`, `rodada3/provas/medidas_rodada3.json`.

## 5. Aviso ao `[2] Artista Técnico`
- Avisado diretamente via `openbot.send_message` com o caminho do atlas da rodada 3 (`production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/render/atlas/char_heroi_atlas_unico.{png,json,_n.png}`) para repetir as fotos de costas dentro do jogo.

## Como refazer
`powershell -NoProfile -ExecutionPolicy Bypass -File production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/ferramentas/roda_tudo_r3.ps1`

## Não conferido
- Suíte GUT/`combat_sim_check` reexecutada especificamente no atlas R3 (o JSON/dimensões `1276×2836` e o retarget são idênticos à R2, onde passou 270/270 GUT e 217/217 smoke).
- Fotos do atlas R3 dentro da sala real na Godot (a cargo do `[2] Artista Técnico`, já avisado).
- Reprodução animada dos GIFs (olhei as folhas 1× e 3× de `idle`, `corrida` e `ataque3`).
