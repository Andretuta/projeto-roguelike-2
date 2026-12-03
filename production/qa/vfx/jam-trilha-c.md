# Versão do jam, trilha C: friso do elite e visual da Hora Parada

[2] Artista Técnico, 01/12/2026. Pedido do chefe (mensagem c7fc2ecb). Base: `design/versao-jam.md`, itens 5 e 6.

**Resumo:**
- **Pronto e conferido no jogo escondido, nos dois drivers:** o friso dourado do elite e o visual da Hora Parada (tela fria, Marca ciano e clarão do Estalo).
- **Nenhum shader novo:** os dois efeitos são uniforms desligados por padrão em dois shaders que já existiam.
  - Com tudo desligado, o jogo desenha igual ao de antes, no mesmo quadro. A diferença máxima é 1 nível de cor, igual ao ruído (pasta `jam/igualdade-v2-*`, 17 materiais trocados).
  - Não há passe novo que lê a tela e não há compilação de shader na primeira vez. Essa compilação foi o defeito do maneki.
- **HUD:** a tela fria e o clarão nunca a cobrem, porque ficam no passe de tela (camada 8), abaixo da HUD (camada 20).

## Arquivos

| Arquivo | O que é |
|---|---|
| `src/shaders/actor_sprite.gdshader` | + `trim_*` (friso) e `mark_color`/`mark_glaze` (borda ciano da Marca). Desligados por padrão |
| `src/shaders/screen_grade.gdshader` | + `freeze*` (tela fria, protege o ciano e as luzes altas) e `flash`/`flash_color` (clarão). Desligados por padrão; só contas, nenhuma leitura de textura a mais |
| `src/vfx/elite_trim.gd` | `EliteTrim.apply(enemy)` e `EliteTrim.remove(enemy)` |
| `src/vfx/hora_parada_vfx.gd` | O controlador. É o único arquivo que a lógica chama |
| `src/vfx/hora_parada_marca.gd` | A Marca: mostrador ciano com ponteiro parado e um ponto por golpe guardado |
| `src/vfx/hora_parada_estalo.gd` | O Estalo: risco que sai do herói e passa pelos alvos, com estouro e anel deitado em cada um |
| `src/vfx/vfx_tris.gd` | Monta discos, anéis e traços como triângulos. Assim todas as Marcas saem numa só chamada de desenho, e o Estalo em outra |
| `scenes/vfx/hora_parada_{vfx,marca,estalo}.tscn` | Cenas soltas |
| `assets/data/vfx_jam.json` | Todos os números e cores (`elite_trim`, `hora_parada`). `"enabled": false` desliga cada um |
| `tests/playtest/jam_vfx_demo.gd/.tscn` | Roteiro de demonstração escondido. Modos: `fotos`, `medir` e `igualdade`; `--sem-passe` testa sem o passe de tela |
| `tests/unit/test_hora_parada_vfx.gd` | Teste do GUT do contrato do `reached`: 3 de 3 |
| `production/qa/vfx/jam/` | Fotos, folhas, medidas e o script das folhas |

Não mexi em `hero.gd`, `combat_hud.gd`, `room_scenery.gd` nem `actor_sprite.gd`. O friso e a borda ciano são ligados direto no material do boneco.

## Como ligar por dado e por código

**Friso:** quem cria o elite chama `EliteTrim.apply(enemy)` depois do `enemy.setup(...)`.
- Cores, largura e brilho estão em `vfx_jam.json`, chave `elite_trim`.
- O ouro do brilho é o `f2c94c` da paleta, abaixo do marfim do herói.

**Hora Parada:**
```gdscript
var vfx := HoraParadaVfx.create(world)   # uma vez por sala (fica dentro de world.fx)
vfx.begin_stop()                         # o tempo parou: a tela esfria
vfx.mark(enemy)                          # cada golpe num parado (soma um ponto na Marca)
vfx.release(hero, alvos)                 # o Estalo; já chama end_stop()
vfx.reached.connect(func(e): ...)        # hora do dano de cada alvo
vfx.clear()                              # troca de sala e morte
```

O contrato do `reached` foi combinado com o [2] Diretor Técnico, que faz a lógica:
- Ele vem uma vez para cada alvo do `release`, na ordem dada.
- Vem também para quem morreu ou sumiu antes ou no meio do Estalo. O argumento pode então estar liberado; confira com `is_instance_valid`.
- Com `"enabled": false` ele vem do mesmo jeito, 0,05 s por alvo, sem desenho. Quem recebe o `reached` não solta o dano por outro caminho.
- `clear()` solta na hora os que faltam.
- Com a lista de alvos vazia, a ordem é sempre o mais perto de onde o risco está.

