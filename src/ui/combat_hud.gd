class_name CombatHud
extends CanvasLayer
## HUD do combate: vida do herói, recarga do especial "Badalada", carga da
## esquiva, andar e onda atuais, setas de borda para o que está fora da tela
## (design/combate-e-cartas.md, seção 6.5, item 5), o relógio da torre durante a
## cena de subida e as mensagens de vitória, derrota e pausa.
##
## Só mostra: lê o herói, a sala e a tentativa, nunca muda o jogo. Fica em
## CanvasLayer: não anda, não treme e não sofre o zoom da câmera.
## Cores e tamanho mínimo de texto (22 px) em design/direcao-de-arte.md, seção 2.
## Todo texto passa por tr(), com o português como texto-fonte.

const LAYER_INDEX: int = 20
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
const MARGIN: Vector2 = Vector2(40.0, 34.0)
const HEALTH_BAR: Rect2 = Rect2(40.0, 70.0, 440.0, 30.0)
const SPECIAL_BAR: Rect2 = Rect2(40.0, 146.0, 300.0, 16.0)
const MESSAGE_PANEL: Rect2 = Rect2(560.0, 30.0, 800.0, 250.0)
const DODGE_PIP_AT: Vector2 = Vector2(372.0, 154.0)
const DODGE_PIP_RADIUS: float = 9.0
const HEALTH_TRAIL_SPEED: float = 45.0
const FONT_TEXT: int = 24
const FONT_SMALL: int = 22
const FONT_TITLE: int = 64
## Distância das setas de borda até a borda da tela, em px.
const ARROW_INSET: float = 64.0
const ARROW_SIZE: float = 26.0
## Só os últimos inimigos ganham seta (seção 6.5, item 5).
const ARROW_LAST_ENEMIES: int = 2
const CLOCK_AT: Vector2 = Vector2(960.0, 150.0)
const CLOCK_RADIUS: float = 76.0
## Mostrador e ponteiro da torre (direção de arte, seção 7). Sem eles, o relógio
## desenhado pelo código.
const CLOCK_DIAL: String = "res://assets/art/ui/ui_hud_torre_mostrador_128.png"
const CLOCK_HAND: String = "res://assets/art/ui/ui_hud_torre_ponteiro_128.png"

var _hero: Hero = null
var _room: CombatRoom = null
var _run: TowerRun = null
var _shown_health: float = 0.0
var _gauges: Control = null
var _dial: Texture2D = null
var _hand: Texture2D = null
var _health_label: Label = null
var _special_label: Label = null
var _floor_label: Label = null
var _wave_label: Label = null
var _hint_label: Label = null
var _ride_label: Label = null
var _message_panel: Panel = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _pause_label: Label = null


func _init() -> void:
	layer = LAYER_INDEX


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	_shown_health = maxf(_hero.health, _shown_health - HEALTH_TRAIL_SPEED * delta)
	_health_label.text = "%s  %d / %d" % [tr("Vida"), ceili(_hero.health), int(_hero.max_health)]
	var left: float = _hero.special_cooldown_left()
	if left > 0.0:
		_special_label.text = "%s  %.1f s" % [tr("Badalada"), left]
	else:
		_special_label.text = "%s  %s" % [tr("Badalada"), tr("pronta")]
	_update_ride_text()
	_gauges.queue_redraw()


## Liga o HUD a uma sala e ao herói dela. Pode ser chamado de novo a cada sala.
func bind(room: CombatRoom) -> void:
	var same_hero: bool = _hero == room.hero
	_room = room
	_hero = room.hero
	if not same_hero:
		_shown_health = _hero.health
	_message_panel.visible = false
	_hint_label.text = ""
	_floor_label.text = tr("Andar %d") % room.floor_number
	_wave_label.text = ""
	room.wave_started.connect(_on_wave_started)
	room.room_cleared.connect(_on_room_cleared)
	room.hero_defeated.connect(_on_hero_defeated)
	if room.wave_index >= 0:
		_on_wave_started(room.wave_index, room.wave_count())


