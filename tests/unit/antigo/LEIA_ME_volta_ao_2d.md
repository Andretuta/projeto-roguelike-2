# Testes desligados na volta ao 2D (02/12/2026)

Ordem do chefe: personagens de volta ao 2D (herói, Atirador, Tique). Nada foi apagado. Cada teste que só confere a arte 3D ganhou o
prefixo `_3d_` no nome da função (o GUT só roda funções que começam com `test_`); para religar com a arte 3D, tire o prefixo e
devolva os atlas de `assets/art/characters/antigo/3d_2026-12-02/`. Cópia de cada arquivo antes da mudança: `*_antes_da_volta_ao_2d_2026-12-02.gd.txt` nesta pasta.

| Arquivo | Funções desligadas | Por quê |
|---|---|---|
| test_actor_sprite_atlas.gd | 13 | leem o atlas 3D do herói (`char_heroi_atlas_unico`), quadros, fases e o corte do atlas |
| test_enemy_atlas.gd | 3 | o atlas real do herói e o do Atirador 3D |
| test_hero_g5_preparo.gd | 5 | o atlas 3D de preparo do golpe (`char_heroipreparo_atlas_unico`) |
| test_hero_golpe_completo.gd | 5 | o atlas de golpe completo (3D) |
| test_projectile_muzzle.gd | 3 | o `muzzle_px` do Atirador 3D (a ponta da besta); o 2D não tem esse dado, o virote nasce no eixo como antes |
| test_tique_3d.gd | 7 | o Tique 3D (`art_3d`), desligado: o Tique voltou ao Corda-Curta a 55% |
| test_tower_arena_memory.gd | 1 | empresta a arte do herói ao Vigia, que precisava de atlas; hoje o herói não tem atlas |

Adaptados (continuam rodando, agora com as tiras 2D): test_art_memory.gd (5 conferências), test_first_room_warmup.gd (2),
test_tower_arena_memory.gd (2), test_hero_fx_hooks.gd (passos por segundo e quadro lidos do fps dos dados), tests/smoke/combat_sim_check.gd (3).

Fora do GUT (smoke/sondas) que só valem para o 3D, não rodados: `atirador_3d_portao_check`, `atirador_3d_portao_fotos`, `atirador_3d_fotos`,
`atirador_virote_ponta_fotos`, `heroi_g5_*`, `heroi3d_lado_a_lado`.

## Tique 3D (movido em 02/12/2026, depois do aviso do chefe)
`char_tique_atlas_unico.{json,png,png.import}` e `char_tique_atlas_unico_n.png(.import)` estão em `assets/art/characters/antigo/3d_2026-12-02/`
(com `art_3d: false` o jogo não os carrega: o Tique usa o Corda-Curta a 55%). Para voltar ao Tique 3D: devolva os 5 arquivos a `assets/art/characters/`,
ponha `"art_3d": true` no bloco `tique` de `assets/data/combat_enemies.json`, rode `--headless --import` e tire o prefixo `_3d_` de `tests/unit/test_tique_3d.gd`.
Smoke só 3D, não rodado: `tests/smoke/tique_3d_portao_check.gd` (lê o json do atlas na pasta ativa).
