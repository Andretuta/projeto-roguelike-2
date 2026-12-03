class_name TitleScreen
extends CanvasLayer
## Tela de título do jam TIMERUSH (design/versao-jam.md, parte 2, item 1): o nome, "Clique para começar", os
## controles em 3 linhas e o botão de som/mudo.
##
## Menu animado (02/12/2026, [2] Programador Líder, pedido do chefe; números em assets/data/ui_menu.json, bloco
## "titulo"; direção em design/direcao-de-arte.md seção 9): fundo vivo em camadas com paralaxe (TitleBackdrop), o nome
## entrando letra por letra como uma badalada, os botões em sequência (TitleMenuItem), o ponteiro de relógio que
## acompanha o foco e o brilho que passa pelo nome de tempos em tempos. "titulo.enabled": false volta ao título de antes.
##
## O clique (ou uma tecla, ou um botão do controle) começa a partida, ao soltar. No navegador esse primeiro gesto
## também destrava o som; por isso nada toca antes dele (a Main só monta a torre depois do sinal started). No menu
## animado, as setas (ou W e S, ou o direcional) mexem o foco entre "Clique para começar" e o som; Enter, Espaço ou A
## ativam o botão em foco, ao soltar; qualquer outra tecla, ou um clique fora dos botões, começa como sempre. O botão de
## som não começa a partida: liga e desliga o barramento Master e fica salvo (JamSave).
## Textos por chave (locales/ui.csv): titulo.nome, titulo.clique, titulo.controles.1 a 3, titulo.som, titulo.mudo.

## O jogador clicou para começar.
signal started
## O botão de som foi apertado (para o som do clique).
signal mute_toggled(muted: bool)
## O foco andou de um botão para o outro (para o som ui_menu_move).
signal focus_moved
## O botão "Sugestões" foi ativado (para o som do clique); o link já foi aberto (FeedbackLink.open).
signal feedback_pressed

const LAYER_INDEX: int = 60
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
## Fundo do título de antes (usado só com "titulo.enabled": false). Sem ele, um degradê de noite.
const BACKGROUND: String = "res://assets/art/ui/ui_titulo_fundo_1920x1080.png"
const FONT_NAME: int = 150
const FONT_CLICK: int = 44
const FONT_CONTROLS: int = 30
const FONT_MUTE: int = 28
const OUTLINE: int = 8
## O "Clique para começar" pulsa entre estas opacidades (só no título de antes).
const PULSE_LOW: float = 0.45
const PULSE_SECONDS: float = 1.1
const HIDE_SECONDS: float = 0.35

## A Main pôs a tela de carregamento por cima: o título fica como está até dismiss() (sem o apagar de antes).
var hold_after_start: bool = false

var _begun: bool = false
# Um botão foi apertado na tela de título; começa quando ele for solto.
var _armed: bool = false
# Enter, Espaço ou A apertados com um botão em foco; ativam ao soltar.
var _confirm_armed: bool = false
var _mute_button: Button = null
var _click_label: Label = null
var _root: Control = null
var _pulse: Tween = null

# --- menu animado ---
var _animated: bool = false
var _cfg: Dictionary = {}
var _backdrop: TitleBackdrop = null
var _letters: Array[Label] = []
var _name_holder: Control = null
var _items: Array[TitleMenuItem] = []
var _play_item: TitleMenuItem = null
var _mute_item: TitleMenuItem = null
## "Sugestões" (abre o formulário); nulo se não há link válido em jam.json (FeedbackLink.available).
var _feedback_item: TitleMenuItem = null
var _controls: Array[Label] = []
var _pointer: PointerDraw = null
var _focus_index: int = 0
var _pointer_y: float = 0.0
var _pointer_ready: bool = false
var _glint_in: float = 0.0
var _glint_every: float = 7.0
var _glint_seconds: float = 0.8
var _glint_boost: float = 1.55
var _time: float = 0.0
var _intro_seconds: float = 0.0


func _init() -> void:
	layer = LAYER_INDEX
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_cfg = UiMenuData.section("titulo")
	_animated = UiMenuData.is_on(_cfg)
	if _animated:
		_build_animated()
		_apply_mute(JamSave.muted())
		_play_intro()
	else:
		_build()
		_apply_mute(JamSave.muted())
		_pulse = create_tween().set_loops()
		_pulse.tween_property(_click_label, "modulate:a", PULSE_LOW, PULSE_SECONDS * 0.5)
		_pulse.tween_property(_click_label, "modulate:a", 1.0, PULSE_SECONDS * 0.5)
		set_process(false)


