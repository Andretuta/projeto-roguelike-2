# G5 inteiro: ataque1 completo em 5 vistas (02/12/2026, rascunho de QA, NÃO está no jogo)

Autor: [2] Animador Técnico 3D. Blender 5.2.5 sem janela, 0 créditos, sem commit. Só `ataque1` por enquanto; ataque2/ataque3 esperam a escolha de corte de memória (abaixo).

## Arquivos
- `atlas/char_heroipreparo_atlas_unico.{png,json,_n.png}`: trimmed_atlas_v1, `art` "heroipreparo", frame_px 256, pivô [128,224], normal_scale 0,5. `animations.ataque1.<s|se|e|ne|norte>[0..11]` na ordem do jogo (preparo 0-2, ativo 3-6, recuperação 7-11). w/sw/nw = espelho de e/se/ne. Mesmo nome do atlas oficial do G5, mas só nesta pasta de QA; o oficial em `assets/art/characters/` não foi tocado.
- `atlas/antigo/*_antes_dos_consertos_q0.*`: a rodada anterior desta mesma entrega (rascunho, q0 = pose parada).
- `provas/folha_3x_ataque1_antes_x_depois_s_se_e.png` e `..._ne_norte.png`: 3x, colunas q0, q2 (último do preparo), q3 (1º do ativo), q6 (último do ativo); por vista, linha "antes" (atlas oficial: preparo nas 5 vistas; ativo só se/ne, usado nas outras) e "depois".
- `ferramentas/`: `render_g5i.py`, `roda_g5i.ps1` (render do golpe inteiro, `full=1 g5=1`), `folha_antes_depois.py`.

## Medidas
- 60 quadros (12 x 5 vistas). Atlas 964x1404 + relevo 482x702: 1,34 MB em disco (png + relevo), **6,77 MB de memória de vídeo** (largura x altura x 4; relevo em meia resolução). arte_qc PASSA (contorno 2,0 px, preto puro 0%, nitidez 1567).
- Ângulo da lâmina na tela (graus, 0 = direita, + = para cima) antes -> depois, q0 e q6, contra a linha de mira (s -90, se -45, e 0, ne +45, norte +90):
  | vista | q0 antes | q0 depois | q6 depois (dif. para a mira) |
  |---|---|---|---|
  | s | -150 | +108 (ponta voltada para a câmera, 32 px) | -93 (-3) |
  | se | -108 | +43 | -45 (0) |
  | e | -52 | +42 | 0 (0) |
  | ne | -20 | **+5** (ponta 25° mais alta) | +44 (-1) |
  | norte | +2 | +27 | +88 (-2) |
  Fim do ativo: lâmina na linha de mira em todas as vistas (≤ 3°) ao achar, por vista, o giro do corpo do ativo (`g`: s -2, se -26, e -16, ne +10, norte -2).
- **Emenda preparo -> ativo (q2 -> q3):** salto da cabeça na tela 1,3 px (s), 1,6 (se), 3,2 (e), 4,0 (ne), 3,8 (norte), contra 7-10 px entre q1 e q2: o corpo não vira na emenda em nenhuma das 5 vistas. Medido pela posição da cabeça; olhei as folhas, mas não medi o giro do tronco em graus.

## O que mudou no preparo (lista do Diretor de Arte)
1. q0 em S/SE/E: deixou de ser a pose parada; agora é uma guarda com o corpo virado para a mira e a espada levantada à frente (fonte: quadro 1 do clipe do Mixamo em S/SE/E e quadro 14 em NE/NORTE, sem mistura com o idle). 2. q1-q2: corpo já virado para a mira (a rotação do corpo vai em linha reta da vista até o giro do ativo). 3. NE q0: ponta 25° mais alta (de -20° para +5°, quase horizontal). 4. Emenda no q3: medida acima.
- A parte "de costas em SE" (item 2 do Diretor de Arte): no render, o giro do corpo em SE q1-q2 mostra rosto/3/4 sem troca de vista; se o jogo ainda mostrar costas, é a troca de vista no código (o Programador de Inimigos confirma).

## Imperfeito / não conferi
- Nenhuma emenda deixou de fechar, então não há custo extra de renderizar o ativo nas 5 vistas.
- Em S o q0 aponta a espada para a câmera (a mira é para baixo): a ponta fica curta (32 px) por encurtamento de perspectiva, não é erro.
- Não conferi no Godot, nem a escala do atlas no jogo; o desenho do q0 em NORTE (+27°, abaixo da mira +90°) não foi pedido pelo Diretor de Arte, só ficou coerente com NE.
- **Memória (corrigido):** o limite do chefe é ~6 MB em DISCO (não em vídeo): o ataque1 tem 1,34 MB em disco (6,8 MB de vídeo); sem corte de memória, quadro 256, relevo incluído. Os três golpes devem ficar em ~4–5 MB em disco; o total real será medido ao fim.

