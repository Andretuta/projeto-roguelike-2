# Tique SE r3 ? prova para visto

Fonte: seis folhas `char_tique_{idle,andar,aviso,ataque,dano,morte}_se_r3.png`. Saida: tiras de cor e relevo, GIFs, antes/depois 1x e 3x, medidas JSON. Nada instalado no jogo.

Quadros: 4/6/4/6/2/6, 256x256, pivo [128,224], altura alvo 40 px. Fundo e franja removidos; alfa final apenas 0/255. Contorno externo #0B0C16 com 2 px. O brilho final nao excede a luminancia de #B9B2A0 e o ouro #F2C94C nao aparece. Pontos soltos do ataque q1 removidos pelo componente principal.

QC: 6/6 cor e 6/6 relevo. Casco: variacao de altura idle 1, andar 4, aviso 6, ataque 7, dano 6, morte 8 px; na morte a queda reduz a altura propositalmente. Contato inferior idle [224,224,224,224]; andar [223,224,224,224,224,224], 1 px de variacao. A alternancia dos trios de patas e a passada real do andar ainda dependem de verificacao visual/no jogo; `passada_px` fica nulo.

A primeira tentativa, em `prova-2d/tique-se-r3/`, reprovou 6/6 em nitidez. Esta versao v2 corrigiu a nitidez. A prova anterior foi preservada para rastreio e nao deve ser usada.
