# Herói 3D efetivo no jogo + integração com ambiente e paralaxe (Rodada 4)

**Data:** 01/12/2026 · **Executado por:** RESERVA (cobertura enquanto `[2] Artista Técnico`, `[2] Ilustrador` e `[2] Release Manager` estão no limite de uso) · **Créditos pagos gastos:** 0.

## 1. Diagnóstico do que fazia o 3D destoar do ambiente

1. **Herói ainda em 2D no jogo:** a Rodada 3 existia apenas em teste lado a lado (`idle` 1 quadro + `corrida` 8 quadros), fora de `assets/art/characters/`.
2. **Pés abaixo do pivô e corrida baixa:** na Rodada 3, a projeção isométrica a 30° fazia os pés caírem 6–17 px abaixo do pivô `y=224`, descolando o herói da sombra; além disso, a corrida tinha 128 px (contra 143 px do 2D), baixando a cabeça para fora de `head_px` (`[98, 110]`).
3. **Duplo escurecimento azulado no casaco:** o shader toon do Blender já aplicava sombra azulada `(0.64, 0.69, 0.86)` e o `actor_sprite.gdshader` multiplicava por `#566cb2` (`ambient_mix = 0.9`, `shade_contrast = 1.2`) de novo, deixando o marfim cinza-azulado.
4. **Normais 3D subaproveitadas:** as normais cruas do Blender tinham `|xy| = 0,66` (e faces traseiras invertidas nas abas do casaco, `minB = 0,024`) contra `|xy| = 0,81` do Laigter 2D, recebendo metade do contorno quente das lanternas no `actor_sprite.gdshader` (`light_band: [0.5, 0.85]`).
5. **Objetos do cenário sem luz da sala nem sombra de apoio:** em `combat_world.gd`, pilares e `SceneryProp` (`peso_grande`, `caixote`, `monte_corda`, `contrapeso`) recebiam apenas `tint` fixo (sem `RoomLightMap`), `SceneryProp` não desenhava sombra no chão e `room_scenery.gd` usava raio fixo `0.55 U` no `light_map` mesmo para `peso_grande` (`1.2 U`).
6. **Bugs reais de paralaxe:**
   - **Janelas (`room_scenery.gd:325`):** `uv = point / _view_scale + base - center * _view_parallax` com `_view_parallax = 0.08` fazia a vista externa andar **92% da câmera na tela** (colada no vidro) em vez de **8%** (`TIME.md`, linha 168).
   - **Relevo de parede (`wall_relief.gd:258`):** nas bordas da tela o `lean` chegava a `0,27 * depth`, acima da folga `0,20 * depth + 3` do polígono, podendo recortar engrenagens/portões; e `combat_world.gd` não chamava `set_view_center(camera.center)` no primeiro quadro após `camera.snap_to`.
   - **`TowerBackdrop` (`tower_backdrop.gd`):** o `CanvasLayer` filho `"Front"` não sincronizava `visible` com o `CanvasLayer` pai.

## 2. O que foi corrigido e efetivado

- **Herói 3D completo em produção (`assets/art/characters/char_heroi_*.png`, 28 arquivos, 2,58 MB total):**
  - 7 animações em `se` e `ne` + mapas de normais `_n_256.png`: `idle` (6q), `corrida` (8q), `ataque1` (4q), `ataque2` (4q), `ataque3` (6q, usada também pela Badalada), `esquiva` (4q) e `morte` (6q, substitui a queda improvisada do código).
  - Backup intacto das 24 tiras 2D anteriores em `assets/art/characters/antigo/heroi_2d_backup_2026-12-01/`.
  - Pipeline em `production/qa/tripo-heroi/rodada4/ferramentas/` (`render_r4.py`, `pos_r4.py`, `folha_r4.py`): EEVEE TAA=16, `filter_size=1.5`, interpolação Cubic, contorno SDF 4× de 2,0 px `#0B0C16` (sem Solidify), redução float32 pré-multiplicada em `Image.LANCZOS`, ancoragem exata de pés em espaço de câmera (`y=224`, altura ~141–148 px), albedo marfim quente, `Backfacing` corrigido nas normais e curvatura XY calibrada (`1.32×`, `|xy| ≈ 0,77–0,81`, `minB = 0,56`).
- **Calibração da luz do herói (`assets/data/actor_sprites.json`):** `light_band: [0.32, 0.78]`, `ambient_mix: 0.82`, `shade_contrast: 1.12`, `shade_desat: 0.35`, `light_gain: 2.1`, `rim_gain: 4.0`, `light_cap: 1.12`, `head_px: [96, 112]`, `head_shade: 0.45`, `shade_gain: 1.18`.
- **Paralaxe e integração do ambiente:**
  - `src/gameplay/room_scenery.gd`: paralaxe horizontal real nas janelas (`(1.0 - _view_parallax)` ancorado em `_room_center`, Y limitado em `±54 px` para não cruzar emenda da textura 512 px); `lean` de `WallRelief`/`WallMachine` limitado em `0.26`; `_prop_radii` real no `_light_map.add_solid`.
  - `src/gameplay/wall_relief.gd`: folga `_fit()` ampliada para `_depth * 0.45 + 6.0`.
  - `src/gameplay/scenery_prop.gd`: sombra de contato e projetada (`draw_ground`).
  - `src/gameplay/combat_world.gd`: `set_view_center` após `camera.snap_to`; `_props` em `ground_drawables()`; iluminação de `RoomLightMap` aplicada uma vez (`_static_lit`) nos pilares e objetos em pé.
  - `src/gameplay/tower_backdrop.gd`: sincronização de `visible` do `CanvasLayer` filho `"Front"`.

## 3. Validação executada

- `python -I tools/arte_qc.py` (projeto inteiro): **181/181 PASS** (`heroi: 14/14`, `mapa de normais: 20/20`, 0 reprovados).
- `python -I tools/arte_qc.py --tela --nivel 1` nas 3 capturas da Casa dos Pesos: **3/3 PASS** (0 reprovados).
- `combat_sim_check.gd`: **187/187 PASS**.
- `audio_check.gd`: **90/90 PASS**.
- `controle_xbox_check.gd`: **26/26 PASS**.
- `pacote_check.gd`: **PASS**.
- GUT (`tests/unit`): **76/76 PASS (291 asserts)**.
- Capturas escondidas (`tools/run_hidden.py`, `janelas_na_tela=0 pegou_foco=nao`):
  - `casa_pesos_1` em `opengl3`: 165 FPS (6,06 ms), 147–155 draw calls, 43,2 MB VRAM;
  - `casa_pesos_1` em `opengl3_angle`: 169–184 FPS (5,45–5,91 ms), 147–155 draw calls, 43,2 MB VRAM;
  - `salao_andar_1` em `opengl3`: 163–165 FPS (6,06–6,14 ms), 172–201 draw calls, 45,3 MB VRAM;
  - `--autoplay=casa` (1080p) e `--autoplay=hero`: 0 falhas, 164 FPS médios (GPU 1,72–2,22 ms, CPU 1,12–1,18 ms), `personagens` 26,1–39,3 MB VRAM.
