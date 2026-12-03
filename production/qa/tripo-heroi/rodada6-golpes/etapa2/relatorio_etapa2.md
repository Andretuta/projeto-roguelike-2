# Rodada 6, etapa 2: combo, ataque3, espada no punho em todas as animações (01/12/2026, [2] Artista Técnico)

**Estado:** a etapa 2 está pronta e parada para o chefe revisar.
- Nenhum arquivo oficial mudou: o atlas novo está só em `etapa2/atlas/`.
- O jogo e a suíte rodaram com o atlas novo de duas formas, sem tocar no oficial:
  - na memória, pelo roteiro de fotos;
  - numa cópia do projeto em `E:\TIMERUSH-rascunhos-at\r6e2\projeto-teste`.
- Custo: 0 créditos.

## O que foi feito, item por item

### 1. ataque1 (o da 1b com um ajuste)
- **Ajuste nos quadros ativos (q2–q3):** o peito inclina 12° para dentro do corte e a cabeça vira para o alvo.
  - O peito inclina para a frente e 20° para o lado em que a lâmina vai. Fica dividido entre a cintura (40%) e o peito (60%).
  - A cabeça vira 70% do caminho até o alvo, olhando 18° para baixo. Dá 24–33° de giro.
  - A entrada e a saída são graduais: q1 a 30%, q4 a 60%, q5 a 30%, q6 a 10%.
- **A silhueta não estragou.** De frente (se), a lâmina no acerto ficou mais longa: q2 passou de 91 para 95 px e q3 de 77 para 88 px.
- **Mudança na vista de costas (ne):** com a inclinação e o giro de 0° aprovado, a lâmina caía para 83 px em q2. Passei esse lado para −15°: q2 = 93 px, q3 = 99 px. **Se preferir 0°, volta em minutos.**

### 2. ataque2: o combo alterna de lado
- **O clipe pedido varre para o mesmo lado do ataque1.** O `1H_Melee_Attack_Slice_Horizontal` vai da esquerda do corpo para a direita, como o ataque1.
- **Conferi os outros clipes do KayKit:**
  - `1H_Chop` desce reto, na vertical;
  - `1H_Stab` empurra para a frente;
  - também testei `Dualwield_Slice`, `Dualwield_Chop`, `2H_Slice` e `Block_Attack`;
  - todos varrem para o mesmo lado ou não varrem.
- **O que usei:** o próprio `Slice_Horizontal`, tocado de trás para a frente, quadros 11 → 3 da fonte.
  - O caminho invertido é um corte de direita para a esquerda, com a espada na mão direita (nada espelhado).
  - Ele começa onde a continuação do ataque1 termina, com a lâmina baixa do lado em que o ataque1 acabou, e varre para o lado oposto.
  - O deslocamento de peso do quadril também foi invertido, para o peso ir para a frente no corte.
  - Giro do corpo: +30° de frente (se) e −30° de costas (ne), escolhidos entre −30, 0 e +30 pela lâmina nos quadros ativos.
- **Risco:** é um clipe tocado ao contrário. Na fonte, esse trecho era a continuação do golpe original. Lê como um corte de verdade nas folhas e no GIF do combo. **Se não convencer, o plano B é o `1H_Chop`** (vertical), que não alterna de lado.

### 3. ataque3 e especial: `2H_Melee_Attack_Chop`
- **Duas mãos nos 14 quadros.**
  - A mão esquerda fica fechada no pomo, colocada por IK de duas juntas. O giro dela vem da pegada de duas mãos da fonte.
  - Erro do IK: 0 em todos os quadros.
- **Os braços do herói são curtos para essa pegada.** Para a esquerda alcançar o pomo, a espada inteira se aproxima do peito, mantendo o mesmo ângulo, e o braço direito acompanha.
  - Ela se desloca até cerca de 0,12 unidade do boneco, uns 16 px na tela.
- **Tempos e quadros iguais aos de hoje:** 14 quadros, fases [4, 3, 7].
  - O ataque3 roda em 0,14 / 0,10 / 0,31 s e o especial usa os mesmos quadros em 0,18 / 0,10 / 0,27 s.
  - Quadros usados da fonte: 2 / 6 / 10 / 15 | 20 (acerto) / 20,75 / 21,5 | 23 / 25 / 27,5 / 30 / 33 / 36 / 39.
- **Corpo:**
  - o tronco dobra no golpe e volta à guarda no fim;
  - q13 é a pose do idle, sem ficar curvado;
  - o quadril desce mais no acerto (0,07 contra 0,05 nos golpes de uma mão).
  - Giro do corpo: +30° de frente (se), −30° de costas (ne).
