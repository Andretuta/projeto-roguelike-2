# Folhas-guia de pose do herói 3D - Fase A (corrida 10 + idle 6, vistas S, L, N) - 02/12
Pasta das folhas: `assets/art/concept/guias-pose-2d/` (tem `.gdignore`). Nomes: `guia_heroi_<corrida|idle>_<s|l|n>_1536x1024.png`. 6 folhas.
- Formato: 1536x1024; corrida 5x2 (células 307x512, 1 px de sobra à direita), idle 3x2 (512x512); leitura esquerda->direita, cima->baixo; sem texto. Fundo #D8D8D8, corpo #9A9A9A (luz) e #7C7C7C (sombra), espada #CECECE/#B2B2B2, contorno escuro fino, linha de chão (azul claro) e cruz de pivô azul no centro da célula.
- Câmera: a mesma do se/ne do atlas 3D (ortográfica, olhar de cima 30°). Escala: 1,3x o quadro de 256 do jogo, igual em todas as folhas e quadros (figura ~200 px de altura na célula). Limite da escala: a espada fica a ~108 px do quadril em S e N na corrida; mais que 1,3x cortaria a lâmina na célula de 307 px.
- No lugar: o quadril de cada quadro é deslocado para o x do pivô (o boneco não anda na tela). Chão: todos os pés de contato pousam na mesma linha.
- L = vista de perfil olhando para a direita (render `e`); N = de costas reto (`norte`); S = de frente reto (`s`).
- Corrida: UM ciclo fechado de 10 quadros (o clipe 3D tem 2 ciclos de 15 quadros; usei só um). Contato do pé: quadros 1-2 (pé direito do herói) e 6-8 (pé esquerdo); no ar: 3-5 e 9-10 (dois pés fora do chão em 3-4 e 8-9, medido pelo osso). Tronco inclinado ~5° para a frente (osso cabeça-quadril, média dos 10 quadros). Sobe-e-desce do quadril: 5,8% da altura em L, 6,1% em N, 8,6% em S (em S entra um pouco de profundidade).
- Idle: 6 quadros = os quadros 1,3,5,7,9,11 do ciclo de 12 (fecha: o 12 volta ao 0), com a respiração EXAGERADA de propósito (peito e ombros ±9°) para o 2D ler o movimento; a cabeça sobe e desce 10 px em S, 4,4 px em L e 3,5 px em N (no quadro de 256). Capa/casaco não balança no 3D (sem simulação de pano): o 2D inventa o balanço.
## Contatos por quadro da corrida em L (altura do pé em metros do modelo; <0,05 = pousado)
  quadro 1 (k0) altura do pe L=0.191 R=0.015  apoio R
  quadro 2 (k1) altura do pe L=0.125 R=0.018  apoio R
  quadro 3 (k2) altura do pe L=0.118 R=0.075  no ar
  quadro 4 (k3) altura do pe L=0.175 R=0.191  no ar
  quadro 5 (k4) altura do pe L=0.092 R=0.31  no ar
  quadro 6 (k5) altura do pe L=0.012 R=0.328  apoio L
  quadro 7 (k6) altura do pe L=0.013 R=0.219  apoio L
  quadro 8 (k7) altura do pe L=0.041 R=0.168  apoio L
  quadro 9 (k8) altura do pe L=0.12 R=0.168  no ar
  quadro 10 (k9) altura do pe L=0.242 R=0.102  no ar
## Imperfeito / não conferido
- A pose é a corrida do clipe do próprio herói (Tripo), com tronco e sobe-e-desce ajustados: é um trote leve, braços balançam pouco; os ilustradores devem exagerar o ritmo por cima (o guia dá pose e ritmo, não o desenho).
- A espada fica estendida para o lado em S e N (como no 3D). Em L ela passa abaixo da linha de chão em alguns quadros (ponta da lâmina).
- Rosto, cabelo e capa não foram refinados (contorno + 2 tons só).
- Refazer/estender (se, ne, golpes, esquiva): `ferramentas/render_guias_faseA.ps1` + `ferramentas/guia_folha.py` (parâmetros no cabeçalho).
- Mudei `production/qa/tripo-heroi/g5-inteiro/ferramentas/render_g5i.py` só com opções novas desligadas por padrão (`run_fim`, `run_incl_alvo`, `run_bob_px`, `idle_resp`); cópia anterior em `E:\TIMERUSH-rascunhos-anim3d\guias\render_g5i_antes_guia.py`.

