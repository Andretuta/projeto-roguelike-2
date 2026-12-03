extends GutTest
## O número do dia que ENTRA rolando nas telas de morte e vitória (src/ui/run_screens.gd + src/ui/roll_label.gd; números em
## assets/data/ui_menu.json, bloco "fim"). [2] Programador Líder, 02/12/2026. Regras conferidas:
##   (a) o texto das telas é o mesmo de antes em todos os instantes (a animação só cuida do desenho) e a linha do tempo não muda
##       (o dia gira aos 0,9 s, o sinal day_changed sai na mesma hora);
##   (b) na morte o dia de antes entra aos 0,3 s e a troca para o novo rola só os dígitos que mudam;
##   (c) na final o dia entra depois do "Continua.";
##   (d) as chaves fim.enabled, fim.morte.enabled e fim.final.enabled desligam a animação (o número só aparece, como antes);
##   (e) esconder a tela ou abrir outra para o rolar e devolve o desenho do Label; a abertura do jogo nunca rola;
##   (f) a abertura do jogo pode esperar um atraso invisível (depois da tela de carregamento);
##   (g) o véu da tela final fecha em fim.final.veu_alfa (0,85) para o texto não disputar com o HUD; sem a chave da tela, 0,78 como antes.
## Tempos reais curtos; sem janela.

var _saved_parsed: Variant = null


func after_each() -> void:
	if _saved_parsed != null:
		GameData._parsed[UiMenuData.DATA_PATH] = _saved_parsed
		_saved_parsed = null


# Troca um pedaço do bloco "fim" só neste teste.
func _fim(patch_values: Dictionary, block: String = "") -> void:
	var all: Dictionary = GameData.load_json(UiMenuData.DATA_PATH)
	_saved_parsed = all
	var copy: Dictionary = all.duplicate(true)
	var fim: Dictionary = UiMenuData.section("fim").duplicate(true)
	if block == "":
		for key: Variant in patch_values:
			fim[key] = patch_values[key]
	else:
		var inner: Dictionary = UiMenuData.sub(fim, block).duplicate(true)
		for key: Variant in patch_values:
			inner[key] = patch_values[key]
		fim[block] = inner
	copy["fim"] = fim
	GameData._parsed[UiMenuData.DATA_PATH] = copy


func _screens() -> RunScreens:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	watch_signals(screens)
	return screens


func _day(screens: RunScreens) -> RollLabel:
	return screens.get("_day_label")


func test_the_data_turns_the_whole_feature_on_with_a_block_per_screen() -> void:
	var fim: Dictionary = UiMenuData.section("fim")
	assert_true(UiMenuData.is_on(fim), "O bloco 'fim' está ligado.")
	assert_true(UiMenuData.is_on(UiMenuData.sub(fim, "morte")))
	assert_true(UiMenuData.is_on(UiMenuData.sub(fim, "final")))
	var death: Dictionary = UiMenuData.sub(fim, "morte")
	assert_gt(GameData.num(death, "entra_s", 0.0), 0.0)
	assert_lte(GameData.num(death, "entra_s", 0.0) + GameData.num(death, "escalonar_s", 0.0) * 3.0, 0.6,
			"Regra: a entrada do dia na morte (0,3 s + 3 dígitos escalonados) pousa antes de a troca do dia (0,6 s depois).")


func test_death_rolls_the_old_day_in_when_it_appears_and_keeps_the_text() -> void:
	var screens: RunScreens = _screens()
	screens.show_death(4381, 4382, "hist.morte.01", 0.1, 0.0)
	var day: RollLabel = _day(screens)
	await wait_seconds(0.15)
	assert_false(day.is_rolling(), "Antes de o dia aparecer (0,3 s) nada rola.")
	await wait_seconds(0.25)
	assert_true(day.is_rolling(), "Regra: aos 0,4 s o número do dia de antes está entrando.")
	assert_eq(day.text, "Dia 4.381.", "Regra: o texto é o de antes, o rolar só cuida do desenho.")
	assert_eq(day.rolled_digits(), 4, "Os 4 dígitos entram (o ponto não).")
	await wait_for_signal(day.landed, 1.0)
	assert_false(day.is_rolling(), "O número pousou...")
	assert_signal_not_emitted(screens, "day_changed", "...antes da troca do dia (0,9 s depois do começo do véu).")
	assert_eq(day.get_theme_color(&"font_color"), Palette.IVORY, "e o Label voltou a desenhar sozinho.")


func test_the_day_tick_keeps_its_time_and_rolls_only_the_digits_that_change() -> void:
	var screens: RunScreens = _screens()
	screens.show_death(4381, 4382, "hist.morte.01", 0.1, 0.0)
	await wait_for_signal(screens.day_changed, 3.0)
	assert_eq(get_signal_parameters(screens, "day_changed")[0], 4382, "O sinal do contador sai com o dia novo, como antes.")
	var day: RollLabel = _day(screens)
	assert_eq(day.text, "Dia 4.382.", "O texto já é o novo na hora da troca.")
	assert_true(day.is_rolling(), "Regra: a troca rola.")
	assert_eq(day.rolled_digits(), 1, "4.381 para 4.382: só o último dígito.")
	await wait_for_signal(day.landed, 2.0)
	assert_eq(day.text, "Dia 4.382.")


