# Herói 3D — veredito de 03/12 (Artista Técnico, 01/12)

**Resposta seca:** NÃO. O 3D não chega ao nível do herói desenhado até 08/12 com as 6 animações.
Recomendo parar o 3D para o jam e manter o desenhado.

## O que foi comparado
- `lado_a_lado_atual_x_3d_2x.png`: atual (2D, cópia em `assets/art/characters/antigo/heroi_2d_backup_2026-12-01/`) × 3D da rodada 4 (o que está hoje em `assets/art/characters/`). Colunas: parado se, corrida se q1 e q3, corrida ne q1. Ampliado 2× (Lanczos).
- Histórico: `rodada2/lado_a_lado_rodada2_se.png` (minha rodada 2: 4,3 cabeças, guarda, punho, espada), `rodada3/lado_a_lado_r3_2x.png` e `rodada4/folha_r4.png` (RESERVA).

## arte_qc (tools/arte_qc.py nas 28 tiras do herói que estão no jogo)
28 de 28 passam: contorno 2,0 px, fecha 100%, preto puro 0%, degradê 26,7%, borda dura 59,9%, nitidez 2282.
O controle passa, mas ele mede tinta e borda, não a silhueta nem o desenho.

## O que a direção pediu e como ficou
1. Proporção: chegou a ~4,3 cabeças por escala de osso sem deformação feia. Resolvido.
2. Pose de guarda: feita (pernas abertas, braço da espada para baixo). Resolvido.
3. Espada: presa no `R_Hand`. Mas na rodada 4 virou um montante largo e claro, maior que meio corpo; não é a espada de ponteiro de latão do desenho. Corrigir a forma: ~2 h.
4. Traço: render 4×, contorno de 2 px por campo de distância, redução sem escadinha. Resolvido; já não pixeliza.
5. Corrida: tronco mais ereto, o rosto aparece em se. Resolvido.

## Por que ainda é NÃO
- **Silhueta:** o modelo do Tripo tem camisa curta, sem as abas longas do casaco nem o medalhão de engrenagem. É isso que faz o herói ler de longe. Não dá para corrigir só no Blender sem modelar o casaco (1 a 2 dias) ou gerar um modelo novo (custa crédito; só o usuário libera).
- **Animação:** os ataques, a esquiva e a morte da rodada 4 são poses-chave feitas à mão (4 a 6 quadros), não captura de movimento. Não ficam mais fluidos que o desenhado; o ganho de "fluido" não aparece.
- **Costas (ne):** cabelo embolado e casaco aberto quebrado nas vistas de costas.
- **No salão:** o 3D sai azulado/lilás e a espada brilha mais que o herói.

## Atenção: o jogo já está com o 3D
A rodada 4 (RESERVA) trocou as 28 tiras do herói em `assets/art/characters/` e mexeu em `actor_sprites.json`, `room_scenery.gd`, `wall_relief.gd`, `scenery_prop.gd`, `combat_world.gd` e `tower_backdrop.gd`. A cópia do 2D está intacta em `antigo/heroi_2d_backup_2026-12-01/`. Voltar o desenhado é copiar de volta as tiras e os valores antigos de luz do herói (~15 min). Não fiz isso sem ordem.

## O que não conferi
- O 3D jogando de verdade com parada de impacto e piscar de acerto.
- O olho do Diretor de Arte.
- As mudanças de código da rodada 4 (paralaxe, sombra dos objetos): não são minhas; não revisei.
