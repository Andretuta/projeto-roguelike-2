# Plano do rig do herói (Skeleton2D)

Escrito pelo [2] Artista Técnico em 30/11/2026, para a Tarefa 3 do chefe. Segue o ADR-0003 (`docs/architecture/adr-0003-animacao-esqueleto-2d.md`) e o código da prova (`prototypes/esqueleto_2d/cordacurta_rig.gd`). **Os quadros de hoje ficam como reserva até o usuário aprovar o rig.**

## 1. Medidas de partida (quadro de 256 px de hoje, `char_heroi_idle_se_256.png`)
- Pivô dos pés: (128, 224), o mesmo de `actor_sprites.json`. A figura vai de y = 83 (alto do cabelo) a y = 227 (sola), ou seja, cerca de 145 px de altura e 126 px de largura com a arma.
- Alturas aproximadas: cabeça 83–120, pescoço 122, ombros 130, cinto 155–160, quadril 165, joelhos 195, tornozelos 215.
- As partes vêm na **mesma escala de 1x** dos quadros, para o herói não mudar de tamanho na tela.

## 2a. Corte combinado com o [2] Diretor de Arte (30/11/2026, lote 14, SE)
- O Diretor de Arte primeiro propôs 19 peças. Depois confirmou o corte da seção 2: 25 partes do corpo em 4 folhas, mais os 2 efeitos, com `quadril`, `cinto_engrenagem`, `cabelo_tras`, a cauda e as abas em 2 pedaços.
- Nos nomes, **frente** e **tras** valem como na seção 2. `tras` é o lado esquerdo da imagem na pose parada.
- Os pivôs vão no `rig.json` como na seção 3: o ponto de giro da junta com a peça-mãe. O arquivo traz também a ordem de desenho e a posição de montagem na pose parada.
- Pedi ao Ilustrador 6 a 8 px de sobra nas juntas, pintada.

