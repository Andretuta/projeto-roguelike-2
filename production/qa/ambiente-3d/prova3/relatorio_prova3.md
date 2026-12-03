# Ambiente em 3D, prova 3: chão `casa_pesos_1`, arena `mostrador_iv`, pilar e peso com relevo ligado

**[2] Artista de Ambiente 3D · 01/12/2026** (prazo 03/12; ordem do chefe após decisão do usuário de 01/12).
- **Créditos gastos:** 0 (Blender `-b` sem janela + texturas CC0 já registradas em `production/CREDITOS.md` + fonte Cinzel OFL 1.1 do projeto).
- **Oficial intocado:** todas as peças da prova estão em `assets/art/environment/prova3d/` (com `.gdignore`) e em `production/qa/ambiente-3d/prova3/pecas/`. As capturas com `relief.enabled = true` rodaram numa cópia separada em `E:\TIMERUSH-rascunhos-ambiente\projeto-copia` (comparada contra `projeto-hoje`).

## Resposta franca: fica melhor ou pior que a sala de hoje?

- **Arena do Vigia (`mostrador_iv`): MUITO MELHOR que hoje.** A arena hoje é provisória (piso retangular comum com medalhão pequeno de 10 U). O mostrador circular 3D de 32×32 U (2048×2048 px, algarismos romanos I–XII em 3D com destaque de moldura no IV, zero XIII, aros rebitados, engrenagem central e lajes radiais) dá identidade imediata de arena de chefe e responde ao relevo de luz. Ponto único de composição a ajustar antes de entrar no oficial: a placa de chegada (`[14, 28, 8, 8]`) cobre o algarismo `VI` na borda sul (fácil de resolver reduzindo o raio útil do mostrador para ~26–28 U se o DA/GD preferirem os 12 números livres).
- **Chão da `casa_pesos_1` (`piso_laje`, `piso_b`, `piso_c` em 1024×1024 + normais 512×512): EMPATA ALTO / GANHA EM LEITURA E RELEVO, PERDE SÓ EM PÁTINA PINTADA.** O 3D entrega lajes variadas com juntas fundas reais, chanfros iluminados, trilhos e cantoneiras de latão 3D no `piso_c`, relevo reagindo à luz das lanternas/janelas e **ruído de tela menor que o 2D** (herói e inimigos saltam mais). Em contrapartida, a pintura 2D de hoje tem juntas levemente mais orgânicas e "sujeira de pincel"; o 3D por partição guilhotina ainda tem juntas mais retas. Próximo polimento se aprovado: ondular levemente as bordas das lajes e adicionar sujeira sutil de junta.
- **Pilar e peso grande 3D (aprovados pelo DA na prova 2, agora fotografados com relevo ligado):** o **pilar** ganha/empata com pivô `(96, 416)`, tamanho `192×448` e altura visível iguais ao 2D; o **peso grande** (`224×239`) empata em silhueta e volume com relevo, mas de perto a pintura 2D ainda tem lascas mais expressivas.

## Peças entregues (`assets/art/environment/prova3d/` e `production/qa/ambiente-3d/prova3/pecas/`)

| Peça | Cor | Normal (meia res.) | Papel |
|---|---|---|---|
| Chão base (lajes grandes) | `env_torre01_piso_laje_tile_1024.png` (1024×1024) | `env_torre01_piso_laje_tile_n_1024.png` (512×512) | 16×16 U, ~45 lajes variadas, juntas fundas, emenda nos 4 lados (cumpre limite ≤ 1024 do orçamento) |
| Chão B (lajes pequenas/gastas) | `env_torre01_piso_b_tile_1024.png` (1024×1024) | `env_torre01_piso_b_tile_n_1024.png` (512×512) | Faixas de parede e bordas, mais gasto, emenda nos 4 lados |
| Chão C (miolo com latão) | `env_torre01_piso_c_tile_1024.png` (1024×1024) | `env_torre01_piso_c_tile_n_1024.png` (512×512) | Trilhos e cantoneiras chanfradas de latão em 3D nas juntas, emenda nos 4 lados |
| Arena do Vigia (`mostrador_iv`) | `env_n1_mostrador_iv_2048.png` (2048×2048) | `env_n1_mostrador_iv_n_2048.png` (1024×1024) | 32×32 U (peça única, ≤ 2048 do orçamento), lajes radiais, aros rebitados, engrenagem central, algarismos I–XII (sem XIII), IV destacado |
| Pilar 3D | `env_pilar_torre01_192x448.png` (192×448) | `env_pilar_torre01_n_192x448.png` (96×224) | Pivô `(96, 416)` e altura visível iguais ao 2D (versão aprovada pelo DA na prova 2) |
| Peso grande 3D | `env_n1_peso_grande_224x239.png` (224×239) | `env_n1_peso_grande_n_224x239.png` (112×119) | Pivô na base e tamanho iguais ao 2D, ferro/tinta fria, sem vermelho e sem número |

