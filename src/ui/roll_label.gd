class_name RollLabel
extends Label
## Um Label cujo NÚMERO entra rolando, dígito por dígito, como um odômetro. [2] Programador Líder, 02/12/2026
## (parte 3 do pedido do chefe: "entrada animada dos números nas telas de morte e vitória, sem mudar o conteúdo");
## números e tempos em assets/data/ui_menu.json, bloco "fim"; usado pelo "Dia 4.381." do src/ui/run_screens.gd.
##
## O texto do Label NUNCA muda por causa da animação: `text` é sempre o texto final (testes, leitores de tela e o próprio
## jogo leem dele). Enquanto os dígitos rolam, o Label esconde o desenho dele (cor da letra e do contorno com opacidade 0) e
## esta classe desenha o mesmo texto no mesmo lugar, com os dígitos em movimento; no fim, devolve as cores e o Label volta
## a desenhar sozinho. Cada dígito que rola mostra dois algarismos ao mesmo tempo, o que sai (sobe e some) e o que entra
## (vem de baixo e aparece); o último pouso é um passo de "mola" no tempo do próprio dígito (ease-out, sem passar do lugar).
##   roll_in(número): a ENTRADA: cada dígito sai de `giro` passos antes e rola até o dele, da esquerda para a direita;
##   roll_to(antigo, novo): a TROCA (o dia que sobe 1): só os dígitos que mudam rolam, um passo cada, da direita para a esquerda.
## Sem o número no texto (ou em outro formato), não anima e nada se perde.
## Alinhamento: cada glifo cai no pixel exato do desenho do próprio Label (posições lidas da composição do TextServer, com kerning;
## contornos de todas as peças primeiro e preenchimentos depois): tests/playtest/fim_alinhamento.tscn compara os dois e deu 0 pixels
## diferentes em "Dia 4.382.", "Day 12,345." e "Dia 10.".

## Todos os dígitos pousaram (o Label voltou a desenhar sozinho).
signal landed

var _rolling: bool = false
var _clock: float = 0.0
var _cells: Array[Dictionary] = []
var _number_at: int = -1
var _number: String = ""
var _fill: Color = Color.WHITE
var _outline: Color = Color.BLACK
var _colors_hidden: bool = false


func _init() -> void:
	set_process(false)


## Entrada: o número (já dentro de `text`) rola até o lugar. duration: o tempo de cada dígito; stagger: o atraso de um para o
## próximo (da esquerda para a direita); spin: quantos algarismos cada dígito percorre (1 a 9). Devolve falso se o número
## não está no texto (nada anima).
func roll_in(number: String, duration: float, stagger: float, spin: int) -> bool:
	return _start(number, "", duration, stagger, clampi(spin, 1, 9), false)


## Troca: o texto já é o novo; só os dígitos que mudam de old_number para new_number rolam (um passo, ou até o
## próximo número se o salto for maior), da direita para a esquerda. Se os dois não têm o mesmo tamanho, anima como entrada.
func roll_to(old_number: String, new_number: String, duration: float, stagger: float) -> bool:
	return _start(new_number, old_number, duration, stagger, 1, true)


## Para a animação agora (os dígitos pousam e o Label volta a desenhar sozinho).
func stop_roll() -> void:
	if _rolling or _colors_hidden:
		_finish(false)


func is_rolling() -> bool:
	return _rolling


## Quantos dígitos estão rolando agora (para os testes).
func rolling_digits() -> int:
	var total: int = 0
	for cell: Dictionary in _cells:
		if int(cell["steps"]) > 0 and _clock < float(cell["delay"]) + float(cell["duration"]):
			total += 1
	return total


## Quantos dígitos a animação põe em movimento (os que rolam em algum momento).
func rolled_digits() -> int:
	var total: int = 0
	for cell: Dictionary in _cells:
		if int(cell["steps"]) > 0:
			total += 1
	return total


func _process(delta: float) -> void:
	if not _rolling:
		return
	_clock += delta
	var longest: float = 0.0
	for cell: Dictionary in _cells:
		longest = maxf(longest, float(cell["delay"]) + float(cell["duration"]))
	if _clock >= longest:
		_finish(true)
		return
	queue_redraw()


func _start(number: String, old_number: String, duration: float, stagger: float, spin: int, change: bool) -> bool:
	_finish(false)
	var at: int = text.find(number) if number != "" else -1
	if at < 0 or not _has_digit(number):
		return false
	_number = number
	_number_at = at
	_cells.clear()
	var span: float = maxf(0.05, duration)
	var step_gap: float = maxf(0.0, stagger)
	var same_shape: bool = change and old_number.length() == number.length()
	var digit_rank: int = 0
	var digit_total: int = 0
	for ch: String in number:
		if _is_digit(ch):
			digit_total += 1
	for i: int in number.length():
		var ch: String = number[i]
		var cell: Dictionary = {"index": at + i, "char": ch, "steps": 0, "start": 0, "delay": 0.0, "duration": span}
		if _is_digit(ch):
			var target: int = int(ch)
			var start_digit: int = posmod(target - spin, 10)
			var steps: int = spin
			if same_shape and _is_digit(old_number[i]):
				start_digit = int(old_number[i])
				steps = posmod(target - start_digit, 10)
			elif change:
				# Outro tamanho: entra como entrada nova.
				steps = spin
			cell["start"] = start_digit
			cell["steps"] = steps
			if change:
				# Troca: da direita para a esquerda (o dígito das unidades primeiro).
				cell["delay"] = step_gap * float(digit_total - 1 - digit_rank)
			else:
				cell["delay"] = step_gap * float(digit_rank)
			digit_rank += 1
		_cells.append(cell)
	var any_rolls: bool = false
	for cell: Dictionary in _cells:
		if int(cell["steps"]) > 0:
			any_rolls = true
	if not any_rolls:
		_cells.clear()
		return false
	_fill = get_theme_color(&"font_color")
	_outline = get_theme_color(&"font_outline_color")
	_hide_own_drawing()
	_clock = 0.0
	_rolling = true
	set_process(true)
	queue_redraw()
	return true


