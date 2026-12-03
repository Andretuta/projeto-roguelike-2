# Ambiente em 3D, prova 3: rodada de ajustes (visto do DA, 02/12/2026)

**[2] Artista de Ambiente 3D.** Créditos gastos: 0. Nada do oficial foi mexido: peças novas em `assets/art/environment/prova3d/`
(as da primeira rodada estão em `prova3d/antigo_r2/` e em `pecas/antigo_r2/`); fotos com relevo ligado só na cópia de teste
`E:\TIMERUSH-rascunhos-ambiente\projeto-copia`. Ferramentas: `ferramentas/pos_ambiente3d.py` (versão anterior em `ferramentas/antigo_r2/`),
`ferramentas/ambiente3d.py` (parâmetro novo `dial_esc`), `ferramentas/sala3d_jogo.gd` (cena nova `h_arena_aviso`).

## O que o DA pediu e o que foi feito

| Peça | Pedido | Feito |
|---|---|---|
| Arena `mostrador_iv` | (a) mostrador menor, placa de chegada fora do VI | Modelo reduzido a **0,76** (raio 15,65 → 11,9 U, diâmetro 23,8 U; a sala tem 36 × 36 U, centro em (18, 18)). Correção de uma conta minha: com 0,86 o VI descia até y = 29,0 U e a placa de chegada (começa em y = 28) o cobria; medido no render, com 0,76 a borda de baixo do VI fica em y = 27,7 U e a foto `e_arena_chegada` mostra o VI inteiro. Os 12 algarismos ficam à vista. Versão com 0,86 em `prova3d/antigo_r3/`. |
| | (b) miolo escuro sob o Vigia | Disco de pedra escura até r ≈ 5,3 U (pista interna inteira, sem cortar bloco ao meio), engrenagem e aro interno em `#6B4A1E` com luz `#8A6A2A` (tom exato, nunca acima de `#B8862F`). |
| | (c) latão ≤ 5% | Aro externo, aro do meio e engrenagem em `#6B4A1E`; só algarismos e moldura do IV em `#8A6A2A` (teto `#B8862F`, sem realce acima). Latão na tela: **0,7–3,0%** (antes 4,9–7,7%; hoje 1,3–3,9%). |
| | (d) IV em destaque | Mantido (moldura, sem luz própria). Sem XIII, sem data, sem algarismo fora do mostrador. |
| | (e) aviso vermelho por cima dos anéis | Foto nova `h_arena_aviso` (Pêndulo, 0,5 s dentro do aviso de 1,1 s): o vermelho fica por cima dos anéis e do miolo, a engrenagem e o chefe leem bem. |
| Chão da `casa_pesos_1` (laje, B, C) | (a) sujeira de junta e manchas escuras em ~15% das lajes | 15% das lajes (≥ 0,45 U de lado; 14 de 97 trechos de laje no `piso_laje`) com mancha escura e sujeira na junta, ~4 L abaixo da pedra, sem brilho especular. |
| | (b) variação de tom por laje | ±2 L e ±2,5° de matiz (Lab) por laje, sorteado por laje (inclusive as que cruzam a emenda). |
| | (c) bordas onduladas | Juntas entortadas com ruído periódico de 2,5 px (em 1x); emenda nos 4 lados continua (0,5 a 1,9 / 255; limite 3,0). |
| | (d) matiz | Média mantida (hoje 262–263 na tela); 3D fica em 259–265 nas fotos. Li "deslocar 2° para o violeta" e "manter" como: manter a média e deixar as lajes variarem em torno dela. |
| Pilar 3D | latão mais escuro, fuste azul-violeta | Latão em marrom de hoje (L 38 / C 25 / matiz 72; sombra `#6B4A1E`, teto L 50 < `#B8862F`). **Fuste: medi o matiz do fuste do pilar de hoje e do 3D no mesmo espaço (Lab) e dá 227–228° nos dois**; o desvio que o DA mediu vinha da tampa laranja e da maior área de latão (28% × 20%). Fuste só um pouco mais claro (L +1,3). Pivô `(96, 416)` e tamanho iguais. |
| Peso grande 3D | azul +5, saturação e valor | Corpo na cor do painel de hoje (era verde: painel RGB 13,55,54 → hoje 26,60,72); média da peça: RGB (48,69,80) × hoje (49,70,80); saturação 0,40 × 0,39; valor 0,32 × 0,32. Lascas: as de hoje ainda ganham de perto (não acrescentei lascas). |