func _process(delta: float) -> void:
	if not _animated or _begun:
		return
	_time += delta
	_update_parallax()
	_update_pointer(delta)
	_glint_in -= delta
	if _glint_in <= 0.0:
		_glint_in = _glint_every
		_play_glint()


# Começa ao soltar o botão (do mouse, a tecla, o do controle) que foi apertado aqui:
# se começasse no aperto, a sala nasceria com o botão ainda seguro e o herói daria
# um golpe (ou uma esquiva) sozinho no primeiro quadro.
func _unhandled_input(event: InputEvent) -> void:
	if _begun:
		return
	var down: bool = false
	if event is InputEventMouseButton:
		down = (event as InputEventMouseButton).pressed
	elif event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.echo or key.keycode == KEY_ESCAPE:
			return
		if _animated and _menu_input(key.keycode, key.pressed, [KEY_UP, KEY_W], [KEY_DOWN, KEY_S],
				[KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
			get_viewport().set_input_as_handled()
			return
		down = key.pressed
	elif event is InputEventJoypadButton:
		var pad: InputEventJoypadButton = event as InputEventJoypadButton
		if _animated and _menu_input(pad.button_index, pad.pressed, [JOY_BUTTON_DPAD_UP], [JOY_BUTTON_DPAD_DOWN],
				[JOY_BUTTON_A]):
			get_viewport().set_input_as_handled()
			return
		down = pad.pressed
	else:
		return
	get_viewport().set_input_as_handled()
	if down:
		_armed = true
	elif _armed:
		begin()


## Começa a partida (o clique do jogador; o robô chama direto).
func begin() -> void:
	if _begun:
		return
	_begun = true
	if _animated:
		for item: TitleMenuItem in _items:
			item.set_enabled(false)
	else:
		_mute_button.disabled = true
	if _pulse != null:
		_pulse.kill()
	started.emit()
	if hold_after_start:
		if _animated:
			_play_confirm()
		return
	var tween: Tween = create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, HIDE_SECONDS)
	tween.tween_callback(hide)


## A Main terminou (a tela de carregamento já cobre tudo): esconde o título e para as animações dele.
func dismiss() -> void:
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED
	# As 4 camadas do fundo (2112 x 1188, cerca de 10 MB cada na placa) só servem ao título: soltas aqui, e não guardadas
	# durante a partida inteira (a web é o alvo).
	if _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null


## Verdadeiro depois do clique.
func has_begun() -> bool:
	return _begun


## Verdadeiro no menu animado (falso com "titulo.enabled": false).
func is_animated() -> bool:
	return _animated


## Quanto falta (s) para o menu animado acabar de entrar; 0 depois.
func intro_seconds() -> float:
	return _intro_seconds


## O botão em foco: 0 = começar, 1 = som, 2 = sugestões (só existe com link válido).
func focus_index() -> int:
	return _focus_index


## Os botões do menu animado, em ordem (para os testes).
func menu_items() -> Array[TitleMenuItem]:
	return _items


## As letras do nome (para os testes).
func name_letters() -> Array[Label]:
	return _letters


## O fundo vivo (para os testes e fotos).
func backdrop() -> TitleBackdrop:
	return _backdrop


## O botão "Sugestões", ou nulo se ele não existe (sem link válido em jam.json).
func feedback_item() -> TitleMenuItem:
	return _feedback_item


# Ativado de dentro do clique solto ou da tecla solta: é o gesto do jogador que o navegador exige para abrir uma aba nova. O jogo
# perde o foco para a aba: nada de botão ou tecla "presos" quando ele voltar.
func _on_feedback_pressed() -> void:
	if _begun:
		return
	_release_presses()
	if FeedbackLink.open():
		feedback_pressed.emit()


# Larga tudo o que estava "apertado" (o clique que espera ser solto, a tecla que espera ser solta).
func _release_presses() -> void:
	_armed = false
	_confirm_armed = false
	for item: TitleMenuItem in _items:
		item.cancel_press()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_presses()


func _on_mute_pressed() -> void:
	var muted: bool = not JamSave.muted()
	JamSave.set_muted(muted)
	_apply_mute(muted)
	mute_toggled.emit(muted)


func _apply_mute(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)
	if _mute_button != null:
		_mute_button.text = tr("titulo.mudo") if muted else tr("titulo.som")
	if _mute_item != null:
		_mute_item.set_text(tr("titulo.mudo") if muted else tr("titulo.som"))
		_mute_item.dot_state = 0 if muted else 1


# --- o menu animado --------------------------------------------------------------------------------------------

func _build_animated() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.size = VIEW
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_backdrop = TitleBackdrop.new()
	_root.add_child(_backdrop)
	_backdrop.build(_cfg)
	var name_cfg: Dictionary = UiMenuData.sub(_cfg, "nome")
	_glint_every = maxf(2.0, GameData.num(name_cfg, "brilho_a_cada_s", 7.0))
	_glint_in = GameData.num(name_cfg, "brilho_primeiro_s", 1.8)
	_glint_seconds = maxf(0.3, GameData.num(name_cfg, "brilho_s", 0.8))
	_glint_boost = GameData.num(name_cfg, "brilho_intensidade", 1.55)
	_build_name(name_cfg)
	_build_buttons(UiMenuData.sub(_cfg, "botoes"))
	_build_controls(UiMenuData.sub(_cfg, "controles"))
	_pointer = PointerDraw.new()
	_pointer.name = "Ponteiro"
	_pointer.size_px = GameData.num(UiMenuData.sub(_cfg, "botoes"), "ponteiro_px", 30.0)
	_pointer.modulate.a = 0.0
	_root.add_child(_pointer)
	_set_focus(0, true)


# O nome: uma Label por letra (para cada uma cair na sua vez), centradas como um texto só.
func _build_name(cfg: Dictionary) -> void:
	_name_holder = Control.new()
	_name_holder.name = "Nome"
	_name_holder.size = VIEW
	_name_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_name_holder)
	var text: String = tr("titulo.nome")
	var font: Font = UiFonts.title()
	var size_px: int = int(GameData.num(cfg, "fonte_px", float(FONT_NAME)))
	var spacing: float = GameData.num(cfg, "espaco_letras_px", 8.0)
	var outline: int = int(GameData.num(cfg, "contorno_px", 6.0))
	var color: Color = UiMenuData.color(cfg, "cor", Palette.GOLD)
	var top: float = GameData.num(cfg, "topo_px", 210.0)
	var widths: Array[float] = []
	var total: float = 0.0
	for i: int in text.length():
		var width: float = font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px).x
		widths.append(width)
		total += width
	total += spacing * float(maxi(0, text.length() - 1))
	var x: float = (VIEW.x - total) * 0.5
	var height: float = font.get_height(size_px) + 8.0
	for i: int in text.length():
		var label: Label = Label.new()
		label.name = "Letra%d" % i
		label.text = text[i]
		label.size = Vector2(widths[i] + 2.0 * float(outline), height)
		label.position = Vector2(x - float(outline), top)
		label.pivot_offset = Vector2(label.size.x * 0.5, label.size.y)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override(&"font", font)
		label.add_theme_font_size_override(&"font_size", size_px)
		label.add_theme_color_override(&"font_color", color)
		label.add_theme_color_override(&"font_outline_color", Palette.INK)
		label.add_theme_constant_override(&"outline_size", outline)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_name_holder.add_child(label)
		_letters.append(label)
		x += widths[i] + spacing


