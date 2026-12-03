# Rodada 6, etapa 1: ataque1 com golpe de verdade (01/12/2026, [2] Artista Técnico)

**Estado:** a etapa 1 está pronta e parada para o chefe revisar. Nenhum arquivo oficial mudou: o jogo só mostrou o golpe novo através de um atlas de prévia, carregado na memória pelo roteiro de fotos.

## O que foi feito
- **Transferência do golpe:** o `Sword_Regular_A` + `_Rec` do UAL2 (CC0) foi passado para o esqueleto Tripo por script no Blender (sem janela).
  - Cada osso recebe a mesma rotação da fonte em espaço de mundo, medida a partir da pose de descanso.
  - Antes disso, a pose do herói é alinhada à pose T da fonte: mesma direção de cada osso e mesma linha dos nós dos dedos.
  - As proporções do herói (cabeça 1,28 etc.) continuam por cima.
  - **Conferido:** desvio de direção dos ossos contra a fonte = 0,0° em todos os quadros. Uma prévia do manequim da fonte, com a mesma câmera, dá as mesmas poses.
- **Pés firmes:** IK de duas juntas.
  - O pé de apoio fica preso no mundo do jogo, em posição e em giro, enquanto a fonte está apoiada.
  - O desenho volta o mesmo tanto que o impulso do jogo anda (0,4 U).
- **Espada:** os objetos da espada são filhos do osso `R_Hand`, com encaixe fixo calculado uma única vez (erro do encaixe: 0). A direção dela não é mais calculada a cada quadro.
  - Mão direita fechada no cabo; mão esquerda relaxada.
- **Quadros da fonte (24 qps):**

| Fase | Quadros da fonte |
|---|---|
| PREP | A 2,5 / A 4,5 |
| ATIVO | A 6,0 (acerto) / A 6,75 |
| REC | A 7,5 / A 9,0 / Rec 3,0 / Rec 6,0 |

  - Os tempos não mudaram: 0,07 / 0,08 / 0,15 s.
- **Frente e costas:** mesma animação, só a câmera muda (o giro extra por direção da 5b saiu).

## Uma linha por regra
| Regra | Cumpre? | Medida |
|---|---|---|
| Preparação curta (0,1–0,2 s) | **não, ao pé da letra** | O tempo do jogo é 0,07 s (item E, fixo). A preparação da fonte foi comprimida para caber nele. |
| Passo à frente + giro do tronco dão a força; o corpo quase para no disparo | **em parte** | Passo do pé da frente = o impulso do jogo (diferença de 1%). O giro do tronco vem da fonte. A pelve cai para ~46% da velocidade do passo no acerto, mas não para. |
| Ponto mais rápido em 60–70% do arco | **não** | Pico da ponta da lâmina nos quadros 5,5–6,0 da fonte, a ~44% do arco (que vai de 4,0 a 8,0). É do próprio clipe. |
| Arco passa 30–60° do centro e freia suave | **quase** | ~65° depois do acerto. A velocidade cai 59 → 30 → 13 → 2. |
| Não corta no impacto | **sim** | 1 quadro ativo depois do acerto + 4 de recuperação continuando o arco. |
| Arco limpo e contínuo | **sim** | Lâmina atrás-baixo → frente → alto, sem saltos de volta. |
| Uma mão: a outra relaxada | **sim, com ressalva** | Dedos da esquerda soltos (26°) e braço de contrapeso da fonte. Na frente (se), no acerto, a mão esquerda passa na frente do rosto. |
| Pé não afunda, não flutua, não troca de lugar | **sim** | Em 3D: bola do pé de apoio parada, 0,0 mm, nos quadros 0–6 (esquerdo) e 1–7 (direito). No jogo, em px de mundo: frente (se), bota da frente parada em ±0,6 px (q1–q7); costas (ne), ±1,6 px e ±2 px. Na 5b, as botas escorregavam 38–43 px no mesmo golpe. |

## O que eu vejo e preciso dizer cedo (risco)
- **A transferência funciona; o problema é o clipe na nossa câmera de frente (se).**
  - No quadro do acerto, a lâmina aponta para a câmera e para baixo: lê menos que a 5b.
  - Na volta, o herói gira e mostra as costas, com a espada no alto parada por 3 quadros (q4–q6).
- **De costas (ne), o acerto lê bem:** lâmina horizontal acima da cabeça, base larga.
- **Testei o acerto no quadro 5,5 da fonte:** ficou pior de frente. Essa versão não foi usada.
- **Saídas possíveis, para o chefe decidir:**
  - (a) aceitar como está;
  - (b) testar o `Sword_Regular_B` como ataque1 (o mesmo pipeline roda em minutos);
  - (c) plano B do usuário: um espadachim pronto e gratuito.
- Nada disso precisa de Tripo.

## Evidência
- **GIF lado a lado:** `gifs/ataque1_5b_x_6.gif`, no tempo do jogo e com o impulso aplicado. Versão 4× mais lenta: `gifs/ataque1_5b_x_6_lento4x.gif`.
- **Folha de quadros:** `folha_ataque1_r6.png` (5b e 6, frente e costas).
- **Fotos no jogo no acerto (q2):**
  - perto: `fotos_acerto_perto_r6_opengl3.png` e `_opengl3_angle.png`;
  - visão da sala: `fotos_acerto_jogo_r6_*.png`;
  - originais em `fotos-*/`.
- **Medida dos pés:** `medida_pe_r6.json` / `.txt`; diagnóstico 3D em `info_render_r6.json` (`diag_ataque1`).
- **Tiras novas:** `tiras_r6/`.
- **Atlas de prévia (NÃO oficial):** `atlas_previa/`.
- **Ferramentas:**
  - `ferramentas/render_r6.py` (transferência + IK + espada);
  - `golpe_r6_jogo.gd` (fotos no jogo sem trocar arquivo oficial);
  - `mede_pe_r6.py`, `folhas_r6.py`, `monta_atlas_previa_r6.py`, `previa_fonte_r6.py`.
- **Rodadas no jogo:** `janelas_na_tela=0 pegou_foco=nao` em todas as 16.

## Não feito / não conferido
- **Etapa 2** (ataque2, ataque3/especial, atlas completo, arte_qc, suíte): espera o ok do chefe.
- **Fio da lâmina no plano do golpe:** segue o eixo da mão da fonte, mas não medi o ângulo.
- **Disco:** os rascunhos pesados (fotos de todos os quadros e versões antigas) foram **movidos**, não apagados, para `E:\TIMERUSH-rascunhos-at\r6\`, porque o C: está com ~3,5 GB livres.
