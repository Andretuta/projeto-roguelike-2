# Herói 3D Fluido — Rodada 5 (Prévia pronta para aprovação antes da troca oficial)

**Data:** 01/12/2026 · **Executado por:** RESERVA · **Créditos gastos pelo RESERVA:** 0 · **Arquivos oficiais alterados:** 0 (aguardando OK do `CHEFAO COPIAS` após aprovação dos movimentos pelo usuário).

---

## 1. Resumo das 7 animações fluidas (durações e instantes de acerto 100% preservados)

| Animação | R4 -> R5 | Duração no jogo (inalterada) | qps efetivo | `actor_sprites.json` | Origem na Rodada 5 |
|---|---:|---:|---:|---|---|
| `idle` | 6 -> **12** | 1,00 s (laço) | 12,0 | `{"fps": 12, "loop": true}` | **Clipe Tripo `idle`** (ciclo suave `f=0..36..0`, sem deriva, braço direito levemente aberto nas curvas da ação para segurar a espada firme) |
| `corrida` | 8 -> **10** | 0,667 s (laço, 2 passos) | 15,0 | `{"fps": 15, "loop": true}` | **Clipe Tripo `run`** (sem deriva, tronco ereto, 10/15 = 0,667 s exatos = 2 × `_STEP_SECONDS_DEFAULT`) |
| `ataque1` | 4 -> **8** | 0,30 s (`0.07+0.08+0.15`) | 26,7 | `{"phases": [2, 2, 4]}` | Corte horizontal forehand SLERP suave (ver achado sobre `slash` abaixo) |
| `ataque2` | 4 -> **8** | 0,30 s (`0.07+0.08+0.15`) | 26,7 | `{"phases": [2, 2, 4]}` | Retorno diagonal backhand SLERP suave (encadeia no fim do `ataque1`) |
| `ataque3` / `especial` | 6 -> **14** | 0,55 s (`0.14+0.10+0.31` / `0.18+0.10+0.27`) | 25,5 | `{"phases": [4, 3, 7]}` | **Clipe Tripo `chop`** (`f=28..146`: 4q erguendo acima da cabeça, 3q descendo no ativo, 7q impacto e volta à guarda) |
| `esquiva` | 4 -> **6** | 0,22 s (`invuln 0.18`) | 27,3 | `{}` | Dash rasante SLERP suave (6q). **Clipe Tripo `dive` rejeitado:** ver abaixo |
| `morte` | 6 -> **20** | 0,80 s | 25,0 | `{"seconds": 0.8}` | **Clipe Tripo `fall`** (`f=18..56`: cambaleia, perde o equilíbrio, tomba e desaba no chão) |

### Achados importantes sobre os clipes do Tripo
1. **`slash` e `chop` são binariamente idênticos:** `heroi_capa_golpe_slash_tripo_v1_clip.glb` e `heroi_capa_golpe_chop_tripo_v1_clip.glb` têm exatamente `304.756 bytes` e o mesmo bloco binário de animação de `256.528 bytes` (`IDENTICAL=True`) — só muda o nome `"slash"`/`"chop"` no cabeçalho JSON, e ambos contêm o mesmo golpe vertical de duas mãos (`f=28..146`). Por isso o `chop` entrou no `ataque3`/Badalada (onde encaixa perfeitamente) e `ataque1`/`ataque2` ganharam arcos forehand/backhand fluidos de 8 quadros em SLERP no mesmo rig com casaco longo e espada da capa.
2. **`dive` parece mergulho de piscina com bananeira:** na inspeção quadro a quadro (`inspecao_fix/prancha_dive_fino.png`, `f=24..44`), o personagem se joga de ponta-cabeça com os braços esticados à frente (`f=27..32`) e fica vertical de cabeça para baixo com as pernas retas no ar (`f=37..42`), incompatível com espada na mão numa esquiva de 0,22 s. Seguindo a orientação do chefe, mantivemos o dash rasante aerodinâmico elevado para 6 quadros (27,3 qps).

---

## 2. Consertos visuais e de arte aplicados

