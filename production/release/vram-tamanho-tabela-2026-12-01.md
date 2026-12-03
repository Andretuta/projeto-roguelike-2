# Texturas do cenário: VRAM comprimida x com perda x sem perda (01/12/2026)

Autor: [2] Release Manager. Pedido do CHEFAO COPIAS para a entrega de 03/12 (tabela de 3 colunas). Nada foi aplicado ao projeto: as três versões estão em cópias de rascunho fora do repositório (`variantes-2026-12-01/`).

## O que muda entre as três versões

Só as 55 texturas de `assets/art/environment/**` que estão em `compress/mode=2` (VRAM, BPTC) mudam. As outras 99 do cenário ficam no modo 0 nas três. As 12 texturas em VRAM fora do cenário também ficam como estão.

| Versão | Cenário (55 antes em VRAM) | Como fica na memória de vídeo |
|---|---|---|
| **A, como está hoje** | modo 2, VRAM (BPTC) | comprimida: 1 byte por pixel |
| **B, com perda** | modo 1 (WebP, qualidade 0,7) | descomprimida na placa: 4 bytes por pixel |
| **C, sem perda** | modo 0 | descomprimida na placa: 4 bytes por pixel |

## Tamanho (pacote Web com a mesma build de jogo)

| Medida | A, como está | B, cenário com perda | C, cenário sem perda |
|---|---|---|---|
| `index.pck` (bytes) | 58.046.004 (58,0 MB) | 26.902.208 (26,9 MB) | 57.930.720 (57,9 MB) |
| zip do pacote (bytes) | 55.086.916 (55,1 MB) | 32.822.303 (32,8 MB) | 63.747.994 (63,7 MB) |

O `index.wasm` (39.514.754 bytes) é igual nas três. O zip de C é maior que o de A porque o WebP comprime melhor que a textura BPTC já comprimida, mas em disco o modo sem perda ocupa mais.

## Memória de vídeo (Debug Menu, desktop, Compatibility, 1280×720)

Leitura do contador `VRAM:` da barra do Debug Menu, feita em uma foto por versão. São pontos únicos, não médias.

| Lugar | A, como está | B, com perda | C, sem perda |
|---|---|---|---|
| Casa dos Pesos (`casa_pesos_1`, foto 01) | 93 MB | 125 MB | 120 MB |
| Salão (combate, foto 03) | 101 MB | 146 MB | 150 MB |

Leitura: a versão comprimida (A) economiza cerca de 25 a 50 MB de memória de vídeo. Com perda ou sem perda, o cenário sai do disco menor ou igual, mas ocupa mais placa. O tamanho em disco e a memória de vídeo andam em sentidos opostos.

Observação: o desktop mede VRAM com o Debug Menu; a versão web não tem o menu no pacote (é de propósito). A medida da web não está disponível.

## Desempenho (navegador headless, Edge, placa NVIDIA RTX 3060 via ANGLE, 127.0.0.1)

Cada versão em uma rodada, sem repetição. Valores em FPS (quadros por segundo) e segundos.

| Medida | A, como está | B, com perda | C, sem perda |
|---|---|---|---|
| FPS parado | 164,7 | 165,3 | 165,3 |
| FPS andando | 156,0 | 125,3 | 153,0 |
| FPS na luta | 147,3 | 135,7 | 157,7 |
| Motor da Godot começou (s) | 6,3 (*) | 1,17 | 1,5 |

(*) A primeira rodada do dia foi com o cache do navegador frio: o número do A não é comparável. Ver "O que não ficou provado".

As diferenças de FPS entre as rodadas são maiores que o efeito das texturas (a rodada da B andando caiu para 125; a da C ficou em 153). Não há evidência de que alguma versão seja mais lenta de forma consistente.

## Controle de qualidade (`tools/arte_qc.py --tela --nivel 1 --andar 1`)

- **A, fotos novas da Casa dos Pesos** (3 capturas): 0 reprovadas.
- **B, fotos novas** (3 capturas): 0 reprovadas. Pedra com matiz 260 a 262 (faixa 235 a 270), croma 11,6 a 12,1 (máximo 15), luz 14,7 a 16,6 (mínimo 14).
- **C, fotos novas** (3 capturas): 0 reprovadas.
- **Rodada 1 anterior** (versão com perda de 72 texturas, as 55 de VRAM ainda em modo 2): 3 de 3 reprovadas. Matiz da pedra 289 (fora de 235 a 270), croma 21,7 (máximo 15), luz 12,2 (mínimo 14). A linha de base sem perda, da mesma rodada, passa nas três.