func _finish(announce: bool) -> void:
	var was_rolling: bool = _rolling
	_rolling = false
	_cells.clear()
	set_process(false)
	_show_own_drawing()
	queue_redraw()
	if was_rolling and announce:
		landed.emit()


func _hide_own_drawing() -> void:
	if _colors_hidden:
		return
	_colors_hidden = true
	add_theme_color_override(&"font_color", Color(_fill, 0.0))
	add_theme_color_override(&"font_outline_color", Color(_outline, 0.0))


func _show_own_drawing() -> void:
	if not _colors_hidden:
		return
	_colors_hidden = false
	add_theme_color_override(&"font_color", _fill)
	add_theme_color_override(&"font_outline_color", _outline)


func _draw() -> void:
	if not _rolling:
		return
	var font: Font = get_theme_font(&"font")
	var size_px: int = get_theme_font_size(&"font_size")
	var outline_px: int = get_theme_constant(&"outline_size")
	var starts: PackedFloat32Array = _glyph_starts(font, size_px)
	var full_width: float = starts[text.length()]
	var x0: float = floorf((size.x - full_width) * 0.5)
	var baseline: float = font.get_ascent(size_px)
	var cell_height: float = font.get_height(size_px)
	# As peças do desenho (texto, lugar, opacidade): primeiro os contornos de TODAS, depois os preenchimentos, como o Label faz
	# (assim o contorno de uma peça nunca come o preenchimento da vizinha).
	var pieces: Array[Dictionary] = []
	# O que vem antes e depois do número: texto normal (o do Label, no mesmo lugar).
	pieces.append({"text": text.substr(0, _number_at), "at": Vector2(x0, baseline), "alpha": 1.0})
	var after_at: int = _number_at + _number.length()
	var after_x: float = x0 + starts[after_at]
	for i: int in _cells.size():
		var cell: Dictionary = _cells[i]
		var index: int = int(cell["index"])
		var x: float = x0 + starts[index]
		var steps: int = int(cell["steps"])
		var local: float = (_clock - float(cell["delay"])) / float(cell["duration"])
		if steps <= 0 or local >= 1.0:
			pieces.append({"text": str(cell["char"]), "at": Vector2(x, baseline), "alpha": 1.0})
			continue
		if local <= 0.0:
			# Ainda não é a vez deste dígito: mostra o algarismo de onde ele parte.
			pieces.append({"text": str(int(cell["start"])), "at": Vector2(x, baseline), "alpha": 1.0})
			continue
		# phase: de 0 (parte do algarismo inicial) a steps (pousa no dele); ease-out forte, sem passar do lugar.
		var eased: float = 1.0 - pow(1.0 - clampf(local, 0.0, 1.0), 3.0)
		var phase: float = eased * float(steps)
		var below: int = int(floorf(phase))
		for k: int in [below, below + 1]:
			if k > steps:
				continue
			var distance: float = float(k) - phase
			var alpha: float = clampf(1.0 - absf(distance), 0.0, 1.0)
			if alpha <= 0.01:
				continue
			var digit: int = posmod(int(cell["start"]) + k, 10)
			pieces.append({"text": str(digit), "at": Vector2(x, baseline + distance * cell_height * 0.7), "alpha": alpha})
	pieces.append({"text": text.substr(after_at), "at": Vector2(after_x, baseline), "alpha": 1.0})
	if outline_px > 0:
		for piece: Dictionary in pieces:
			_draw_piece(font, size_px, outline_px, piece, true)
	for piece: Dictionary in pieces:
		_draw_piece(font, size_px, outline_px, piece, false)


# Onde começa cada caractere do texto inteiro (e, no último lugar, a largura toda), do jeito que o Label o posiciona: a soma dos
# avanços dos glifos já com o kerning, lida da própria composição do texto (TextServer).
func _glyph_starts(font: Font, size_px: int) -> PackedFloat32Array:
	var starts: PackedFloat32Array = PackedFloat32Array()
	starts.resize(text.length() + 1)
	var line: TextLine = TextLine.new()
	line.add_string(text, font, size_px)
	var server: TextServer = TextServerManager.get_primary_interface()
	var x: float = 0.0
	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var first: int = int(glyph["start"])
		var last: int = mini(int(glyph["end"]), text.length())
		for k: int in range(first, maxi(last, first + 1)):
			if k < text.length():
				starts[k] = x
		x += float(glyph["advance"]) * float(int(glyph.get("repeat", 1)))
	starts[text.length()] = x
	return starts


func _draw_piece(font: Font, size_px: int, outline_px: int, piece: Dictionary, outline: bool) -> void:
	var piece_text: String = str(piece["text"])
	if piece_text == "":
		return
	var at: Vector2 = piece["at"]
	var alpha: float = float(piece["alpha"])
	if outline:
		draw_string_outline(font, at, piece_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px, outline_px, Color(_outline, _outline.a * alpha))
	else:
		draw_string(font, at, piece_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px, Color(_fill, _fill.a * alpha))


func _is_digit(ch: String) -> bool:
	return ch.length() == 1 and ch >= "0" and ch <= "9"


func _has_digit(value: String) -> bool:
	for ch: String in value:
		if _is_digit(ch):
			return true
	return false
