# Herói 2D com mais movimento + Tique e Vigia em 2D (plano do Diretor de Arte, 02/12/2026)

Decisão do usuário (02/12): voltar ao 2D, mais movimento do boneco, sem deslize e com direção na diagonal. Fonte da verdade da lista de vistas, quadros e ordem para os dois ilustradores 2D. Mudou o número ou a ordem? Eu mudo aqui primeiro.
Técnico (qps, passada, 8 direções no código): `production/heroi-2d-direcoes.md` (Programador de Animação 2D). Acabamento: [2] Acabador de Sprites 2D. Visto: eu.

## 1. As duas queixas e a resposta de arte
| Queixa | Causa medida | Resposta |
|---|---|---|
| "Desliza no mapa" | 8 quadros em 2 vistas; passada de ~92 px no jogo contra ~58 px de pé andado (+29 a +61 px de deslize por passo); S usa a SE | **10 quadros na corrida por vista** e contato dos pés marcado por vista (Programador acerta qps e fase); poeira no contato e inclinação (item 6) |
| "Sem diagonal / sem direção" | só `se` e `ne` (4 direções espelhadas) | **5 vistas desenhadas: S, SE, L, NE, N**; as outras 3 são espelho (SO=SE, O=L, NO=NE) = 8 direções |

## 2. Vistas (sufixo da tira = `char_heroi_<anim>_<s|se|l|ne|n>_256.png`)
| Vista | Câmera | Estado hoje |
|---|---|---|
| `se` | de frente, 3/4 para a direita | existe (idle 6, corrida 8, ataque1 4, ataque2 4, ataque3 6, esquiva 4) |
| `ne` | de costas, 3/4 | existe (mesmos números) |
| `s` | de frente, reto para a câmera | **nova** |
| `l` | perfil, olhando para a direita (L); O = espelho | **nova** (candidata boa: `char_heroi_corrida_l_r1.png`) |
| `n` | de costas, reto | **nova** |
Mesma altura de câmera do `se`/`ne` (olhar de cima ~30°): nada de câmera baixa de frente nem de perfil puro.

## 3. Quadros por animação (hoje → alvo)
| Animação | Hoje | Alvo por vista | Observação |
|---|---|---|---|
| corrida | 8 | **10** | prioridade 1; contato dos pés nos quadros 1 e 6; 2 quadros no ar |
| idle | 6 | **6** (S, L, N novos; sobe/desce de ombro + capa) | prioridade 1 |
| ataque1 / ataque2 | 4 / 4 | **6 / 6** | preparo 2, golpe 2, recuperação 2 |
| ataque3 | 6 | **8** | golpe final maior |
| esquiva | 4 | **6** | |
| Badalada, dano, morte | só `se`/`ne` | ficam `se`/`ne` (lote 12 na mão do Acabador); S/L/N usam a vista mais próxima | sem pedido novo |
Sem vista nova ainda, o jogo usa a vizinha (regra do Programador): nada trava esperando arte.

## 4. Ordem e datas (congelamento 13/12)
1. **Já**: lote 12 do herói (Badalada se/ne, dano se/ne, morte se/ne) acabado pelo Acabador; **Badalada `se` r2** pedido ao Ilustrador 2D do Herói (r1 serve até lá).
2. **até 05/12 — Fase A**: idle + corrida em **S, L, N** e corrida **SE e NE** (8 folhas) com guia de pose. Depois: **folha de uniformidade** (as 5 vistas do idle lado a lado) para o meu visto ANTES da fase B.
3. **até 09/12 — Fase B**: ataque1, esquiva, ataque2, ataque3 em S, L, N (12 folhas), nesta ordem.
4. 10–12/12: consertos do visto e fotos no jogo; 13/12 congela.

## 4b. Método (decidi: o do chefe, com 3 regras)
- **[2] Animador Técnico 3D** renderiza folhas-guia de POSE: o boneco 3D em cinza liso, mesma câmera do `se`/`ne`, no lugar (sem andar), pés na mesma linha, 5×2 quadros por folha (idle 3×2).
- **[2] Ilustrador 2D do Herói** desenha **por cima**, no traço e na proporção 2D (`ref_heroi_proporcao_nova_1536x1024.png`), não nas do 3D. O guia dá só a pose e o ritmo.
- Regras: (1) uma ilustradora/ilustrador por animação e vista, nunca dois estilos na mesma tira; (2) cada pedido leva a ficha do boneco (item 5) e a imagem de referência; (3) **sem guia, sem folha**: folha sem guia volta (a `corrida_s/l_r1` de hoje foi feita sem guia).

## 5. Ficha do boneco (igual em todas as vistas; colar em todo pedido)
Cabelo marfim claro com **uma mecha ciano** na frente; casaco comprido marfim `#F4EAD5` com 3 pontas atrás; camisa marfim, mangas arregaçadas; cinto marrom com **fivela redonda de latão em engrenagem (sem ponteiros de relógio)**; calça cinza-azulada escura larga; botas marrons com 2 fivelas; luvas marrons; **espada de ponteiro na mão direita** (cabo de latão, lâmina ciano em losango). Traço tinta `#0B0C16` de 2 px no jogo (no desenho: o dobro, grosso e uniforme), 3 valores por superfície, borda dura, sem degradê. Sem ouro `#F2C94C`, sem vermelho (menos o aviso do jogo), sem algarismo, sem letra.
Medida: cabeça ~1/4,3 da altura; figura 140 a 146 px de altura no quadro 256 (pivô [128,224]) com o mesmo tamanho em todas as vistas.

