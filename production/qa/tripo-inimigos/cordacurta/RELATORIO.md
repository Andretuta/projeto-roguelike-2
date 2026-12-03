# Corda-Curta 3D â€” relatÃ³rio (01/12/2026, [2] Animador 3D de Inimigos)

Estado: atlas de prova pronto e aprovado no `arte_qc`. **O atlas oficial NÃƒO foi trocado** (`assets/` intacto). Sem commit, 0 crÃ©ditos.

## Entrega (tudo em `production/qa/tripo-inimigos/cordacurta/`)
- `render/atlas/char_cordacurta_atlas_unico.{png,json}` + `_n.png` (mapa de normal): 624x988, 54 quadros (27 por lado, `se` e `ne`), quadro 256, contorno de tinta 2 px. VersÃµes anteriores em `render/atlas/antigo/`.
- `render/tiras_grade/` tiras por animaÃ§Ã£o/lado, com normal 256 e meia 128.
- `provas/folha_3x_*.png`, `provas/folha_1x_todas.png`: hoje (2D) x novo (3D), quadro a quadro. `provas/gifs/*_hoje_x_novo.gif`: 7 GIFs.
- `provas/qc_cordacurta/arte_qc.json`: 1 de 1 passa (contorno 2 px fechado 100%, nitidez 1616 na faixa 1300â€“2900, tinta sem preto puro).
- Peso: PNG cor 0,70 MB + normal 0,18 MB; VRAM ~2,9 MB (3,9 MB com mipmaps).
- Receita completa: `ferramentas/roda_tudo_cordacurta.ps1` (Blender sem janela; render 4x bruto em `E:\TIMERUSH-rascunhos-inimigos\cordacurta\render4x_v3`).

## Movimento (Ã  mÃ£o no Blender)
Chave de corda gira sempre (osso prÃ³prio; parada na brecha); braÃ§o grande pendurado no idle, arma no aviso (q3 no alto, olho e garras `#E5383B`), desce no ataque (q0 = acerto, garra vermelha); corpo balanÃ§a; morte desmonta em 6 quadros. Quadros e tempos iguais ao `actor_sprites.json` (ver `../plano_cordacurta.md`), entÃ£o o tempo do golpe nÃ£o muda.

## Limites conhecidos (nÃ£o conferido / a decidir)
- NÃ£o testado dentro do Godot (nÃ£o troquei o JSON do jogo nem o atlas).
- PivÃ´ gravado no JSON do atlas conforme o plano (128,238); confirmar se vale o JSON do jogo (238) ou a direÃ§Ã£o de arte (224).
- Lado `ne` (de costas) em aviso/ataque mostra o braÃ§o erguido escuro (aÃ§o sem luz); foi clareado no pÃ³s (`pos_cordacurta_v4.py`: piso de luminosidade agora tambÃ©m abaixo de L 10 e tinta recalculada), mas segue mais fechado que o `se`.
- Lado `ne` do hoje nÃ£o existe em 2D (comparaÃ§Ã£o do `ne` Ã© sÃ³ de coerÃªncia).
- Idle do 3D tem o braÃ§o mais para o lado que o desenho de hoje (pose pesada pendurada); julgamento de estilo Ã© do Diretor de Arte.


