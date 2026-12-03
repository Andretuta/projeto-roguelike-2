# Plano do Vigia 3D (01/12/2026, [2] Animador 3D de Inimigos). Plano pedido para 02/12; folha de poses 05/12; atlas 07/12

Escopo: eu animo, renderizo e monto o atlas; o rig (~16 ossos) é do [2] Animador Técnico 3D. Nada oficial é trocado (`assets/art/characters/`, `actor_sprites.json`, `boss_vigia.json` ficam como estão). Saída em `production/qa/tripo-inimigos/vigia/`, rascunho pesado em `E:\TIMERUSH-rascunhos-inimigos\vigia\`. Blender só `-b`, Python `-I`, 0 créditos, sem commit.

## DECISÕES DO CHEFE (01/12/2026), valem sobre o resto deste plano
- **Modelo que vale:** `assets/art/concept/tripo-inimigos/vigia_modelo_multivista_v1_ajustado.glb` (folha `modelos-2026-12-01/vigia_multivista_v1_ajustado_folha_6_lados_2700x630.png`). O `vigia_texto_v2_ajustado` (98.411 triângulos, folha usada para medir este plano) é só o modelo RESERVA. Neste modelo o braço DIREITO do boneco é o **pêndulo** (haste longa e fina com lente) e o ESQUERDO é o **cubo com as 2 lâminas** (hora curta e grossa, minuto longo e fino). Onde o plano diz "lâminas" em A e D, leia "as 2 lâminas do braço esquerdo"; em B e C, o pêndulo é o braço direito. O GLB com ossos (cabeça mais grossa, colar fechado) vem do Animador Técnico 3D em 02–03/12.
- **Peso:** fica a **ENXUTA EM 2 LADOS** (`se` e `ne` + espelho em TUDO, inclusive A e B, sem vistas extras): (30 + C 7 + D 10 + A 7 + B 10) × 2 = **128 quadros**, relevo em metade da resolução. Sem compressão de VRAM. Sigo com os 128 sem esperar a decisão do teto (o Diretor Técnico decide até 03/12). **Entrego o número MEDIDO (px recortados por quadro, MB de disco e de vídeo) assim que tiver os 5 primeiros quadros no tamanho final.**
- **Contrato de nomes aprovado:** `idle`, `andar`, `despertar`, `virada`, `morte`, `brecha`, `aviso_a..d`, `ataque_a..d`, mais `aviso` e `ataque` genéricos como cópia do A. Quem implementa (`anim_suffix`, `play_span` em B e D, `despertar`/`virada`, bloco `vigia` nos dados) é o Programador de Inimigos e Projéteis, até 05/12.
- **`dano`: não faço** (o código não toca; fica o piscar branco). Tiro a linha `dano` das contas: a enxuta já não a tinha.
- **Vidro trincado:** camada de cabeça aprovada, **só no lado `se`**; no `ne` (de costas, fundo de ferro da cabeça) a trinca não aparece. Confirmo no render e, se algum quadro `ne` mostrar o vidro, entra só ele. Mesmo JSON e mesmos quadros do corpo.

Fontes lidas: `assets/data/boss_vigia.json`, `src/boss/vigia.gd` e `vigia_attack.gd`, `src/ai/enemy.gd` (`_update_art`), `src/gameplay/actor_sprite.gd`, `design/bonecos-visual.md`, `design/versao-jam-dados.md` (seção 4), e (para medir este plano) a folha do modelo reserva `vigia_texto_v2_ajustado` (98.411 triângulos, sem esqueleto, 1 textura 2048).

## 1. O que o código pede HOJE (e o que falta)
`Enemy._update_art` toca sempre os mesmos nomes: `idle`, `andar`, `aviso` (por `play_span`, progresso do aviso), `ataque` (`play_phases`: ativo = `strike_time`, depois `tail`), `brecha` (recuperação), `dano`, `morte`. O Vigia (`extends Enemy`) herda isso, mas tem 4 golpes e 3 estados que o Enemy não conhece:
- **Todos os golpes tocariam o mesmo `aviso`/`ataque`.** Falta 1 nome por golpe.
- **B e D duram bem mais que `strike_time`** (B: 0,15 + 2º acerto em 0,9 s; D: 4 × 0,4 s + 0,15). `play_phases` só cobre `strike_time + tail`; o resto cairia em `brecha`.
- **Virada de fase** usa `State.STUNNED` (2,0 s), que hoje toca `brecha`; **despertar** (`wake_delay` 2,0 s) usa `SPAWNING` (toca `idle` com fade).
- **Dano:** `_on_damaged` zera o tremor, então `dano` nunca toca; só o piscar branco aparece.

### Contrato de nomes proposto (combinar com o [2] Programador de Gameplay, dono do `boss_vigia.json`; eu só entrego as animações)
`idle`, `andar`, `despertar`, `virada`, `morte`, `brecha` (recuperação, serve para os 4 golpes) e, por golpe, **`aviso_a` `aviso_b` `aviso_c` `aviso_d` e `ataque_a` `ataque_b` `ataque_c` `ataque_d`**.
Mudança de código mínima (do programador): `Enemy` ganha `anim_suffix` (vazio nos outros inimigos) e um helper `_anim(base)` que devolve `base + anim_suffix` se `_sprite.has(...)`, senão `base`; o Vigia põe o sufixo (`_a`…`_d`) ao começar o golpe e limpa ao voltar a andar. Para B e D o `ataque_x` toca com `play_span` sobre o `strike_total` (como a `morte`), não com `play_phases`. `despertar` e `virada`: `play_span` sobre 2,0 s. Como cada golpe já fica 100% no relógio do `VigiaAttack`, nada do tempo muda.
Se o nome faltar, o `ActorSprite` cai no `aviso`/`ataque` genéricos: eu entrego os dois também (cópia do A) para o jogo nunca ficar sem desenho.

## 2. Tamanho do quadro, pivô, direções
- **Quadro 512 px, pivô [256, 468]** (pés). Corpo de 300 px de altura (alvo do jogo) cabe com ~85 px de folga em cima para o braço do pêndulo erguido; as lâminas e o pêndulo em varredura (até ~480 px de largura) cabem. Se alguma pose passar de 6 px da borda eu mexo na pose, não no quadro. Contorno de tinta de 2 px no tamanho final, render a 4× e redução (como o herói).
- **Direções:** 2 lados (se e ne) + espelho para tudo que é "em volta dele" (idle, andar, despertar, virada, morte, brecha, **C Badalada e D Estocada**, onde a direção da mira não importa: C é um anel e D crava círculos no chão, a cabeça olha o herói).
- **Os golpes de setor, A (100°) e B (180°), leem direção:** o jogo já tem o atlas de 8 direções do golpe (`char_<art>preparo_atlas_unico.*`, 5 vistas s/se/e/ne/norte + 3 espelhos, setor de 45°; ver `ActorSprite.prep_view`). Proposta: **A e B com vistas extras**: cheia = as 5 vistas; enxuta = 3 vistas (se, e, ne; o `s` cai em `se` e o `norte` em `ne`, erro de até 45°, e o aviso no chão mostra a direção exata).

## 3. Tabela de animações (frames = por lado/vista)
Legenda de vermelho `#E5383B`: **só no quadro da trava de mira (último do `aviso_x`, na cabeça: as duas mãozinhas/ponteiros do mostrador e as pontas) e no(s) quadro(s) de acerto de cada `ataque_x`**, e em mais nenhum. Onde: A = fio das duas lâminas; B = lente do pêndulo (a luz acende); C = aro do mostrador + a lente; D = pontas dos ponteiros-lâmina. Área mínima de vermelho do acerto: a lâmina ou a lente inteira (lição do Corda-Curta).