- **Risco 1 (especial):** o ataque3 desenha o pé de trás preso enquanto o herói avança 0,4 U. O especial usa os mesmos quadros, mas nos dados ele não tem impulso.
  - Então, no especial, o pé de trás anda uns 18 px para trás nos primeiros 0,28 s.
  - Saídas, para o chefe e o [2] Programador Líder decidirem:
    - dar o mesmo impulso ao especial (mudança de dados);
    - ou fazer uma tira própria para o especial (contagem de quadros nova).
- **Risco 2:** no fim do golpe, a mão esquerda solta e a espada volta para a guarda do idle. Isso dá um pequeno salto (~16 px) entre q13 e o idle.

### 4. Espada filha do R_Hand em todas as animações
- **A espada agora é a mesma peça presa à mão, com o mesmo encaixe**, no idle, na corrida, na esquiva e na morte.
- **As poses não mudaram.** Para a lâmina apontar onde apontava na 5b, só o punho gira.
  - Giro do punho:
    - ~90° no idle, na esquiva e na morte;
    - até 162° na corrida, em que a mão do clipe do Tripo vira.
  - O desvio final da lâmina em relação à 5b é 0°.
  - Testei também não girar o punho: a lâmina fica apontando para cima no idle e para cima no corpo caído da morte, então descartei.
- **Isso resolve o salto de ângulo que apontei na 1b.** O que sobra entre o último quadro de um golpe e o idle é só a parte da pose que ainda não voltou à guarda (25% no ataque1 e no ataque2).
- **Ponta da espada no idle:** sempre acima das botas. Fica 16,7 px acima da sola de frente e 32,5 px de costas, no pior quadro.
- **Mecha ciano:** contei os pixels ciano num raio de 34 px em volta da cabeça (`checa_mecha_e2.json`).
  - Aparece em todos os quadros (14 a 277 px), com uma exceção: a morte de frente, q13–q19 (0–1 px), e de costas, q14–q15 (5–6 px).
  - Nesses quadros a cabeça caída fica de lado. **A 5b é igual nesses mesmos quadros** (conferido em prancha ampliada, 5b × etapa 2): não foi esta etapa que causou.
- **Risco:** o punho gira muito. No tamanho do jogo não aparece nas folhas, mas na corrida o punho dá quase meia volta.

### 5. Esquiva: KayKit `Dodge_Forward` × a atual
- Renderizei as duas: o clipe do KayKit, de 0,4 s, remapeado para 6 quadros em 0,22 s.
- **Fiquei com a atual**, agora com a espada saindo do punho. Ela lê muito melhor como avanço: tronco rasante, perna de trás esticada, espada varrendo atrás.
- **O `Dodge_Forward` lê pior:**
  - é um pulinho pequeno com a espada erguida;
  - de frente (se), o herói encolhe e a lâmina aponta para a câmera (21–77 px);
  - o pé de baixo tem de sair da própria fonte e chega a flutuar até ~20 px.
- As duas estão lado a lado no GIF.

### 6. Extra: `Hit_A` (reação a dano)
- Tira de prévia com 6 quadros (quadros 1 / 2,5 / 4 / 6 / 9 / 13 da fonte). **Não entrou no atlas.**
- O tronco recua com os pés parados (IK, erro 0).
- De frente (se), a lâmina aparece curta (52–58 px) porque aponta para a câmera. Se for adiante, precisa de um giro do corpo.

## Atlas
| | 5b (oficial hoje) | Etapa 2 |
|---|---|---|
| Formato | `trimmed_atlas_v1`, 256 px, pivô 128,224, relevo em meia resolução | igual |
| Quadros | 156 (idle 12, corrida 10, ataque1 8, ataque2 8, ataque3 14, esquiva 6, morte 20; se e ne) | **iguais** |
| Tamanho | 1012 × 3264 | 1536 × 2148 (mesma área; o empacotador montou outra forma) |
| PNG cor / relevo | 2,71 MB / 0,76 MB | 2,74 MB / 0,76 MB |
| **Memória de vídeo** | **15,75 MB** | **15,73 MB** |

## Regras por golpe
O arco é medido pelo giro da ponta em volta da altura do ombro, nos quadros da fonte. A 1b media o pico em outro ponto e dava 58% para o ataque1; aqui os três golpes usam a mesma conta.

