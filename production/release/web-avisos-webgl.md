# Avisos de WebGL no navegador: causa, risco e correção

Autor: [2] Diretor Técnico · pedido do chefe, 01/12/2026 · complementa `web-teste-navegador.md` (Release Manager).

## Resumo

- **Atualização 01/12 (noite): a correção foi aplicada no projeto**, por decisão do chefe. As provas estão em `production/FERRAMENTAS.md`, seção 18: os testes sem janela passam, há fotos antes e depois, e o navegador dá zero avisos nas duas salas. A seção 3 abaixo descreve a troca.

- **Causa: um defeito conhecido da Godot 4.7, disparado por três peças nossas.** Não é shader, nem o passe que lê a tela, nem `combat_fx`, nem partículas, nem `mark_sheet`, nem a luz do piso.
- **Risco: só sujeira no console hoje.** Não dá tela preta nem trava. Pode, em casos raros, desenhar um polígono com triângulos velhos, e esconde outros erros reais do console.
- **Correção: pequena e testada no rascunho.** É um nó novo de 40 linhas e a troca de um tipo em três arquivos. Zera os avisos, e a imagem fica igual. Não foi aplicada no projeto.

## 1. A causa

O defeito da Godot é o [godotengine/godot#124726](https://github.com/godotengine/godot/issues/124726). Foi corrigido pelo PR #124764, só na 4.8, que ainda não saiu. A correção ainda não entrou no ramo 4.7: em 01/12, o ramo 4.7 tem 91 commits depois da 4.7.2 e nenhum mexe nisso.

Um `Polygon2D` que é redesenhado com o mesmo número de pontos não monta a malha de novo; ele atualiza a malha no lugar. Isso está em `scene/2d/polygon_2d.cpp`, linhas 362–426, na 4.7.2.

Ao atualizar no lugar, o motor manda os índices pelo alvo `GL_ARRAY_BUFFER`, em `drivers/gles3/storage/mesh_storage.cpp` linhas 584–598. No PC isso é aceito. O WebGL 2 recusa, e cada recusa gera dois avisos:
- `bindBuffer: element array buffers can not be bound to a different target`;
- `bufferSubData: no buffer`.

Três peças nossas mudam um `Polygon2D` a cada quadro:

| Peça | Onde | No salão | Na `casa_pesos_1` |
|---|---|---|---|
| Vista de fora das janelas: as `uv` andam com a câmera | `src/gameplay/room_scenery.gd:315-326` (`set_view_center`) | ~4 por quadro | sim |
| Faixas das máquinas de parede (corrente do guincho e do tambor): pontos e `uv` mudam | `src/gameplay/wall_machine.gd:203-214` (`_place_strip`) | ~4 por quadro | sim |
| Correntes da frente na torre: as `uv` andam | `src/gameplay/tower_backdrop.gd:239-242` (`set_view`) | 0 (o kit do salão não tem) | não medido à parte |

**Medida.** Usei um contador injetado no WebGL, que conta cada recusa e não para em 256 como o console:

| Rodada (Edge sem janela, mesmo roteiro do Release Manager) | Recusas | Quadros | Por quadro |
|---|---|---|---|
| Sem mudança | 75 376 | 9 481 | 7,9 |
| Sem a vista da janela | 40 060 | 10 058 | 4,0 |
| Sem as faixas das máquinas | 37 132 | 9 322 | 4,0 |
| Sem as correntes da frente | 81 824 | 10 263 | 8,0 |
| Sem as três | **0** | 10 603 | 0 |
| Com a correção abaixo (salão) | **0** | 10 535 | 0 |
| `casa_pesos_1` sem mudança | 47 616 | 11 937 | 4,0 |
| `casa_pesos_1` com a correção | **0** | 11 859 | 0 |

Os "128 avisos" do primeiro teste eram só o limite do console do Chromium: 256 mensagens, depois "too many errors". O número real é de 4 a 8 por quadro, sem parar.

## 2. O risco, em palavras simples

- **Não corrompe nada.** Antes do envio recusado, o motor sempre deixa o alvo vazio: as linhas 549–551 e 564–566 de `mesh_storage.cpp` fazem isso. O envio cai no vazio e não escreve em outro buffer. Por isso não há tela preta nem travamento por causa disso.
- **Vale em qualquer navegador e placa.** A regra é do padrão WebGL 2, então Chrome, Edge, Firefox e Safari recusam igual, em qualquer placa. O aviso não depende da máquina. Só a forma de mostrar muda: o Firefox também limita a quantidade de avisos no console.
- **Desenho errado, raro.** Os índices da malha ficam os da primeira vez. Nos nossos retângulos, os triângulos são sempre os mesmos, então a imagem sai certa. Isso foi conferido: menos de 0,1% dos pixels diferem entre com e sem correção, e são só chuva e poeira em movimento. Daria desenho errado se alguém usasse um `Polygon2D` que muda de forma a cada quadro, como um polígono côncavo ou um que vira do avesso.
- **Custo pequeno de tempo:** cada recusa é uma chamada a mais no navegador. Não medi a diferença; os quadros por segundo ficaram na mesma faixa.
- **Risco de depuração real:** com o console cheio desde o primeiro segundo, qualquer erro de verdade do WebGL some. Esse é o motivo principal para corrigir antes da exportação do jam.

## 3. Correção proposta (não aplicada; para o [2] Programador Líder)

Um nó novo, `src/core/uv_quad.gd`. Ele tem os mesmos nomes de propriedade do `Polygon2D`: `polygon`, `uv` (em px da textura), `texture` e `color`. Desenha com `draw_polygon`, que monta o desenho do zero e usa o alvo certo. É a saída indicada no próprio relato da Godot.

Trocas: só o tipo, nas linhas da versão atual do projeto. As linhas podem ter mudado com as mudanças abertas do Programador Líder; procure o texto.

| Arquivo:linha | Hoje | Passa a ser |
|---|---|---|
| `src/gameplay/room_scenery.gd:706` | `var shape: Polygon2D = Polygon2D.new()` | `var shape: UvQuad = UvQuad.new()` |
| `src/gameplay/room_scenery.gd:320` | `var shape: Polygon2D = view["shape"]` | `var shape: UvQuad = view["shape"]` |
| `src/gameplay/tower_backdrop.gd:158` | `var _front_chains: Array[Polygon2D] = []` | `var _front_chains: Array[UvQuad] = []` |
| `src/gameplay/tower_backdrop.gd:239` | `for chain: Polygon2D in _front_chains:` | `for chain: UvQuad in _front_chains:` |
| `src/gameplay/tower_backdrop.gd:325` | `var chain: Polygon2D = Polygon2D.new()` | `var chain: UvQuad = UvQuad.new()` |
| `src/gameplay/wall_machine.gd:47` | `var strip: Polygon2D = null` | `var strip: UvQuad = null` |
| `src/gameplay/wall_machine.gd:189` | `var strip: Polygon2D = Polygon2D.new()` | `var strip: UvQuad = UvQuad.new()` |

`room_scenery.gd:1179` e os outros `Polygon2D` não mudam: são montados uma vez e não geram aviso.

Arquivo novo (`src/core/uv_quad.gd`). Testado no rascunho, com `class_name`:

```gdscript
class_name UvQuad
extends Node2D
## Polígono com textura cujas uv (ou pontos) mudam a cada quadro: vista da janela,
## correntes da frente, faixas das máquinas de parede. Troca o Polygon2D nesses
## casos. Na Web (Godot 4.7, Compatibility), o Polygon2D redesenhado com o mesmo
## número de pontos atualiza o buffer de índices no alvo errado e enche o console
## de avisos de WebGL (godotengine/godot#124726, corrigido só na 4.8). Aqui o
## desenho é montado do zero com draw_polygon, que usa o alvo certo.
## Mesmos nomes do Polygon2D: polygon, uv (em px da textura), texture, color.

var polygon: PackedVector2Array = PackedVector2Array():
	set(value):
		polygon = value
		queue_redraw()
var uv: PackedVector2Array = PackedVector2Array():
	set(value):
		uv = value
		queue_redraw()
var texture: Texture2D = null:
	set(value):
		texture = value
		queue_redraw()
var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	if polygon.size() < 3:
		return
	var colors: PackedColorArray = PackedColorArray([color])
	if texture == null or uv.size() != polygon.size():
		draw_polygon(polygon, colors)
		return
	# O Polygon2D recebe uv em px da textura; draw_polygon, de 0 a 1.
	var size: Vector2 = texture.get_size()
	var unit: PackedVector2Array = PackedVector2Array()
	unit.resize(uv.size())
	for i: int in uv.size():
		unit[i] = uv[i] / size
	draw_polygon(polygon, colors, unit, texture)
```

Depois de aplicar:
- rodar o smoke e o GUT;
- conferir se algum teste procura `WindowView` como `Polygon2D`. Hoje nenhum procura; conferi por busca.

Regra para o futuro: **não mudar `polygon` nem `uv` de um `Polygon2D` a cada quadro**; use `UvQuad`. Quando a Godot 4.8 sair, a regra pode cair.

## 4. O que o Release Manager não testou

O roteiro é o dele, `teste_navegador.py`, com os mesmos cliques e teclas. Acrescentei o contador de WebGL, o medidor de som e a leitura do disco do navegador.

O script fica fora do projeto, em `C:\Users\andre\OpenBot\Agents\agent-d939624c-c64d-448c-ae19-d945f4cb33b3\scratch\web-td\teste_td.py`.

As capturas e os resultados estão em `production/release/web-teste-td/rodada1/` e `rodada2/`, uma pasta por cenário. Há um `resultado.json` em cada cenário e um `resumo.json` por rodada.

| Item | Resultado |
|---|---|
| Sala `casa_pesos_1` | **Abre e joga** no navegador: kit n1, pesos, janela com a vista, onda 1/1, herói anda e ataca. Página feita com o argumento `--room=casa_pesos_1` na cópia da página, sem mudar dado do projeto. Sem erro de página e sem falha de rede. |
| Som depois do clique | **Funciona.** O contexto de som está `running`, nenhum arquivo falhou ao decodificar (0 falhas) e 24 a 106 sons foram iniciados por rodada. Há sinal na saída: pico de 0,16 a 0,26 e RMS (nível médio) de 0,06 a 0,10, medidos por um analisador ligado em paralelo. Ouvir, não ouvi. |
| Tela cheia | **O pedido é aceito.** O canvas vira o elemento em tela cheia, o jogo continua respondendo às teclas, e ao sair volta. **Não deu para conferir a mudança de tamanho:** no modo sem janela, a "tela" tem o mesmo tamanho da janela (1280×720). O jogo não tem tecla própria de tela cheia; hoje só vale a do navegador (F11). |
| Grava em disco hoje? | **Sim, sem querer.** O navegador guarda um banco IndexedDB `/userfs` com 33 entradas: o cache de shaders da Godot e `autoexec.lcs`, criado pelo console de depuração **LimboConsole** (autoload). Se alguém usar o console, o LimboConsole grava também o histórico em `user://limbo_console_history.log`. Nenhum código nosso grava. Na Web, `user://` fica por site, sobrevive a recarregar a página e some se o jogador limpar os dados do site ou usar janela anônima. |
| Firefox sem janela | **Não testado:** o Firefox não está instalado (procurei no registro e nas pastas). Não instalei. |

**Alerta para o jam:** o LimboConsole está ligado na exportação. A tecla de abrir o console (código 96, a tecla de crase/aspas) funcionaria no jogo publicado e deixaria o jogador digitar comandos de depuração. Tirar o autoload da exportação Web (ou desligá-lo fora do modo de depuração) deve entrar na lista da exportação do jam.

## 5. A Web como alvo oficial (ADR adiado)

O chefe adiou o ADR para depois de 15/12. Fatos para ele:
- **Modelo sem threads:** é o que roda hoje e não exige cabeçalhos especiais do site.
- **Tamanho:** o motor (`index.wasm`) já ocupa 6,9 MB com brotli. O alvo de 35 MB deixa ~28 MB para o `index.pck`, que hoje tem 61 MB com brotli.
- **Arte:** a exportação leva tudo o que foi importado, inclusive a arte de conceito. Os caminhos são:
  - filtro de exportação para `assets/art/concept/`;
  - importar as texturas grandes como "Lossy" (WebP com perda) em vez de sem perda.

  Nenhum dos dois foi medido ainda.
- **Salvar:** `user://` funciona no navegador (é o IndexedDB acima).

## O que não conferi

- Firefox e Safari (não instalados).
- Placa fraca e celular.
- A mudança de tamanho na tela cheia.
- Ouvir o som.
- O custo em tempo de cada recusa.
- As correntes da frente medidas sozinhas numa sala que as tenha.
- A correção dentro do projeto real com o smoke e o GUT: ela foi testada só no rascunho, fora do projeto.

## Limpeza

- O servidor local (127.0.0.1:8771) foi fechado, e a porta foi conferida fechada.
- Nenhum Edge, Python de teste ou Godot ficou aberto.
- O rascunho e a exportação ficam fora do projeto, em `scratch\web-td\` na minha pasta.
- Nada foi publicado.
