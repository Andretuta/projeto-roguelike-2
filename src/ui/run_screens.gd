class_name RunScreens
extends CanvasLayer
## As telas da tentativa no jam TIMERUSH (design/versao-jam.md, parte 1; textos em
## design/narrativa.md, "Textos de tela do jam"):
## - abertura: na primeira partida do save, "Dia 4.381." e "De novo você." no alto
##   da tela, por cima do jogo, e somem sozinhos;
## - morte: a queda do herói aparece primeiro; o véu espera "death_screen_delay" (0,55 s),
##   escurece em 0,25 s (fecha com o último quadro da queda, 0,8 s), aparece "Dia {n}."
##   (o número gira e sobe 1) e, embaixo, a fala do Relojoeiro; some quando a sala nova
##   é montada (o herói de pé em 3,5 s, contados pelo TowerRun);
## - final: "Continua.", "Dia {n}." e o botão "Jogar de novo" (também Enter, e E ou
##   o botão de interagir do controle, só depois de o botão aparecer; a sala do topo
##   não recomeça com E quando há tela final, TowerRun.final_screen).
## Só mostra e avisa: quem conta mortes é o JamSave, quem recomeça é o TowerRun.
## Todo texto vem de locales/ por chave; os números passam por UiFonts.integer.
## O número do dia ENTRA rolando, dígito por dígito (src/ui/roll_label.gd; números em assets/data/ui_menu.json, bloco "fim"): na
## morte o dia de antes entra aos 0,3 s e a troca para o novo rola aos 0,9 s (só os dígitos que mudam); na final o dia entra com
## o texto dele. O conteúdo e a linha do tempo não mudam; desligado (fim.enabled), o número só aparece (fade), como antes.

## A tela de morte começou a escurecer (som do sino de morte): no começo do véu, não no
## instante da morte.
signal death_shown
## O número do dia subiu na tela de morte (som do contador).
signal day_changed(day: int)
## A tela final apareceu (sino final).
signal final_shown
## O botão "Jogar de novo" foi apertado.
signal play_again_pressed
## O botão "Mandar sugestão" foi apertado (para o som do clique); o link já foi aberto (FeedbackLink.open).
signal feedback_pressed

const LAYER_INDEX: int = 50
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
const FONT_DAY: int = 72
const FONT_LINE: int = 36
const FONT_FINAL: int = 96
const FONT_BUTTON: int = 34
## O botão secundário "Mandar sugestão" (só com link válido em jam.json): menor que o "Jogar de novo", abaixo dele, no meio da tela
## (longe do selo do VibeJam, no canto de baixo à direita).
const FEEDBACK_SIZE: Vector2 = Vector2(340.0, 56.0)
const FONT_FEEDBACK: int = 26
## Dois cliques em menos que isto contam como um (não abre duas abas).
const FEEDBACK_COOLDOWN_MS: int = 800
const OUTLINE: int = 6
## Tempos da tela de morte, em segundos depois do começo do véu (que começa "death_screen_delay"
## depois da morte). A fala chega em 1,1 s para ficar 1,2 s inteira na tela antes de a sala nova
## montar (jam.json: 0,55 + 1,1 + 0,3 = 1,95 s; a sala monta aos 3,2 s).
const DAY_AT: float = 0.3
const DAY_TICK_AT: float = 0.9
const LINE_AT: float = 1.1
const TEXT_FADE: float = 0.3
## Abertura: o texto fica no alto, sobre uma faixa escura que some para baixo.
const OPENING_TOP: float = 150.0
## Opacidade do véu da tela final (o jogo parado aparece atrás).
const FINAL_VEIL: float = 0.78

enum Mode { NONE, OPENING, DEATH, FINAL }

var mode: Mode = Mode.NONE