## Conserto S/SE do ataque1 (02/12/2026, pedido do chefe após a revisão do Diretor de Arte)
- A lâmina em escorço virava toco em S e SE. Agora, só nesses dois, o render inclina a lâmina (`incl_dirs=s,se` em `render_g5i.py`: ponta para baixo/cima e giro em torno da vertical) até ela mostrar pelo menos 62% do comprimento que tem em E q6, com erro de mira no q6 de no máximo 15°. SE q0 (espada cruzando o peito) ficou como estava (`incl_skip=se_0`). NE, NORTE e E não foram tocados nesta rodada.
- Medida pela geometria da espada projetada na câmera do Blender (ponta menos pomo; não por contagem de pixels), referência E q6 = 95.4 px:

| vista | q0 px (% de E q6) | q2 px (%) | q6 px (%) | erro de mira q6 | giro do corpo no ativo |
|---|---|---|---|---|---|
| s | 61.8 (65%) | 60.2 (63%) | 61.0 (64%) | 1.7° | -2° |
| se | 54.3 (57%) | 62.5 (66%) | 61.8 (65%) | -13.2° | -26° |
| e | 88.8 (93%) | 97.4 (102%) | 95.4 (100%) | 0.1° | -16° |
| ne | 90.5 (95%) | 71.4 (75%) | 76.9 (81%) | 0.9° | 10° |
| norte | 97.5 (102%) | 57.3 (60%) | 62.0 (65%) | 1.7° | -2° |

- Escolhas do conserto: S q6 ponta 16° para baixo (erro de mira 1,6°); SE q6 ponta 2° para baixo e giro de 12° (erro -13,3°, dentro do 15°); S q0 girada 36° para o lado; S q2 ponta 12° mais alta; SE q2 giro de 8°; S q7 giro de 16° (recuperação, para não ficar 45%). Não afastei o punho do corpo: a ponta para baixo já tira a lâmina de baixo da mão (conferi no q6 de S pela folha, não medi a distância).
- E: o ativo de E foi renderizado de verdade na vista `e` (não reaproveitado da `se`) com o giro de corpo de -16° em q2..q7 (e -8° em q1); q2/q3 parecem iguais ao antes porque o ativo antigo já apontava para E.
- `atlas/` agora tem esta versão; a anterior (sem o conserto) está em `atlas/antigo/*_antes_do_conserto_S_SE.*`. Folha: `provas/folha_3x_ataque1_S_SE_conserto_antes_x_depois.png` (S e SE, q0 q2 q3 q6 q7) e as duas folhas `..._antes_x_depois_*` (5 vistas contra o atlas oficial).
- Peso: atlas 972x1404 + relevo 486x702: 1,34 MB em disco (png + relevo), 6,82 MB de memória de vídeo; arte_qc passa.

## PARADO em 02/12 (usuario voltou ao 2D)
- Estado: ataque1 pronto e instalado em `atlas/`. Ataque2 e ataque3 foram renderizados em 5 vistas (4x) e passaram no pos (`pos_r3.py`), mas NAO foram instalados, nem medidos em folha/arte_qc. Badalada nao comecou.
- Onde estao (rascunho, E:): renders `E:\TIMERUSH-rascunhos-anim3d\g5full\r4` (ataque1+2+3, 200 quadros), acabado `...\g5full\pos4`, parametros `...\g5full\lanca_r4.ps1` (so a fila de renders). Medidas: `mede2.py` le o `info_e2.json` de cada `r4_*`.
- Medidas ja feitas (lamina vs E q6/q7): ataque2 S q6 63%, SE q6 63% (erro -14 graus), E 95 px; ataque3 S q7 85%, SE q7 101%, E 87 px, NE q7 40% (erro -2), NORTE q7 26% (erro +1): lamina curta no ne/norte do ataque3, ponto em aberto.
- Para retomar: refazer `lanca_r4.ps1` (no maximo 2 Blender ao mesmo tempo; 5 estouram a GPU), copiar `pos4/atlas_recortado` para `atlas/`, rodar `tools/arte_qc.py`, folha 3x antes x depois e avisar o chefe e o Programador de Inimigos.
- Nada foi apagado; nada em assets/art/characters foi mexido.