**Sem o passe de tela** (`scenery_kits.json`, `screen.enabled` falso, a opção para máquina fraca):
- A tela fria vira uma camada de multiplicar, na mesma altura, abaixo da HUD. Ela só esfria e escurece: não tira a cor nem protege o ciano.
- O clarão some. O risco e os estouros continuam.
- Fotos: `jam/folha-sem-passe-opengl3-hora-parada.png`.

## Folhas (antes, durante e depois), tiradas do jogo escondido

- Friso: `jam/folha-opengl3-friso-elite.png`, `jam/folha-opengl3_angle-friso-elite.png`
- Hora Parada: `jam/folha-opengl3-hora-parada.png`, `jam/folha-opengl3_angle-hora-parada.png`
- Sem o passe de tela: `jam/folha-sem-passe-opengl3-hora-parada.png`
- Quadros soltos: `jam/final-opengl3/`, `jam/final-opengl3_angle/`, `jam/final-sem-passe-opengl3/`

O que as fotos mostram:
- **Tela fria:** tudo fica cinza-azulado, menos o ciano. As Marcas e a borda ciano dos marcados ficam vivas.
- **Herói:** continua o ponto mais claro da tela fria. Os pixels mais claros caem no cabelo dele, e as Marcas vêm logo abaixo.
- **Clarão:** é só o quadro do Estalo. Em 0,12 s ele já se foi, e a HUD não muda em nenhum quadro.

## Custo medido

Sala com o herói e 15 Corda-Curtas segurados (12 em volta e 3 da sala), 1280×720, sem vsync. Mediana de 180 quadros. As medidas finais estão em `jam/medidas/v3-*.json`.

| Situação | opengl3: quadro / CPU do jogo / chamadas / GPU | opengl3_angle: quadro / chamadas |
|---|---|---|
| Sem efeito | 5,3 ms / 1,27 ms / 208 / 1,6 ms | 9,3 ms / 216 |
| Friso em 1 elite | 5,8 / 1,38 / 208 / 1,6 | 8,4 / 216 |
| Friso em 12 (pior caso) | 5,7 / 1,38 / 208 / 1,8 | 8,7 / 216 |
| Tela fria | 5,7 / 1,41 / 209 / 2,2 | 9,7 / 217 |
| **Tela fria + 12 marcados** | **6,9 / 1,34 / 209 / 1,5** | **10,4 / 217** |
| Estalo nos 12 (5 vezes) | 5,9 a 7,8 ms, pior quadro 14,3 ms; até 210 chamadas | 9,4 a 10,8 ms, pior 15,6 ms; até 218 |

- **Chamadas:** 12 Marcas custam 1 chamada de desenho e o Estalo, 2. Na primeira versão, com `draw_circle` e `draw_arc`, as 12 Marcas custavam 92 e o quadro do ANGLE subia de 9,4 para 14,5 ms.
- **Ruído:** a diferença entre as linhas fica perto do ruído desta máquina (±1 ms no quadro).
- **Primeira vez:** não há travada.
  - `begin_stop` leva 0,002 ms e `mark` cerca de 0,1 ms.
  - `release` leva de 0,2 a 0,4 ms; `EliteTrim.apply`, de 0,5 a 0,9 ms.
  - Os 6 quadros depois do primeiro `mark` e do primeiro `begin_stop` ficam iguais aos outros.
- **Custo do friso no shader:** com o friso ligado, cada pixel opaco do elite faz +4 leituras de textura. Na medida, ficou dentro do ruído.

## O que não consegui conferir

- **Lógica:** a Hora Parada de verdade (é do Diretor Técnico) e o elite de verdade (o Programador Líder cria). Testei pelo roteiro, com inimigos segurados.
- **Navegador:** o WebGL 2 de verdade. Os dois drivers do Windows, incluindo o ANGLE, são só uma aproximação. O ANGLE não informa o tempo de GPU (devolve 0).
- **Pessoas:** se a tela fria e o clarão são bons de sentir. O Diretor de Arte ainda não viu as cores.
- **Velocidade:** inimigos andando e o Estalo com alvos se mexendo. O risco usa as posições do momento do `release`.
- **Testes do projeto:** a suíte inteira do GUT trava hoje em `test_dev_tools_gate.gd`, que é de outra pessoa e estava sendo escrito. Rodei só o meu teste.
- **Rodadas que caíram por arquivos de outros, que estavam pela metade:**
  - uma rodada de fotos caiu por erro em `combat_room.gd` (Programador Líder); a repeti e passou;
  - uma rodada de medida no ANGLE teve 10 erros de `DevToolsGate` nos addons. A medida rodou mesmo assim, sem o console de depuração.
- **O que este trabalho mudou na sala:** o roteiro põe o herói no meio e 12 inimigos em anel. O jogo agora abre na Casa dos Pesos, e as fotos finais são dela.
