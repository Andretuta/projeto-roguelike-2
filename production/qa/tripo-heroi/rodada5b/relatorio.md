# Herói 3D — Rodada 5b (refino) + fechamento do Item 2 (Rodada 5 oficial no jogo)

## 1. Item 1 e Item 2 — Rodada 5 oficial no jogo (CONCLUÍDOS)
- **Item 1:** os 3 arquivos do atlas recortado da Rodada 5 (`char_heroi_atlas_unico.png`, `char_heroi_atlas_unico_n.png`, `char_heroi_atlas_unico.json`) foram copiados para `assets/art/characters/` e ligados no jogo pelo `[2] Programador Líder` (`src/gameplay/actor_sprite.gd` e `assets/data/actor_sprites.json` com `ambient_mix: 0.45`, `light_cap: 1.12`, `rim: 84b0f0 / alpha 0.36 / width_px 2`).
- **Item 2 (após o aviso do `[2] Programador Líder`):**
  - As 28 tiras R4 (`char_heroi_*_256.png`) e seus 28 `.import` (56 arquivos ao todo) foram movidos para `assets/art/characters/antigo/heroi_3d_r4_2026-12-01/` (nada apagado; `antigo/heroi_2d_backup_2026-12-01/` mantido intacto com 48 arquivos).
  - `python -I tools/arte_qc.py` nos 15 arquivos ativos de `assets/art/characters/`: **15/15 PASSAM (0 reprovados)** (`heroi` 1/1, `mapa de normais` 1/1, `corda-curta` 7/7, `atirador` 6/6).
  - Testes headless após o arquivamento das 28 tiras R4:
    - `combat_sim_check`: **187/187 PASSOU**
    - `audio_check`: **90/90 PASSOU**
    - `controle_xbox_check`: **26/26 PASSOU**
    - `pacote_check`: **PASSOU**
    - **GUT**: **10 scripts, 101/101 testes, 3094 asserts, 0 falhas**
  - Fotos reais no jogo (`--autoplay=hero`, janela oculta, `janelas_na_tela=0 pegou_foco=nao`) após arquivar as tiras R4:
    - `opengl3`: `production/qa/tripo-heroi/rodada5/fotos-pos-arquivo-r5-opengl3/` — `FIM: OK`, **VRAM personagens 23,0 MB** (GPU total 70,5 MB), GPU 1,66 ms, CPU 1,51 ms, `draw_calls 172`.
    - `opengl3_angle`: `production/qa/tripo-heroi/rodada5/fotos-pos-arquivo-r5-angle/` — `FIM: OK`, média 6,67 ms (pior 15,2 ms, 0 quadros > 20 ms), VRAM personagens 23,0 MB.

---

## 2. Rodada 5b — todos os ajustes pedidos (APROVADA e trocada no jogo oficial)

Após aprovação do `CHEFAO COPIAS`, o atlas da Rodada 5b entrou oficialmente em `assets/art/characters/` (ver seção 4).

