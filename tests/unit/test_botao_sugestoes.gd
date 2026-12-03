extends GutTest
## O botão de sugestões ([2] Programador de UI e HUD, 03/12/2026, pedido do usuário; src/ui/feedback_link.gd). Regras conferidas:
##   (a) jam.json tem feedback_url e feedback_enabled; com a URL vazia (ou inválida, ou a chave desligada) o botão NÃO existe em lugar nenhum:
##       nem no menu do título nem nas telas de morte e final (o pacote não sai com botão morto);
##   (b) só vale URL que começa com https://;
##   (c) com URL válida: item "Sugestões" no menu do título (o foco inicial continua em "Jogar") e botão "Mandar sugestão" nas telas de
##       morte e final, abaixo do "Jogar de novo" e longe do canto de baixo à direita (selo do VibeJam), sem roubar o foco padrão;
##   (d) o clique (mouse), a tecla (Enter/Espaço) e o controle (A) chamam o abridor com a URL, uma vez; o clique não começa a partida nem
##       recomeça a tentativa; dois cliques seguidos abrem uma aba só;
##   (e) os textos vêm de locales/ (pt e en).
## O abridor é falso (FeedbackLink.opener): este teste NÃO abre navegador de verdade. Sem janela.

const URL_OK: String = "https://example.com/forms/abc"

var _saved_parsed: Variant = null
var _had_parsed: bool = false
var _saved_persist: bool = true
var _saved_muted: bool = false
var _opened: Array[String] = []
var _feedback_signals: int = 0
var _saved_locale: String = ""


func before_each() -> void:
	_had_parsed = GameData._parsed.has(GameData.JAM_PATH)
	_saved_parsed = GameData._parsed.get(GameData.JAM_PATH)
	_saved_persist = JamSave.persist
	_saved_muted = JamSave.muted()
	JamSave.persist = false
	_saved_locale = TranslationServer.get_locale()
	_opened.clear()
	_feedback_signals = 0
	FeedbackLink.opener = func(target: String) -> void: _opened.append(target)


func after_each() -> void:
	FeedbackLink.opener = Callable()
	if _had_parsed:
		GameData._parsed[GameData.JAM_PATH] = _saved_parsed
	else:
		GameData._parsed.erase(GameData.JAM_PATH)
	JamSave.set_muted(_saved_muted)
	AudioServer.set_bus_mute(0, _saved_muted)
	JamSave.persist = _saved_persist
	TranslationServer.set_locale(_saved_locale)


func _set_feedback(url: String, enabled: bool = true) -> void:
	var jam: Dictionary = GameData.load_json(GameData.JAM_PATH)
	jam["feedback_url"] = url
	jam["feedback_enabled"] = enabled
	GameData._parsed[GameData.JAM_PATH] = jam


func _title() -> TitleScreen:
	var title: TitleScreen = TitleScreen.new()
	add_child_autofree(title)
	title.feedback_pressed.connect(func() -> void: _feedback_signals += 1)
	return title


func _screens() -> RunScreens:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	screens.feedback_pressed.connect(func() -> void: _feedback_signals += 1)
	return screens