## Liga o HUD à tentativa na torre, para mostrar a cena de subida.
func bind_run(run: TowerRun) -> void:
	_run = run
	run.ascent_started.connect(_on_ascent_started)
	run.ascent_finished.connect(_on_ascent_finished)


## Mostra ou esconde o aviso de pausa.
func set_paused(paused: bool) -> void:
	_pause_label.visible = paused


func _on_wave_started(index: int, total: int) -> void:
	_wave_label.text = tr("Onda %d / %d") % [index + 1, total]


func _on_room_cleared(stats: Dictionary) -> void:
	var numbers: String = tr("Tempo: %.1f s  ·  Vida perdida: %d") % [
			float(stats["time"]), int(stats["health_lost"])]
	if _room != null and _room.has_next_floor:
		# Com um andar acima, nada de painel no meio da tela: o jogador precisa ver
		# o caminho até o elevador.
		_hint_label.text = "%s  %s\n%s" % [tr("Sala vencida!"), numbers,
				tr("Suba no elevador e aperte E")]
	else:
		_show_message(tr("Topo da torre!"), "%s\n%s" % [numbers, tr("Aperte E para recomeçar do andar 1")])


func _on_hero_defeated(stats: Dictionary) -> void:
	_show_message(tr("O dia recomeça..."),
			tr("Você caiu na onda %d do andar %d depois de %.1f s") % [
				int(stats["wave"]), int(stats["floor"]), float(stats["time"])])


func _on_ascent_started(_from_floor: int, _to_floor: int) -> void:
	_hint_label.text = ""


func _on_ascent_finished(_floor_number: int) -> void:
	_ride_label.text = ""


func _update_ride_text() -> void:
	if _run == null or _run.stage == TowerRun.Stage.NONE:
		if _ride_label.text != "":
			_ride_label.text = ""
		return
	var text: String = tr("Subindo para o andar %d") % (_run.floor_index + 1 \
			if _run.stage == TowerRun.Stage.ARRIVING else _run.floor_index + 2)
	if _run.can_skip():
		text += "\n" + tr("Segure Espaço para pular")
	_ride_label.text = text


func _show_message(title: String, subtitle: String) -> void:
	_title_label.text = title
	_subtitle_label.text = subtitle
	_message_panel.visible = true