### O que mudou ponto a ponto (5 itens do chefe + 4 do Diretor de Arte)
| Item | Problema na R5 | Correção na 5b | Prova |
|---|---|---|---|
| **(a) `esquiva ne`** | Costas altas/estáticas no dash | Tronco inclinado rasante (~52°), perna traseira esticada e abertura de `yaw ne` (-24° -> 111°) | `folhas/folha_esquiva_r5b.png`, `gifs/previa_esquiva_r5b.gif`, `fotos-jogo-r5b-opengl3/13b-r5b-esquiva-ne.png` |
| **(b) `ataque1` e `ataque2 ne`** | Tronco duro e braço esquerdo em T | Torção real de `Hip + Waist + Spine01 + Spine02`, passo largo, braço esquerdo em contra-peso dobrado (zero T) e `yaw ne` -22°; `ataque2 ne` q3 subiu de 16,5% (toco) para 83,0% de lâmina visível | `folhas/folha_ataque1_r5b.png`, `folhas/folha_ataque2_r5b.png`, `10-r5b-ataque1-ativo-ne.png`, `10b-r5b-ataque2-ativo-ne.png` |
| **(c) `ataque1 se` ATIVO 02-03** | Lâmina encurtada apontando para a câmera (toco na foto 09) | Vetores de lâmina calculados no plano da câmera: q2 `(0.94, 0.16, -0.31)` = 90,2% diagonal no `se` (sem fincar no chão) e q3 `(0.42, 0.72, 0.55)` = 97,6% no `se` / 89,7% no `ne` | `09-r5b-ataque1-ativo1-se.png`, `09b-r5b-ataque1-ativo2-se.png`, `folhas/folha_ataque1_r5b.png` |
| **(d) `idle` + Dir. Arte (3) espada** | Pose reta de manequim e ponta da espada descendo abaixo das botas | Base aberta de guarda de combate com joelhos dobrados, braço esquerdo em guarda ativa e espada diagonal cuja ponta para claramente **acima da linha das botas** (`ymax = 224` nas botas) | `02-sala-lado-a-lado-se-perto.png` (R5 esq vs R5b dir), `03-sala-lado-a-lado-ne-costas-perto.png`, `folhas/folha_idle_r5b.png` |
| **(e) `ataque3`** | Tronco e cabeça demoravam a levantar na recuperação | Curvas e quadros de recuperação (`k=8..13`) sobem tronco e cabeça cedo, mantendo duração exata `0,55 s` e fases `[4, 3, 7]` (serve também para Badalada) | `folhas/folha_ataque3_r5b.png`, `12b-r5b-ataque3-rec2-se.png`, `12c-r5b-ataque3-rec4-se.png` |
| **Dir. Arte (1) mecha ciano** | Sumia em `morte` (`se` q5..19, `ne` q8..19) e quase zerava em `corrida` (`se` q0, q5) | Detecção por razão de matiz + crista estreita da mecha com sombreamento toon em 2 tons (`#22B0CC` -> `#48ECF4`): presente em **todos os 156 quadros** (`corrida se` min 93 px; `morte se` min 28 px; `morte ne` min 12 px) | `folhas/folha_morte_r5b.png`, `folhas/folha_corrida_r5b.png`, `15-r5b-morte-chao-se.png`, `checa_mecha_5b.json` |
| **Dir. Arte (2) casaco marfim** | Lia cinza neutro escuro `RGB (175,169,175)` na R5 | Luz exata do Diretor de Arte (`ambient 7c90c2`, `ambient_mix 0.45`, `light_cap 1.12`): casaco mede **p75 `RGB (195, 194, 192)`** na sala (`02`) e **p75 `RGB (196, 186, 185)`** perto da lanterna (`06`), sem lilás e sem estourar (`claro_pct = 0,07%–0,11%`, bem abaixo de 2%) | `02-sala-lado-a-lado-se-perto.png`, `06-lanterna-lado-a-lado-se-perto.png`, `medicao_casaco_5b.json` |
| **Dir. Arte (4) halo azul** | Conferir se `rim 84b0f0 / alpha 0.36 / width_px 2` gera halo azul grosso | Verificado lado a lado com o `corda_curta` nas capturas do jogo (`02`, `03`, `heroi-close-8-costas-ne.png`): o contorno luminoso do herói é mais discreto que o do `corda_curta`, sem halo espesso | `02-sala-lado-a-lado-se-perto.png`, `03-sala-lado-a-lado-ne-costas-perto.png` |

---

## 3. Peso, QC e provas técnicas da Rodada 5b
- **Atlas único recortado (`atlas_recortado/`):**
  - Cor: `char_heroi_atlas_unico.png` (`1012×3264`) + `char_heroi_atlas_unico.json` (`trimmed_atlas_v1`, 156 quadros `se`+`ne`)
  - Relevo 1/2x: `char_heroi_atlas_unico_n.png` (`506×1632`) — **100,00% vetores unitários** (`mag` 0,994–1,006)
  - Peso: **`3,31 MB` PNG** (`2,73 MB` WebP sem perda), **`15,75 MB` VRAM** (−58,6% vs os `38,00 MB` da R4, com mais que o dobro de quadros: 156 vs 76).
