# Ponteiro de Besta (tiro do Atirador): 16 direções

Modelo: `assets/art/concept/tripo-inimigos/ponteiro_atirador_modelo_v2_ajustado2.glb` (aprovado pelo Diretor de Arte), sem nenhuma alteração de forma (`larga=1.0`: a cabeça NÃO foi alargada).
Feito por `render_ponteiro.py` (Blender -b) + `pos_ponteiro.py` (acabamento do herói: contorno de tinta 2 px, relevo em meia resolução, atlas recortado). `arte_qc.py`: PASSA (contorno 2,0 px, 100% fechado, 0% preto puro, nitidez 1493).

## Arquivos
- `atlas/proj_ponteiro_atlas_unico.png` (cor, 484x84) e `proj_ponteiro_atlas_unico_n.png` (relevo, metade da resolução: 242x42) e `proj_ponteiro_atlas_unico.json` (schema `trimmed_atlas_v1`).
- `folha_1x.png` / `folha_3x.png` (as 16 direções sobre o chão escuro, ao lado do retângulo vermelho de hoje) e `info_ponteiro.json` (medidas por direção).
- Memória de vídeo: 484x84x4 + 242x42x4 = 0,19 MB.

## Como ler o JSON (nome combinado: `proj_ponteiro_atlas_unico`)
```
animations.voo.d00 .. d15 = [ {x, y, w, h, ox, oy} ]     (1 quadro por direção)
frame_px = 256, pivot_px = [128, 128]   (o CENTRO do ponteiro é a posição de voo; ox, oy = canto do recorte no quadro de 256)
```
O quadro `dNN` mostra o ponteiro com a ponta para a direção do CHÃO de ângulo `NN * 22,5°`, medido de +x do chão para +y do chão
(Iso.to_screen: +x do chão = para baixo-direita na tela; +y do chão = para baixo-esquerda).
Escolha do quadro no jogo: `NN = round(atan2(dir.y, dir.x) / (TAU/16)) mod 16`, com `dir` a velocidade **no chão (U)**, não na tela.

| quadro | ângulo no chão | ponta aponta na tela para |
|---|---|---|
| d00 | 0° | baixo-direita |
| d02 | 45° | baixo (para a câmera) |
| d04 | 90° | baixo-esquerda |
| d06 | 135° | esquerda |
| d08 | 180° | cima-esquerda |
| d10 | 225° | cima (para longe da câmera) |
| d12 | 270° | cima-direita |
| d14 | 315° | direita |

Comprimento: 72 px no plano (o retângulo de hoje tem 56x16). Na tela ele mede 72 px de ponta a ponta quando voa para os lados (d06/d14) e 37 px quando voa para a câmera ou para longe (d02/d10): é o encurtamento natural da projeção 2:1.
A face larga da cabeça é virada para a câmera do jogo em todas as direções (giro em torno do próprio eixo). Em d02 e d10 (o eixo aponta quase para a câmera) a cabeça vira uma ponta curta; haste e anéis continuam legíveis.
O rastro vermelho e o clarão não estão no desenho: são do [2] Artista Técnico (regra 2 do design/inimigos-tiros.md).

## Ajuste de cor (01/12/2026, pedido do Diretor de Arte)
Teto de luz: nenhum pixel acima de #B9B2A0 e a haste limitada a L≈60 (#8A92A6) por `teto_cor_ponteiro.py` (compressão do claro em CIELAB, joelho em L 48; alfa, contorno, forma e nome do atlas iguais). Pixels acima de #B9B2A0: 0,78% → 0% (minha medida; a do Diretor deu 1,10%). arte_qc PASSA (contorno 2,0 px, nitidez 1445). O atlas anterior está em `atlas/antigo/proj_ponteiro_atlas_unico_antes_do_teto.png`. `folha_1x.png`/`folha_3x.png` mostram o atlas de antes do teto (não refeitas, como combinado).