## As 4 portas (nova rodada, 32 pares hoje × 3D, `opengl3` e `opengl3_angle`; logs em `qc/rodada_ajustes/`)

1. **Cor do nível (`arte_qc --tela`)**: passa 100% nos 4 conjuntos (casa e arena, 2 drivers). Pedra luz 15,0–17,3; matiz 259–265; claros ≤ 0,2%.
2. **Acabamento das peças (`arte_qc`)**: 6 de 6 (`qc/rodada_ajustes/porta2_pecas.txt`).
3. **Ruído e leitura (`porta3_ruido`)**: 32 de 32 pares. Ruído do 3D = 0,92–0,98× o de hoje (normal) e 0,50–0,88× (de perto); luz média do cenário −1,0 a +0,1 L (normal) e −2,6 a +0,9 L (perto); margem do herói 38,5–53,5 L (mínimo 35).
4. **Peça técnica (`qc/rodada_ajustes/porta4.json`)**: 6 de 6. Emenda: laje 0,52/0,66, B 1,93/1,61, C 1,82/0,97 (limite 3,0). Normal z: laje 0,995, B 0,991, C 0,995, mostrador 0,983, pilar 0,899, peso 0,854. Tamanho igual ao de hoje nas 5 peças que substituem arquivo; preto puro 0,0%.

## Desempenho (mesmas cenas, `qc/rodada_ajustes/sala3d_*.json`)
- Quadro médio igual ao de hoje (casa 6,06 ms, arena 6,06 ms em `opengl3`; `opengl3_angle` casa 7,8–9,9 ms × hoje 9,2–13,7 ms, arena 3,7–5,5 ms × 3,8–4,8 ms).
- Memória de textura: casa 112,7 MB (hoje 109,6), arena 135,6 MB (hoje 107,2; cenário 81,0 MB, teto 96). Chamadas de desenho iguais.
- 0 janelas na tela e 0 foco roubado nas 8 rodadas.

## Franco: melhor ou pior que a sala de hoje?
- **Arena: melhor**, e agora mais legível: miolo escuro faz o Vigia saltar, latão no nível de hoje, aviso vermelho por cima de tudo.
- **Chão da casa: ainda empate.** Com variação por laje, sujeira e juntas tortas lê menos como "uma superfície só", e o relevo reage à luz; mas a pintura de hoje tem rachaduras e pátina mais ricas de perto.
- **Pilar:** mesma silhueta; ainda tem 3 cintas de latão contra 2 do de hoje (geometria aprovada na prova 2; não mexi).
- **Peso:** cor agora igual à de hoje; de perto, lascas e parafusos de hoje ainda são melhores.

## Não conferido
Build Web em navegador real, placa de vídeo integrada, combate jogado por pessoa (inimigos parados nas fotos), GPU ms no `opengl3_angle`. O gancho do mostrador só existe na cópia de teste; o oficial precisa do [2] Programador Líder (ele é dono dos arquivos de chão e arena até 03/12).

## Reaferição da arena com o mostrador a 0,76 (VI livre)
Fotos novas só da arena (`opengl3` e `opengl3_angle`, 16 lado a lado em `fotos/rodada_ajustes/`; as de 0,86 estão em `fotos/rodada_ajustes/antigo_r3/`). Porta 1: passa (latão 0,7–3,0%). Porta 2: passa. Porta 3: 16 de 16 pares (ruído 0,51–1,00× o de hoje; margem do herói 38,3–42,9 L). Porta 4: normal z 0,985, preto puro 0,0%, 2048 × 2048. Quadro 3,3–6,1 ms, memória de textura 135,6 MB (igual à de antes). 0 janelas na tela.