func _build_buttons(cfg: Dictionary) -> void:
	var width: float = GameData.num(cfg, "largura_px", 640.0)
	_play_item = _make_item("Jogar", tr("titulo.clique"), UiFonts.title(), cfg,
			Vector2((VIEW.x - width) * 0.5, GameData.num(cfg, "jogar_topo_px", 586.0)),
			Vector2(width, GameData.num(cfg, "jogar_altura_px", 92.0)), int(GameData.num(cfg, "jogar_fonte_px", 44.0)))
	_mute_item = _make_item("Som", tr("titulo.som"), UiFonts.title(), cfg,
			Vector2((VIEW.x - width) * 0.5, GameData.num(cfg, "som_topo_px", 700.0)),
			Vector2(width, GameData.num(cfg, "som_altura_px", 72.0)), int(GameData.num(cfg, "som_fonte_px", 34.0)))
	_mute_item.dot_state = 1
	_play_item.activated.connect(begin)
	_mute_item.activated.connect(_on_mute_pressed)
	_play_item.hovered.connect(_set_focus.bind(0, false))
	_mute_item.hovered.connect(_set_focus.bind(1, false))
	_items = [_play_item, _mute_item]
	if FeedbackLink.available():
		# Embaixo do som, um pouco menor; o foco inicial continua em "Jogar".
		var top: float = GameData.num(cfg, "som_topo_px", 700.0) + GameData.num(cfg, "som_altura_px", 72.0) 				+ GameData.num(cfg, "sugestoes_espaco_px", 16.0)
		_feedback_item = _make_item("Sugestoes", tr("titulo.sugestoes"), UiFonts.title(), cfg,
				Vector2((VIEW.x - width) * 0.5, top),
				Vector2(width, GameData.num(cfg, "sugestoes_altura_px", 64.0)), int(GameData.num(cfg, "sugestoes_fonte_px", 32.0)))
		_feedback_item.activated.connect(_on_feedback_pressed)
		_feedback_item.hovered.connect(_set_focus.bind(2, false))
		_items.append(_feedback_item)