func _key(title: TitleScreen, code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	title._unhandled_input(event)


func _tap(title: TitleScreen, code: Key) -> void:
	_key(title, code, true)
	_key(title, code, false)


func _action(screens: RunScreens, action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	screens._unhandled_input(event)


func _click(item: TitleMenuItem) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = item.size * 0.5
		item._gui_input(event)


# A tela final já com os botões liberados (o fade de entrada leva uns 3 s; aqui pula direto).
func _ready_final(screens: RunScreens) -> void:
	screens.show_final(4382, true)
	screens._enable_button()


func _ready_death(screens: RunScreens) -> void:
	screens.show_death(4381, 4382, "hist.morte.01", 0.25, 0.0)
	screens._enable_feedback()


# ------------------------------------------------------------------------------------------ os dados e a regra do link

func test_the_game_data_has_the_two_keys_and_the_link_is_https_and_the_button_shows_on_the_three_screens() -> void:
	# O dado REAL do jogo (assets/data/jam.json), sem injetar nada.
	var raw: Dictionary = GameData.load_json(GameData.JAM_PATH)
	assert_true(raw.has("feedback_url"), "Regra: jam.json tem feedback_url.")
	assert_true(bool(raw.get("feedback_enabled", false)), "Regra: jam.json tem feedback_enabled ligado.")
	var url: String = str(raw["feedback_url"])
	assert_true(url.begins_with("https://"), "Regra: o link do jogo começa com https://.")
	assert_true(FeedbackLink.is_valid_url(url), "e é um link aceito.")
	assert_true(FeedbackLink.available(), "O botão está disponível com o dado real.")
	var title: TitleScreen = _title()
	assert_not_null(title.feedback_item(), "Título (dado real): o item Sugestões existe.")
	assert_eq(title.focus_index(), 0, "e o foco inicial é o Jogar.")
	var final_screen: RunScreens = _screens()
	_ready_final(final_screen)
	assert_true(final_screen.feedback_button().visible, "Final (dado real): o botão aparece.")
	var death: RunScreens = _screens()
	_ready_death(death)
	assert_true(death.feedback_button().visible, "Morte (dado real): o botão aparece.")
	final_screen.feedback_button().pressed.emit()
	assert_eq(_opened, [url] as Array[String], "O clique chama o abridor (falso) com o link do jogo; nenhum navegador abriu.")


func test_only_https_urls_are_accepted() -> void:
	for good: String in [URL_OK, "https://docs.google.com/forms/d/e/1FAIpQLSabc/viewform?usp=sf_link", "https://forms.gle/xyz"]:
		assert_true(FeedbackLink.is_valid_url(good), "Aceita: %s" % good)
	for bad: String in ["", "https://", "http://example.com", "HTTP://example.com", "javascript:alert(1)", "ftp://example.com",
			"example.com", "https://exa mple.com", "https://example.com\nsegunda linha", " https://example.com", "file:///c:/x",
			"https://" + "a".repeat(3000)]:
		assert_false(FeedbackLink.is_valid_url(bad), "Recusa: %s" % bad.left(40).replace("\n", "<nl>"))


func test_empty_invalid_or_disabled_means_no_button_anywhere() -> void:
	for case: Array in [["", true], ["http://example.com", true], ["javascript:alert(1)", true], [URL_OK, false]]:
		_set_feedback(case[0], case[1])
		assert_false(FeedbackLink.available(), "Sem link válido (ou desligado) o botão não existe: %s / %s" % [case[0], case[1]])
		assert_false(FeedbackLink.open(), "open() não faz nada.")
		var title: TitleScreen = _title()
		assert_null(title.feedback_item(), "Título: sem item de sugestões.")
		assert_eq(title.menu_items().size(), 2, "Título: só Jogar e Som.")
		var screens: RunScreens = _screens()
		_ready_final(screens)
		assert_false(screens.feedback_button().visible, "Final: sem botão.")
		assert_false(screens.can_send_feedback())
		_action(screens, &"ui_down")
		assert_false(screens.is_feedback_selected(), "Sem botão, a seta para baixo não escolhe nada.")
		screens.press_feedback()
		var death: RunScreens = _screens()
		_ready_death(death)
		assert_false(death.feedback_button().visible, "Morte: sem botão.")
		assert_false(death.can_send_feedback())
	assert_eq(_opened.size(), 0, "Nenhum link foi aberto.")


# ----------------------------------------------------------------------------------------------------- o menu do título

func test_with_a_link_the_title_has_the_third_item_and_the_focus_stays_on_play() -> void:
	_set_feedback(URL_OK)
	var title: TitleScreen = _title()
	assert_eq(title.menu_items().size(), 3, "Jogar, Som e Sugestões.")
	assert_not_null(title.feedback_item())
	assert_eq(title.focus_index(), 0, "O foco inicial continua em Jogar.")
	assert_true(title.menu_items()[0].is_focused())
	assert_false(title.feedback_item().is_focused())
	assert_eq(title.feedback_item().text, "Sugestões", "O texto vem de locales/ui.csv (pt).")
	var play: TitleMenuItem = title.menu_items()[0]
	var item: TitleMenuItem = title.feedback_item()
	assert_gt(item.position.y, title.menu_items()[1].position.y + title.menu_items()[1].size.y, "Abaixo do botão de som.")
	assert_lt(item.size.y, play.size.y, "Menor que o Jogar.")
	assert_lt(item.position.y + item.size.y, 1080.0 - 150.0, "Folga embaixo para os controles descidos e o canto do selo.")


func test_the_title_controls_make_room_for_the_new_item() -> void:
	_set_feedback("")
	var without: TitleScreen = _title()
	_set_feedback(URL_OK)
	var with_link: TitleScreen = _title()
	var plain: Label = without.get_node("Root/Controls1")
	var moved: Label = with_link.get_node("Root/Controls1")
	assert_gt(moved.position.y, plain.position.y, "Os controles descem quando o botão existe.")
	var last: Label = with_link.get_node("Root/Controls3")
	assert_lt(last.position.y + last.size.y, 1080.0, "e ainda cabem na tela.")
	# (a posição dos itens é a de antes da entrada: eles sobem 36 px; o lugar final do item é 700 + 72 + 16 = 788 e ele tem 64 de altura.)
	assert_gte(moved.position.y, 788.0 + 64.0, "Sem encostar no botão.")


func test_keyboard_reaches_the_item_and_enter_opens_the_link_without_starting() -> void:
	_set_feedback(URL_OK)
	var title: TitleScreen = _title()
	_tap(title, KEY_DOWN)
	_tap(title, KEY_DOWN)
	assert_eq(title.focus_index(), 2, "Duas setas para baixo chegam em Sugestões.")
	_key(title, KEY_ENTER, true)
	assert_eq(_opened.size(), 0, "No aperto ainda não abre (como os outros itens: ao soltar).")
	_key(title, KEY_ENTER, false)
	assert_eq(_opened, [URL_OK] as Array[String], "Ao soltar, o abridor recebe a URL, uma vez.")
	assert_eq(_feedback_signals, 1, "e o sinal do som do clique sai.")
	assert_false(title.has_begun(), "Não começa a partida.")
	_tap(title, KEY_SPACE)
	assert_eq(_opened.size(), 2, "Espaço também ativa.")
	var pad: TitleScreen = _title()
	_tap(pad, KEY_UP)
	assert_eq(pad.focus_index(), 2, "Para cima, a volta chega em Sugestões.")
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_A
		event.pressed = pressed
		pad._unhandled_input(event)
	assert_eq(_opened.size(), 3, "O botão A do controle também.")
	assert_false(pad.has_begun())


func test_mouse_click_opens_the_link_and_hover_moves_the_focus() -> void:
	_set_feedback(URL_OK)
	var title: TitleScreen = _title()
	title.feedback_item().hovered.emit()
	assert_eq(title.focus_index(), 2, "O mouse em cima leva o foco.")
	_click(title.feedback_item())
	assert_eq(_opened, [URL_OK] as Array[String], "O clique solto abre.")
	assert_false(title.has_begun(), "O clique no item não começa a partida.")


func test_the_other_items_still_work_with_the_new_one_there() -> void:
	_set_feedback(URL_OK)
	var title: TitleScreen = _title()
	_tap(title, KEY_DOWN)
	_tap(title, KEY_ENTER)
	assert_eq(title.focus_index(), 1)
	assert_eq(_opened.size(), 0, "O botão de som não abre link.")
	assert_eq(JamSave.muted(), not _saved_muted, "O som alterna como sempre.")
	var start: TitleScreen = _title()
	_tap(start, KEY_ENTER)
	assert_true(start.has_begun(), "Enter em Jogar começa.")
	assert_eq(_opened.size(), 0)


func test_after_begin_the_title_item_does_nothing() -> void:
	_set_feedback(URL_OK)
	var title: TitleScreen = _title()
	title.begin()
	title.feedback_item().activate()
	assert_eq(_opened.size(), 0, "Depois de começar o item está desligado.")


func test_losing_focus_clears_what_was_pressed() -> void:
	_set_feedback(URL_OK)
	var title: TitleScreen = _title()
	_key(title, KEY_A, true)
	assert_true(title._armed, "Uma tecla qualquer ficou 'apertada' esperando soltar.")
	title.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(title._armed, "Perder o foco (a aba do formulário abriu) larga o aperto: nada fica preso.")
	_key(title, KEY_A, false)
	assert_false(title.has_begun(), "e o soltar que vem depois não começa a partida sozinho.")


# ------------------------------------------------------------------------------------------- as telas de morte e final

func test_final_screen_shows_the_button_below_play_again_and_far_from_the_badge() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	_ready_final(screens)
	var play: Button = screens.get_node("PlayAgain")
	var feedback: Button = screens.feedback_button()
	assert_true(feedback.visible, "Final: o botão aparece.")
	assert_eq(feedback.text, "Mandar sugestão", "O texto vem de locales/ui.csv (pt).")
	assert_gte(feedback.position.y, play.position.y + play.size.y, "Abaixo do Jogar de novo.")
	assert_lt(feedback.size.x, play.size.x, "Menor que o Jogar de novo.")
	assert_lt(feedback.size.y, play.size.y)
	var rect: Rect2 = Rect2(feedback.position, feedback.size)
	assert_false(rect.intersects(Rect2(1500.0, 880.0, 420.0, 200.0)), "Longe do canto de baixo à direita (selo do VibeJam).")
	assert_eq(feedback.focus_mode, Control.FOCUS_NONE, "Sem foco do Godot (o Espaço da esquiva não aperta).")
	assert_false(screens.is_feedback_selected(), "O foco padrão não muda: nada escolhido, Enter recomeça.")


func test_death_screen_shows_the_button_after_the_line_and_it_clicks_once_ready() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	screens.show_death(4381, 4382, "hist.morte.01", 0.25, 0.0)
	var feedback: Button = screens.feedback_button()
	assert_true(feedback.visible, "Morte: o botão está na tela.")
	assert_false(screens.can_send_feedback(), "mas só aceita o clique depois de aparecer (junto com a fala).")
	screens.press_feedback()
	assert_eq(_opened.size(), 0, "Antes disso o clique não faz nada.")
	screens._enable_feedback()
	assert_true(screens.can_send_feedback())
	feedback.pressed.emit()
	assert_eq(_opened, [URL_OK] as Array[String], "Depois, abre.")
	var line: Label = screens.get_node("Line")
	assert_gt(feedback.position.y, line.position.y + 100.0, "Abaixo da fala.")
	assert_false(Rect2(feedback.position, feedback.size).intersects(Rect2(1500.0, 880.0, 420.0, 200.0)), "Longe do selo.")


func test_enter_on_the_final_screen_still_plays_again_and_does_not_open_the_link() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	var again: Array[int] = [0]
	screens.play_again_pressed.connect(func() -> void: again[0] += 1)
	_ready_final(screens)
	_action(screens, &"ui_accept")
	assert_eq(again[0], 1, "Regra: o foco padrão é o Jogar de novo: Enter recomeça.")
	assert_eq(_opened.size(), 0, "e não abre o link.")


func test_down_selects_the_button_and_enter_opens_the_link_then_up_goes_back() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	var again: Array[int] = [0]
	screens.play_again_pressed.connect(func() -> void: again[0] += 1)
	_ready_final(screens)
	_action(screens, &"ui_down")
	assert_true(screens.is_feedback_selected(), "Seta para baixo (teclado, direcional ou analógico) escolhe o botão.")
	_action(screens, &"ui_accept")
	assert_eq(_opened, [URL_OK] as Array[String], "Enter abre o link.")
	assert_eq(again[0], 0, "e não recomeça.")
	assert_eq(_feedback_signals, 1)
	_action(screens, &"ui_up")
	assert_false(screens.is_feedback_selected(), "Para cima volta ao Jogar de novo.")
	_action(screens, &"ui_accept")
	assert_eq(again[0], 1, "e Enter recomeça de novo.")


func test_the_interact_key_and_pad_also_open_when_selected_and_space_does_not() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	_ready_final(screens)
	_action(screens, &"move_down")
	assert_true(screens.is_feedback_selected(), "S também escolhe.")
	_action(screens, &"dodge")
	assert_eq(_opened.size(), 0, "O Espaço (esquiva) não abre.")
	screens._feedback_last_ms = -100000
	_action(screens, &"interact")
	assert_eq(_opened.size(), 1, "E (ou o botão de interagir do controle) abre.")


func test_on_the_death_screen_enter_does_nothing_unless_the_button_is_selected() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	_ready_death(screens)
	_action(screens, &"ui_accept")
	assert_eq(_opened.size(), 0, "Na morte, Enter sem escolher nada continua não fazendo nada.")
	_action(screens, &"ui_down")
	_action(screens, &"ui_accept")
	assert_eq(_opened.size(), 1, "Escolhido, abre.")


func test_two_quick_clicks_open_one_tab() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	_ready_final(screens)
	screens.feedback_button().pressed.emit()
	screens.feedback_button().pressed.emit()
	assert_eq(_opened.size(), 1, "Dois cliques seguidos abrem uma aba só.")


func test_the_click_does_not_play_again_and_the_screen_stays() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	var again: Array[int] = [0]
	screens.play_again_pressed.connect(func() -> void: again[0] += 1)
	_ready_final(screens)
	screens.feedback_button().pressed.emit()
	assert_eq(again[0], 0, "O clique no botão de sugestão não recomeça a tentativa.")
	assert_true(screens.can_play_again(), "e o Jogar de novo continua valendo (o jogo continua onde estava).")
	assert_eq(screens.mode, RunScreens.Mode.FINAL)


func test_hiding_the_screens_hides_the_button_and_clears_the_selection() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	_ready_final(screens)
	_action(screens, &"ui_down")
	screens.hide_screens(0.01)
	assert_false(screens.is_feedback_selected(), "Ao sumir, nada fica escolhido.")
	assert_false(screens.can_send_feedback(), "e o botão não aceita mais clique.")
	await wait_seconds(0.4)
	assert_false(screens.feedback_button().visible, "Depois do fade, o botão some.")


func test_opening_and_new_attempt_screens_have_no_button() -> void:
	_set_feedback(URL_OK)
	var screens: RunScreens = _screens()
	screens.show_opening(4381, "hist.abertura", 3.0)
	assert_false(screens.feedback_button().visible, "A abertura não tem o botão.")


# --------------------------------------------------------------------------------------------------------- os textos

func test_texts_come_from_the_locales_in_pt_and_en() -> void:
	TranslationServer.set_locale("pt")
	assert_eq(tr("titulo.sugestoes"), "Sugestões")
	assert_eq(tr("fim.sugestao"), "Mandar sugestão")
	TranslationServer.set_locale("en")
	assert_eq(tr("titulo.sugestoes"), "Feedback")
	assert_eq(tr("fim.sugestao"), "Send feedback")
	var source: String = FileAccess.get_file_as_string("res://src/ui/run_screens.gd") + FileAccess.get_file_as_string("res://src/ui/title_screen.gd")
	for literal: String in ["= \"Mandar sugest", "= \"Send feedback", "= \"Sugest", "= \"Feedback\""]:
		assert_false(source.contains(literal), "Regra: nenhum texto do botão no código (%s)." % literal)
