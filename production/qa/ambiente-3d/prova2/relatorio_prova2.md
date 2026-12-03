# Ambiente em 3D, prova 2: relevo de luz na pintura de hoje ([2] Artista Técnico, 01/12/2026)

Pedido do chefe 6ffde6c2: manter a pintura de hoje e dar a ela relevo de luz.
- 0 créditos.
- Nada no oficial: tudo está nesta pasta e no E:.

**Estado: parcial.** As partes (a) e (c) estão prontas. A parte (b), sala com relevo na cópia, fotos e GIF, espera o passo de motor do [2] Programador Líder:
- chão e objetos em pé até 03/12;
- parede até 04/12;
- tudo atrás de `relief.enabled=false` no kit `n1`.

## (a) Mapas de normal das 8 peças 2D de hoje: `pecas_n/`

- **A cor não muda.**
- **Nome e convenção** combinados com o PL:
  - `<peça>_n_<tamanho da COR>.png`, na mesma pasta da cor;
  - RGB = n·0,5+0,5, com verde para cima;
  - chão no espaço do tile (R = +gx, G = −gy, B = cima);
  - parede com R ao longo, G para cima, B para a sala;
  - peças em pé no espaço da tela.
- **Meia resolução**, como manda o orçamento do DT: 512² nos chãos, 576² na parede; pilar 96×224, peso 112×119, corda 96×76, portão 208×199.
- **De onde sai a altura** (ferramenta `ferramentas/normais_da_pintura.py`):
  - da própria pintura: junta escura afunda, bloco sobe pela luz média, grão fino, latão sobe um degrau e tem aresta;
  - pilar: forma de cilindro por linha;
  - peso e corda: domo pela silhueta;
  - portão: só a borda arredondada.
  - Nos tiles todos os filtros dão a volta na borda (FFT).
- **Números** (`qc/normais.json`) contra os limites do DA (`design/ambiente-3d.md`):

  | Peça | z médio | z mínimo | Limite |
  |---|---|---|---|
  | Chão laje / b / c | 0,98 | 0,84 | z médio ≥ 0,95 e mínimo ≥ 0,82: ok. Sem brilho especular, porque o normal só serve para N·L. |
  | Parede | 0,93 | — | |
  | Portão (de frente) | 0,91 | — | ≥ 0,9 |
  | Pilar | 0,74 | — | Em pé, ≥ 0,6 |
  | Peso | 0,88 | — | Em pé, ≥ 0,6 |
  | Corda | 0,80 | — | Em pé, ≥ 0,6 |

- **Emenda:** os tiles não têm costura, conferido no mosaico 2×2.
  - O `piso_c` acusa diferença na borda porque a junta pintada fica exatamente na borda do tile.
  - A cor de hoje do `piso_c` já tem uma emenda esquerda/direita própria: 12,1 contra 2,9 entre colunas vizinhas. É da pintura, não do normal.
- **Prévia fora do jogo** (luz de um ponto, chapado × relevo): `previa_offline/previa_tiles.png` e `previa_em_pe.png`.
- O relevo do 3D da prova 1 não entrou nos tiles nem na corda, porque a forma não bate com a pintura. No pilar e no peso, a forma (cilindro, domo) faz esse papel.

## (c) Pilar e peso em 3D: `pilar_peso_3d/`

O DA aprovou (visto ao chefe).
- **Pilar refeito em escala 0,87 de altura e 1,05 de largura**, em volta do pé:
  - silhueta 369 × 100 px, hoje 371 × 102;
  - base em y 440, hoje 441;
  - pivô (96, 416) e arquivo 192 × 448 iguais.
- **Peso:** o da prova 1, sem mudança.
- Normais em meia resolução.
- `arte_qc`: 2/2 passam (`qc/pilar_peso_3d/`).
- Ferramenta: cópia de `ambiente3d.py` com `esc_z` e `esc_xy`.

## Custo estimado (o medido vem com a parte b)

- **Memória de vídeo dos 8 normais:** cerca de 4,6 MB em RGBA8, sem mipmaps no piso e na parede.
  - O teto do cenário é 64 MB; hoje a `casa_pesos_1` usa 14,6 MB de kit + 4,1 MB de subida.
- **Pacote:** 2,2 MB de PNG sem perda (o `.ctex` sem perda fica perto disso). O teto de download do cenário é 14 MB.
- **Tempo de quadro:** ainda não medido; depende do shader do PL.

## Falta (parte b)

1. Ligar o relevo na cópia em `E:\TIMERUSH-rascunhos-at\ambiente3d\projeto-copia` com os arquivos do PL.
2. Fotos lado a lado, HOJE (chapado) × HOJE COM RELEVO, câmera normal e de perto, nos dois drivers (`ferramentas/sala3d_jogo.gd` da prova 1).
3. GIF do herói andando perto do pilar e do chão.
4. Medidas: memória de vídeo, pacote, quadro.
5. `arte_qc --tela --nivel 1 --andar 1` e `tools/porta3_ruido.py` (ruído ≤ 1,3×, luz média ±3 L, margem do herói ≥ 35 L).

## Não conferido

- O relevo dentro do jogo: depende do motor.
- O aviso de golpe e os decalques por cima e sem relevo: depende do motor.
- Outros pisos da sala (madeira, chapa) e o fundo não ganharam normal, como pede a regra do orçamento ("só onde a lanterna alcança").