# Fase B (02/12): ataque1, ataque2, ataque3, esquiva em S, L, N - 12 folhas, mesma pasta, mesmo formato e escala
- Quadros tirados do golpe inteiro do 3D (12/12/16 quadros): ataque1 e ataque2 = q0,q2 (preparo), q4,q6 (golpe), q8,q10 (recuperação), 3x2; ataque3 = q0,q2 | q4,q6 | q8,q10,q12,q15, 4x2 (células 384x512); esquiva = os 6 quadros, 3x2.
- q6 (q7 no ataque3) é o fim do golpe, com a lâmina na mira. Em S a lâmina é inclinada para ficar visível (≥60% do comprimento de L). Medido em S/L: ataque1 q6 61/95 px, ataque2 q6 60/95 px, ataque3 q6 59/97 px.
- Imperfeito: no ataque3 em N a lâmina fica curta no quadro q7 (23 px, de frente para a câmera; por isso o golpe da folha é q6, não q7); no ataque1 em N q6 tem 62 px. O boneco fica no lugar (quadril no x do pivô): o avanço do golpe (lunge) some e o 2D decide.
- Os golpes usam as mesmas receitas do atlas G5 (q0 não é a guarda parada, corpo girando em q1-q2), refeitas aqui sem as correções de NE/SE, que não entram (só S, L, N).
- Refazer: `ferramentas/render_guias_faseB.ps1` (ataque2 saiu com erro de parâmetro e foi refeito por `render_guias_faseB_ataque2_corrige.ps1`) + `guia_folha.py` com as ordens de quadros acima.

# CORRIDA - guias refeitas pela especificação única do chefe (02/12): S, L, N, SE, NE
- Novas: `guia_heroi_corrida_se_1536x1024.png` e `guia_heroi_corrida_ne_1536x1024.png`; as de S, L e N foram REFEITAS (as primeiras tinham o apoio recuando 20-24 px em L e desigual).
- Método: o pé de apoio é travado por IK nos 3 quadros de apoio de cada passo e recua a passo fixo (0,1 unidade do esqueleto por quadro = 17,6 px de chão em L); o quadril fica no MESMO ponto do mundo em todos os quadros (só sobe e desce: 5,6% da altura, igual nas 5 vistas); voo de 2 quadros entre os apoios (quadros 4-5 e 9-10, os dois pés fora do chão). O mesmo passo de chão vale nas 5 vistas (a projeção da câmera dá 8,8 em y em S/N e 12,4/6,2 nas diagonais).
- Apoio: pé direito do herói nos quadros 1-3, esquerdo nos quadros 6-8 (3 quadros seguidos por passo). A corrida NÃO alinha o pé no pivô (como pedido).
- Medida (px do quadro de 256, posição da bola do pé de cada quadro para o seguinte; sinal = direção na tela), por `ferramentas/mede_recuo_corrida.py`:

| vista | pé | quadros de apoio | recuo por quadro (dx, dy) | alvo (px/quadro) | dentro de 3 px, sem vai e vem |
|---|---|---|---|---|---|
| S | L | [6, 7, 8] | (+0.0, -8.8) ; (+0.0, -8.8) | 8,8 em y | sim |
| S | R | [1, 2, 3] | (+0.0, -8.8) ; (+0.0, -8.8) | 8,8 em y | sim |
| L | L | [6, 7, 8] | (-17.6, +0.0) ; (-17.6, +0.0) | 17,6 em x | sim |
| L | R | [1, 2, 3] | (-17.6, +0.0) ; (-17.7, +0.0) | 17,6 em x | sim |
| N | L | [6, 7, 8] | (+0.0, +8.8) ; (+0.0, +8.8) | 8,8 em y | sim |
| N | R | [1, 2, 3] | (+0.0, +8.8) ; (+0.0, +8.8) | 8,8 em y | sim |
| SE | L | [6, 7, 8] | (-12.5, -6.2) ; (-12.4, -6.2) | 12,4 em x e 6,2 em y | sim |
| SE | R | [1, 2, 3] | (-12.4, -6.2) ; (-12.5, -6.3) | 12,4 em x e 6,2 em y | sim |
| NE | L | [6, 7, 8] | (-12.4, +6.2) ; (-12.5, +6.3) | 12,4 em x e 6,2 em y | sim |
| NE | R | [1, 2, 3] | (-12.4, +6.2) ; (-12.5, +6.3) | 12,4 em x e 6,2 em y | sim |

- `passada_px` por ciclo (2 passos x 3 quadros de apoio x recuo... medido como 10 quadros x recuo médio): L 176, S/N 88, SE/NE 139 px (recuo de chão de 17,6 px por quadro x 10 quadros por ciclo), igual ao alvo.
- Refazer: `ferramentas/render_guias_faseA.ps1` (corrida com `run_trava=0.1 run_fixo=1 run_bob_px=1.9 run_voo=...`, 5 vistas).
- Imperfeito: a trava mexe só nas pernas (IK); a espada e os braços seguem o clipe antigo (trote leve). Só medi o recuo da bola do pé; o calcanhar levanta no fim do apoio. Não conferi no jogo.
- `render_g5i.py` ganhou mais opções desligadas por padrão: `run_trava`, `run_voo`, `run_fixo`, `run_apoio_r/l` (cópia anterior: `E:\TIMERUSH-rascunhos-anim3d\guiasender_g5i_antes_trava.py`).
