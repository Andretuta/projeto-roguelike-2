# G5: herói virado para o mouse no 1º quadro do preparo (01/12/2026, [2] Animador Técnico 3D)

Nada oficial foi trocado (`assets/art/characters/`, `src/`, `tests/`, `actor_sprites.json` intactos). Sem commit, 0 créditos, Blender `-b`.

## O que a foto mostra hoje (`provas/foto_q0_antes_depois.png`, linhas ANTES)
Foto feita **com a regra do jogo copiada de `actor_sprite.gd` (`_select`)**, sobre o atlas oficial (rodada 3): não é captura de dentro do jogo. A direção do mouse na tela vira o lado do desenho: espelha se `look.x < -0,12`, usa as costas (`ne`) se `look.y < -0,12`, senão `se`. **Só existem 2 vistas (se = 45°, ne = 135°) e os espelhos delas: as 8 direções do mouse caem em 4 desenhos.** Além disso o 1º quadro do preparo é o guarda do idle (giro -16° no `se`, -8° no `ne`) e gira até o golpe nos 3 quadros do preparo (46° no `se`): é o "girando devagar".

| mouse | desenho usado hoje | corpo virado para (graus no sentido da tela) | erro |
|---|---|---|---|
| SE / SO | se (espelho no SO) | 29° | 16° |
| NE / NO | ne (espelho no NO) | 127° | 8° |
| L / O | se | 29° (devia ser 90°) | 61° |
| S | se | 29° (devia ser 0°) | 29° |
| N | ne | 127° (devia ser 180°) | 53° |
(Graus: 0 = de frente para a câmera, 45 = desce para a direita, 90 = vai para a direita, 135 = sobe para a direita, 180 = de costas. Calculado das regras do render, `SPEC`/`giro_idle_w` de `render_v2_r2.py`; não medido na imagem.)

## O que foi feito (prova, não entra no jogo sozinho)
- `ferramentas/render_g5.py` (cópia de `render_v2_r2.py` com `g5=1`): nos quadros de PREPARO (ataque1 3, ataque2 3, ataque3 4, os de `actor_sprites.json`/`phases[0]`) o corpo fica EXATAMENTE na direção pedida no quadro 0 e gira em linha reta até o giro do quadro seguinte do atlas de hoje. 5 vistas: s, se, e, ne, norte (w, sw, nw = espelho de e, se, ne). 50 quadros. Pose, escala, tinta e acabamento iguais (mesmo `pos_r3.py`).
- **Costura com o atlas de hoje:** o último quadro do preparo de cada vista se/ne é igual pixel a pixel ao do atlas oficial (IoU 1,000 nos 6 casos medidos: 3 golpes x se/ne) e o pé fica na mesma linha (224 no quadro 0 e a mesma linha no último quadro do preparo). Então não há salto na troca para o quadro ativo.
- Atlas: `atlas/char_heroipreparo_atlas_unico.{png,json,_n.png}` (2032x488, relevo meia resolução; 3,97 MB + 0,99 MB = **4,7 MB de vídeo para as 5 vistas**; como `se` e `ne` já existem no atlas oficial, o custo líquido de entrar é as 3 vistas novas, cerca de **2,9 MB**). `arte_qc`: PASSA (contorno 2,0 px, nitidez 1621). Fotos DEPOIS na mesma folha, linhas DEPOIS.
- JSON: `animations.<ataque1|ataque2|ataque3>.<s|se|e|ne|norte>[quadro]` com `x,y,w,h,ox,oy` (mesmo formato do atlas do herói). O `especial` cai no `ataque3` (fallback do JSON), então serve igual.

## Como o jogo escolheria (alguém de código faz; eu não mexo em `src/`)
Só no PREPARO de ataque1/2/3/especial: `a = round(atan2(look.y, look.x) / 45°)` mod 8 com `look` = direção do mouse na tela:
0 = e · 1 = se · 2 = s · 3 = se espelhado · 4 = e espelhado · 5 = ne espelhado · 6 = norte · 7 = ne. O quadro é o índice do preparo (0..n-1). Ativo e recuperação ficam como hoje (se/ne + espelho). O espelho é o mesmo `flip_h` de hoje (o quadro de 256 inteiro).

## Não conferi
- Nenhuma captura dentro do jogo (a foto é a regra copiada sobre o atlas); luz da sala sobre os quadros novos.
- O salto de 1 quadro do preparo para o ativo em s/e/norte (o ativo é o do `se`/`ne` mais próximo: até 45° de giro no corpo, escondido pelo corte): não olhado animado.
- O ataque inteiro (ativo e recuperação) continua em só 4 desenhos; fazer as 8 vistas no golpe todo custaria mais ~12 MB de vídeo (estimativa por proporção, não medida).
Refazer: `ferramentas/roda_render_g5.ps1` (~3 min); os dois comandos do acabamento (`cabecas_do_info.py` e `pos_r3.py --dirs s,se,e,ne,norte --anims ataque1:3,ataque2:3,ataque3:4`) estão como comentário no fim dele.