var _veil: ColorRect = null
var _opening_band: TextureRect = null
var _day_label: RollLabel = null
var _line_label: Label = null
var _final_label: Label = null
var _button: Button = null
var _feedback_button: Button = null
# O teclado/controle escolheu o "Mandar sugestão" (seta para baixo): Enter/E/A abrem o link em vez de recomeçar. Padrão: falso (o foco
# padrão continua no "Jogar de novo").
var _feedback_selected: bool = false
var _feedback_last_ms: int = -100000
var _tweens: Array[Tween] = []
# O dia que está escrito agora no Label (a troca da tela de morte rola dele para o novo).
var _shown_day: int = 0
# O jogo estava parado (pausa) no quadro anterior: a abertura se esconde enquanto dura a pausa.
var _was_paused: bool = false


func _init() -> void:
	layer = LAYER_INDEX
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_build()
	_hide_all()


# Pausa limpa (polimento, item 8): enquanto o jogo está parado, a abertura ("Dia 4.381." e a fala) não fica por
# cima do aviso de "Pausado"; volta quando a pausa acaba, se a abertura ainda não terminou.
func _process(_delta: float) -> void:
	var paused: bool = get_tree().paused
	if paused != _was_paused:
		_was_paused = paused
		_sync_opening_with_pause()


func _sync_opening_with_pause() -> void:
	if mode != Mode.OPENING:
		return
	for item: CanvasItem in [_opening_band, _day_label, _line_label]:
		item.visible = not _was_paused


# Na tela final, Enter e a ação interact (E, o botão de interagir do controle) valem
# como o botão, mas só depois de ele aparecer: antes disso não pulam o "Continua.".
# O espaço fica de fora (ui_accept inclui o espaço, que é a esquiva).
func _unhandled_input(event: InputEvent) -> void:
	if _feedback_input(event):
		get_viewport().set_input_as_handled()
		return
	if mode != Mode.FINAL or not _button.visible:
		return
	var accept: bool = event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"dodge")
	if accept or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_on_button_pressed()


# O botão de sugestões pelo teclado e pelo controle: seta para baixo (ou S, o direcional, o analógico) escolhe ele, para cima volta ao
# "Jogar de novo"; com ele escolhido, Enter, E ou A abrem o link. Sem escolher nada, as teclas fazem o que sempre fizeram.
func _feedback_input(event: InputEvent) -> bool:
	if not can_send_feedback():
		return false
	if event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_down"):
		_select_feedback(true)
		return true
	if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_up"):
		_select_feedback(false)
		return true
	if _feedback_selected:
		var accept: bool = event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"dodge")
		if accept or event.is_action_pressed(&"interact"):
			_on_feedback_pressed()
			return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_presses()


# O jogo perdeu o foco (a aba do formulário abriu): nenhum clique fica "preso" nos botões.
func _release_presses() -> void:
	for button: Button in [_button, _feedback_button]:
		if button != null:
			var was: bool = button.disabled
			button.disabled = true
			button.disabled = was


## Abertura da primeira partida do save: dia e fala no alto da tela, por cima do jogo. delay: espera invisível antes de aparecer
## (a Main usa depois da tela de carregamento, para o título não embaralhar com o mostrador que sai).
func show_opening(day: int, line_key: String, seconds: float, delay: float = 0.0) -> void:
	_stop_tweens()
	_hide_all()
	mode = Mode.OPENING
	_day_label.text = _day_text(day)
	_line_label.text = tr(line_key)
	_place_text(OPENING_TOP)
	_opening_band.visible = true
	for item: CanvasItem in [_opening_band, _day_label, _line_label]:
		item.visible = true
		item.modulate.a = 0.0
	var tween: Tween = _tween()
	if delay > 0.0:
		# A abertura espera (invisível) o mostrador da tela de carregamento sair; o resto da linha do tempo é a mesma.
		tween.tween_interval(delay)
	tween.tween_property(_opening_band, "modulate:a", 1.0, 0.4)
	tween.parallel().tween_property(_day_label, "modulate:a", 1.0, 0.4)
	tween.tween_property(_line_label, "modulate:a", 1.0, TEXT_FADE)
	tween.tween_interval(maxf(0.5, seconds - 1.3))
	tween.tween_property(_opening_band, "modulate:a", 0.0, 0.6)
	tween.parallel().tween_property(_day_label, "modulate:a", 0.0, 0.6)
	tween.parallel().tween_property(_line_label, "modulate:a", 0.0, 0.6)
	tween.tween_callback(_end_opening)


