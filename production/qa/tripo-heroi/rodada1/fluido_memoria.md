# "Fluido" pelo caminho A (tiras prontas de 3D): download e memória de vídeo

[2] Artista Técnico, 01/12/2026. Pedido do chefe: f95c939f, item 1. Pedido do [2] Diretor Técnico: `production/decisao-bonecos-3d.md`, item 1.

Conta: `ferramentas/conta_fluido.py`. Números completos: `conta_fluido.json`.

**Veredito seco:**
- **Download:** cabe em ≤ 12 MB com 12 qps em parado e andando, 24 qps nos golpes do herói, 16 qps nos golpes dos inimigos e do Vigia, e relevo em meia resolução. Dá 10,6 MB, ou 7,4 MB com a cor em WebP com perda.
- **Memória de vídeo:** com quadros inteiros de 256 e 512, **estoura** os 256 MB em quase tudo que tem relevo (315 MB na mistura acima). Só cabe com **atlas recortado**: cada quadro guarda só a caixa da figura, e com isso a mistura acima cai para 96 MB.
- **4096 px:** tira de 256 com mais de 16 quadros (ou de 512 com mais de 8) passa do limite. O atlas recortado resolve isso também.
- **O Vigia** é o que mais pesa: metade do download e da memória, por causa do quadro de 512.

## Base da conta

- **Peso de 1 quadro de 256**, medido nas tiras do herói 3D desta rodada, em WebP sem perda (o que a Godot grava hoje, com `compress/mode=0`):

  | Parte | Por quadro |
  |---|---|
  | cor sem perda | 6,8 KB |
  | cor com perda (q90) | 3,7 KB |
  | relevo | 10,7 KB |
  | relevo em meia resolução (128 px) | 3,5 KB |

  - **Atenção:** o desenho de hoje pesa **15,0 KB** de cor e **13,5 KB** de relevo por quadro. Um modelo novo com textura mais rica pode chegar perto disso. Para esse caso, ponha uma margem de até ×2 na cor, ou passe a cor para WebP com perda.
- **Brotli:** quase não reduz as imagens, que já vêm comprimidas (WebP). Nos números abaixo, a imagem conta como já comprimida.
- **Memória de vídeo:** RGBA8 sem compressão, 256 KB por quadro de 256 (o jogo não usa compressão de vídeo nas tiras).
  - O relevo RGB conta como 4 bytes por pixel, que é como a maioria dos drivers guarda.
  - Em meia resolução, o relevo ocupa 1/4.
  - As tiras ficam na memória depois da 1ª vez (cache do `ActorSprite`).
- **Bonecos:**

  | Boneco | Quadro | Direções |
  |---|---|---|
  | herói | 256 | 2 espelhadas |
  | Corda-Curta | 256 | 2 espelhadas |
  | Atirador | 256 | 2 espelhadas |
  | Tique | 256 | 2 espelhadas |
  | Vigia | 512 | 1 (`se`, como diz o guia de arte dos guardiões) |

- **Animações e durações:**
  - **Herói:** idle 1 s (suposto), corrida 0,67, ataque1 e ataque2 0,30, ataque3 0,55, especial 0,55, esquiva 0,22, morte 0,8. Vêm de `combat_hero.json`.
  - **Inimigos:** idle, andar, aviso, ataque, brecha, dano e morte. Vêm de `combat_enemies.json` e dos quadros de hoje.
  - **Vigia:** 11 animações, **todas supostas**: idle, andar, 3 avisos, 3 golpes, fase 2, dano e queda.
  - "Lentas" são idle, corrida, andar e brecha; o resto é "rápido".

## Tabela: os 5 bonecos juntos, com quadros inteiros (sem recorte)

| qps lento / rápido | Relevo | Cor | Quadros | Download | Memória de vídeo | Maior tira |
|---|---|---|---|---|---|---|
| 12 / 12 | não | sem perda | 490 | 5,5 MB | 199 MB | 9216 px |
| 12 / 12 | meia | sem perda | 490 | 8,3 MB | 249 MB | 9216 px |
| 12 / 12 | cheio | sem perda | 490 | 14,2 MB | 398 MB | 9216 px |
| 12 / 16 | meia | sem perda | 577 | 10,0 MB | 299 MB | 12288 px |
| 12 / 16 | meia | com perda | 577 | 7,1 MB | 299 MB | 12288 px |
| 16 / 16 | meia | sem perda | 627 | 10,7 MB | 321 MB | 12288 px |
| 12 / 24 | não | sem perda | 786 | 9,2 MB | 333 MB | 18432 px |
| 12 / 24 | meia | sem perda | 786 | **13,9 MB** | 416 MB | 18432 px |
| 12 / 24 | meia | com perda | 786 | 9,8 MB | 416 MB | 18432 px |
| 12 / 24 | cheio | sem perda | 786 | **23,8 MB** | 666 MB | 18432 px |
| 16 / 24 | meia | sem perda | 836 | **14,7 MB** | 438 MB | 18432 px |
| 24 / 24 | meia | sem perda | 958 | **16,4 MB** | 489 MB | 18432 px |
| 24 / 24 | cheio | sem perda | 958 | **28,0 MB** | 782 MB | 18432 px |

