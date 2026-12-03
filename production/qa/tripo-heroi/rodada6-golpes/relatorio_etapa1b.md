# Rodada 6, etapa 1b: ataque1 com o KayKit (01/12/2026, [2] Artista Técnico)

**Estado:** a etapa 1b está pronta e parada para o chefe revisar. Nenhum arquivo oficial mudou: o jogo mostrou o golpe novo só por um atlas de prévia, carregado na memória pelo roteiro de fotos.

## O que foi feito
- **Fonte:** KayKit Adventurers (CC0), Knight, clipe `1H_Melee_Attack_Slice_Diagonal`, a 24 qps.
  - A transferência para o esqueleto Tripo usa a mesma técnica aprovada na etapa 1, com desvio de 0,0°.
- **Espada filha de `R_Hand`.** O encaixe é copiado do `handslot.r` da fonte (erro de 6e-8).
  - No clipe, o `handslot.r` gira até 26,4° em relação à mão. Por isso a mão do herói segue o `handslot.r`: assim a espada fixa do herói cai exatamente onde a espada da fonte está.
- **Corte do clipe:** só a parte útil, remapeada para 0,07 / 0,08 / 0,15 s.

| Quadro | q0 | q1 | q2 (acerto) | q3 | q4 | q5 | q6 | q7 |
|---|---|---|---|---|---|---|---|---|
| Fonte | 2,0 | 5,0 | 10,0 | 10,5 | 11,25 | 13,0 | 17,0 | 22,0 |

  - Os quadros da fonte de 12 a 24 já voltam para a guarda.
  - O fim é misturado com a pose de guarda do idle (20% / 45% / 75% em q5–q7). O último quadro fecha perto da guarda, sem espada parada no alto.
- **O que veio da etapa 1:**
  - **Pé de trás:** fica preso no mundo do jogo.
  - **Pé da frente:** dá o passo do impulso inteiro (0,4 U = 18,1 × 9,05 px na tela) e pousa em t = 0,07 s.
  - **No acerto:** quadril mais baixo (até 0,055) e base mais larga.
  - **Na recuperação (q6–q7):** o pé de trás dá um passo e volta à guarda.
  - **Pernas e quadril:** não vêm da fonte, porque o pé esquerdo do KayKit escorrega.
  - **Resultado:** a mistura não ficou estranha, então não precisei entregar o clipe puro.
- **Giro do corpo na frente (se):** testei −30°, 0° e +30° e fiquei com **+30°**. De costas (ne), 0°.
- **Tamanho da lâmina na tela** (o máximo é 99,5 px):

  | Giro | Acerto (q2) | Ativo 2 (q3) | Observação |
  |---|---|---|---|
  | −30° | 52 px | 84 px | encurta muito no acerto |
  | 0° | 88 px | 99 px | a lâmina sai na diagonal, para baixo |
  | +30° (escolhido) | 91 px | 77 px | a lâmina fica horizontal e inteira no acerto, que é o quadro que segura a leitura |

  - Com +30° de frente, os 8 quadros medem 99, 84, 91, 77, 77, 80, 86 e 91 px.
  - De costas, todos ficam entre 92 e 99 px.