## Tela de morte: espera delay (a queda do herói aparece), escurece em fade, mostra o dia de
## antes e gira para o novo, e a fala. Com delay 0 é o véu imediato de antes (e o sinal
## death_shown sai já).
func show_death(old_day: int, new_day: int, line_key: String, fade: float, delay: float = 0.0) -> void:
	_stop_tweens()
	_hide_all()
	mode = Mode.DEATH
	_place_text(VIEW.y * 0.5 - 90.0)
	_day_label.text = _day_text(old_day)
	_shown_day = old_day
	_line_label.text = tr(line_key)
	_veil.visible = true
	_veil.color.a = 0.0
	for item: CanvasItem in [_day_label, _line_label]:
		item.visible = true
		item.modulate.a = 0.0
	var with_feedback: bool = FeedbackLink.available()
	_feedback_button.text = tr("fim.sugestao")
	_feedback_button.visible = with_feedback
	_feedback_button.modulate.a = 0.0
	_feedback_button.disabled = true
	var tween: Tween = _tween()
	if delay > 0.0:
		tween.tween_interval(delay)
		tween.tween_callback(death_shown.emit)
	else:
		death_shown.emit()
	tween.tween_property(_veil, "color:a", 1.0, fade)
	tween.tween_interval(maxf(0.0, DAY_AT - fade))
	tween.tween_callback(_roll_day_in.bind(&"morte", old_day))
	tween.tween_property(_day_label, "modulate:a", 1.0, TEXT_FADE * 0.7)
	tween.tween_interval(maxf(0.0, DAY_TICK_AT - DAY_AT - TEXT_FADE * 0.7))
	tween.tween_callback(_tick_day.bind(new_day))
	tween.tween_interval(maxf(0.0, LINE_AT - DAY_TICK_AT))
	tween.tween_property(_line_label, "modulate:a", 1.0, TEXT_FADE)
	if with_feedback:
		# O botão de sugestões chega com a fala (a tela de morte dura pouco: ele fica clicável o tempo que a fala fica).
		tween.parallel().tween_property(_feedback_button, "modulate:a", 1.0, TEXT_FADE)
		tween.tween_callback(_enable_feedback)


## Tela final: o título, o dia e o botão de jogar de novo. boss_win: o Vigia caiu, o título é a vitória (final_title_boss nos
## dados, "fim.vitoria") e o dia traz a frase da quarta hora (final_day_boss); sem o Vigia fica "Continua." (testes).
func show_final(day: int, boss_win: bool = false) -> void:
	_stop_tweens()
	_hide_all()
	mode = Mode.FINAL
	var cfg: Dictionary = GameData.jam()
	var title_key: String = str(cfg.get("final_title_boss", cfg.get("final_title", "fim.continua"))) if boss_win else str(cfg.get("final_title", "fim.continua"))
	_final_label.text = tr(title_key)
	var day_key: String = str(cfg.get("final_day_boss", "fim.dia")) if boss_win else str(cfg.get("final_day", "hist.dia"))
	_day_label.text = tr(day_key).format({"n": UiFonts.integer(day)})
	_shown_day = day
	_button.text = tr(str(cfg.get("final_button", "fim.jogar_de_novo")))
	_place_text(VIEW.y * 0.5 - 20.0)
	_veil.visible = true
	_veil.color.a = 0.0
	for item: CanvasItem in [_final_label, _day_label, _button]:
		item.visible = true
		item.modulate.a = 0.0
	_button.disabled = true
	var with_feedback: bool = FeedbackLink.available()
	_feedback_button.text = tr("fim.sugestao")
	_feedback_button.visible = with_feedback
	_feedback_button.modulate.a = 0.0
	_feedback_button.disabled = true
	final_shown.emit()
	var tween: Tween = _tween()
	tween.tween_property(_veil, "color:a", _final_veil_alpha(), 0.8)
	tween.parallel().tween_property(_final_label, "modulate:a", 1.0, 1.2)
	tween.tween_callback(_roll_day_in.bind(&"final", day))
	tween.tween_property(_day_label, "modulate:a", 1.0, 0.5)
	tween.tween_property(_button, "modulate:a", 1.0, 0.4)
	if with_feedback:
		tween.parallel().tween_property(_feedback_button, "modulate:a", 1.0, 0.4)
	tween.tween_callback(_enable_button)