## 2. Partes (o que pedir ao [2] Ilustrador, pelo [2] Diretor de Arte)
Arquivos `assets/art/characters/rig/heroi/<parte>.png`, fundo transparente, mais o `rig.json` com o pivô de cada parte (ADR-0003, item 6). Regras para o desenho:
- Cada junta com **6 a 8 px de sobra** (a parte continua por baixo da vizinha), pintada inteira: dentro do cotovelo, ombro sob a gola, coxa sob o casaco.
- O que fica escondido atrás de outra parte também é pintado (a parte de trás do casaco, a perna de trás inteira).
- A mesma luz e o mesmo traço dos quadros de hoje; contorno em **tinta azul-escura** (#0B0C16), não em preto puro (ver o relatório da Tarefa 1: é o que casa o traço com o cenário).
- Na montagem do atlas, **4 px de folga** entre partes (o ADR pede 2, mas a luz de borda do `actor_sprite.gdshader` lê 2 px para fora; com 2 de folga ela vazaria na parte vizinha).

| Parte | Camada (z) | Observação |
|---|---|---|
| `cabelo_tras` | atrás | mechas de trás, balançam |
| `casaco_cauda_tras` | atrás | barra de trás do casaco, atrás das pernas; 2 pedaços (`_1` alto, `_2` ponta) |
| `braco_tras`, `antebraco_tras`, `luva_tras` | atrás | braço do lado de longe |
| `coxa_tras`, `canela_tras`, `bota_tras` | atrás | perna de longe |
| `quadril` | corpo | calça e cinto de baixo |
| `tronco` | corpo | camisa, colete, gola e casaco do peito, sem as abas |
| `cinto_engrenagem` | corpo | a engrenagem do cinto, separada: gira devagar |
| `cabeca` | corpo | rosto e cabelo da frente, sem as mechas soltas |
| `mecha_ciano` | corpo | mecha ciano, balança |
| `coxa_frente`, `canela_frente`, `bota_frente` | frente | perna de perto |
| `casaco_aba_esq`, `casaco_aba_dir` | frente | abas da frente do casaco, 2 pedaços cada (`_1`, `_2`) |
| `braco_frente`, `antebraco_frente`, `mao_frente` | frente | braço que segura a arma |
| `arma` | frente | o ponteiro-lança com a chave; pivô na empunhadura |
| `rastro_golpe`, `brilho_badalada` | efeito | só nos golpes e na Badalada |

São 27 partes (25 do corpo, somando os dois pedaços de cada aba e da cauda, mais 2 de efeito), em 4 camadas, num atlas só. Para olhar para cima (NE e NO) é preciso um segundo jogo de partes, de costas (ADR-0003, item 7). Até ele chegar, a direção de costas continua com os quadros de hoje.

## 3. Ossos e pivôs (px do quadro de 256; o pai entre parênteses)
- `raiz` (128, 224), nos pés. É ela que espelha para SO e NO (`scale.x = -1`).
- `quadril` (128, 165) (raiz) → `tronco` (128, 132) (quadril) → `pescoco` (126, 122) (tronco) → `cabeca` (126, 118) (pescoco)
  - `cabelo_tras`, `mecha_ciano` (cabeca): os dois com uma corrente de 2 ossos para balançar
- `ombro_tras` (104, 132) (tronco) → `cotovelo_tras` (96, 152) → `pulso_tras` (90, 168)
- `ombro_frente` (150, 132) (tronco) → `cotovelo_frente` (160, 150) → `pulso_frente` (166, 165) → `arma` (168, 168)
- `coxa_tras` (118, 168) (quadril) → `joelho_tras` (110, 195) → `tornozelo_tras` (104, 214)
- `coxa_frente` (138, 168) (quadril) → `joelho_frente` (146, 195) → `tornozelo_frente` (150, 214)
- Casaco, todos com pai no `quadril` e 2 ossos cada: `aba_esq` (112, 160), `aba_dir` (146, 160) e `cauda_tras` (124, 162), cada um com o segundo osso no meio da aba (cerca de 25 px abaixo).
- `engrenagem_cinto` (132, 158) (quadril)

São 29 ossos. Os pivôs finais vêm do `rig.json`, quando as partes chegarem; os números acima servem de ponto de partida e de pedido ao Ilustrador.

## 4. O que balança (movimento secundário)
Balançam o cabelo de trás, a mecha ciano, as duas abas e a cauda do casaco. **Não vão como chave no `AnimationPlayer`.** Uma mola amortecida por osso, em GDScript, no relógio da simulação:
- a rotação segue a aceleração da `raiz` e do `tronco` (correr, parar, esquivar e golpear empurram o casaco);
- números nos dados (`actor_sprites.json`, bloco `rig.springs`): rigidez, amortecimento e ângulo máximo (sugestão de partida: casaco 18°, cabelo 10°, mecha 14°);
- custo: 5 cadeias de 2 ossos, só contas na CPU, desprezível.

As abas têm 2 pedaços rígidos cada. Se a junta entre eles ficar quebrada na curva, o caso pede malha deformada (Polygon2D com pesos) só no casaco. Isso foge do ADR-0003 ("fica fora até haver um caso que precise dobrar a arte"): eu levo ao [2] Diretor Técnico com a captura, antes de fazer.

## 5. Animações (tempos de `assets/data/combat_hero.json`; os tempos do jogo mandam, ADR-0003 item 8)
| Animação | Tempo | Chaves principais |
|---|---|---|
| parado | laço de 1,0 s | respiração: tronco sobe 2 px e os ombros 1 px; a cabeça atrasa 0,1 s; mola leve no casaco e no cabelo |
| corrida | laço de 8 quadros a 12 por segundo (0,67 s) | pernas em ciclo; tronco inclinado 8° para a frente; braços opostos às pernas; casaco solto pela mola |
| ataque1 / ataque2 | 0,07 preparo, 0,08 ativo, 0,15 recuperação | arma de trás para a frente num arco de 120°; o rastro aparece só no ativo |
| ataque3 | 0,14 / 0,10 / 0,31 | giro maior (160°), passo à frente; o casaco abre |
| especial (Badalada) | 0,18 / 0,10 / 0,27 | arma erguida e batida no chão; brilho da Badalada no ativo |
| esquiva | 0,22 s | corpo baixo e esticado na direção; o casaco atrasa (mola forte) |
| dano | 0,17 s | tronco e cabeça para trás 10°; o piscar continua no shader |
| morte | 0,8 s | joelhos cedem, tronco tomba; a arma cai (osso solto) |

A animação sai em código ou em `.tres`, nunca em binário (item 9). O quadro "ativo" de cada golpe tem de coincidir com a janela de acerto. Confiro com o robô (`--autoplay=hero` anota os quadros vistos em cada fase).

## 6. Luz e shader no rig (o que muda no código da Tarefa 1)
- Um `ShaderMaterial` só para todas as partes (item 4 do ADR): o mesmo `actor_sprite.gdshader`.
- Mapa de normais do atlas inteiro, com o Laigter (`tools/normais/normais_personagem.py laigter`), no mesmo layout.
- Dois ajustes no shader antes do rig, que **ainda não estão feitos**:
  1. a posição do pixel para a luz passa a vir de `MODEL_MATRIX` (mundo) menos o pé do herói, porque no rig cada parte tem a sua origem;
  2. o espelho da normal passa a vir do sinal da escala da raiz, porque o `flip_h` do Sprite2D não existe no rig.
  A luz de borda lê o retângulo da parte (`frame_uv`), e não o quadro inteiro da tira.
- Custo esperado: 4 chamadas de desenho (uma por camada), dentro do teto de 6 por personagem.

## 7. Como vou comparar
- A sonda `tests/playtest/heroi_luz_probe.tscn` ganha um modo `--rig`: as mesmas fotos (entrada, lustre e lanterna, com a câmera do jogo e de perto) com os quadros e com o rig.
- Mais uma tira lado a lado por animação (4 instantes: preparo, ativo, recuperação e fim), como em `docs/architecture/img/adr-0003-*.png`.
- Números: chamadas de desenho e tempo de quadro nos drivers `opengl3` e `opengl3_angle`.

## 8. O que falta para começar
As partes da seção 2 e o `rig.json`, pedidos pelo [2] Diretor de Arte ao [2] Ilustrador. Até lá posso montar o esqueleto com retângulos provisórios, como na prova, para acertar os tempos.

## 9. Limites do [2] Diretor Técnico (30/11/2026)
Ordem do chefe. O Diretor Técnico confere o desempenho no fim.
- **Onde trabalhar:** copio `prototypes/esqueleto_2d/cordacurta_rig.gd`, `prova.gd` e `prova.tscn` para a minha pasta de trabalho e adapto lá. Não edito a prova.
- **Arte e pivôs:** as partes em `assets/art/characters/rig/heroi/`, mais o `rig.json` no formato `{"<osso>": {"pivot": [x, y]}}`.
- **Textura:** um atlas só por personagem. O Diretor Técnico mediu 2 px de folga como suficiente para o lote. Ainda assim proponho 4 px, porque a luz de borda do shader lê 2 px para fora e com 2 px de folga vazaria para a parte vizinha. Levo a medição ao Diretor Técnico antes de fechar.
- **Camadas:** no máximo 4 camadas de z por personagem: atrás, corpo, frente e efeito.
- **Material:** um ShaderMaterial só, compartilhado por todas as partes, sem uniform por parte. O `actor_sprite.gdshader` de hoje usa `frame_uv` por sprite, então o rig precisa de uma versão sem isso. A borda passa a ler o retângulo da parte por varying ou por dados de vértice. Junta-se aos dois ajustes da seção 6: a posição pela `MODEL_MATRIX` e o espelho pela escala da raiz.
- **Chamadas de desenho:** no máximo 6 por personagem com esqueleto, 20 no guardião e 160 na luta inteira.
- **Tempos:** os golpes seguem os tempos do jogo para aviso, golpe e recuperação.
- **Direções de costas:** NE e NO precisam de um segundo jogo de partes, de costas, espelhado do mesmo jeito.
- **Normais:** os mapas de normais saem do Laigter, sem janela e com tempo limite, depois de montado o atlas.
- **O que entregar ao Diretor Técnico:** o caminho do rig, as fotos do `run_hidden` lado a lado e as chamadas de desenho medidas pelo `--bench` da prova adaptada ou pelo `--debug-menu=detailed`.
- **Pastas:** o rig não mexe em `src/` sem combinar com o Programador Líder.
