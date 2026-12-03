class_name TitleMenuItem
extends Control
## Um botão do menu do título (src/ui/title_screen.gd). [2] Programador Líder, 02/12/2026; números no bloco
## "titulo.botoes" de assets/data/ui_menu.json, direção em design/direcao-de-arte.md seção 9.
##
## Painel #0E1430 a 88%, borda de latão 3 px e texto marfim. Em foco (mouse em cima ou teclado) a borda vira ouro, o
## botão sobe 4 px e a borda pulsa de leve; o clique afunda 2 px e ativa ao SOLTAR (como o resto do título: soltar,
## não apertar, para o botão não nascer seguro dentro da partida). Não usa o foco do Godot: quem decide o foco é o
## TitleScreen, que também recebe as setas e o Enter.

## O botão foi ativado (clique solto sobre ele, ou Enter/Espaço/A com ele em foco).
signal activated
## O mouse entrou no botão (quem tem o foco decide o resto).
signal hovered

const SHADOW_OFFSET: float = 5.0

var text: String = ""
var font: Font = null
var font_px: int = 40
var border_px: int = 3
var panel_alpha: float = 0.88
var focus_lift_px: float = 4.0
var press_sink_px: float = 2.0
var focus_seconds: float = 0.12
var pulse_seconds: float = 1.4
## Bolinha de estado à esquerda do texto: -1 sem bolinha, 0 vazia, 1 cheia (o botão de som).
var dot_state: int = -1

var _focus: float = 0.0
var _focused: bool = false
var _down: bool = false
var _time: float = 0.0
var _enabled: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


## O TitleScreen põe o foco aqui.
func set_focused(value: bool) -> void:
	_focused = value
	queue_redraw()


func is_focused() -> bool:
	return _focused


## Desliga o botão (a partida começou): não responde mais ao mouse.
func set_enabled(value: bool) -> void:
	_enabled = value
	mouse_filter = Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE
	if not value:
		_down = false


## O que o teclado faz: ativa como se o clique tivesse sido solto.
func activate() -> void:
	if _enabled:
		activated.emit()


func set_text(value: String) -> void:
	text = value
	queue_redraw()


## 0 a 1: quanto do foco já chegou (para os testes).
func focus_amount() -> float:
	return _focus


func _process(delta: float) -> void:
	_time += delta
	var goal: float = 1.0 if _focused else 0.0
	var step: float = delta / maxf(0.01, focus_seconds)
	_focus = move_toward(_focus, goal, step)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not _enabled or not event is InputEventMouseButton:
		return
	var button: InputEventMouseButton = event
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if button.pressed:
		_down = true
	elif _down:
		_down = false
		if Rect2(Vector2.ZERO, size).has_point(button.position):
			activated.emit()


## Larga o clique que esperava ser solto (o jogo perdeu o foco no meio do clique: nada fica "preso").
func cancel_press() -> void:
	_down = false
	queue_redraw()


func _on_mouse_entered() -> void:
	if _enabled:
		hovered.emit()


func _on_mouse_exited() -> void:
	_down = false


func _draw() -> void:
	var lift: float = focus_lift_px * _focus
	var sink: float = press_sink_px if _down else 0.0
	var top: float = -lift + sink
	var panel: Rect2 = Rect2(Vector2(0.0, top), size)
	# Sombra no chão: fica onde o botão estaria sem subir (o botão sobe e a sombra cresce).
	draw_rect(Rect2(Vector2(0.0, SHADOW_OFFSET), size), Color(Palette.INK, 0.45 * (0.6 + 0.4 * _focus)))
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(Palette.NIGHT_DEEP, panel_alpha)
	box.border_color = Palette.BRASS.lerp(Palette.GOLD, _focus)
	box.set_border_width_all(border_px)
	box.set_corner_radius_all(4)
	draw_style_box(box, panel)
	if _focus > 0.01:
		# Um respiro de ouro em volta da borda enquanto o botão está em foco.
		var breath: float = 0.5 + 0.5 * sin(_time * TAU / maxf(0.2, pulse_seconds))
		var glow: StyleBoxFlat = StyleBoxFlat.new()
		glow.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		glow.border_color = Color(Palette.GOLD, (0.15 + 0.3 * breath) * _focus)
		glow.set_border_width_all(2)
		glow.set_corner_radius_all(7)
		draw_style_box(glow, Rect2(panel.position - Vector2(5.0, 5.0), panel.size + Vector2(10.0, 10.0)))
	if font == null:
		return
	var color: Color = Palette.IVORY.lerp(Palette.WHITE, 0.15 * _focus)
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px)
	var dot_room: float = 0.0
	if dot_state >= 0:
		dot_room = 34.0
	var x: float = (size.x - text_size.x - dot_room) * 0.5 + dot_room
	var baseline: float = top + (size.y + font.get_ascent(font_px) - font.get_descent(font_px)) * 0.5
	if dot_state >= 0:
		var center: Vector2 = Vector2(x - 24.0, top + size.y * 0.5)
		var dot_color: Color = Palette.GOLD if dot_state > 0 else Palette.BRASS
		if dot_state > 0:
			draw_circle(center, 9.0, dot_color)
		else:
			draw_arc(center, 8.0, 0.0, TAU, 24, dot_color, 3.0, true)
	draw_string_outline(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, 6, Palette.INK)
	draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, color)