## Some com a tela de morte ou a final (a sala nova já está montada atrás).
func hide_screens(seconds: float) -> void:
	if mode == Mode.NONE or mode == Mode.OPENING:
		return
	_stop_tweens()
	mode = Mode.NONE
	_button.disabled = true
	_feedback_button.disabled = true
	_select_feedback(false)
	var tween: Tween = _tween()
	for item: CanvasItem in [_veil, _day_label, _line_label, _final_label, _button, _feedback_button]:
		if item.visible:
			tween.parallel().tween_property(item, "modulate:a", 0.0, seconds)
	tween.tween_callback(_hide_all)


## Verdadeiro enquanto o botão da tela final aceita o clique (para o robô).
func can_play_again() -> bool:
	return mode == Mode.FINAL and _button.visible and not _button.disabled


## O mesmo que clicar em "Jogar de novo" (o robô usa se o clique não pegar).
func press_play_again() -> void:
	if can_play_again():
		_on_button_pressed()


## Verdadeiro enquanto o botão "Mandar sugestão" aceita o clique (tela de morte ou final, com link válido).
func can_send_feedback() -> bool:
	return (mode == Mode.DEATH or mode == Mode.FINAL) and _feedback_button.visible and not _feedback_button.disabled


## O mesmo que clicar em "Mandar sugestão" (o robô usa).
func press_feedback() -> void:
	if can_send_feedback():
		_on_feedback_pressed()


## O botão "Mandar sugestão" (para os testes e as fotos).
func feedback_button() -> Button:
	return _feedback_button


## O "Mandar sugestão" está escolhido pelo teclado ou controle (padrão: falso; o foco padrão fica no "Jogar de novo").
func is_feedback_selected() -> bool:
	return _feedback_selected


## O meio do botão "Mandar sugestão", em px da tela de 1920 × 1080.
func feedback_point() -> Vector2:
	return _feedback_button.get_global_rect().get_center()


## O meio do botão "Jogar de novo", em px da tela de 1920 × 1080 (o robô clica ali).
func play_again_point() -> Vector2:
	return _button.get_global_rect().get_center()


func _tick_day(new_day: int) -> void:
	var old_day: int = _shown_day
	_shown_day = new_day
	_day_label.text = _day_text(new_day)
	_roll_day_to(old_day, new_day)
	_day_label.pivot_offset = _day_label.size * 0.5
	_day_label.scale = Vector2(1.08, 1.08)
	var tween: Tween = _tween()
	tween.tween_property(_day_label, "scale", Vector2.ONE, 0.25)
	day_changed.emit(new_day)


# A opacidade do véu da tela final: fim.final.veu_alfa (0,85, pedido do Diretor de Arte: o texto não disputa com as letras do HUD
# que aparece por baixo); com a chave da tela desligada, a de antes (FINAL_VEIL).
func _final_veil_alpha() -> float:
	var cfg: Dictionary = _roll_config(&"final")
	if cfg.is_empty():
		return FINAL_VEIL
	return clampf(GameData.num(cfg, "veu_alfa", FINAL_VEIL), 0.0, 1.0)


# O bloco de dados da entrada animada de uma tela ("morte" ou "final"); {} se a chave geral ou a da tela está desligada.
func _roll_config(block: StringName) -> Dictionary:
	var fim: Dictionary = UiMenuData.section("fim")
	if not UiMenuData.is_on(fim):
		return {}
	var cfg: Dictionary = UiMenuData.sub(fim, String(block))
	if not UiMenuData.is_on(cfg):
		return {}
	return cfg