| Animação | Cheia | Enxuta | Duração no jogo | O que cada quadro faz |
|---|---:|---:|---|---|
| `idle` | 6 | 4 | laço | peso balançando, pêndulo oscila, mãozinhas do rosto miram o herói; a chave das costas gira OSCILANDO ±50° (nunca de perfil) |
| `andar` | 6 | 6 | laço, 2,0 U/s | passada pesada: tronco balança, pêndulo contrapesa; pés travados no chão |
| `despertar` | 8 | 6 | 2,0 s | de cabeça baixa e "apagado" até erguer o tronco, mostrador acende, mãozinhas acordam (q final = idle) |
| `virada` (fase 2) | 8 | 6 | 2,0 s | para, ombros caem, o vidro TRINCA (ver seção 4), solta vapor, volta à guarda; é aqui que se troca a cabeça |
| `aviso_a` Varredura | 6 | 4 | 1,0 s (trava nos últimos 0,25) | recua o tronco, cruza as duas lâminas, abre os braços; **q final = lâminas abertas, vermelho** |
| `ataque_a` | 4 | 3 | 0,20 s (+ cauda) | as duas lâminas varrem 100°; **q0 = acerto (vermelho)**; q final = braços abertos |
| `aviso_b` Pêndulo | 6 | 4 | 1,1 s (trava 0,3) | ergue o braço do pêndulo, haste de lado; **q final = pêndulo no alto, lente vermelha** |
| `ataque_b` | 8 | 6 | 1,05 s (acertos em 0,0 e 0,9 s) | pêndulo desce, varre 180° (1º acerto = q0), freia, volta (2º acerto no q final) |
| `aviso_c` Badalada | 6 | 4 | 1,2 s | puxa o pêndulo para trás como um badalo; q final = vermelho no aro |
| `ataque_c` | 4 | 3 | instante + recuperação | bate o pêndulo no próprio peito/chão: o anel nasce dele; tremor no corpo |
| `aviso_d` Estocada | 5 | 4 | 0,9 s (trava 0,35) | ergue as lâminas-ponteiro sobre a cabeça; q final = pontas vermelhas |
| `ataque_d` | 10 | 6 | 4 × 0,4 + 0,15 = 1,75 s (5 círculos) | 5 estocadas no chão, uma por círculo (recuo e cravada); acerto = cravada |
| `brecha` | 4 | 2 | laço (recuperação 1,0 a 1,5 s) | "sem corda": ombros caídos, braços soltos, pêndulo parado pendurado, chave PARADA |
| `dano` | 2 | — | só pisca branco hoje | 2 quadros de tremor leve da cabeça (só se o código passar a tocá-lo) |
| `morte` | 8 | 6 | ~1,6 s | para, a cabeça se solta e rola, o tronco desmonta, o pêndulo cai; q final = no chão |