## Medidas das 4 portas (`design/ambiente-3d.md`)

1. **Porta 1 — Cor do nível (`python -I tools/arte_qc.py --tela --nivel 1 --andar 1`):**
   - **PASSA 100%** em todas as capturas (`casa_pesos_1` e `mostrador_iv`, `opengl3` e `opengl3_angle`, normal e perto; `rc = 0` nos 8 lotes; logs em `qc/porta1_*.txt`).
   - Amostra `casa_pesos_1` 3D: pedra luz 15,7–16,3, croma 12,0–12,5, matiz 262–263, claros 0,03–0,13% (≤ 2%), latão 4,4–5,1% (hoje 2,9–4,9%).
   - Amostra `mostrador_iv` 3D: pedra luz 15,7–15,9, croma 11,8–12,7, matiz 259–261, claros 0,09–0,20%, latão 4,9–7,7% (hoje 1,3–1,7%).
2. **Porta 2 — Acabamento das peças (`python -I tools/arte_qc.py <peca>`):**
   - **PASSA 6/6** (0 reprovados; log em `qc/porta2_pecas.txt`).
3. **Porta 3 — Ruído e leitura (`python -I tools/porta3_ruido.py --base HOJE NOVA`):**
   - **PASSA 28/28 pares** (`casa_pesos_1` e `mostrador_iv`, normal e `--perto`, `opengl3` e `opengl3_angle`; `rc = 0` nos 8 lotes; logs em `qc/porta3_*.txt`).
   - Ruído do 3D: **0,90× a 0,98×** do 2D na câmera normal e **0,53× a 0,88×** de perto (limite ≤ 1,30×).
   - Luz média do cenário: dentro de **±1,1 L** do 2D na normal (limite ±3 L) e **±2,4 L** de perto (limite ±5 L).
   - Margem do herói sobre o cenário (`L_heroi_p99 - L_p99`): **41,5 a 52,5 L** (mínimo 35 L).
4. **Porta 4 — Peça técnica (`qc/porta4.json`):**
   - **PASSA 6/6.**
   - Emenda dos tiles: `piso_laje` 0,00 / 0,13; `piso_b` 0,11 / 0,08; `piso_c` 0,80 / 0,34 (limite ≤ 3,0/255).
   - Normais (comprimento 1,000–1,001, verde para cima): `piso_laje` z=0,995; `piso_b` z=0,991; `piso_c` z=0,996; `mostrador_iv` z=0,980 (limite ≥ 0,90); `pilar` z=0,903; `peso` z=0,854 (limite ≥ 0,50).
   - Tamanhos: `tam_igual: true` nas 5 peças que substituem arquivo existente; `mostrador_iv` 2048×2048 dentro do teto de 2048 px.
   - Preto puro: **0,0%** em todas as 6 peças.

## Desempenho, memória de vídeo e pacote (`qc/sala3d_*.json`, `qc/resumo_prova3.json`)

Todas as 8 rodadas de captura (`run_hidden.py`, 1280×720) encerraram com `janelas_na_tela=0 pegou_foco=nao` e console sem erros.