# O dia entra rolando (o texto do Label já é o final: o rolar só cuida do desenho).
func _roll_day_in(block: StringName, day: int) -> void:
	var cfg: Dictionary = _roll_config(block)
	if cfg.is_empty() or mode == Mode.NONE or mode == Mode.OPENING:
		return
	_day_label.roll_in(UiFonts.integer(day), GameData.num(cfg, "entra_s", 0.3), GameData.num(cfg, "escalonar_s", 0.07),
			int(GameData.num(cfg, "giro", 4.0)))


# A troca do dia que sobe: só rolam os dígitos que mudam.
func _roll_day_to(old_day: int, new_day: int) -> void:
	var cfg: Dictionary = _roll_config(&"morte")
	if cfg.is_empty() or mode != Mode.DEATH:
		return
	_day_label.roll_to(UiFonts.integer(old_day), UiFonts.integer(new_day), GameData.num(cfg, "troca_s", 0.22),
			GameData.num(cfg, "troca_escalonar_s", 0.05))


func _enable_button() -> void:
	_button.disabled = false
	_enable_feedback()


func _enable_feedback() -> void:
	if _feedback_button.visible:
		_feedback_button.disabled = false


# Clique, ou Enter/E/A com o botão escolhido: abre o link em outra aba, de dentro do gesto do jogador. O jogo e a tela continuam.
func _on_feedback_pressed() -> void:
	if _feedback_button.disabled or not _feedback_button.visible:
		return
	var now: int = Time.get_ticks_msec()
	if now - _feedback_last_ms < FEEDBACK_COOLDOWN_MS:
		return
	_feedback_last_ms = now
	_release_presses()
	if FeedbackLink.open():
		feedback_pressed.emit()


func _select_feedback(value: bool) -> void:
	_feedback_selected = value
	_style_feedback()


# Normal: borda de latão. Escolhido pelo teclado ou controle: borda e texto de ouro.
func _style_feedback() -> void:
	if _feedback_button == null:
		return
	var gold: bool = _feedback_selected
	_feedback_button.add_theme_color_override(&"font_color", Palette.GOLD if gold else Palette.IVORY)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Palette.alpha(Palette.NIGHT_DEEP, 0.92 if state != &"hover" else 1.0)
		box.border_color = Palette.GOLD if state == &"hover" or gold else Palette.BRASS
		box.set_border_width_all(3 if gold else 2)
		box.set_corner_radius_all(4)
		_feedback_button.add_theme_stylebox_override(state, box)


func _end_opening() -> void:
	if mode == Mode.OPENING:
		mode = Mode.NONE
		_hide_all()


func _on_button_pressed() -> void:
	if _button.disabled:
		return
	_button.disabled = true
	play_again_pressed.emit()


func _day_text(day: int) -> String:
	return tr(str(GameData.jam().get("day_line", "hist.dia"))).format({"n": UiFonts.integer(day)})


# Põe o dia no alto do bloco de texto e a fala (ou o botão) embaixo dele.
func _place_text(top: float) -> void:
	_final_label.position = Vector2(0.0, top - 150.0)
	_day_label.position = Vector2(0.0, top)
	_line_label.position = Vector2(160.0, top + 104.0)
	_button.position = Vector2((VIEW.x - _button.size.x) * 0.5, top + 130.0)
	# Abaixo do "Jogar de novo" na final; abaixo da fala na morte.
	_feedback_button.position = Vector2((VIEW.x - _feedback_button.size.x) * 0.5, top + (234.0 if mode == Mode.FINAL else 250.0))


func _hide_all() -> void:
	for item: CanvasItem in [_veil, _opening_band, _day_label, _line_label, _final_label, _button, _feedback_button]:
		item.visible = false
		item.modulate.a = 1.0
	_feedback_button.disabled = true
	_select_feedback(false)
	_day_label.scale = Vector2.ONE
	_day_label.stop_roll()