## RODADA 2 (01/12/2026) - Corda-Curta 3D
Nada oficial foi tocado (atlas e JSON do jogo ficam como estÃ£o). Rodada 1 guardada em `render/atlas/antigo/` e `provas/antigo/`. PivÃ´ 128,238.
Novo atlas: `render/atlas/char_cordacurta_atlas_unico.png` (+ `.json`, `_n.png`); folhas 3x hoje x novo em `provas/`; GIFs em `provas/gifs/`; medidas em `provas/medidas_r2.json`; `arte_qc` aprovado (contorno 2 px, 0 tinta preta pura, nitidez 1345).
Medidas: tronco no idle se -0,3/1,1/0,3/-1,1 graus (ne 0,9/-0,6/-2,4/-0,9), todos <= 5; cobre L mediano hoje 42,9 x novo 43,5; ferro RGB med 71,73,84 (#4A4F5C base); vermelho ataque q0 se 374 -> 542 px (1,45x, META 2x NÃƒO ATINGIDA), ne 651; aviso q3 se 330 -> 743.
PendÃªncias honestas: (1) vermelho do ataque q0 em 1,45x, nÃ£o 2x; (2) ne aviso q1/q2: a garra aponta para a cÃ¢mera e vira mancha cinza achatada, legibilidade fraca; (3) nÃ£o medi o gap braÃ§o-corpo em cada quadro do ne.
CorreÃ§Ã£o de pipeline: `teto_cor_cordacurta.py` lia um backup velho (`antes_do_teto/`) e refazia quadros antigos; agora sempre copia o render novo (`--reusa-backup` para o comportamento antigo).

### DiagnÃ³stico: o que limita (decisÃ£o do chefe 01/12: Corda-Curta PARADO, sem rodada 3; o 2D de hoje continua no jogo)
1. MODELO (principal): saiu de uma referÃªncia em 3/4; o corpo Ã© largo/baixo e a chave tem o desenho de "Ã³culos" de frente; o Vigia, feito de desenhos de frente e costas, lÃª bem melhor. Em `ne` (costas) o modelo nÃ£o tem o desenho de costas para ser fiel.
2. CÃ‚MERA a 30Â°: achata o `ne` (corpo baixo, pÃ©s escondidos atrÃ¡s do tronco); o 2D de hoje desenha o boneco em pÃ© e mais redondo do que a projeÃ§Ã£o real permite.
3. POSE: o braÃ§o grande Ã© peÃ§a Ãºnica desde o ombro e, no `ne`, a garra aponta para a cÃ¢mera e vira mancha (aviso q1/q2); falta um cotovelo/punho prÃ³prio para a garra ficar de lado.
4. ACABAMENTO: vermelho de perigo chapado (1 tom) parece balde de tinta; precisa de 2 tons (#E5383B + sombra); o corpo ocupa menos do quadro que o 2D.
5. Com modelo novo eu faria: frente e costas desenhadas (como o Vigia), rig com braÃ§o em 2 ossos desde o inÃ­cio, `ne` revisado olhando a folha 3x ("lÃª como o mesmo boneco?") antes de mostrar, vermelho com 2 tons e corpo preenchendo o quadro.


## RODADA 3 CURTA (01/12/2026): 3 itens do Diretor de Arte
Nada oficial tocado. Rodada 2 guardada em `render/atlas/antigo/rodada2_2026-12-01/` e `provas/antigo/rodada2_2026-12-01/`.
1. `ne` aviso q1/q2: braço aberto de lado (cotovelo para fora 35°) e garra girada 95° em torno do braço (`ne_out_alto=35`, `ne_tw_alto=-95`); a garra aparece de perfil com os dedos abertos, não mais como mancha. Testei -60, -30, +30 e +90; -95 foi o melhor.
2. Vermelho em 3 tons no aviso q3 e no ataque q0 (se e ne): sombra #8E1F22, base #E5383B, luz #FF6A5E só na faixa mais clara, tinta #0B0C16 de 2 px mantida. Medi por família de vermelho (tons juntos): ataque q0 hoje 530, novo se 571 / ne 561; aviso q3 hoje 910 (inclui olho vermelho grande), novo se 554 / ne 434. A área do aviso q3 é MENOR que a de hoje.
3. Olho: aro de latão #8A6A2A (3 tons) + lente âmbar apagada (≤ #B07A24), procedural em coordenadas do objeto (raio da lente 0,056 contra ~0,036 de antes, ~1,5×); no aviso q3 a lente vai para o vermelho em 3 tons. A lente é pequena no tamanho de jogo (~8 px) e o olho não "olha" para a mira: não consegui girá-lo, ele é pintado no corpo.
Não medi o vão braço-corpo no `ne` quadro a quadro; só olhei a folha 3x. Teto de cor (`teto_cor_cordacurta.py`) agora protege também o vermelho claro #FF6A5E.

## DECISÃO FINAL (01/12/2026, pela foto dentro do jogo): este modelo NÃO entra; o 2D fica
Alvo do modelo novo (medido no jogo pelo Programador de Inimigos e Projéteis, `production/qa/evidence/cordacurta-3d-no-jogo/rodada-1/`):
1. Altura do ataque q0 >= 150 px (3D deu 104 px contra 155 do 2D).
2. Pé no pivô +-2 px (3D ficou 8-12 px abaixo do 2D).
3. `ne` lendo como COSTAS: chave em pé e de perfil ou 3/4, nunca de frente (de cima vira "rostinho"); olho vermelho do aviso presente; braço-garra com o comprimento do 2D.
Retoques feitos antes do cancelamento (arquivados, nada no jogo): fio azul-esverdeado causado pelo unsharp POR CANAL (ferro ao lado de cobre); `pos_cordacurta_v6.py` sharpen só na luminância: pixels com B-R>40 e R<60 no atlas 10101 -> 0; vermelho em 3 tons (#8E1F22/#E5383B/#FF6A5E) protegido no pós. Atlas anteriores em `render/atlas/antigo/rodada1_`, `rodada2_` e `rodada3a_2026-12-01`.
Regras que valem para Vigia, Tique e o modelo novo: nenhum pixel B-R>40 e R<60; vermelho de perigo em 3 tons, nunca chapado; ne com o mesmo cuidado do se.
