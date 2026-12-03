extends GutTest
## O menu animado do título (src/ui/title_screen.gd, title_menu_item.gd, title_backdrop.gd) e a íris (iris_wipe.gd).
## [2] Programador Líder, 02/12/2026; números em assets/data/ui_menu.json. Regras conferidas:
##   (a) o menu animado vem ligado (chave única "titulo.enabled"); desligado, o título de antes volta inteiro;
##   (b) setas/W/S mexem o foco e avisam UMA vez por mudança (o som ui_menu_move); passar o mouse no botão que já está em foco é mudo;
##   (c) Enter/Espaço/A ativam o botão em foco AO SOLTAR; no botão de som ligam e desligam o som e NÃO começam a partida;
##   (d) qualquer outra tecla (ou clique fora dos botões) começa ao soltar, como o título de antes;
##   (e) com hold_after_start (a Main pôs a tela de carregamento) o título fica até dismiss();
##   (f) o fundo tem as engrenagens e os ponteiros dos dados, e "só o céu" não tem nenhum dos dois;
##   (g) a íris: aberta, no meio (anel na escala do raio) e fechada (retângulo cheio), e anda sozinha em segundos.
## Sem janela.

var _saved_persist: bool = true
var _saved_muted: bool = false
var _saved_parsed: Variant = null
var _had_jam: bool = false
var _saved_jam: Variant = null


func before_each() -> void:
	_saved_persist = JamSave.persist
	_saved_muted = JamSave.muted()
	JamSave.persist = false
	_saved_parsed = null
	# Estes testes são do menu de antes (Jogar e Som): o botão de sugestões, que depende do link de jam.json, tem o teste dele
	# (test_botao_sugestoes.gd). Aqui o link entra vazio, para o resultado não depender do dado.
	_had_jam = GameData._parsed.has(GameData.JAM_PATH)
	_saved_jam = GameData._parsed.get(GameData.JAM_PATH)
	var jam: Dictionary = GameData.load_json(GameData.JAM_PATH)
	jam["feedback_url"] = ""
	GameData._parsed[GameData.JAM_PATH] = jam


func after_each() -> void:
	JamSave.set_muted(_saved_muted)
	AudioServer.set_bus_mute(0, _saved_muted)
	JamSave.persist = _saved_persist
	if _had_jam:
		GameData._parsed[GameData.JAM_PATH] = _saved_jam
	else:
		GameData._parsed.erase(GameData.JAM_PATH)
	if _saved_parsed != null:
		GameData._parsed[UiMenuData.DATA_PATH] = _saved_parsed
		_saved_parsed = null


func _title() -> TitleScreen:
	var title: TitleScreen = TitleScreen.new()
	add_child_autofree(title)
	return title