func _make_item(item_name: String, text: String, font: Font, cfg: Dictionary, at: Vector2, item_size: Vector2,
		size_px: int) -> TitleMenuItem:
	var item: TitleMenuItem = TitleMenuItem.new()
	item.name = item_name
	item.text = text
	item.font = font
	item.font_px = size_px
	item.border_px = int(GameData.num(cfg, "borda_px", 3.0))
	item.panel_alpha = GameData.num(cfg, "painel_alfa", 0.88)
	item.focus_lift_px = GameData.num(cfg, "foco_sobe_px", 4.0)
	item.press_sink_px = GameData.num(cfg, "clique_afunda_px", 2.0)
	item.focus_seconds = GameData.num(cfg, "foco_s", 0.12)
	item.pulse_seconds = GameData.num(cfg, "pulso_s", 1.4)
	item.position = at
	item.size = item_size
	item.pivot_offset = item_size * 0.5
	item.modulate.a = 0.0
	_root.add_child(item)
	return item


func _build_controls(cfg: Dictionary) -> void:
	var top: float = GameData.num(cfg, "topo_px", 830.0)
	if _feedback_item != null:
		# O botão de sugestões ocupa o espaço de baixo: os controles descem o tanto dele.
		top += GameData.num(cfg, "desce_com_sugestoes_px", 46.0)
	var line: float = GameData.num(cfg, "linha_px", 46.0)
	var size_px: int = int(GameData.num(cfg, "fonte_px", float(FONT_CONTROLS)))
	var color: Color = Palette.IVORY.lerp(Palette.NIGHT_DEEP, 0.2)
	for i: int in 3:
		var label: Label = _label("Controls%d" % (i + 1), tr("titulo.controles.%d" % (i + 1)), UiFonts.text_bold(),
				size_px, color, top + line * float(i), float(size_px) + 14.0)
		label.modulate.a = 0.0
		_controls.append(label)


# A entrada: as letras caem uma a uma (cada pouso é uma badalada), depois os botões sobem em sequência e por fim os
# controles aparecem. Tudo em tweens (nenhuma conta por quadro).
func _play_intro() -> void:
	var name_cfg: Dictionary = UiMenuData.sub(_cfg, "nome")
	var buttons_cfg: Dictionary = UiMenuData.sub(_cfg, "botoes")
	var controls_cfg: Dictionary = UiMenuData.sub(_cfg, "controles")
	var start: float = GameData.num(name_cfg, "atraso_s", 0.3)
	var letter_seconds: float = GameData.num(name_cfg, "letra_s", 0.34)
	var stagger: float = GameData.num(name_cfg, "escalonar_s", 0.08)
	var drop: float = GameData.num(name_cfg, "queda_px", 110.0)
	var tween: Tween = create_tween().set_parallel(true)
	for i: int in _letters.size():
		var label: Label = _letters[i]
		var home_y: float = label.position.y
		label.position.y = home_y - drop
		label.modulate.a = 0.0
		var delay: float = start + float(i) * stagger
		tween.tween_property(label, "modulate:a", 1.0, letter_seconds * 0.35).set_delay(delay)
		tween.tween_property(label, "position:y", home_y, letter_seconds).set_delay(delay) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_callback(_on_letter_landed.bind(i)).set_delay(delay + letter_seconds)
	var name_done: float = start + float(maxi(0, _letters.size() - 1)) * stagger + letter_seconds
	var item_delay: float = name_done - letter_seconds * 0.4
	var rise: float = GameData.num(buttons_cfg, "sobe_px", 36.0)
	var arrive: float = GameData.num(buttons_cfg, "entrada_s", 0.35)
	var between: float = GameData.num(buttons_cfg, "escalonar_s", 0.15)
	for i: int in _items.size():
		var item: TitleMenuItem = _items[i]
		var home_y: float = item.position.y
		item.position.y = home_y + rise
		var delay: float = item_delay + float(i) * between
		tween.tween_property(item, "modulate:a", 1.0, arrive).set_delay(delay)
		tween.tween_property(item, "position:y", home_y, arrive).set_delay(delay) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var controls_delay: float = maxf(GameData.num(controls_cfg, "atraso_s", 1.7), item_delay + float(_items.size()) * between)
	var controls_fade: float = GameData.num(controls_cfg, "entrada_s", 0.5)
	for label: Label in _controls:
		tween.tween_property(label, "modulate:a", 1.0, controls_fade).set_delay(controls_delay)
	_intro_seconds = controls_delay + controls_fade
	tween.tween_property(_pointer, "modulate:a", 1.0, 0.25).set_delay(item_delay + 0.2)
	# O brilho do nome só começa depois que as letras caíram.
	_glint_in = maxf(_glint_in, name_done + 0.4)