func _build() -> void:
	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_gauges = Control.new()
	_gauges.name = "Gauges"
	_gauges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gauges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauges.draw.connect(_draw_gauges)
	root.add_child(_gauges)
	_health_label = _make_label(root, MARGIN, FONT_TEXT)
	_special_label = _make_label(root, Vector2(MARGIN.x, 110.0), FONT_SMALL)
	var dodge_label: Label = _make_label(root, Vector2(392.0, 138.0), FONT_SMALL)
	dodge_label.text = tr("Esquiva")
	_floor_label = _make_label(root, Vector2(1456.0, MARGIN.y), FONT_TEXT + 8)
	_floor_label.size = Vector2(400.0, 44.0)
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_floor_label.add_theme_color_override(&"font_color", Palette.GOLD)
	_wave_label = _make_label(root, Vector2(1456.0, MARGIN.y + 46.0), FONT_TEXT)
	_wave_label.size = Vector2(400.0, 40.0)
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label = _make_label(root, Vector2(460.0, 930.0), FONT_TEXT + 4)
	_hint_label.size = Vector2(1000.0, 84.0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_label = _make_label(root, Vector2(460.0, 244.0), FONT_TEXT + 4)
	_ride_label.size = Vector2(1000.0, 84.0)
	_ride_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint: Label = _make_label(root, Vector2(MARGIN.x, 1026.0), FONT_SMALL)
	hint.text = tr("WASD: mover  ·  Mouse: mirar  ·  Clique esquerdo: atacar  ·  Clique direito: Badalada  ·  Espaço: esquiva  ·  E: elevador  ·  Esc: pausa")
	hint.modulate = Palette.alpha(Palette.IVORY, 0.75)
	_build_message(root)
	_pause_label = _make_label(root, Vector2(0.0, 330.0), FONT_TITLE)
	_pause_label.size = Vector2(VIEW.x, 100.0)
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.text = tr("Pausado")
	_pause_label.visible = false


func _build_message(root: Control) -> void:
	_message_panel = Panel.new()
	_message_panel.name = "Message"
	_message_panel.position = MESSAGE_PANEL.position
	_message_panel.size = MESSAGE_PANEL.size
	_message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Palette.alpha(Palette.NIGHT_DEEP, 0.88)
	style.border_color = Palette.BRASS
	style.set_border_width_all(4)
	_message_panel.add_theme_stylebox_override(&"panel", style)
	_message_panel.visible = false
	root.add_child(_message_panel)
	_title_label = _make_label(_message_panel, Vector2(0.0, 24.0), FONT_TITLE)
	_title_label.size = Vector2(MESSAGE_PANEL.size.x, 90.0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label = _make_label(_message_panel, Vector2(0.0, 132.0), FONT_TEXT + 4)
	_subtitle_label.size = Vector2(MESSAGE_PANEL.size.x, 100.0)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _make_label(parent: Control, at: Vector2, font_size: int) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Palette.IVORY)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", 6)
	parent.add_child(label)
	return label


func _draw_gauges() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	_draw_bar(HEALTH_BAR, _hero.health / _hero.max_health, Palette.DANGER,
			_shown_health / _hero.max_health)
	var charge: float = 1.0 - _hero.special_cooldown_ratio()
	_draw_bar(SPECIAL_BAR, charge, Palette.GOLD if charge >= 1.0 else Palette.BRASS, 0.0)
	var pip: Color = Palette.TIME_CYAN if _hero.dodge_charges() > 0 else Palette.alpha(Palette.SLATE, 0.8)
	_gauges.draw_circle(DODGE_PIP_AT, DODGE_PIP_RADIUS + 3.0, Palette.BRASS)
	_gauges.draw_circle(DODGE_PIP_AT, DODGE_PIP_RADIUS, pip)
	_draw_edge_arrows()
	_draw_tower_clock()


# Barra com moldura de latão; trail é o rastro marfim do dano recém-sofrido.
func _draw_bar(rect: Rect2, ratio: float, color: Color, trail: float) -> void:
	_gauges.draw_rect(rect.grow(4.0), Palette.BRASS)
	_gauges.draw_rect(rect, Palette.NIGHT_DEEP)
	if trail > ratio:
		_gauges.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(trail, 0.0, 1.0),
				rect.size.y)), Palette.IVORY)
	_gauges.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0),
			rect.size.y)), color)


# Setas de borda: onda surgindo, os últimos inimigos e o elevador com a sala
# limpa, quando estão fora da tela. Vermelho só para inimigo anunciando golpe.
func _draw_edge_arrows() -> void:
	if _room == null or not is_instance_valid(_room) or _room.world == null:
		return
	var world: CombatWorld = _room.world
	if world.is_riding():
		return
	for mark: Dictionary in world.spawn_marks:
		var at: Vector2 = mark["at"]
		_draw_arrow_to(world, Iso.to_screen(at), Palette.BRASS)
	if world.enemies.size() <= ARROW_LAST_ENEMIES:
		for enemy: Enemy in world.enemies:
			var color: Color = Palette.DANGER if enemy.state == Enemy.State.TELEGRAPH else Palette.IVORY
			_draw_arrow_to(world, enemy.position - Vector2(0.0, enemy.center_height_px()), color)
	if _room.phase == CombatRoom.Phase.CLEARED and _room.has_next_floor and world.elevator != null:
		_draw_arrow_to(world, Iso.to_screen(world.elevator.center()), Palette.GOLD)