1. **Casaco longo até o joelho + fivela de engrenagem:** descoberta a causa real do encolhimento na R4 — o auto-rig do Tripo vazou pesos de `L_Pinky3`, `R_Pinky3`, `L_Forearm`, `R_Forearm` e `Hand` para **14.643 vértices** das abas do casaco e do cinto, puxando o casaco inteiro para cima quando os braços se mexiam. Limpamos esses pesos cirurgicamente em `render_r5.py` (re-normalizando em `L_Thigh`/`R_Thigh`/`Pelvis`/`Waist`) e ajustamos a escala (`cabeca 1.28`, `tronco 0.96`, `perna 0.94`, `Pelvis 1.05`). O casaco voltou a cair até o joelho com as abas e a fivela dourada visíveis em todas as poses, com a mão direita fechada firme no cabo da espada.
2. **Espada no formato da capa (`capa_K_letra_veloz_salto_1280x720.png`):** lâmina reta clara (`#DDE6F5`, sem virar roxa na sala), fio ciano nas bordas, núcleo losangular ciano perto da guarda, guarda de latão larga com mostrador circular de relógio no centro, cabo de couro e ponta longa ciano emissiva (`#3FE0E8`).
3. **Cabelo branco de costas (`ne`):** a textura crua do Tripo tinha sombra cinza-escura assada na nuca (`RGB 122,115,123`, `L≈146` na R4). Adicionamos equalização pelo atributo `cabelo_tras` no shader do Blender (preservando 100% a mecha ciano e a pele). Resultado medido em `idle`: **`se` lum média `211,4`** vs **`ne` lum média `206,4`** (antes `146` vs `201`).
4. **Casaco lilás-azulado na sala (calibração de luz proposta para `actor_sprites.json`):** testada ao vivo no jogo em `previa_r5_jogo.gd` sem alterar o JSON oficial:
   - `ambient`: `"566cb2"` -> **`"7c90c2"`**; `ambient_mix`: `0.82` -> **`0.52`**; `shade_desat`: `0.35` -> **`0.12`**; `shade_contrast`: `1.12` -> **`1.05`**; `shade_gain`: `1.18` -> **`1.06`**; `light_gain`: `2.1` -> **`1.70`**; `rim_gain`: `4.0` -> **`2.8`**; `light_cap`: `1.12` -> **`1.05`**; `head_shade`: `0.45` -> **`0.38`**; `map_tint`: `0.30` -> **`0.25`**; `rim`: `{"color": "84b0f0", "alpha": 0.36, "width_px": 2}`.
   - Provado lado a lado (R4 à esquerda vs R5 à direita) na sala e colado na lanterna (`fotos-jogo-r5-opengl3/02, 03, 06, 07`): casaco lê **marfim levemente frio** na sala, aquece sob a lanterna **sem estourar** (`claro_pct` = `0,03%` sala / `0,06%` lanterna) e a espada lê clara/ciano em vez de roxa.

---

## 3. Resposta sobre as duas "nuvens brancas com estrela" (`rodada4/fotos-autoplay-hero/heroi-close-5-ataque3.png`)

**Não são nuvens de efeito (`combat_fx.gd` não foi tocado):**
- As duas "nuvens brancas" são as **silhuetas de dois inimigos `corda_curta` piscando em branco puro** no quadro de impacto (`hitstop`) do `ataque3` — é visível a chave de corda no topo da cabeça e a garra lateral. Isso vem de `Enemy._update_sprite` -> `ActorSprite.set_flash(is_flashing())` -> `src/shaders/actor_sprite.gdshader` linhas 176 (`rgb = mix(rgb, vec3(1.0), flash)`) e 217 (borda externa também virando branca).
- As duas estrelas brancas de 8 pontas são a faísca antiga `CombatFx._draw_spark(..., heavy=true)` (`src/gameplay/combat_fx.gd:107-116`).
- O disco marrom com aro escuro no centro do inimigo da esquerda é `CombatFx._draw_burst` (`src/gameplay/combat_fx.gd:119-125`), disparado porque o `ataque3` matou esse inimigo naquele quadro.

---

## 4. Peso em disco e memória de vídeo (antes R4 vs depois R5 — `peso_r5.json`)