- **`arte_qc.py` nas 28 tiras-grade (`tiras_grade/*_256.png`):** **28/28 PASSAM, 0 reprovados** (`contorno_px 2.0`, `fecha 100%`, `tinta_preto_puro 0%`, `borda_clara 0%`, `margem_px 5.0`).
- **`arte_qc.py` no atlas recortado (`atlas_recortado/`):** **2/2 PASSAM, 0 reprovados**.
- **`arte_qc.py --tela --nivel 1` nas fotos reais do jogo (`01` e `05` nos 2 drivers):** **4/4 PASSAM, 0 reprovados** (`claro_pct` 0,07%–0,11%).
- **Drivers testados em janela oculta (`run_hidden: saida=0 janelas_na_tela=0 pegou_foco=nao`):**
  - `opengl3`: `fotos-jogo-r5b-opengl3/` (22 fotos, `draw_calls 117`, `FIM: OK`)
  - `opengl3_angle`: `fotos-jogo-r5b-angle/` (22 fotos, `draw_calls 117`, `FIM: OK`)
- **Folhas e GIFs (tempo real de combate):**
  - `folha_geral_r5b.png`
  - `folhas/folha_{idle,corrida,ataque1,ataque2,ataque3,esquiva,morte}_r5b.png`
  - `gifs/previa_{idle,corrida,ataque1,ataque2,ataque3,esquiva,morte}_r5b.gif`
  - Tempos de `combat_hero.json` e `actor_sprites.json` mantidos 100% intactos.

---

## 4. Troca oficial da Rodada 5b no jogo + medida real do pé (CONCLUÍDO)

### Troca de arquivos e `.import`
- **Arquivamento R5:** os 3 arquivos anteriores da Rodada 5 (`char_heroi_atlas_unico.png`, `char_heroi_atlas_unico_n.png`, `char_heroi_atlas_unico.json`) foram movidos (nada apagado) para `assets/art/characters/antigo/heroi_3d_r5_2026-12-01/`.
- **Entrada da 5b:** os 3 arquivos de `production/qa/tripo-heroi/rodada5b/atlas_recortado/` entraram em `assets/art/characters/` com os mesmos nomes e foram reimportados via `godot --headless --path . --import` (`IMPORT_EXIT=0`).
- **`.import` conferidos antes e depois:** ambos mantiveram `mipmaps/generate=false` e `compress/mode=0` exatamente como o `[2] Programador Líder` deixou. Textura confirmada em execução: `[1012, 3264]`.
- **Código e JSON intocados:** `src/gameplay/actor_sprite.gd` e `assets/data/actor_sprites.json` não precisaram de nenhuma alteração (`ambient_mix 0.45`, `light_cap 1.12`, `rim 84b0f0 / alpha 0.36 / width_px 2` já entregam o marfim medido sem estourar).

### Resultado da suíte após a troca
- `arte_qc.py` no atlas 5b oficial: **2/2 PASSAM (0 reprovados)**; em todos os 15 arquivos ativos de `assets/art/characters/`: **15/15 PASSAM (0 reprovados)**.
- `combat_sim_check`: **187/187 PASSOU**
- `pacote_check`: **PASSOU**
- `audio_check`: **90/90 PASSOU**; `controle_xbox_check`: **26/26 PASSOU**
- **GUT**: **10 scripts, 101/101 testes, 3094 asserts, 0 falhas**
- **Fotos reais com o código oficial (`--autoplay=hero`, janela oculta `janelas_na_tela=0 pegou_foco=nao`):**
  - `opengl3` (`fotos-oficial-5b-opengl3/`): `FIM: OK`, média `6,04 ms` (pior `12,7 ms`, `0/1177` > 20 ms), GPU `2,01 ms`, CPU `1,03 ms`, `draw_calls 172`, **VRAM personagens `24,8 MB`** (GPU total `72,7 MB`).
  - `opengl3_angle` (`fotos-oficial-5b-angle/`): `FIM: OK`, média `5,65 ms` (pior `11,6 ms`, `0/1243` > 20 ms), CPU `2,53 ms`, `draw_calls 172`, **VRAM personagens `24,8 MB`**.
  - `arte_qc.py --tela --nivel 1` nas 12 fotos de jogo de cada driver: **11/12 PASSAM** em `opengl3` e **11/12 PASSAM** em `opengl3_angle` (`claro_pct` `0,10%–0,37%`, todas as fotos de câmera do jogo e combate passam; a única reprovação é `heroi-close-1-parado.png` com `pedra_luz 13,9` vs mínimo `14,0` por causa do zoom 2× com o texto de abertura `DIA 4.381.` escurecendo a pedra — igual já ocorria na R5).