# Desenha uma seta na borda da tela apontando para um ponto do mundo, se ele
# estiver fora da tela.
func _draw_arrow_to(world: CombatWorld, world_point: Vector2, color: Color) -> void:
	var on_view: Vector2 = world.camera.to_view(world_point)
	var inner: Rect2 = Rect2(Vector2.ZERO, VIEW).grow(-ARROW_INSET * 0.5)
	if inner.has_point(on_view):
		return
	var middle: Vector2 = VIEW * 0.5
	var direction: Vector2 = (on_view - middle).normalized()
	var half: Vector2 = VIEW * 0.5 - Vector2(ARROW_INSET, ARROW_INSET)
	var factor: float = minf(half.x / maxf(absf(direction.x), 0.0001), half.y / maxf(absf(direction.y), 0.0001))
	var tip: Vector2 = middle + direction * factor
	var side: Vector2 = direction.orthogonal() * ARROW_SIZE * 0.7
	var back: Vector2 = tip - direction * ARROW_SIZE * 1.5
	var shape: PackedVector2Array = PackedVector2Array([tip, back + side, back - side])
	_gauges.draw_colored_polygon(shape, color)
	shape.append(tip)
	_gauges.draw_polyline(shape, Palette.INK, 4.0)


# Relógio da torre na cena de subida: o ponteiro avança uma hora, do andar de
# onde se saiu ao andar aonde se chega.
func _draw_tower_clock() -> void:
	if _run == null or _run.stage == TowerRun.Stage.NONE:
		return
	var to_floor: int = _run.floor_index + 1 if _run.stage == TowerRun.Stage.ARRIVING \
			else _run.floor_index + 2
	var hour: float = float(to_floor - 1) + smoothstep(0.15, 0.85, _run.ascent_ratio())
	# Com a arte: o mostrador de 12 marcas e o ponteiro girado pela engine (pivô no
	# centro, ponta para cima). Sem ela, o relógio desenhado abaixo.
	if _dial == null and ResourceLoader.exists(CLOCK_DIAL) and ResourceLoader.exists(CLOCK_HAND):
		_dial = load(CLOCK_DIAL)
		_hand = load(CLOCK_HAND)
	if _dial != null and _hand != null:
		var span: Vector2 = Vector2(CLOCK_RADIUS, CLOCK_RADIUS) * 2.0
		_gauges.draw_texture_rect(_dial, Rect2(CLOCK_AT - span * 0.5, span), false)
		_gauges.draw_set_transform(CLOCK_AT, TAU * hour / 12.0, span / _hand.get_size())
		_gauges.draw_texture(_hand, -_hand.get_size() * 0.5)
		_gauges.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	_gauges.draw_circle(CLOCK_AT, CLOCK_RADIUS + 8.0, Palette.INK)
	_gauges.draw_circle(CLOCK_AT, CLOCK_RADIUS + 4.0, Palette.BRASS)
	_gauges.draw_circle(CLOCK_AT, CLOCK_RADIUS - 4.0, Palette.NIGHT_DEEP)
	for i: int in 12:
		var mark: Vector2 = Vector2.UP.rotated(TAU * float(i) / 12.0)
		var passed: bool = i >= 1 and i <= to_floor - 1
		_gauges.draw_line(CLOCK_AT + mark * (CLOCK_RADIUS - 22.0), CLOCK_AT + mark * (CLOCK_RADIUS - 8.0),
				Palette.GOLD if passed else Palette.BRASS_DARK, 5.0)
	var hand: Vector2 = Vector2.UP.rotated(TAU * hour / 12.0)
	_gauges.draw_line(CLOCK_AT, CLOCK_AT + hand * (CLOCK_RADIUS - 26.0), Palette.INK, 12.0)
	_gauges.draw_line(CLOCK_AT, CLOCK_AT + hand * (CLOCK_RADIUS - 28.0), Palette.GOLD, 6.0)
	_gauges.draw_circle(CLOCK_AT, 9.0, Palette.GOLD)