| Cenário (herói, `se` + `ne`) | Quadros cor | Maior textura | PNG em disco | WebP sem perda (`.pck`) | WebP cor q90 + `_n` sem perda | Memória de vídeo (VRAM) |
|---|---:|---|---:|---:|---:|---:|
| **Antes — R4 atual no jogo** (faixas 256 inteiras + relevo cheio) | 76 | 2048×256 | 2,58 MB (`ctex` 5,54 MB) | ~1,9 MB | — | **38,00 MB** |
| **R5 sem otimização** (grade 256 + relevo cheio) | **156** (+105%) | 3584×256 (`morte` 2560×512) | 5,18 MB | ~4,1 MB | — | 78,00 MB |
| **R5 grade `<=4096` + relevo 1/2 res** | **156** | 3584×256 (`morte` 10×2 = 2560×512) | 3,14 MB | 2,44 MB | — | 48,75 MB |
| **R5 atlas recortado por tira + relevo 1/2 res** | **156** | 1292×160 | 3,18 MB | 2,45 MB | — | 14,52 MB |
| **R5 atlas recortado ÚNICO + relevo 1/2 res (RECOMENDADO)** | **156** | **1020×2884** (`_n` **510×1442**) | **3,17 MB** | **2,54 MB** | **1,49 MB** | **14,03 MB (−63% vs R4!)** |

- Especificação pronta para o `[2] Programador Líder` integrar o atlas recortado (ou grade) em `src/gameplay/actor_sprite.gd` sem mudar 1 linha do `actor_sprite.gdshader`: [espec_formato_atlas_programador_lider.md](espec_formato_atlas_programador_lider.md).

---

## 5. Validação executada

- **`arte_qc.py` nas 28 tiras em grade R5 (`tiras_grade/`):** **28/28 PASS** (`heroi` 14/14, `mapa de normais` 14/14; mediana contorno `2,0 px`, fecha `100%`, preto puro `0%`, tinta B−R `+10,9`, nitidez `1850,5`, borda dura `56,1%`, degradê `27,6%`, margem `8,5 px`).
- **Mapa de normais em 1/2 resolução (`atlas_recortado/char_heroi_atlas_unico_n.png`, `510×1442`):** **100,0%** dos vetores normalizados (`|v| ∈ [0.993, 1.006]`), validado ao vivo no shader real da Godot.
- **`arte_qc.py --tela --nivel 1` nas fotos R5 no jogo:** **3/3 PASS** (`0` reprovadas; `claro_pct` `0,03%–0,06%`).
- **Capturas escondidas no jogo (`tools/run_hidden.py`, `janelas_na_tela=0 pegou_foco=nao`):** `opengl3` (16 fotos, 117 draw calls) e `opengl3_angle` (16 fotos, 117 draw calls, visualmente idênticas), provando alinhamento do atlas recortado com e sem `flip_h` (`sw`), relevo 1/2 res e luz na sala/lanterna.
- **Suíte automatizada (headless):** `combat_sim_check` **187/187 PASS**, `audio_check` **90/90 PASS**, `controle_xbox_check` **26/26 PASS**, `pacote_check` **PASS**, GUT **88/88 (374 asserts) PASS**.

---

## 6. Índice de prévias em `production/qa/tripo-heroi/rodada5/`

- **Folha geral:** `folha_geral_r5.png`
- **Folhas individuais (todos os quadros `se` e `ne`):** `folhas/folha_{idle,corrida,ataque1,ataque2,ataque3,esquiva,morte}_r5.png`
- **GIFs animados no tempo real do combate:** `gifs/previa_{idle,corrida,ataque1,ataque2,ataque3,esquiva,morte}_r5.gif`
- **Fotos no jogo (R4 vs R5 lado a lado + ações):** `fotos-jogo-r5-opengl3/` e `fotos-jogo-r5-angle/`
- **Prova da rejeição do `dive`:** `inspecao_fix/prancha_dive_fino.png`
- **Atlas recortado + relevo 1/2 res:** `atlas_recortado/char_heroi_atlas_unico.{png,json}` e `char_heroi_atlas_unico_n.png`
- **Tiras em grade `<=4096`:** `tiras_grade/`

---

## 7. O que não deu para conferir

- Exportação Web real (`.pck` no navegador/WebGL 2), sensação jogando ao vivo com teclado/controle e a troca definitiva dos arquivos em `assets/` / `actor_sprite.gd` (retida de propósito até o OK do `CHEFAO COPIAS` após mostrar as folhas e GIFs ao usuário).