## Uma linha por regra
| Regra | Cumpre? | Medida |
|---|---|---|
| Preparação curta (0,1–0,2 s) | **não, ao pé da letra** | O tempo do jogo é 0,07 s (fixo). A preparação da fonte (ponta por cima do ombro esquerdo) foi comprimida para caber nele. |
| Passo + giro do tronco dão a força; o corpo quase para no disparo | **em parte** | O passo é igual ao impulso. O tronco gira como na fonte. O quadril da fonte avança durante o corte e o impulso do jogo vai até 0,15 s, então o corpo não para. |
| Ponto mais rápido em 60–70% do arco | **quase** | A ponta é mais rápida a ~58% do ângulo do arco (quadros 9,5–10). O acerto, no quadro 10,0, está a 69%. |
| Arco passa 30–60° do centro e freia suave | **sim** | A lâmina passa ~58° depois do acerto. A velocidade cai 57 → 51 → 21 → 8 → 3. |
| Não corta no impacto | **sim** | 1 quadro ativo depois do acerto e mais 4 de recuperação que continuam o arco. |
| Arco limpo e contínuo | **sim** | 188° no total, sem saltos de volta. |
| Uma mão: a outra relaxada | **sim** | A mão esquerda fica de contrapeso, como na fonte. |
| Pé não afunda, não flutua, não troca de lugar | **sim** | Em 3D, a bola do pé de apoio fica parada (0,0) e o IK erra 0 em todos os quadros. No jogo, em px de mundo (opengl3): de frente, a bota de trás varia ±0,5 px (q0–q5) e a da frente pousa em q2 e varia ±1 px; de costas, ±0,7 px (q1–q5). Na 5b, as botas escorregavam 38–43 px. |
| Fecha perto da guarda do idle, sem espada no alto | **sim** | q7 = 75% da guarda e pés de volta na posição do idle. |

## Riscos e observações
- **Lâmina no ativo 2 e no começo da recuperação (q3–q5, de frente):** fica 77–80 px, apontando para baixo e para a frente.
  - Ainda lê melhor que a R6 (UAL2), mas é menos que o 0°, que dá 97–99 px nesses quadros.
  - Se o chefe preferir a lâmina mais longa depois do acerto, o 0° é a troca, ao custo de um acerto na diagonal.
- **Troca da última pose para o idle:** no idle, a espada é desenhada por uma direção calculada; no ataque1, ela é filha da mão. A volta para o idle pode dar um pequeno salto no ângulo da espada. Isso só some quando o idle passar pelo mesmo pipeline (etapa 2 ou depois).
- **Ossos sem par na fonte** (clavículas, Spine01, pescoço): ficam na pose de descanso relativa.
- **Nome no arquivo de medida:** em `medida_pe_r6b.txt`, os blocos marcados "r6" são da versão R6b (o script mantém o rótulo antigo).

## Evidência
- **GIF triplo 5b × R6 × R6b:** `gifs/ataque1_5b_x_6_x_6b.gif`, no tempo do jogo e com o impulso aplicado. Versão 4× mais lenta: `gifs/ataque1_5b_x_6_x_6b_lento4x.gif`.
- **Folha de quadros:** `folha_ataque1_r6b.png`.
- **Fotos no jogo no acerto (q2, frente se e costas ne):**
  - perto: `fotos_acerto_perto_r6b_opengl3.png` e `_opengl3_angle.png`;
  - visão da sala: `fotos_acerto_jogo_r6b_*.png`.
- **Medidas:**
  - pés: `medida_pe_r6b.json` / `.txt`;
  - 3D: `info_render_r6b.json` (`diag_ataque1`: lâmina na tela, erro do IK, calcanhar, bolas dos pés).
- **Tiras:** `tiras_r6b/`.
- **Atlas de prévia (NÃO oficial):** `atlas_previa_r6b/`.
- **Ferramentas:**
  - `ferramentas/render_r6b.py` (os parâmetros finais estão no topo de `info_render_r6b.json`);
  - `sonda_kaykit.py`, `folhas_r6b.py`, `bloco_golpe_r6b.py`.
- **Rodadas no jogo:** `janelas_na_tela=0 pegou_foco=nao` em todas.

## Não feito / não conferido
- **Etapa 2:** espera o ok do chefe. Ela cobre o ataque2 (`Slice_Horizontal`), o ataque3/especial (`2H_Chop` com a mão esquerda no pomo), o `Dodge_Forward` e o `Hit_A`.
- **Disco:** os rascunhos pesados foram **movidos**, não apagados, para `E:\TIMERUSH-rascunhos-at\r6b\` e `\r6\fotos-completas\`. Isso inclui a versão anterior da 1b, com o acerto no quadro 9,75. O C: está com ~3,6 GB livres.