Resposta à pergunta do chefe, "por que testou pior na rodada que reverti": na rodada 1 as 55 texturas de VRAM estavam fora da troca (ficaram em modo 2 nas duas versões). Então o defeito veio das 72 texturas com perda, não da soma de VRAM com perda. Agora, com 55 com perda e 99 sem perda, o conjunto mudou e a reprovação não se repete. Não sei qual das 72 texturas causou o desvio de cor: só saberemos testando o conjunto de 127 com perda. Isso não foi feito.

Fotos: `production/release/variantes-tabela-2026-12-01/casa-fotos-A|B|C/` (para o [2] Diretor de Arte julgar), e `salao-fotos-A|B|C/` para o Salão. As fotos têm o overlay do Debug Menu no canto superior direito, o que pode mexer um pouco nas medidas de cor; o Diretor de Arte deve julgar com o overlay desligado se quiser.

## Por que as 55 texturas estão em VRAM (histórico)

Decisão de 30/11/2026, em `production/TIME.md` (seção de texturas, linhas 219 a 221): o BPTC foi escolhido para caber no orçamento de memória de vídeo por sala. Medido em 30/11: total pelo monitor da engine 90,4 MB no jogo inteiro antes do BPTC e 51,2 MB no passeio depois do BPTC (kit 19,0 MB, fundo e poço 4,1 MB). O teto do kit é 64 MB por sala. A prova de 30/11 mostrou que os dois drivers carregam o `.bptc.ctex` direto, sem erro, e a foto não mudou visualmente. Quer dizer: trocar as 55 para modo 0 ou modo 1 aumenta a memória de vídeo da sala (A 93 contra 120 a 125 na Casa), e isso volta a pesar no orçamento de 80 MB por sala. Não foi visto travada, mas o orçamento foi pensado para isso.

Recomendação: manter A (VRAM) para o desktop. Para o tamanho do download do navegador, o caminho que sobra é B (com perda) só se o Diretor de Arte aprovar o conjunto inteiro, e medir de novo a memória de vídeo em cada sala. Como o download da web usa o pck, B reduz de 58 MB para 27 MB, mas a memória de vídeo sobe ~30 MB. A decisão de qual fica é do chefe.

## O que não ficou provado

- Tempo de primeira tela da A: a medida desta rodada ficou 6,3 s por cache frio, e não foi repetida nesta entrega. Antes (rodada anterior, mesmo conteúdo, final-A) o motor começou em 1,6 s e o renderizador ficou pronto em ~5,2 s.
- Memória de vídeo na web: não medida (o Debug Menu não vai no pacote).
- Uma foto por sala: não há média de várias fotos nem de várias partidas.
- Teste de 127 texturas com perda (o conjunto completo): não feito.
- Som: não relacionado a esta tabela.
- Hardware diferente da RTX 3060: não testado.
- Nada foi aplicado no projeto (`project.godot` e os `.import` do projeto estão como antes, no modo original de A).

## Arquivos

- Cópias de rascunho e pacotes: `variantes-2026-12-01/` (fora do repositório): `A-atual`, `B-cenario-com-perda`, `C-cenario-sem-perda`, `out-*` (pacotes), `*.zip`, `rodar-*.sh`, `vram-55.txt` (as 55 texturas).
- Medidas do navegador: `production/release/variantes-tabela-2026-12-01/{A,B,C}/resultados.json`, capturas em cada pasta.
- VRAM e fotos: `production/release/variantes-tabela-2026-12-01/vram-A|B|C/`, `casa-fotos-A|B|C/`, `salao-fotos-A|B|C/`, recortes `vram-recorte-casa.png` e `vram-recorte-salao.png`.
- Controle de qualidade: `production/release/variantes-tabela-2026-12-01/qc-rodada1-com-perda/` e `qc-rodada1-sem-perda/`, e as saídas da rodada atual no terminal (sem JSON gravado).
