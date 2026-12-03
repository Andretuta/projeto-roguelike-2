# Nota de troca: herói v2, rodada 3 (NÃO executada; o oficial continua o de hoje; espera o visto do Diretor de Arte)

[2] Artista Técnico, 01/12/2026. Só rodar com o ok do chefe.

Origem do v2: `production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/render/atlas/` (3 arquivos, 1276x2836; md5 PNG 70812acc393a5d4dfdefa3d15a78bf4b, _n 640b864814dd674c142055154eb3770f). Substitui a rodada 2 (md5 9ef0077b…; nota antiga em `antigo/NOTA_TROCA_rodada2.md`).
Oficial hoje: `assets/art/characters/char_heroi_atlas_unico.{png,json,_n.png}` (1536x2412, md5 do PNG 54b37179…, de 12:46).

PowerShell, na raiz do projeto, nesta ordem:

```powershell
$a = 'assets/art/characters'
$ant = "$a/antigo/heroi_3d_casaco_2026-12-01"
New-Item -ItemType Directory -Force $ant | Out-Null
# 1. o de hoje vai para antigo/ (sem os .import; o Godot recria)
Move-Item "$a/char_heroi_atlas_unico.png","$a/char_heroi_atlas_unico.json","$a/char_heroi_atlas_unico_n.png" $ant
Remove-Item "$a/char_heroi_atlas_unico.png.import","$a/char_heroi_atlas_unico_n.png.import"
# 2. o v2 entra no lugar
Copy-Item production/qa/tripo-heroi/v2-jogo-2026-12-01/rodada3/render/atlas/char_heroi_atlas_unico.* $a
# 3. reimportar e conferir
& 'C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe' --headless --path . --import
& 'C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe' --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
& 'C:/Users/andre/Godot/Godot_v4.7.2-stable_win64_console.exe' --headless --path . -s res://tests/smoke/combat_sim_check.gd
```

- `assets/data/actor_sprites.json`: **sem mudança**. O tamanho do quadro (256, pivô 128,224) e os quadros por animação (idle 12, corrida 10, ataque1/2 12, ataque3 16, esquiva 6, morte 20) são iguais; o `ActorSprite` lê o tamanho da textura.
- Fases do golpe (`[3,4,5]`, `[4,4,8]`) ficam: o quadro do acerto é o mesmo (provado nas fotos).
- Reverter: mover de volta os 3 arquivos de `antigo/heroi_3d_casaco_2026-12-01/` para `assets/art/characters/` e reimportar.
- Nada mais referencia o caminho (só `tests/unit/test_actor_sprite_atlas.gd`, que lê o mesmo caminho).

## Executada pelo chefe em 01/12/2026, 15:50
- Atlas da rodada 3 (md5 70812acc393a5d4dfdefa3d15a78bf4b) no lugar do oficial; o anterior (md5 54b37179075c4274fa3da70b17e390f5) em `assets/art/characters/antigo/heroi_3d_casaco_2026-12-01/`, com os `.import` guardados como `.import.txt` (não apagados).
- Importação sem erro, parâmetros iguais aos anteriores. GUT 315 testes, 314 passam, 1 pendente; combat_sim_check 217/217; arte_qc passa.
