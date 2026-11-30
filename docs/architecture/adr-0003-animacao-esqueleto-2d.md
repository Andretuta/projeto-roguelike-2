# ADR-0003: Esqueleto 2D (Skeleton2D) para o herói, o guardião e os elites; quadros para o resto

## Status

Accepted

> Decidida pelo [2] Diretor Técnico em 2026-11-30, a pedido do chefe (CHEFAO COPIAS),
> depois da prova do Corda-Curta. O alvo real passou a ser o herói, montado pelo
> [2] Artista Técnico com as partes do Ilustrador (pelo Diretor de Arte).

## Date

2026-11-30

## Last Verified

2026-11-30 (Godot 4.7.2, Compatibility, OpenGL 3.3 e ANGLE/GLES 3).

## Decision Makers

[2] Diretor Técnico. A aparência final é do Diretor de Arte e do usuário.

## Summary

O esqueleto 2D funciona e custa pouco **se** cada personagem usar um só atlas e
poucas camadas de z. Ele vale para o que fica muito tempo na tela e precisa de
movimento rico: o herói, o guardião e os elites. Os inimigos comuns continuam em
tiras de quadros, que custam 1 chamada de desenho para todos juntos.

## Engine Compatibility

| Item | Situação |
|---|---|
| Nós | `Skeleton2D` com um `Bone2D` por parte; cada osso leva um `Sprite2D` filho (parte rígida, sem deformar malha), animado por `AnimationPlayer`. Malha deformada (Polygon2D com pesos) fica fora até haver um caso que precise dobrar a arte. |
| Renderer | Compatibility (ADR-0001). Conferido em OpenGL 3.3 e ANGLE. |
| Linguagem | GDScript (ADR-0001). |

## Context

O usuário disse que o personagem "não combina com o ambiente" e pediu para avaliar
animação por esqueleto. O chefe pediu uma prova separada com o Corda-Curta: um osso
por parte, `parado`, `andar`, `aviso` (trava a mira em 0,45 s), `ataque`, `dano` e
`morte`, espelhado para SO e NO, comparado lado a lado com as tiras de hoje.

## Decision

1. **Quem usa esqueleto:** herói, guardião e elites. Inimigos comuns ficam em quadros.
2. **Um atlas por personagem.** Todas as partes de um personagem vêm de uma textura
   só (com 2 px de folga entre partes). Partes em texturas separadas multiplicam o
   custo por 3.
3. **No máximo 4 camadas de z por personagem** (atrás, corpo, frente, efeito). A Godot
   só junta partes vizinhas com a mesma textura, o mesmo material e o mesmo z.
4. **Material compartilhado.** Se o personagem precisar de shader (flash de dano,
   contorno, luz), é **um** `ShaderMaterial` para todas as partes, sem uniform por
   parte. Material por parte quebra o lote e leva ao custo de texturas separadas.
5. **Limites:** até 6 chamadas de desenho por personagem com esqueleto; até 20 para o
   guardião; no máximo 4 personagens com esqueleto na tela ao mesmo tempo fora do
   guardião. Tudo cabe dentro das 160 chamadas da luta (ADR-0002).
6. **Formato das partes:** `assets/art/characters/rig/<personagem>/<osso>.png` e um
   `rig.json` na mesma pasta: `{"<osso>": {"pivot": [x, y]}}`, pivô em px da imagem.
   Depois da aprovação, as partes viram um atlas (passo de importação do Artista Técnico).
7. **Direções:** SE desenhado; SO é SE espelhado (`scale.x = -1` na raiz). NE e NO
   precisam de um segundo jogo de partes (costas), espelhado da mesma forma.
8. **Tempos do jogo mandam.** As animações usam as constantes de tempo do inimigo ou
   do herói (aviso, golpe, recuperação), para o esqueleto nunca mentir sobre a
   janela de ataque. O flash de cor interpola linear, não cúbico.
9. **Animação sai em código ou em .tres**, nunca em arquivo binário: dá para revisar.

## Consequences

- O herói ganha movimento mais rico sem multiplicar as tiras por direção e por arma.
- O Artista Técnico precisa montar o atlas e o `rig.json`; a prova já lê esse formato.
- A frase do usuário ("não combina com o ambiente") **não se resolve com esqueleto**.
  O que separa o personagem do cenário é a luz: o cenário recebe o mapa de luz e o
  personagem não. A correção é mapa normal das partes (Laigter) e o mesmo mapa de luz
  do chão (ADR-0002, `floor_lit`). Isso vale com quadros ou com esqueleto.

## Performance Implications

Medido com o Corda-Curta andando, 1280x720, sem vsync, 300 quadros depois de 120 de
aquecimento. A GPU estava 33% ocupada com outro programa; os números servem para
comparar as variantes, não como teto absoluto.

| Variante | Personagens | Chamadas de desenho | Quadro (ms) GL3 / ANGLE |
|---|---|---|---|
| Quadros | 8 | 1 | 0,37 / 0,47 |
| Quadros | 32 | 1 | 0,52 / 0,59 |
| Quadros com o shader do ator | 8 | 8 | 0,43 / 0,55 |
| Quadros com o shader do ator | 32 | 24 | 0,63 / 0,66 |
| Esqueleto, 1 atlas, 4 camadas | 8 | 32 | 0,62 / 0,61 |
| Esqueleto, 1 atlas, 4 camadas | 32 | 77 | 1,16 / 1,10 |
| Esqueleto, 12 texturas | 8 | 96 | 0,81 / 1,11 |
| Esqueleto, 12 texturas | 32 | 205 | 1,73 / 2,39 |
| Esqueleto, shader por parte | 8 | 96 | 0,76 / 1,06 |
| Esqueleto, shader por parte | 32 | 205 | 1,68 / 1,93 |

Leitura: com atlas, cada personagem com esqueleto custa 4 chamadas (uma por camada);
sem atlas ou com material por parte, 12. Com 32 na tela, o atlas fica em 77
chamadas, e o resto passa de 200, que estoura a verba da luta. O tempo de GPU ficou
em 0,14 a 0,17 ms no GL3 em todos os casos: o custo é de CPU (chamadas), não de pixel.

## Alternatives Considered

| Alternativa | Por que não |
|---|---|
| Só quadros para tudo | Continua valendo para os comuns. Para o herói, multiplica tiras (direção x arma x ataque) e não dá transição suave. |
| Esqueleto para todos os inimigos | Com 32 inimigos o atlas já custa 77 chamadas. Ganho visual pequeno para inimigos que ficam pouco na tela. |
| Spine ou DragonBones | Plugin pago ou nativo (GDExtension), contra o ADR-0001 e a regra de gasto zero. |
| Malha deformada (Polygon2D com pesos) | Mais cara de montar e de manter; fica para quando uma parte precisar dobrar. |

## Validation

- Prova descartável: `prototypes/esqueleto_2d/` (`cordacurta_rig.gd`, `prova.gd`,
  `prova.tscn`, `README.md`). Não é usada pelo jogo.
- Capturas lado a lado (em cima as tiras de hoje, embaixo o esqueleto, 4 instantes):
  `docs/architecture/img/adr-0003-aviso.png`, `adr-0003-ataque.png`,
  `adr-0003-andar_so.png`. As 6 animações e o SO espelhado renderizaram sem erro.
- **Aparência não foi julgada:** as partes da prova são blocos provisórios. O
  julgamento vem com as partes do herói desenhadas pelo Ilustrador.
- Medição: `python tools/run_hidden.py -- --windowed --resolution 1280x720 res://prototypes/esqueleto_2d/prova.tscn -- --bench=esqueleto --count=32`.
