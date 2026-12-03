# Compressão com perda nas texturas: parecer do Diretor de Arte (02/12/2026)

Pedido do chefe (msg 39b919e1), medida do Release Manager: `compress/mode=1` (lossy, qualidade 0,7) em 177 texturas de `assets/art/` (fora de `concept/` e `antigo/`) leva o pacote de 58,5 para 19,1 MB.

**Veredito: ACEITA SÓ PARA CENÁRIO (`assets/art/environment/**`). Personagens, HUD, cartas e mapas normais do herói ficam sem perda (`compress/mode=0`).**

## Como medi (nada foi mexido no projeto)

- Copiei o projeto para o meu espaço (`Agents/.../lossy-prova/projeto`, sem `production`, `concept`, `antigo`), troquei `compress/mode` nos `.import`, reimportei com a Godot 4.7.2 e li as texturas já decodificadas pela engine (é o que o jogo mostra). Não usei os arquivos do Release Manager (não existem lossy prontos; a medida dele foi só em rascunho).
- Três configurações: (A) tudo com perda, (B) só cenário com perda, (C) original sem perda. Fotos de robô escondido, 1920x1080, pastas novas: `fotos_sem_perda/`, `fotos_com_perda/` (A), `fotos_so_cenario_com_perda/` (B). Cada pasta tem `fight/` (25), `tour/` (8) e `casa/` (3, Casa dos Pesos).
- O robô não é igual de uma rodada para outra (a luta muda), então a diferença por foto nas pastas `fight/` não vale; valem as câmeras fixas do passeio (`tour/`) e a Casa dos Pesos.

## Recortes de prova (100% e ampliados; esquerda sem perda, meio com perda, direita diferença x4)

| Arquivo | Peça | O que se vê |
|---|---|---|
| `01`, `02` | herói (quadro e 4x) | pontilhado de cor no casaco marfim, franja rosada no cabelo e na faixa ciano, contorno de tinta com pixels coloridos. PSNR 27,9 dB. **Perde o traço limpo.** |
| `03`, `04` | Corda-Curta (quadro e 4x) | cobre ganha ruído rosa e azul, contorno do bronze engrossa e suja. PSNR 26,8 dB. **Reprovado.** |
| `05`, `06` | piso laje | idêntico a olho em 100% e em 4x (PSNR 35 dB; piso `tile_1024` 39,5 dB). **Aceito.** |
| `07`, `08` | pilar, contrapeso | sem diferença que se veja em 100%. **Aceito.** |
| `12`, `13` | medalhão do piso, moldura da janela | sem diferença que se veja. **Aceito.** |
| `09` | mostrador do HUD | borda de latão com manchas, marcas com franja laranja, fundo azul com ruído. **Reprovado (HUD sem perda).** |
| `10`, `11` | moldura da carta, naipe | franja colorida em todo o contorno grosso. **Reprovado (cartas sem perda).** |
| `14` | foto da luta (Casa dos Pesos) | herói e Corda-Curta ficam mais "sujos" e o cenário não muda. |
| `15` | foto com o painel de mensagem | o painel é desenhado em código (StyleBox + fonte), **não é textura**: a compressão não o toca. O que muda na foto é só o tapete e o piso atrás. |
| `16` | foto da Badalada | cenas diferentes entre rodadas (robô), só como vista. |

Peso (soma dos PNG de origem contra o resultado em lossy, das 177 texturas): cenário 121 peças **39,1 → 4,0 MB**; personagens 25 peças 2,2 → 0,9; mapas normais do herói 18 peças 1,0 → 0,2; HUD e cartas 13 peças 1,0 → 0,1. **O cenário é 90% do peso e dá quase todo o ganho.** Estimativa do pacote só com cenário em lossy: **uns 22 a 23 MB brutos** (58,5 menos uns 35). O Release Manager precisa refazer a medida para confirmar.

## `tools/arte_qc.py --tela` nas três configurações

- **Casa dos Pesos (`--nivel 1 --andar 1`, a do jam):** sem perda 3/3 passam (latão 1,9%), tudo com perda 3/3 passam (1,7 a 1,8%), só cenário 3/3 passam (1,7%). Luz, croma e matiz iguais dentro de 1 ponto.
- **Passeio do Salão (`--tela`; o Salão não está no jam):** sem perda 8/8, latão médio 7,10%. **Tudo com perda: 2 reprovadas (latão 3,90% e 3,98%, piso 4%), média 6,32%.** Só cenário: 1 reprovada (câmera 5, 3,98%), média 6,92%. O latão cai porque o lossy suja e desbota os detalhes finos de latão; nos bonecos e no HUD isso pesa mais.
- A régua mede o conjunto, não o contorno. Ela não pega a perda do traço do herói (as fotos passam), quem pega é o olho nos recortes `01` a `04`.

## O que fazer (para o Release Manager e o Programador Líder)

- `compress/mode=1` só em `assets/art/environment/` (inclui `n1/`). Manter em 0 (sem perda): `assets/art/characters/` (inclui os `_n_` do herói), `assets/art/ui/`, e tudo o que for do Vigia e do Tique quando chegarem.
- Regra para o futuro: peça nova de personagem, HUD, carta, fonte em imagem e qualquer coisa com contorno de tinta de 1 a 3 px fica sem perda. Cenário grande e texturado pode ir com perda.
- Refazer as fotos finais da Casa dos Pesos DEPOIS de aplicar, com o robô, e passar o `--tela --nivel 1 --andar 1`.

## O que não conferi

- A medida de 19,1 MB do Release Manager e a do pacote com só cenário (a minha é estimativa por soma de arquivos, não um pck exportado).
- Navegador real (web): usei a engine no Windows. O decodificador é o mesmo, mas não olhei no Chrome.
- As 67 texturas que já estavam em `compress/mode=2` (VRAM) no projeto atual, incluindo os mapas normais do herói: não mexi; na minha cópia todas foram para 1 só para medir.
- As 36 fotos de cada pasta não foram todas vistas por mim; olhei os recortes listados.