**Quadros totais.** Lados com espelho (×2): idle, andar, despertar, virada, morte, brecha, dano, C, D. Vistas (×5 cheia, ×3 enxuta): A e B.
- **Cheia:** base 2 × (6+6+8+8+8+4+2 = 42) = 84; C 2 × 10 = 20; D 2 × 15 = 30; A 5 × 10 = 50; B 5 × 14 = 70 → **254 quadros**.
- **Enxuta:** base 2 × (4+6+6+6+6+2 = 30) = 60; C 2 × 7 = 14; D 2 × 10 = 20; A 3 × 7 = 21; B 3 × 10 = 30 → **145 quadros** (a mesma que a "cheia" nas partes que importam: avisos legíveis).

## 4. Vidro trincado na fase 2 (barato)
Opção recomendada: **camada de cabeça em atlas à parte** (`char_vigia_cabeca_f2_atlas_unico.*`, mesma estrutura do atlas e mesmos nomes/quadros). Eu renderizo, para cada quadro de cada animação usada na fase 2, SÓ a cabeça com o vidro trincado (recorte de ~120 × 120 px, mais o relevo em metade) e o jogo desenha esse recorte por cima do quadro igual do corpo. Custo: ~1/6 do corpo (vide pesos). Alternativa (mais cara): duplicar o atlas inteiro com a cabeça trincada. A cabeça é rígida no rig, então o recorte alinha pelo quadro.

## 5. Peso (ESTIMADO, ainda não medido; base: Corda-Curta medido hoje, 11,4 mil px por quadro a 108 px de altura, 1,14 byte/px de PNG)
Corpo a 300 px (fator 7,7×) → ~88 mil px recortados por quadro. Memória de vídeo sem compressão = 4 bytes/px; relevo em metade da resolução (+25%).

| Opção | Quadros | Disco (PNG cor + relevo) | Memória de vídeo (sem compressão) | Com compressão VRAM (4:1) |
|---|---:|---:|---:|---:|
| **Cheia** (5 vistas em A e B, quadros cheios) | 254 + cabeça (~100) | ~35 MB | ~120 MB | ~30 MB |
| **Enxuta** (3 vistas em A e B, menos quadros) | 145 + cabeça (~60) | ~20 MB | ~68 MB | ~17 MB |

O orçamento novo do Diretor Técnico para o Vigia é **até 24 MB de memória de vídeo**: **só a enxuta com compressão de VRAM cabe** (~17 MB). Sem compressão não cabe nenhuma (nem em 2 lados fixos, ~110 quadros ≈ 52 MB). Se o jogo não puder comprimir, as saídas são: quadro a 0,75× (225 px de corpo, ampliado pelo jogo: borda de 2 px vira 2,7 px, ferindo a regra) ou cortar quadros (deixar B em 4 + 4 e A em 3 + 2). Decisão do chefe/Diretor Técnico.

## 6. Regras de render (Diretor de Arte), conferidas por medida no atlas final
Ferro com mediana L ≈ 36 (±3); sombra mínima L 24 (piso do salão L ~16: nunca abaixo de piso + 8); luz `#6B7285` nas bordas de cima e da esquerda (~15% da superfície); contorno `#0B0C16` de 2 px; latão oliva `#8A6A2A`; nada acima de `#B9B2A0`; sem ouro `#F2C94C`, sem ciano; `tools/arte_qc.py` antes de mostrar. Lições do Corda-Curta: lado `ne` tão legível quanto o `se` (braço aberto longe do corpo, pés à vista), chave de perfil nunca (oscilar), vermelho com área.

## 7. Datas e o que preciso
- 02/12: este plano. Pergunto ao chefe: (a) opção enxuta + compressão ou outra; (b) ok para o contrato de nomes acima (o programador muda 1 helper no Enemy).
- Quando chegar o GLB com ossos e a lista de ossos: conferir pesos em poses de esforço (braço do pêndulo erguido, estocada), consertar em cópia.
- 05/12: folha de poses dos 4 avisos + idle para o Diretor de Arte. 07/12: atlas completo (enxuta). O Tique entra no intervalo.
- Não conferi: o GLB do Vigia em si (só a folha), o peso real (será medido no atlas), a compressão de VRAM no Godot Web.