func _key(title: TitleScreen, code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	title._unhandled_input(event)


func _tap(title: TitleScreen, code: Key) -> void:
	_key(title, code, true)
	_key(title, code, false)


# Troca o bloco "titulo" do arquivo (só neste teste; o after_each devolve o original).
func _with_title_switch(on: bool) -> void:
	_saved_parsed = GameData._read(UiMenuData.DATA_PATH)
	var copy: Dictionary = (_saved_parsed as Dictionary).duplicate(true)
	var block: Dictionary = copy["titulo"]
	block["enabled"] = on
	GameData._parsed[UiMenuData.DATA_PATH] = copy


func test_the_animated_menu_is_on_with_two_buttons_the_play_one_in_focus() -> void:
	var title: TitleScreen = _title()
	assert_true(title.is_animated(), "Regra: o menu animado vem ligado.")
	assert_eq(title.menu_items().size(), 2, "Jogar e Som.")
	assert_eq(title.focus_index(), 0, "O foco nasce no botão de começar.")
	assert_true(title.menu_items()[0].is_focused())
	assert_false(title.menu_items()[1].is_focused())
	assert_eq(title.name_letters().size(), tr("titulo.nome").length(), "Uma letra por letra do nome.")
	assert_gt(title.intro_seconds(), 1.0, "A entrada leva um tempo (letras, botões, controles).")
	assert_lt(title.intro_seconds(), 4.0, "mas não passa de 4 s: a pessoa não espera por ela (o clique vale desde o 1º quadro).")


func test_down_and_up_move_the_focus_and_say_so_once_per_move() -> void:
	var title: TitleScreen = _title()
	watch_signals(title)
	_tap(title, KEY_DOWN)
	assert_eq(title.focus_index(), 1, "Para baixo: o botão de som.")
	assert_signal_emit_count(title, "focus_moved", 1)
	_tap(title, KEY_S)
	assert_eq(title.focus_index(), 0, "Com dois botões, o foco dá a volta (S).")
	_tap(title, KEY_W)
	assert_eq(title.focus_index(), 1, "W sobe (com a volta).")
	_tap(title, KEY_UP)
	assert_eq(title.focus_index(), 0)
	assert_signal_emit_count(title, "focus_moved", 4)
	assert_false(title.has_begun(), "Setas e W/S só mexem o foco: não começam a partida.")


func test_hovering_the_focused_button_is_silent_and_hovering_the_other_moves_the_focus() -> void:
	var title: TitleScreen = _title()
	watch_signals(title)
	title.menu_items()[0].hovered.emit()
	assert_signal_emit_count(title, "focus_moved", 0)
	title.menu_items()[1].hovered.emit()
	assert_eq(title.focus_index(), 1)
	assert_signal_emit_count(title, "focus_moved", 1)
	title.menu_items()[1].hovered.emit()
	assert_signal_emit_count(title, "focus_moved", 1, "Passar de novo no mesmo botão não repete o som.")


func test_enter_on_the_play_button_starts_on_release_not_on_press() -> void:
	var title: TitleScreen = _title()
	watch_signals(title)
	_key(title, KEY_ENTER, true)
	assert_false(title.has_begun(), "No aperto ainda não começa.")
	_key(title, KEY_ENTER, false)
	assert_true(title.has_begun(), "Ao soltar, começa.")
	assert_signal_emit_count(title, "started", 1)


func test_space_and_pad_a_also_activate_the_focused_button() -> void:
	var space: TitleScreen = _title()
	_tap(space, KEY_SPACE)
	assert_true(space.has_begun(), "Espaço começa ao soltar.")
	var pad: TitleScreen = _title()
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_A
		event.pressed = pressed
		pad._unhandled_input(event)
	assert_true(pad.has_begun(), "O botão A do controle também.")


func test_enter_on_the_sound_button_toggles_the_sound_and_does_not_start() -> void:
	var title: TitleScreen = _title()
	watch_signals(title)
	var before: bool = JamSave.muted()
	_tap(title, KEY_DOWN)
	_tap(title, KEY_ENTER)
	assert_false(title.has_begun(), "Regra: o botão de som não começa a partida.")
	assert_signal_emit_count(title, "started", 0)
	assert_signal_emit_count(title, "mute_toggled", 1)
	assert_eq(JamSave.muted(), not before, "Liga/desliga o som (e fica salvo).")
	assert_eq(AudioServer.is_bus_mute(0), not before, "O barramento Master acompanha.")
	assert_eq(title.menu_items()[1].dot_state, 0 if not before else 1, "A bolinha do botão mostra o estado.")


func test_any_other_key_still_starts_on_release_and_escape_is_ignored() -> void:
	var title: TitleScreen = _title()
	_tap(title, KEY_ESCAPE)
	assert_false(title.has_begun(), "Esc não começa.")
	_key(title, KEY_F, true)
	assert_false(title.has_begun())
	_key(title, KEY_F, false)
	assert_true(title.has_begun(), "Como no título de antes: outra tecla começa ao soltar.")


func test_a_second_begin_does_nothing() -> void:
	var title: TitleScreen = _title()
	watch_signals(title)
	title.begin()
	title.begin()
	assert_signal_emit_count(title, "started", 1)
	for item: TitleMenuItem in title.menu_items():
		item.activate()
	assert_signal_emit_count(title, "started", 1, "Depois do clique os botões não respondem mais.")


func test_hold_after_start_keeps_the_title_until_dismiss() -> void:
	var title: TitleScreen = _title()
	title.hold_after_start = true
	title.begin()
	assert_true(title.has_begun())
	assert_true(title.visible, "Regra: com a tela de carregamento por cima, o título fica como está (nada de esmaecer antes).")
	title.dismiss()
	assert_false(title.visible, "dismiss() esconde o título.")
	assert_eq(title.process_mode, Node.PROCESS_MODE_DISABLED, "e para as animações dele.")


func test_the_backdrop_has_the_gears_and_hands_from_the_data() -> void:
	var title: TitleScreen = _title()
	var cfg: Dictionary = UiMenuData.section("titulo")
	var gears_cfg: Dictionary = UiMenuData.sub(cfg, "engrenagens")
	var expected: int = UiMenuData.entries(gears_cfg, "lista").size() if UiMenuData.is_on(gears_cfg) else 0
	assert_gt(expected, 0, "Os dados trazem engrenagens.")
	assert_eq(title.backdrop().gear_count(), expected, "Uma engrenagem para cada item da lista dos dados.")
	assert_eq(title.backdrop().has_hands(), UiMenuData.is_on(UiMenuData.sub(cfg, "ponteiros")), "Os ponteiros seguem a chave deles.")


func test_the_hands_tick_in_steps_of_the_configured_degrees() -> void:
	var cfg: Dictionary = UiMenuData.section("titulo")
	var backdrop: TitleBackdrop = TitleBackdrop.new()
	add_child_autofree(backdrop)
	backdrop.build(cfg)
	assert_true(backdrop.has_hands())
	var hands_cfg: Dictionary = UiMenuData.sub(cfg, "ponteiros")
	var degrees: float = GameData.num(hands_cfg, "tique_grau", 6.0)
	var every: float = GameData.num(hands_cfg, "tique_s", 1.0)
	var settle: float = GameData.num(hands_cfg, "tique_anim_s", 0.14)
	backdrop._time = every * 3.0 + settle * 2.0
	backdrop._apply(0.0)
	assert_almost_eq(backdrop.minute_angle_degrees(), degrees * 4.0, 0.001, "Assentado o tique, o ponteiro marca 4 passos (o 4º tique).")


func test_with_the_tower_art_the_hands_sit_on_the_dial_of_the_art_and_the_ghost_dial_goes_away() -> void:
	# Arte de teste que existe (1920 x 1080): o mostrador dela fica a 3/4 da largura, no meio da altura.
	var cfg: Dictionary = UiMenuData.section("titulo")
	var camadas: Array = []
	for layer: Dictionary in UiMenuData.entries(cfg, "camadas"):
		if str(layer.get("id", "")) == "torre":
			layer["arte"] = "res://assets/art/environment/env_fundo_torre_longe_1920x1080.png"
		camadas.append(layer)
	cfg["camadas"] = camadas
	var hands_cfg: Dictionary = UiMenuData.sub(cfg, "ponteiros")
	hands_cfg["mostrador_na_arte"] = {"arte_px": [1920, 1080], "centro": [1440, 540], "raio_px": 100, "alfa": 0.9}
	cfg["ponteiros"] = hands_cfg
	var backdrop: TitleBackdrop = TitleBackdrop.new()
	add_child_autofree(backdrop)
	backdrop.build(cfg)
	var hands: Node2D = backdrop.get_node("Torre/Ponteiros") as Node2D
	assert_not_null(hands)
	assert_almost_eq(hands.position.x, 960.0 + (1440.0 - 960.0) * 1.1, 0.5, "Centro do mostrador da arte, na escala de 110% da camada.")
	assert_almost_eq(hands.position.y, 540.0, 0.5)
	assert_null(hands.get_node_or_null("MostradorFantasma"), "Com a arte, o mostrador de código não aparece (nada de segundo relógio).")
	assert_almost_eq(hands.modulate.a, 0.9, 0.001)


func test_sky_only_has_neither_gears_nor_hands() -> void:
	var backdrop: TitleBackdrop = TitleBackdrop.new()
	add_child_autofree(backdrop)
	backdrop.build(UiMenuData.section("titulo"), true, 0.5)
	assert_eq(backdrop.gear_count(), 0, "A tela de carregamento usa só o céu (as engrenagens dela são outras).")
	assert_false(backdrop.has_hands())


func test_switched_off_the_old_title_comes_back_whole() -> void:
	_with_title_switch(false)
	var title: TitleScreen = _title()
	watch_signals(title)
	assert_false(title.is_animated(), "Regra: 'titulo.enabled': false volta ao título de antes.")
	assert_eq(title.menu_items().size(), 0)
	assert_null(title.backdrop())
	_tap(title, KEY_F)
	assert_true(title.has_begun(), "O título de antes começa ao soltar qualquer tecla.")
	assert_signal_emit_count(title, "started", 1)


# --- a íris ---

func test_the_iris_is_open_by_default_and_the_states_follow_the_radius() -> void:
	var iris: IrisWipe = IrisWipe.new()
	add_child_autofree(iris)
	assert_true(iris.is_open(), "Nasce aberta (não cobre nada).")
	assert_false(iris.get_node("Anel").visible)
	assert_false(iris.get_node("Cobre").visible)
	iris.set_radius(300.0)
	assert_false(iris.is_open())
	assert_false(iris.is_closed())
	assert_true(iris.get_node("Anel").visible, "No meio, o anel cobre o fora do furo...")
	assert_eq((iris.get_node("Anel") as MeshInstance2D).scale, Vector2(300.0, 300.0), "...na escala do raio (uma só chamada de desenho, sem shader).")
	assert_false(iris.get_node("Cobre").visible)
	iris.set_radius(0.0)
	assert_true(iris.is_closed())
	assert_true(iris.get_node("Cobre").visible, "Fechada, um retângulo cheio cobre a tela toda.")
	assert_false(iris.get_node("Anel").visible)


func test_the_iris_closes_and_opens_by_itself_in_the_asked_time() -> void:
	var iris: IrisWipe = IrisWipe.new()
	add_child_autofree(iris)
	iris.close(0.1)
	assert_false(iris.is_closed(), "No 1º instante ainda há furo.")
	await wait_seconds(0.3)
	assert_true(iris.is_closed(), "Passado o tempo, a tela está toda coberta.")
	iris.open(0.1)
	await wait_seconds(0.3)
	assert_true(iris.is_open(), "Abrir devolve a tela inteira.")