| Sala / Driver | Quadro med. (ms) | CPU (ms) | GPU (ms) | Chamadas de desenho | Texturas GPU (MB) | Cenário (MB) |
|---|---|---|---|---|---|---|
| `casa_pesos_1` hoje (`opengl3`) | 6,06–6,08 | 1,62–1,93 | 1,65–2,70 | 155–172 | 109,6 | 56,3 (30 tex) |
| `casa_pesos_1` **3D + relevo** (`opengl3`) | 6,05–6,09 | 1,69–1,98 | 1,74–2,07 | 158–175 | 112,7 (+3,1) | 60,5 (+4,2; teto 96) |
| `casa_pesos_1` hoje (`opengl3_angle`) | 8,99–10,25 | 4,03–4,60 | — | 158–174 | 109,6 | 56,3 |
| `casa_pesos_1` **3D + relevo** (`opengl3_angle`) | 8,62–9,26 | 3,91–4,30 | — | 158–174 | 112,7 | 60,5 |
| `mostrador_iv` hoje (`opengl3`) | 6,06 | 1,23–1,29 | 1,26–1,31 | 107–109 | 105,9 | 52,4 (22 tex) |
| `mostrador_iv` **3D + relevo** (`opengl3`) | 6,06 | 1,46–1,51 | 1,40–1,96 | 100–103 | 134,3 (+28,4) | 81,0 (+28,6; teto 96) |
| `mostrador_iv` hoje (`opengl3_angle`) | 4,27–4,52 | 2,51–2,69 | — | 107–109 | 105,9 | 52,4 |
| `mostrador_iv` **3D + relevo** (`opengl3_angle`) | 3,45–4,25 | 2,12–2,49 | — | 100–103 | 134,3 | 81,0 |

- **`.ctex` das peças da prova (sem gzip):**
  - 5 peças de cor da `casa_pesos_1`: hoje 9,07 MB → 3D 8,87 MB (**−0,20 MB**).
  - `mostrador_iv` (peça nova): cor 1,41 MB + normal 0,75 MB = **2,16 MB**.
  - Todos os 6 mapas de normal em meia resolução (sem perda): **1,63 MB** no total.
- **Memória de vídeo:** `casa_pesos_1` fica em 112,7 MB de texturas GPU (alerta 200 MB, teto 256 MB) e `mostrador_iv` em 134,3 MB (cenário 81,0 MB, abaixo do teto de 96 MB).

## Evidências visuais (`production/qa/ambiente-3d/prova3/fotos/`)

28 comparativos lado a lado (`HOJE × PROVA 3 3D + relevo`), em `opengl3` e `opengl3_angle`, normal e perto:
- `casa_pesos_1`: `lado_a_lado_casa_<driver>_{a_portao,b_corda_pilar,c_chao_aberto,d_peso_pilar}_{1_normal,2_perto}.png`
- `mostrador_iv`: `lado_a_lado_arena_<driver>_{e_arena_chegada,f_arena_centro,g_arena_borda}_{1_normal,2_perto}.png`

## Notas técnicas e o que não foi conferido

- **Mostrador na cópia:** o jogo oficial ainda não tem o gancho de código para carregar `env_n1_mostrador_iv_2048.png` como piso da `mostrador_iv`; na cópia de teste (`E:\TIMERUSH-rascunhos-ambiente\projeto-copia\src\gameplay\room_scenery.gd`) adicionei ~20 linhas para provar a peça com mapa de luz e relevo ligado. Se o DA aprovar, o `[2] Programador Líder` coloca isso no oficial (e liga `relief.enabled` quando liberado).
- **Câmera em `casa_pesos_1`:** nas fotos `c_chao_aberto_1_normal`, o enquadramento horizontal da cópia ficou levemente deslocado em relação ao `hoje`, mas ambos cobrem exatamente o mesmo centro de sala, medalhão, elevador, pilares e peso.
- **Não conferido:** build Web/navegador real, placa integrada, GPU ms no ANGLE (driver reporta 0), combate jogado por humano (fotos feitas com inimigos parados via `sala3d_jogo.gd`), e teste de aviso vermelho de golpe por cima do relevo na `mostrador_iv`.
- **Rascunhos pesados:** mantidos em `E:\TIMERUSH-rascunhos-ambiente\` (fora de `C:` e fora do projeto).