## 6. Deslize e movimento barato (Artista Técnico mede; eu dou o visto no GIF)
- **ESPECIFICAÇÃO ÚNICA DA CORRIDA (chefe, 02/12 03:10; SUBSTITUI os números de 12 qps, que davam passo maior que o boneco; medida pelo Artista Técnico no jogo, `production/qa/evidence/heroi-2d-movimento/rodada-1/`).** Velocidade cheia 5,5 U/s; **20 qps; ciclo de 10 quadros = 0,5 s = 2 passos** (vista com 8 quadros vale, a 20 qps). `passada_px` (chão andado por ciclo): **176 px em L/O, 139 px nas diagonais, 88 px em S/N** (por passo 88 / 70 / 44). Pé de apoio no chão **3 quadros seguidos por passo e recua POR IGUAL** em cada um: **17,6 px na horizontal em L/O; 12,4 px em x e 6,2 px em y nas diagonais; 8,8 px na vertical em S/N**; entre os apoios, voo curto (1 a 2 quadros com os dois pés fora do chão). Defeito a nunca repetir (tira atual): o apoio anda −34 px num quadro e +2 no seguinte (vai e vem de ±17 px) e não fecha em fps nenhum.
- **Critério de visto da corrida:** recuo por quadro dentro de **3 px** do valor da vista e **sem vai e vem**; fora disso a folha/tira volta. O corpo fica fixo no quadro; o pé é que recua (**na corrida NÃO se alinha o pé de apoio no pivô**; vale só para golpe e parado). O Acabador reprova no JSON de medidas (quadros de apoio de cada pé, recuo por quadro e `passada_px`). **SE e NE de corrida entram na Fase A** (as duas que estão no jogo têm o vai e vem): refazer em 10 quadros pelo mesmo método, com guia.
- Movimento barato na engine: inclinação de 4–6° para o lado do movimento; esmaga-e-estica 4% no contato; poeira de 3 quadros no contato do pé; ponta da capa e mecha com 1 quadro de atraso. Meu visto: GIF 3× da corrida em 8 direções girando, sem pé escorregando e sem salto de escala entre vistas.

## 7. Uniformidade e meu visto
Antes de cada fase fechar: **folha de uniformidade** = o mesmo quadro (idle 1) nas 5 vistas + as 8 direções em círculo. Reprovo se: a cabeça muda de tamanho entre vistas (>6%), a fivela ou a espada trocam de lado, a mecha ciano some, ou o traço engrossa/afina. Visto por folha: SIM / SIM COM CONSERTOS / NÃO, com quadro e motivo.

## 8. Receita de acabamento (para o Acabador; medida na bancada, 02/12)
Recorte do fundo → `dehalo(clean_alpha(60,235))` → **engrossar o traço em 1 px antes de reduzir** (`thicken(r=1)` da bancada: 2 px no quadro 256 e contorno fechado ≥99%) → reduzir a escala fixa por folha (figura em pé = 146 px) → quadro 256, pivô [128,224], `--sem-pulo` nos golpes → `tools/arte_conserta.py personagem` (tinta `#0B0C16`) → `tools/arte_qc.py`. `r=2` ou mais engrossa demais (4 a 6 px) e `r=0` deixa 1 px. Com `r=1` as 6 tiras do lote 12 passam no QC. Receita pronta em `production/qa/receitas/` (`heroi_lote12.py` com `acabamento.py`, `corrida_poses.py`, `heroi_folha.py`).

## 9. Inimigos em 2D (SÓ `se`, o jogo espelha para `sw`)
| Inimigo | Hoje no jogo | Desenho a fazer | Quadros | Prazo |
|---|---|---|---|---|
| **Tique** | Corda-Curta a 55% (provisório) | besouro de latão escuro com chave de corda, **câmera de cima 3/4 como a do Corda-Curta**, traço grosso e 3 valores (r1 saiu chapado, de câmera baixa e com casco claro demais) | idle 4, andar 6 (pernas em 2 grupos), aviso 4 (olhos `#E5383B`), ataque 6, dano 2, morte 6 | **07/12** |
| **Vigia** | Corda-Curta a 1,8× (provisório) | autômato com cabeça-mostrador, pêndulo e chave, **forma da frente de proporção de jogo** de hoje, quadro 512 pivô [256,448], 300 px de altura | as 8 poses da prioridade 1 de `production/pedidos-ilustrador/2026-12-01_jam_vigia.md` + `morte` + `idle_b` (10) | **10/12** (só se o Tique fechar em 07/12) |
| Atirador, Corda-Curta | 2D de hoje | nada novo; só "mais movimento" se sobrar tempo | — | — |
Regras de cor dos inimigos valem: sem ouro, nada mais claro que `#B9B2A0`, sem ciano, vermelho só no aviso (3 tons, 2 px de tinta). Quadro final 256, pivô [128,224] (Vigia 512).
Corte se faltar tempo: Vigia com idle + andar + 4 avisos + brecha + morte (8 poses) e o resto como hoje.