func _tween() -> Tween:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tweens.append(tween)
	return tween


func _stop_tweens() -> void:
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()


func _build() -> void:
	_veil = ColorRect.new()
	_veil.name = "Veil"
	_veil.size = VIEW
	_veil.color = Palette.INK
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_opening_band = TextureRect.new()
	_opening_band.name = "OpeningBand"
	_opening_band.texture = _band_texture()
	_opening_band.size = Vector2(VIEW.x, 420.0)
	_opening_band.stretch_mode = TextureRect.STRETCH_SCALE
	_opening_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_opening_band)
	_final_label = _label("Final", UiFonts.title(), FONT_FINAL, Palette.GOLD, Vector2(VIEW.x, 140.0))
	_day_label = _label("Day", UiFonts.title(), FONT_DAY, Palette.IVORY, Vector2(VIEW.x, 100.0), RollLabel.new()) as RollLabel
	_line_label = _label("Line", UiFonts.text(), FONT_LINE, Palette.IVORY.lerp(Palette.SLATE, 0.15),
			Vector2(VIEW.x - 320.0, 120.0))
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button = Button.new()
	_button.name = "PlayAgain"
	_button.size = Vector2(420.0, 76.0)
	# Sem foco: o Espaço (esquiva) apertado sem querer não recomeça. Enter, E e o
	# clique recomeçam.
	_button.focus_mode = Control.FOCUS_NONE
	_button.add_theme_font_override(&"font", UiFonts.title())
	_button.add_theme_font_size_override(&"font_size", FONT_BUTTON)
	_button.add_theme_color_override(&"font_color", Palette.IVORY)
	_button.add_theme_color_override(&"font_hover_color", Palette.GOLD)
	_button.add_theme_color_override(&"font_focus_color", Palette.GOLD)
	_button.add_theme_color_override(&"font_disabled_color", Palette.IVORY.lerp(Palette.INK, 0.4))
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Palette.alpha(Palette.NIGHT_DEEP, 0.92 if state != &"hover" else 1.0)
		box.border_color = Palette.GOLD if state == &"hover" or state == &"focus" else Palette.BRASS
		box.set_border_width_all(3 if state == &"focus" else 2)
		box.set_corner_radius_all(4)
		_button.add_theme_stylebox_override(state, box)
	_button.pressed.connect(_on_button_pressed)
	add_child(_button)
	_feedback_button = Button.new()
	_feedback_button.name = "SendFeedback"
	_feedback_button.size = FEEDBACK_SIZE
	_feedback_button.text = tr("fim.sugestao")
	# Sem foco do Godot, como o "Jogar de novo": o Espaço (esquiva) não aperta sem querer; o teclado escolhe com as setas.
	_feedback_button.focus_mode = Control.FOCUS_NONE
	_feedback_button.add_theme_font_override(&"font", UiFonts.title())
	_feedback_button.add_theme_font_size_override(&"font_size", FONT_FEEDBACK)
	_feedback_button.add_theme_color_override(&"font_hover_color", Palette.GOLD)
	_feedback_button.add_theme_color_override(&"font_pressed_color", Palette.GOLD)
	_feedback_button.add_theme_color_override(&"font_disabled_color", Palette.IVORY.lerp(Palette.INK, 0.4))
	_style_feedback()
	_feedback_button.pressed.connect(_on_feedback_pressed)
	add_child(_feedback_button)


func _label(label_name: String, font: Font, size_px: int, color: Color, box: Vector2, made: Label = null) -> Label:
	var label: Label = made if made != null else Label.new()
	label.name = label_name
	label.size = box
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size_px)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", OUTLINE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


# Faixa escura no alto da tela que some para baixo, atrás do texto da abertura.
func _band_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Palette.alpha(Palette.INK, 0.85))
	gradient.set_color(1, Palette.alpha(Palette.INK, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 4
	texture.height = 128
	return texture
