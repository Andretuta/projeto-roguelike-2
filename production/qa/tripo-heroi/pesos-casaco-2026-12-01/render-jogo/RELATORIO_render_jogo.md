# Casaco consertado no render do jogo (01/12/2026, [2] Animador Técnico 3D)

Prova fora do oficial; `assets/` não mudou (hash do atlas oficial igual antes e depois). Base de comparação: o atlas oficial de hoje, o da etapa 5 (`rodada6-golpes/etapa5/atlas`). Mesmos quadros (176), câmera, contorno, mecha e parâmetros (ataque1 5b, ataque3 giro 5°); muda só o GLB (consertado + `liga_ossos_casaco`).

## Veredito por animação (olhei as folhas inteiras de idle, corrida e ataque3 e 20 recortes em 2x de todas as 7 animações; as folhas de ataque1, ataque2, esquiva e morte e os GIFs foram gerados e medidos, mas não olhados quadro a quadro)
| Animação | Veredito | O que se vê |
|---|---|---|
| idle | igual | casaco um pouco mais fechado; nada que se note |
| corrida | **melhor** | costas: a aba que abria como asa (q4, q5, q9) e o rasgo de lado sumiram; frente: sem fresta mostrando a calça |
| ataque1 | melhor (leve) | costas q5: saia reta, sem o corte entre as pernas |
| ataque2 | melhor (leve) | frente q5: sem as pontas rasgadas entre as pernas |
| ataque3 | igual / melhor (leve) | mesma pose e mesma lâmina; casaco mais limpo |
| esquiva | melhor, com ressalva | sem rasgo; na frente (q2, q3) a aba cai para fora do joelho e cobre mais a coxa |
| morte | igual / melhor (leve) | casaco cobre mais a coxa no chão; sem quadro pior |

Nenhum quadro que eu tenha visto ficou pior: não achei casaco atravessando a perna, bainha cobrindo a bota nem mecha tapada (as medidas de bota e mecha cobrem os 176 quadros). Não marquei os 176 quadros um a um: os quadros que ilustram a melhora estão nos recortes `zoom_a..d.png`.

## Medidas (`medidas_render_jogo.json`)
- **Bota visível** (pixels de bota perto do chão): nenhum quadro perdeu mais de 15%.
- **Pé de trás nos golpes**: 3D igual ao oficial (ataque1 se 0,7 × 0,36 px; o resto 0). Na imagem: igual (ataque1 se 7,3 × 6,6 nos dois, é o detector confundindo a lâmina baixa com a bota, já anotado pelo [2] Artista Técnico; ataque2/3 de 0,6 a 1,5 px).
- **Emenda com o idle**: 3D igual (0,4–0,5 px se, 1,8 px ne); na imagem, q0 e último quadro dão 5.013 / 4.857 px de diferença contra o idle (oficial 5.096 / 4.850), ou seja, igual.
- **Tamanho no quadro de 256**: largura máxima até +3 px (corrida se 162 → 164, esquiva se 167 → 169, morte se 180 → 181), altura igual. Nenhum quadro novo encosta na borda; os 3 que encostam (morte se q14, q15, q17) são os mesmos do oficial.
- **Mecha** (pixels ciano perto da cabeça, mínimo por animação): igual (ataque3 se 31 = 31; corrida se 36 contra 34; esquiva se 38 contra 40; morte se 0 nos dois, de bruços). Nenhum quadro abaixo de 28 fora da morte.
- **arte_qc** no atlas novo: PASSA 1/1 (auréola −3,5, borda dura 55,3%, 208 cores); o oficial passa igual (`qc_novo/`, `qc_oficial/`).
- **Atlas**: 1536 × 2412, 17,67 MB de vídeo (oficial 1532 × 2412, 17,62 MB, +0,05 MB).
- **Suíte numa cópia** (`E:\TIMERUSH-rascunhos-anim3d\render-jogo\projeto-teste`, só o atlas trocado; logs em `suite/`): import limpo nas 2 rodadas, GUT `test_actor_sprite_atlas.gd` 14/14 (2.973 asserts), `combat_sim_check` 207/207.

## Entregas
- `atlas/` (png, json, `_n.png`), `folha_comp_<anim>.png` (7: oficial e casaco, frente e costas), `zoom_a..d.png` (recortes 2x), `gifs/` (corrida, combo dos 3 golpes, esquiva, morte; a 1x e `_lento4x`, oficial à esquerda e casaco à direita, frente em cima e costas embaixo), `medidas_render_jogo.json`, `qc_novo/`, `qc_oficial/`, `suite/`, `cabecas_casaco.json`, `ferramentas/`, `NOTA_TROCA_OFICIAL.md`. Os quadros 4x e o projeto de teste estão no E:.

## O que ficou imperfeito / não conferi
- A esquiva de frente (q2, q3): o casaco novo mostra uma aba para fora do joelho. Para o olho do [2] Diretor de Arte.
- O casaco novo é mais fechado e comprido na coxa: ganha limpeza e perde um pouco da fresta que dava ar de movimento na corrida de frente.
- Foto no jogo de verdade (o `golpe_e4_jogo`/`fotos_e4.py` do [2] Artista Técnico, câmera de perto) não rodei: conferi só o atlas, as folhas e os GIFs. Também não rodei GUT inteiro (só o de atlas, como pedido) nem a suíte depois de uma troca oficial.
- O GIF do combo usa o impulso de 0,4 U e passos de 20 ms, como o do [2] Artista Técnico; o q1 de 23 ms pode aparecer 1–2 vezes.
- Os quadros 4x e o `projeto-teste` ficam no E:, não no projeto.