### Medida real do pé em linha reta (`medida_pe_5b.json` e `medida_pe_5b_prova.png`)
Medida feita no `CombatRoom` real com `Hero` + `ActorSprite` reais (`opengl3`, textura `[1012, 3264]`), andando em linha reta no eixo `se` (`move = (1, 0)`) por `0,80 s` e disparando `ataque1` completo (`q0..q7`), isolando os pixels das botas marrons (sem contar a ponta ciano da espada):

- **`corrida` em linha reta (12 quadros medidos = 1,2 ciclo a 15 qps):**
  - **Altura do pé relativa ao pivô (`dy_pivo`):** **`−14,0` a `−2,0 px`** (`−2 px` nas pisadas de contato `q2`, `q5`, `q7` — pé assentado na linha do chão; até `−14 px` no ar em `q1`, `q6`, sem jamais afundar).
  - **Posição da sola na tela (`1280×720`):** `q0 (960, 609)` → `q1 (984, 605)` → `q2 (1001, 620)` → `q3 (976, 611)` → `q4 (1003, 620)` → `q5 (989, 624)` → `q6 (999, 612)` → `q7 (1011, 624)` → `q8 (987, 617)` → `q9 (1008, 622)`.
  - **Escorregamento real medido:** o herói anda a **`278,3 px/s`** (`18,55 px/quadro` a 15 qps = **`185,5 px` por ciclo** de 10 quadros), enquanto a abertura máxima real entre as duas botas no sprite é **`54,7 px`** (~`109,4 px` de passada visual para 2 passos). A razão é **`1,70×`**, e o deslocamento médio da bota de apoio no mundo ficou em **`18,08 px/quadro`** (`9,84–23,51 px/q`) — ou seja, **há escorregamento moderado na corrida (~1,7×)** porque o clipe roda a `15 qps` para uma velocidade de chão de `278,3 px/s`.
  - **Sugestão de ajuste futuro (sem refazer arte):** subir `corrida.fps` em `assets/data/actor_sprites.json` de `15` para `22–24 qps` (e ajustar `dust.step_seconds` se desejado) reduz o avanço por ciclo para ~`116–126 px`, quase `1:1` com a passada visual de `109,4 px`.
- **`ataque1` saindo da corrida (todos os 8 quadros `q0..q7`):**
  - **Altura do pé relativa ao pivô (`dy_pivo`):** **`−6,0` a `−2,0 px`** (botas cravadas no chão durante todo o golpe).
  - **Posição da sola na tela:** `q0 (989, 620)` → `q1 (1008, 619)` → `q2 (1025, 620)` → `q3 (1022, 616)` → `q4 (973, 618)` → `q5 (959, 616)` → `q6 (946, 614)` → `q7 (947, 611)`.
  - **Escorregamento / passo:** deslocamento médio da bota de apoio = **`6,15 px/quadro`** (`1,82 px` no preparo `q0→q1`; passo de avanço de `19,56 px` em `q1→q2` casando quase `1:1` com o impulso real do golpe de **`18,6 px`** no mundo; recuperação `q4→q7` bem firme em `1,80–3,93 px/quadro`).

### O que não deu para conferir
- Teste jogado manualmente por humano (controle/teclado ao vivo) e medição de pé nas diagonais `ne`/`no`/`sw` (medição de pé feita na direção `se` em linha reta, conforme pedido).