# Pouso da letra: ela achata e volta, o nome inteiro dá um tranco para baixo (a badalada).
func _on_letter_landed(index: int) -> void:
	if _begun or index >= _letters.size():
		return
	var name_cfg: Dictionary = UiMenuData.sub(_cfg, "nome")
	var bump: float = GameData.num(name_cfg, "tranco_px", 4.0)
	var seconds: float = maxf(0.02, GameData.num(name_cfg, "tranco_s", 0.09))
	var label: Label = _letters[index]
	label.scale = Vector2(1.06, 0.9)
	var squash: Tween = create_tween().set_parallel(true)
	squash.tween_property(label, "scale", Vector2.ONE, seconds * 2.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_name_holder.position.y = bump
	squash.tween_property(_name_holder, "position:y", 0.0, seconds * 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# O brilho: uma onda de claridade que vai da primeira à última letra em "brilho_s".
func _play_glint() -> void:
	if _letters.is_empty() or _begun:
		return
	var up: float = 0.12
	var down: float = 0.22
	var spread: float = maxf(0.0, _glint_seconds - up - down)
	var bright: Color = Color(_glint_boost, _glint_boost, _glint_boost * 0.9, 1.0)
	var tween: Tween = create_tween().set_parallel(true)
	for i: int in _letters.size():
		var delay: float = spread * float(i) / float(maxi(1, _letters.size() - 1))
		var label: Label = _letters[i]
		var base: Color = Color(1.0, 1.0, 1.0, label.modulate.a)
		tween.tween_property(label, "modulate", Color(bright, base.a), up).set_delay(delay)
		tween.tween_property(label, "modulate", base, down).set_delay(delay + up)


# O clique foi aceito: o botão dá um tranco, o resto do menu esmaece (a íris da tela de carregamento fecha por cima).
func _play_confirm() -> void:
	var tween: Tween = create_tween().set_parallel(true)
	_play_item.scale = Vector2(1.0, 1.0)
	tween.tween_property(_play_item, "scale", Vector2(1.04, 1.04), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_play_item, "scale", Vector2.ONE, 0.2).set_delay(0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_mute_item, "modulate:a", 0.25, 0.2)
	if _feedback_item != null:
		tween.tween_property(_feedback_item, "modulate:a", 0.25, 0.2)
	tween.tween_property(_pointer, "modulate:a", 0.0, 0.15)
	for label: Label in _controls:
		tween.tween_property(label, "modulate:a", 0.25, 0.2)
	_play_glint()


func _update_parallax() -> void:
	if _backdrop == null:
		return
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var offset: Vector2 = (mouse - VIEW * 0.5) / (VIEW * 0.5)
	_backdrop.set_parallax(offset)


func _update_pointer(delta: float) -> void:
	if _pointer == null or _items.is_empty():
		return
	var cfg: Dictionary = UiMenuData.sub(_cfg, "botoes")
	var item: TitleMenuItem = _items[_focus_index]
	var target_y: float = item.position.y + item.size.y * 0.5
	if not _pointer_ready:
		_pointer_y = target_y
		_pointer_ready = true
	_pointer_y = lerpf(_pointer_y, target_y, 1.0 - exp(-14.0 * delta))
	var sway: float = sin(_time * TAU * 1.4) * GameData.num(cfg, "ponteiro_balanca_px", 6.0)
	_pointer.position = Vector2(item.position.x - _pointer.size_px - 18.0 + sway, _pointer_y)


# O foco vai para o botão `index`; o som só toca quando ele de fato mudou de botão.
func _set_focus(index: int, silent: bool) -> void:
	if _items.is_empty() or _begun:
		return
	var next: int = clampi(index, 0, _items.size() - 1)
	var changed: bool = next != _focus_index
	_focus_index = next
	for i: int in _items.size():
		_items[i].set_focused(i == _focus_index)
	if changed and not silent:
		focus_moved.emit()


# As teclas do menu animado. Devolve verdadeiro se a tecla era do menu (então ela não começa a partida).
func _menu_input(code: int, pressed: bool, up: Array, down: Array, confirm: Array) -> bool:
	if up.has(code) or down.has(code):
		if pressed:
			var step: int = -1 if up.has(code) else 1
			_set_focus(posmod(_focus_index + step, _items.size()), false)
		return true
	if confirm.has(code):
		if pressed:
			_confirm_armed = true
		elif _confirm_armed:
			_confirm_armed = false
			_items[_focus_index].activate()
		return true
	return false


# --- o título de antes ("titulo.enabled": false) ---------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.size = VIEW
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var background: TextureRect = TextureRect.new()
	background.name = "Background"
	background.size = VIEW
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.texture = load(BACKGROUND) as Texture2D if ResourceLoader.exists(BACKGROUND) else _night_texture()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(background)
	_label("Name", tr("titulo.nome"), UiFonts.title(), FONT_NAME, Palette.GOLD, 230.0, 200.0)
	_click_label = _label("Click", tr("titulo.clique"), UiFonts.title(), FONT_CLICK, Palette.IVORY, 520.0, 70.0)
	var controls_color: Color = Palette.IVORY.lerp(Palette.NIGHT_DEEP, 0.2)
	for i: int in 3:
		_label("Controls%d" % (i + 1), tr("titulo.controles.%d" % (i + 1)), UiFonts.text_bold(),
				FONT_CONTROLS, controls_color, 760.0 + 48.0 * float(i), 44.0)
	_mute_button = Button.new()
	_mute_button.name = "Mute"
	_mute_button.size = Vector2(180.0, 60.0)
	_mute_button.position = Vector2(VIEW.x - 220.0, 40.0)
	_mute_button.focus_mode = Control.FOCUS_NONE
	_mute_button.add_theme_font_override(&"font", UiFonts.title())
	_mute_button.add_theme_font_size_override(&"font_size", FONT_MUTE)
	_mute_button.add_theme_color_override(&"font_color", Palette.IVORY)
	_mute_button.add_theme_color_override(&"font_hover_color", Palette.GOLD)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Palette.alpha(Palette.NIGHT_DEEP, 0.9)
		box.border_color = Palette.GOLD if state == &"hover" else Palette.BRASS
		box.set_border_width_all(2)
		box.set_corner_radius_all(4)
		_mute_button.add_theme_stylebox_override(state, box)
	_mute_button.pressed.connect(_on_mute_pressed)
	_root.add_child(_mute_button)


func _label(label_name: String, text: String, font: Font, size_px: int, color: Color, top: float,
		height: float) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.text = text
	label.position = Vector2(0.0, top)
	label.size = Vector2(VIEW.x, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size_px)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", OUTLINE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(label)
	return label


func _night_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Palette.NIGHT)
	gradient.set_color(1, Palette.INK)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.35)
	texture.fill_to = Vector2(1.1, 1.1)
	texture.width = 256
	texture.height = 144
	return texture


## O ponteiro de relógio que aponta para o botão em foco (uma seta de ponteiro de bolso, em ouro).
class PointerDraw extends Node2D:
	var size_px: float = 30.0

	func _draw() -> void:
		var s: float = size_px
		var head: PackedVector2Array = PackedVector2Array([
			Vector2(s, 0.0), Vector2(s * 0.35, -s * 0.42), Vector2(s * 0.5, 0.0), Vector2(s * 0.35, s * 0.42)])
		draw_colored_polygon(head, Palette.GOLD)
		draw_polyline(PackedVector2Array([head[0], head[1], head[2], head[3], head[0]]), Palette.INK, 3.0, true)
		draw_line(Vector2(s * 0.5, 0.0), Vector2(-s * 0.35, 0.0), Palette.BRASS, 5.0, true)
		draw_circle(Vector2(-s * 0.5, 0.0), s * 0.17, Palette.GOLD)
		draw_arc(Vector2(-s * 0.5, 0.0), s * 0.17, 0.0, TAU, 20, Palette.INK, 2.0, true)