func test_a_carry_rolls_two_digits() -> void:
	var screens: RunScreens = _screens()
	screens.show_death(4389, 4390, "hist.morte.01", 0.1, 0.0)
	await wait_for_signal(screens.day_changed, 3.0)
	assert_eq(_day(screens).rolled_digits(), 2, "4.389 para 4.390: o último e o da dezena.")


func test_the_final_screen_rolls_the_day_after_the_continues_line() -> void:
	var screens: RunScreens = _screens()
	screens.show_final(4382)
	var day: RollLabel = _day(screens)
	await wait_seconds(0.8)
	assert_false(day.is_rolling(), "Enquanto o 'Continua.' aparece o dia ainda não entrou.")
	await wait_seconds(0.7)
	assert_true(day.is_rolling(), "Regra: depois do 'Continua.' (1,2 s) o dia entra rolando.")
	assert_eq(day.text, "Dia 4.382.")
	await wait_for_signal(day.landed, 3.0)
	assert_eq(day.get_theme_color(&"font_color"), Palette.IVORY)
	assert_eq(day.text, "Dia 4.382.")


func test_the_general_switch_turns_every_roll_off() -> void:
	_fim({"enabled": false})
	var screens: RunScreens = _screens()
	screens.show_death(4381, 4382, "hist.morte.01", 0.1, 0.0)
	await wait_seconds(0.45)
	assert_false(_day(screens).is_rolling(), "Regra: com fim.enabled falso o número só aparece (fade), como antes.")
	await wait_for_signal(screens.day_changed, 3.0)
	assert_false(_day(screens).is_rolling())
	assert_eq(_day(screens).text, "Dia 4.382.")
	assert_signal_emit_count(screens, "day_changed", 1, "e o resto segue igual.")


func test_each_screen_has_its_own_switch() -> void:
	_fim({"enabled": false}, "morte")
	var screens: RunScreens = _screens()
	screens.show_death(4381, 4382, "hist.morte.01", 0.1, 0.0)
	await wait_seconds(0.45)
	assert_false(_day(screens).is_rolling(), "Regra: fim.morte.enabled falso desliga só a morte.")
	screens.show_final(4382)
	await wait_seconds(1.5)
	assert_true(_day(screens).is_rolling(), "A final continua rolando.")


func test_hiding_the_screen_stops_the_roll_and_gives_the_drawing_back() -> void:
	var screens: RunScreens = _screens()
	screens.show_death(4381, 4382, "hist.morte.01", 0.1, 0.0)
	await wait_seconds(0.4)
	assert_true(_day(screens).is_rolling())
	screens.hide_screens(0.05)
	await wait_seconds(0.2)
	assert_false(_day(screens).is_rolling(), "Regra: a tela some, o rolar para.")
	assert_eq(_day(screens).get_theme_color(&"font_color"), Palette.IVORY)


func test_the_opening_never_rolls_and_the_text_is_the_same() -> void:
	var screens: RunScreens = _screens()
	screens.show_opening(4381, "hist.abertura", 3.0)
	await wait_seconds(0.5)
	assert_false(_day(screens).is_rolling(), "Regra: a abertura do jogo não muda (só morte e vitória).")
	assert_eq(_day(screens).text, "Dia 4.381.")


func test_the_opening_can_wait_an_invisible_delay() -> void:
	var screens: RunScreens = _screens()
	var band: CanvasItem = screens.get("_opening_band")
	screens.show_opening(4381, "hist.abertura", 3.0, 0.4)
	await wait_seconds(0.25)
	assert_eq(band.modulate.a, 0.0, "Regra: com atraso a abertura ainda não apareceu.")
	assert_eq(screens.mode, RunScreens.Mode.OPENING, "mas ela já está 'aberta' (a pausa e a morte a tratam como a abertura).")
	await wait_seconds(0.5)
	assert_gt(band.modulate.a, 0.1, "Depois do atraso ela entra.")
	var plain: RunScreens = _screens()
	var plain_band: CanvasItem = plain.get("_opening_band")
	plain.show_opening(4381, "hist.abertura", 3.0)
	await wait_seconds(0.1)
	assert_gt(plain_band.modulate.a, 0.05, "Sem atraso é como antes: já está aparecendo.")


func test_the_final_veil_is_darker_so_the_text_does_not_fight_the_hud() -> void:
	var screens: RunScreens = _screens()
	var veil: ColorRect = screens.get("_veil")
	screens.show_final(4382)
	await wait_seconds(1.0)
	assert_almost_eq(veil.color.a, 0.85, 0.005, "Regra: o véu da final fecha em 85% (fim.final.veu_alfa).")
	_fim({"enabled": false}, "final")
	var old_way: RunScreens = _screens()
	var old_veil: ColorRect = old_way.get("_veil")
	old_way.show_final(4382)
	await wait_seconds(1.0)
	assert_almost_eq(old_veil.color.a, 0.78, 0.005, "Com a chave da tela desligada volta a 78%, como antes.")
