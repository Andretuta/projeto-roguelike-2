# Orçamento do cenário em 3D no navegador (peças 3D desenhadas em 2D: cor + relevo)

**[2] Diretor Técnico, 01/12/2026. Pedido do chefe b4cb0b45.** Vale para o jam, até 15/12. Vira ADR quando a prova do [2] Artista Técnico entrar no jogo.

## Onde estamos (medido)

| Item | Hoje | Fonte |
|---|---|---|
| Pacote Web (zip) | 36 MB: `index.wasm` 39,5 MB bruto e 6,9 MB brotli; `index.pck` 26,5 MB | `build/itch-vibejam/timerush-navegador.zip`, 01/12 |
| GPU inteira numa sala | 121,8 MB | medida do chefe |
| Herói (atlas de cor + relevo) | 17,7 MB de memória de vídeo | idem |
| Cenário carregado numa sala (robô `[bot] texturas carregadas por grupo`) | salão: kit 21,3 MB + subida 4,1 MB; `casa_pesos_1`: kit 14,6 MB + subida 4,1 MB | robô, 01/12 |
| Arte de cenário no disco | 127 PNGs, 39,2 MB. Todas com mipmaps. Formato: 72 sem perda, 54 com perda (WebP), 1 comprimida para a placa. A maior tem 1920 × 1080 | conta minha, `assets/art/environment/` |

**Atenção:** na Compatibility (Web), textura "sem perda" ou "com perda" vira RGBA8 na placa (4 bytes por pixel, +1/3 com mipmaps). A compressão do arquivo só reduz o download, **não a memória de vídeo**. Uma peça de 1024 × 1024 custa 5,6 MB de vídeo, seja qual for o formato do arquivo.

## O orçamento

| O quê | Teto | Por quê |
|---|---|---|
| **GPU inteira numa sala** | **≤ 256 MB** | Notebook com placa integrada divide a memória com o sistema, e o navegador limita a aba. Hoje: 121,8 MB |
| **Cenário de uma sala** (kit da sala + subida + fundo), **cor + relevo** | **≤ 64 MB** de vídeo | Hoje 19 a 25 MB. Sobram ~40 MB para o 3D e para o relevo novo |
| **Download do cenário** (todo o cenário do jam: kits `torre01` + `n1` + subida + fundo), no `.pck`, depois do brotli | **≤ 14 MB** | Pacote-meta de 35 MB: 6,9 do motor + ~3 dos bonecos + ~4 de som e código + 14 do cenário + folga. Medir com a exportação do Release Manager, não pelos PNGs |
| **Chamadas de desenho numa sala** | **≤ 400** (teto do ADR-0003) | Hoje 117 a 211 |

## Regras para as peças

1. **Tamanho:**
   - Lado máximo de 2048 px.
   - Peça que se repete (piso, parede): **≤ 1024 × 1024**.
   - Fundo de tela inteira: ≤ 1920 × 1080, uma por sala.
   - Densidade: 1 pixel da textura por pixel da tela a 1920 × 1080 com zoom 1. Mais que isso é desperdício.
2. **Relevo em meia resolução** (como o herói): o mapa `_n` tem metade do lado da cor, então custa 1/4. Só ganha relevo a peça que a luz das lanternas alcança. Piso de fundo e paisagem pela janela não ganham.
3. **Atlas por kit:**
   - Peças pequenas e soltas (< 512 px: mecanismos, placas, peças de parede) vão para páginas de atlas de 2048 × 2048 por kit, cor e relevo com a mesma disposição.
   - Peças que se repetem (piso, parede) **não** vão para atlas: a repetição precisa da textura inteira.
4. **Arquivo:**
   - Cor importada **com perda (WebP, qualidade ~85)**.
   - Relevo **sem perda**: a perda estraga os vetores.
   - **Mipmaps** só em peça que aparece reduzida (zoom da câmera, subida); peça sempre em 1:1 fica sem eles (−25% de vídeo).
5. **Compressão para a placa** (`vram_texture_compression`): **não usar no jam**. A Web de desktop aceita S3TC, que dá ¼ da memória, mas o download cresce e celular e Mac não leem esse formato. Fica para medir depois do jam.
6. **Toda peça nova passa por estes passos:**
   1. `python -I tools/arte_qc.py` e `--tela --nivel N` na foto da sala;
   2. a linha `[bot] texturas carregadas por grupo` do robô na sala, que tem de ficar no teto;
   3. o tamanho do `.pck` depois da exportação, medido pelo Release Manager.
7. **Corte, se estourar, nesta ordem:**
   1. relevo nas peças longe da luz;
   2. mipmaps em peça 1:1;
   3. reduzir para 768 px as peças repetidas;
   4. tirar variações do mesmo piso.

## O que a prova do Artista Técnico precisa mostrar

- Uma sala montada numa cópia, com as peças 3D em cor + relevo, e a linha do robô com o cenário dentro de 64 MB.
- Foto lado a lado com a sala atual, e `arte_qc --tela --nivel 1` passando.
- As chamadas de desenho da sala ≤ 400.

Sem isso, a peça não entra no oficial.

## Não medido

- Navegador numa placa integrada.
- Celular.
- O `.pck` com o cenário novo.
- Quanto a WebP com perda muda a nitidez das peças repetidas.