**Onde estoura:**
- **Download (12 MB):**
  - estoura com relevo cheio a partir de 12/12 (14,2 MB);
  - com relevo em meia resolução e cor sem perda, a partir de 12/24 em todos os bonecos (13,9 MB);
  - a cor com perda empurra o limite: 24/24 com meia resolução dá 11,6 MB.
- **Memória de vídeo (256 MB):** com quadros inteiros, só cabem 12/12 ou 12/16 sem relevo, ou 12/12 com meia resolução (249 MB, no limite).

## Com atlas recortado

A figura ocupa, em média, **24%** do quadro. Foram medidas 130 quadros das tiras de hoje e do herói 3D; o máximo foi 47%. A conta supõe 80% de aproveitamento no empacotamento.

| Mistura (relevo em meia resolução) | Download, cor sem perda | Download, cor com perda | Memória de vídeo |
|---|---|---|---|
| **Recomendada:** herói 12/24; inimigos e Vigia 12/16 | **10,6 MB** | 7,4 MB | **96 MB** |
| Todos 12/24 | 13,9 MB | — | 127 MB |
| Todos 16/24 | 14,7 MB | — | 133 MB |
| Todos 24/24 | 16,4 MB | — | 149 MB |
| Todos 24/24 com relevo cheio | 28,0 MB | — | 238 MB |

**Mistura recomendada, boneco a boneco** (quadros; download sem perda; memória recortada):

| Boneco | Quadros | Download | Memória |
|---|---|---|---|
| herói | 182 | 1,9 MB | 17 MB |
| Corda-Curta | 112 | 1,2 MB | 11 MB |
| Atirador | 98 | 1,0 MB | 9 MB |
| Tique | 108 | 1,1 MB | 10 MB |
| Vigia | 127 | **5,3 MB** | **48 MB** |

## Respostas ao Diretor Técnico

- **Quantos qps cabem por animação:**
  - **Herói:** 24 nos golpes, na esquiva e na morte; 12 em parado e correndo. Subir parado e correndo para 16 custa +0,1 MB.
  - **Inimigos e Vigia:** 16 nos golpes, avisos, dano e morte; 12 no resto.
  - Golpes a 24 em todos os inimigos levam o total a 13,9 MB, acima do teto. Só cabe com a cor com perda.
  - **Atenção às animações curtas:** a 24 qps, ataque1 tem 8 quadros, a esquiva 6 e o dano 5. O ganho de "fluido" está mais nos golpes e na esquiva do que no parado.
- **O relevo pode ser de meia resolução?**
  - **Pela conta:** sim. Ele cai de 10,7 para 3,5 KB por quadro, e a memória cai para 1/4.
  - **Pelo shader:** sim, em princípio. O `actor_sprite.gdshader` lê o relevo pela mesma UV da cor (`texture(normal_tex, UV)`), então uma tira de relevo com o mesmo arranjo e metade do tamanho cai no lugar certo.
  - **Não testei no jogo.** A borda do contorno (2 px) fica com a normal borrada em meio pixel; deve sumir na luz, mas precisa de foto.
- **Tira acima de 4096 px:**
  - **Grade simples:** precisa de uma mudança pequena no `ActorSprite._show` (linha = índice ÷ colunas). O `actor_sprite.gd` não é meu; quem decide é você ou o Programador Líder.
  - **Atlas recortado:** resolve o limite e a memória de uma vez, mas precisa de mais código:
    - cada quadro com retângulo e deslocamento de um JSON;
    - o `frame_uv` do shader por quadro.
  - Na minha estimativa, meio dia de código mais o empacotador na ferramenta (eu faço o empacotador).

## O que não conferi

- **Peso dos modelos novos:** foi medido só no herói de 7 cabeças, que pesa menos que o desenho (6,8 contra 15,0 KB por quadro). Os modelos novos podem pesar até o dobro na cor.
- **Vigia:** as animações e durações são todas supostas, e o peso por quadro de 512 é o de 256 × 4.
- **Godot:** o tamanho real do `.pck` exportado e o que a memória de vídeo mostra no jogo. Esta é uma conta, não uma medida. E a meia resolução do relevo no jogo.
- **Cor com perda (WebP q90):** não olhei o efeito na tinta e no contorno. Pode borrar o contorno de 2 px; precisa de foto.