| Regra | ataque1 (Slice_Diagonal) | ataque2 (Slice_Horizontal ao contrário) | ataque3 (2H_Chop) |
|---|---|---|---|
| Preparação curta (0,1–0,2 s) | **não, ao pé da letra**: 0,07 s, fixo no jogo | **não, ao pé da letra**: 0,07 s | **sim**: 0,14 s |
| Passo + tronco dão a força; o corpo quase para | **em parte**: passo = impulso; o impulso vai até o fim do ativo | **em parte**: igual | **em parte**: igual (impulso até 0,24 s) |
| Ponto mais rápido em 60–70% do arco | **não**: 36% (arco de 173°) | **quase**: 55% (arco de 144°) | **quase**: 75% (arco de 162°) |
| Passa 30–60° do acerto e freia suave | **sim**: 51° | **não**: ~90° (a continuação vai até o lado esquerdo) | **quase**: 27° e para embaixo |
| Não corta no impacto | **sim** | **sim** | **sim** |
| Arco limpo e contínuo | **sim** | **sim** | **sim** |
| Mãos | uma; a outra relaxada | uma; a outra relaxada | **duas nos 14 quadros**, erro 0 |
| Pé de trás preso (px de mundo, nos quadros apoiados) | se ±0,5 / ne ±1,1 (5b: 51 / 32) | se ±0,5 / ne ±0,6 (5b: 19 / 34) | se ±0,3 / ne ±0,7 (5b: 20 / 30) |
| Fecha na guarda | q7 a 75% do idle | q7 a 75% do idle | q13 = idle |
| Lâmina nos quadros ativos, de 99,5 px (se / ne) | 95, 88 / 93, 99 | 98, 90 / 97, **61** | 98, 96, 98 / 98, 100, 99 |

As "faixas" do pé de trás são a variação máxima em x (`medida_pe_e2.txt`). O resto (y, todos os quadros e a bota da frente) está em `medida_pe_e2.json`.

## Conferências
- **IK das pernas:** erro 0 em todos os quadros dos 3 golpes.
- **arte_qc:**
  - atlas: 2 de 2 passam (`qc/atlas/`);
  - `--tela --nivel 1` nas fotos do jogo: 10 de 10 capturas em opengl3 e 10 de 10 em opengl3_angle, 0 reprovadas.
- **Suíte, na cópia do projeto com o atlas novo:**
  - GUT 108/108 (3166 conferências);
  - `combat_sim_check` 195/195;
  - `pacote_check` "tudo como esperado", ligado e com `--simular-pacote`.
- **Jogo:** 4 rodadas (perto e sala × opengl3 e opengl3_angle), todas com `janelas_na_tela=0 pegou_foco=nao`.
  - O combo encadeou ataque1 → ataque2 → ataque3 de verdade (o índice do combo avançou).
  - Entre um golpe e outro aparece 1 quadro de idle. É do robô de fotos, que só pede o próximo golpe quando o anterior termina; com o pedido guardado na recuperação, como um jogador faz, encadeia direto. Não conferi esse caso.

## Evidência (em `rodada6-golpes/etapa2/`)
- **Atlas (NÃO oficial):** `atlas/char_heroi_atlas_unico.png`, `_n.png` e `.json`; peso em `peso_e2.json`.
- **GIFs antes × depois:** `gifs/<anim>_5b_x_e2.gif`, um para cada uma das 7 animações.
- **Combo:** `gifs/combo_a1_a2_a3.gif` e a versão 4× mais lenta, `_lento4x.gif`.
- **Esquivas:** `gifs/esquiva_5b_x_atual_x_kaykit.gif`.
- **Hit_A:** `gifs/golpeado_hit_a_previa.gif` e `previas/char_heroi_golpeado_{se,ne}_256.png`.
- **Folhas de quadros:** `folha_e2_se.png` e `folha_e2_ne.png`.
- **Fotos no jogo:** `fotos_e2_{perto,jogo}_{opengl3,opengl3_angle}.png`, com o idle, o acerto de cada golpe e o meio da esquiva, de frente e de costas.
  - Originais e posições em `E:\TIMERUSH-rascunhos-at\r6e2\fotos-completas\`.
- **Medidas:**
  - `medida_pe_e2.json` / `.txt`;
  - `checa_mecha_e2.json`;
  - `info_render_e2.json`: lâmina na tela, IK, punho, cabeça, mão esquerda;
  - `parametros_render_e2.txt`.
- **Ferramentas (`ferramentas/`):**
  - `render_e2.py`;
  - `bloco_e2.py`, a parte nova do render;
  - `folhas_e2.py`, `golpe_e2_jogo.gd` / `.tscn`, `fotos_e2.py`, `mede_pe_e2.py`, `checa_mecha_e2.py`.

## Não feito / não conferido
- **Atlas oficial e `actor_sprites.json`:** nada foi trocado. Espera o ok do chefe.
- **Especial sem impulso:** o pé escorrega (risco 1 do item 3). Precisa de decisão.
- **Hit_A:** fica fora do atlas, para o chefe decidir com o [2] Programador Líder.
- **Disco:** os rascunhos pesados estão em `E:\TIMERUSH-rascunhos-at\r6e2\`: render 4×, pós-processamento, testes e a cópia do projeto (~1 GB). A primeira versão dos golpes, com o pé de trás sem alcance de 1–3 px em 3 quadros de costas, foi **movida** para `antigo-render4x-golpes-v1\`.
