extends GutTest
## A tela de carregamento (src/ui/loading_screen.gd, loading_view.gd; números em assets/data/ui_menu.json, bloco "carga").
## [2] Programador Líder, 02/12/2026. Regras conferidas:
##   (a) com o aquecimento já pronto, nenhuma tela de carregamento aparece (nem é criada): a íris fecha, o sinal sai e a íris abre;
##   (b) com o aquecimento no meio, a tela aparece e o ponteiro de minuto segue o progresso REAL; o sinal só sai com 100% e depois de
##       "visivel_min_s" de tela visível (para não piscar); nunca antes;
##   (c) nunca trava: progresso parado por "parado_max_s" ou total acima de "espera_max_s" solta o sinal mesmo assim;
##   (d) o sinal ready_for_game sai UMA vez, e reveal() só vale depois dele;
##   (e) a saída esconde o conteúdo e termina em "finished";
##   (f) as engrenagens engatam: a soma das fases dos dentes se mantém e a razão dos giros é a inversa dos dentes;
##   (g) as dicas pulam chave que falta e trocam sozinhas; o herói dá a volta nos 10 quadros;
##   (h) a chave "carga.enabled" liga e desliga tudo;
##   (j) o tique do 100% (pedido do Diretor de Arte): o ponteiro de minuto para no XII e o mostrador dá um brilho dourado curto, uma vez;
##   (k) a abertura do jogo espera um atraso depois de a íris começar a abrir quando a tela apareceu (sinal revealing, opening_delay);
##   (i) os sinais do som do carregamento: loading_started quando a tela aparece de verdade, loading_done uma vez quando a espera acaba (ou
##       a tela sai da árvore); no caminho rápido nenhum dos dois sai.
## Sem janela.

# Números curtos só para o teste não demorar; o resto vem dos dados.
const FAST: Dictionary = {"iris_fecha_s": 0.05, "iris_abre_s": 0.05, "entra_s": 0.05, "sai_s": 0.05, "visivel_min_s": 0.2}

var _saved_parsed: Variant = null


class Gauge extends RefCounted:
	var value: float = 0.0

	func read() -> float:
		return value


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func after_each() -> void:
	if _saved_parsed != null:
		GameData._parsed[UiMenuData.DATA_PATH] = _saved_parsed
		_saved_parsed = null


func _screen(gauge: Gauge, extra: Dictionary = {}) -> LoadingScreen:
	var screen: LoadingScreen = LoadingScreen.new()
	screen.config_override = FAST.duplicate()
	for key: Variant in extra:
		screen.config_override[key] = extra[key]
	add_child_autofree(screen)
	watch_signals(screen)
	screen.start(Callable(gauge, "read"))
	return screen


func test_with_the_warmup_done_no_loading_screen_is_ever_built() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 1.0
	var screen: LoadingScreen = _screen(gauge)
	await wait_for_signal(screen.ready_for_game, 3.0)
	assert_signal_emit_count(screen, "ready_for_game", 1, "A íris fechou e o sinal saiu.")
	assert_null(screen.view(), "Regra: com tudo pronto (o caso de quem leu o título) a tela de carregamento nem é criada.")
	assert_false(screen.is_content_visible())
	assert_true(screen.iris().is_closed(), "O jogo monta a sala atrás da íris fechada.")
	screen.reveal()
	await wait_for_signal(screen.finished, 3.0)
	assert_true(screen.iris().is_open(), "Depois, a íris abre no jogo.")
	assert_signal_emit_count(screen, "finished", 1)


func test_an_invalid_progress_means_nothing_to_wait_for() -> void:
	var screen: LoadingScreen = LoadingScreen.new()
	screen.config_override = FAST.duplicate()
	add_child_autofree(screen)
	watch_signals(screen)
	screen.start(Callable())
	await wait_for_signal(screen.ready_for_game, 3.0)
	assert_signal_emit_count(screen, "ready_for_game", 1)
	assert_null(screen.view())


func test_with_the_warmup_half_way_the_screen_shows_the_real_progress_and_waits_for_the_end() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.3
	var screen: LoadingScreen = _screen(gauge)
	await wait_seconds(0.4)
	assert_not_null(screen.view(), "Regra: o aquecimento não acabou, a tela de carregamento aparece.")
	assert_true(screen.is_content_visible())
	assert_signal_emit_count(screen, "ready_for_game", 0, "Sem 100% o sinal não sai.")
	assert_almost_eq(screen.shown_progress(), 0.3, 0.02, "O mostrador mostra o progresso real, não uma barra inventada.")
	assert_almost_eq(screen.view().minute_angle(), 0.3 * TAU, 0.15, "O ponteiro de minuto marca 30% da volta.")
	gauge.value = 0.7
	await wait_seconds(0.4)
	assert_almost_eq(screen.shown_progress(), 0.7, 0.02)
	assert_signal_emit_count(screen, "ready_for_game", 0)
	gauge.value = 1.0
	await wait_for_signal(screen.ready_for_game, 3.0)
	assert_signal_emit_count(screen, "ready_for_game", 1)
	assert_almost_eq(screen.shown_progress(), 1.0, 0.001, "A tela chega a 100% antes de soltar o sinal.")
	assert_gte(screen.visible_seconds, 0.2, "Regra: a tela fica visível ao menos 'visivel_min_s' (não pisca).")
	await wait_seconds(0.3)
	assert_signal_emit_count(screen, "ready_for_game", 1, "O sinal sai UMA vez só.")


func test_a_progress_that_stops_does_not_freeze_the_game() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.4
	var screen: LoadingScreen = _screen(gauge, {"parado_max_s": 0.3})
	await wait_for_signal(screen.ready_for_game, 4.0)
	assert_true(screen.timed_out(), "Regra: sem andar por 'parado_max_s', o jogo segue (a sala lê o que faltar sozinha).")
	assert_signal_emit_count(screen, "ready_for_game", 1)
	assert_lt(screen.shown_progress(), 1.0, "e a tela não finge 100%.")


func test_a_total_wait_over_the_limit_does_not_freeze_the_game_either() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.1
	var screen: LoadingScreen = _screen(gauge, {"parado_max_s": 50.0, "espera_max_s": 0.5})
	var elapsed: float = 0.0
	while screen.phase_name() != "HANDED" and elapsed < 4.0:
		gauge.value = minf(0.9, gauge.value + 0.05)  # anda, mas devagar demais
		await wait_seconds(0.1)
		elapsed += 0.1
	assert_true(screen.timed_out(), "Regra: passou 'espera_max_s' no total, o jogo segue.")
	assert_signal_emit_count(screen, "ready_for_game", 1)


func test_reveal_only_counts_after_the_signal_and_the_exit_hides_the_content() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.5
	var screen: LoadingScreen = _screen(gauge)
	await wait_seconds(0.3)
	screen.reveal()
	assert_ne(screen.phase_name(), "WAITING_ROOM", "reveal() antes de a sala poder montar não faz nada.")
	gauge.value = 1.0
	await wait_for_signal(screen.ready_for_game, 3.0)
	screen.reveal()
	await wait_seconds(0.1)
	assert_true(screen.view().is_leaving(), "A saída começa junto da íris que abre.")
	await wait_for_signal(screen.finished, 3.0)
	assert_false(screen.view().visible, "No fim a tela de carregamento está escondida.")
	assert_true(screen.iris().is_open())


func test_the_real_warmup_feeds_the_screen_and_the_room_builds_when_it_ends() -> void:
	# O fluxo de verdade, menos a Main: a torre aquece a 1ª sala (1 arquivo por quadro) e a tela lê o progresso dela.
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	add_child_autofree(run)
	var cfg: Dictionary = GameData.load_json(FirstRoomWarmup.DATA_PATH)
	cfg["frame_budget_ms"] = 0.0
	assert_true(run.warm_first_room(cfg))
	assert_almost_eq(run.first_room_progress(), 0.0, 0.05, "O clique veio logo: quase nada recolhido.")
	var screen: LoadingScreen = LoadingScreen.new()
	screen.config_override = FAST.duplicate()
	add_child_autofree(screen)
	watch_signals(screen)
	screen.start(Callable(run, "first_room_progress"))
	var last: float = 0.0
	var guard: int = 0
	while screen.phase_name() != "HANDED" and guard < 3000:
		await get_tree().process_frame
		assert_true(screen.shown_progress() >= last - 0.0001, "O progresso mostrado nunca anda para trás.")
		last = screen.shown_progress()
		guard += 1
	assert_eq(screen.phase_name(), "HANDED", "Regra: o aquecimento acaba e o sinal sai (nunca trava).")
	assert_signal_emit_count(screen, "ready_for_game", 1)
	assert_false(screen.timed_out(), "Acabou de verdade, não por prazo.")
	assert_almost_eq(run.first_room_progress(), 1.0, 0.0001)
	run.start(0)
	assert_not_null(run.room, "A sala monta atrás da íris fechada.")
	screen.reveal()
	await wait_for_signal(screen.finished, 3.0)
	assert_signal_emit_count(screen, "finished", 1)


func test_the_switch_turns_the_whole_flow_off() -> void:
	_saved_parsed = GameData._read(UiMenuData.DATA_PATH)
	assert_true(LoadingScreen.enabled(), "Vem ligada.")
	var copy: Dictionary = (_saved_parsed as Dictionary).duplicate(true)
	(copy["carga"] as Dictionary)["enabled"] = false
	GameData._parsed[UiMenuData.DATA_PATH] = copy
	assert_false(LoadingScreen.enabled(), "Regra: 'carga.enabled': false volta ao clique que monta a sala na hora.")


# --- o conteúdo ---

func _view(extra: Dictionary = {}, tip_start: int = 0) -> LoadingView:
	var cfg: Dictionary = UiMenuData.section("carga").duplicate(true)
	for key: Variant in extra:
		cfg[key] = extra[key]
	var view: LoadingView = LoadingView.new()
	add_child_autofree(view)
	view.set_process(false)
	view.build(cfg, tip_start)
	return view


func test_the_content_has_two_chains_of_three_gears_and_the_hero() -> void:
	var view: LoadingView = _view()
	assert_eq(view.gear_count(), 6, "3 engrenagens engatadas de cada lado.")
	assert_gte(view.hero_frame(), 0, "O herói está lá (a tira de corrida de perfil).")
	assert_not_null(view.get_node_or_null("Mostrador"), "e o mostrador.")
	var one_side: LoadingView = _view({"engrenagens": {"enabled": true, "espelhar": false, "escala": 2.0,
			"lista": UiMenuData.entries(UiMenuData.sub(UiMenuData.section("carga"), "engrenagens"), "lista")}})
	assert_eq(one_side.gear_count(), 3, "'espelhar': false deixa só a corrente da esquerda.")
	var none: LoadingView = _view({"engrenagens": {"enabled": false}})
	assert_eq(none.gear_count(), 0, "Cada peça tem a sua chave.")


func test_the_sky_is_darkened_to_the_asked_share() -> void:
	var view: LoadingView = _view()
	var sprite: Sprite2D = view.backdrop().get_node("Ceu/Arte") as Sprite2D
	var wanted: float = GameData.num(UiMenuData.section("carga"), "ceu_escurece", 0.5)
	assert_almost_eq(sprite.modulate.r, 1.0 - wanted, 0.001, "O céu fica 'ceu_escurece' mais escuro (o do menu já tinha uma parte).")


func test_the_minute_hand_is_the_real_progress_and_the_percent_follows() -> void:
	var view: LoadingView = _view()
	view.set_progress(0.0)
	view.tick(0.016)
	assert_almost_eq(view.minute_angle(), 0.0, 0.0001, "0%: 12 horas.")
	assert_eq(view.percent_text(), "0%")
	view.set_progress(0.5)
	view.tick(0.016)
	assert_almost_eq(view.minute_angle(), PI, 0.0001, "50%: meia volta (6 horas).")
	assert_eq(view.percent_text(), "50%")
	view.set_progress(1.0)
	view.tick(0.016)
	assert_almost_eq(view.minute_angle(), TAU, 0.0001, "100%: a volta inteira.")
	assert_eq(view.percent_text(), "100%")
	view.set_progress(7.0)
	assert_almost_eq(view.minute_angle(), TAU, 0.0001, "Nunca passa de 100%.")


func test_meshed_gears_keep_a_tooth_in_the_gap_and_turn_in_the_inverse_ratio_of_the_teeth() -> void:
	var gears: Array[Dictionary] = UiMenuData.entries(UiMenuData.sub(UiMenuData.section("carga"), "engrenagens"), "lista")
	assert_eq(gears.size(), 3)
	for i: int in range(1, gears.size()):
		var n1: int = int(gears[i - 1]["dentes"])
		var a1: float = deg_to_rad(float(gears[i - 1]["fase_grau"]))
		var n2: int = int(gears[i]["dentes"])
		var a2: float = deg_to_rad(float(gears[i]["fase_grau"]))
		var line: float = deg_to_rad(float(gears[i]["angulo_grau"]))
		var previous_sum: float = NAN
		for step: int in 12:
			var theta1: float = float(step) * 0.37
			var theta2: float = LoadingView.meshed_angle(theta1, n1, a1, line, n2, a2)
			var u1: float = (line - theta1 - a1) * float(n1) / TAU
			var u2: float = (line + PI - theta2 - a2) * float(n2) / TAU
			var sum_mod: float = fposmod(u1 + u2, 1.0)
			assert_almost_eq(sum_mod, 0.5, 0.0001, "Corrente %d, passo %d: dente de uma no vão da outra." % [i, step])
			if not is_nan(previous_sum):
				var turned: float = theta2 - LoadingView.meshed_angle(theta1 - 0.37, n1, a1, line, n2, a2)
				assert_almost_eq(turned, -0.37 * float(n1) / float(n2), 0.0001, "Gira ao contrário, na razão inversa dos dentes.")
			previous_sum = sum_mod


func test_the_gears_really_turn_with_the_clock() -> void:
	var view: LoadingView = _view()
	view.tick(0.0)
	var before: float = view.gear_rotation(0, 0)
	view.tick(1.0)
	assert_ne(view.gear_rotation(0, 0), before, "A engrenagem gira.")
	var first: float = view.gear_rotation(0, 0)
	var mirror_first: float = view.gear_rotation(1, 0)
	view.tick(1.0)
	var turn_left: float = view.gear_rotation(0, 0) - first
	var turn_right: float = view.gear_rotation(1, 0) - mirror_first
	assert_almost_eq(turn_left, -turn_right, 0.0001, "A corrente do outro lado gira ao contrário (espelhada).")


func test_the_tips_skip_missing_keys_and_change_by_themselves() -> void:
	var present: int = 0
	for i: int in range(1, 9):
		if tr("carga.dica.%d" % i) != "carga.dica.%d" % i:
			present += 1
	var view: LoadingView = _view({"dicas": {"enabled": true, "quantas": 12, "troca_s": 1.0, "some_s": 0.05, "aparece_s": 0.05,
			"fonte_px": 34, "topo_px": 928, "largura_px": 1100}}, 0)
	assert_eq(view.tip_count(), present, "Chave que falta (9 a 12) é pulada: só entram as dicas que existem.")
	assert_gte(view.tip_count(), 8)
	assert_eq(view.tip_index(), 0)
	assert_eq(view.tip_text(), tr("carga.dica.1"))
	view.tick(1.1)
	await wait_seconds(0.3)
	assert_eq(view.tip_index(), 1, "Passado 'troca_s', a dica troca.")
	assert_eq(view.tip_text(), tr("carga.dica.2"))
	var off: LoadingView = _view({"dicas": {"enabled": false}})
	assert_eq(off.tip_count(), 0, "A dica tem a chave dela.")


func test_the_hero_runs_the_ten_frame_loop() -> void:
	var view: LoadingView = _view()
	view.tick(0.0)
	assert_eq(view.hero_frame(), 0)
	view.tick(0.05)
	assert_eq(view.hero_frame(), 1, "20 quadros por segundo, como a corrida do jogo.")
	for i: int in 9:
		view.tick(0.0501)
	assert_eq(view.hero_frame(), 0, "Depois do 10º quadro, volta ao 1º (o loop não trava).")


func test_the_dots_walk_from_none_to_three() -> void:
	var view: LoadingView = _view()
	var every: float = GameData.num(UiMenuData.sub(UiMenuData.section("carga"), "titulo"), "pontos_s", 0.35)
	var seen: Dictionary = {}
	for i: int in 8:
		view.tick(every)
		seen[view.title_text()] = true
	var base: String = tr("carga.titulo")
	for dots: int in 4:
		assert_true(seen.has(base + ".".repeat(dots)), "Passa por %d ponto(s)." % dots)


func test_the_loading_sound_signals_come_only_with_the_screen_and_close_once() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.3
	var screen: LoadingScreen = _screen(gauge)
	await wait_seconds(0.3)
	assert_signal_emit_count(screen, "loading_started", 1, "Regra: a tela apareceu, o som do carregamento começa (uma vez).")
	assert_signal_emit_count(screen, "loading_done", 0, "e não acabou ainda.")
	gauge.value = 1.0
	await wait_for_signal(screen.ready_for_game, 3.0)
	assert_signal_emit_count(screen, "loading_done", 1, "Regra: a espera acabou, o som para (uma vez).")
	assert_signal_emit_count(screen, "loading_started", 1)
	screen.reveal()
	await wait_for_signal(screen.finished, 3.0)
	assert_signal_emit_count(screen, "loading_done", 1, "A saída não repete o fim.")
	assert_signal_emit_count(screen, "loading_started", 1)


func test_the_fast_path_never_starts_the_loading_sound() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 1.0
	var screen: LoadingScreen = _screen(gauge)
	await wait_for_signal(screen.ready_for_game, 3.0)
	screen.reveal()
	await wait_for_signal(screen.finished, 3.0)
	assert_signal_emit_count(screen, "loading_started", 0, "Regra: sem tela de carregamento, nada de som de carregamento.")
	assert_signal_emit_count(screen, "loading_done", 0)


func test_a_timeout_still_closes_the_loading_sound() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.4
	var screen: LoadingScreen = _screen(gauge, {"parado_max_s": 0.3})
	await wait_for_signal(screen.ready_for_game, 4.0)
	assert_true(screen.timed_out())
	assert_signal_emit_count(screen, "loading_started", 1)
	assert_signal_emit_count(screen, "loading_done", 1, "Regra: o prazo estourou, o som para do mesmo jeito (o laço não fica preso).")


func test_leaving_the_tree_in_the_middle_closes_the_loading_sound() -> void:
	var gauge: Gauge = Gauge.new()
	gauge.value = 0.3
	var screen: LoadingScreen = LoadingScreen.new()
	screen.config_override = FAST.duplicate()
	add_child(screen)
	var counts: Dictionary = {"started": 0, "done": 0}
	screen.loading_started.connect(func() -> void: counts["started"] = int(counts["started"]) + 1)
	screen.loading_done.connect(func() -> void: counts["done"] = int(counts["done"]) + 1)
	screen.start(Callable(gauge, "read"))
	await wait_seconds(0.3)
	assert_eq(counts["started"], 1)
	screen.queue_free()
	await wait_seconds(0.1)
	assert_eq(counts["done"], 1, "Regra: se a tela sai no meio, o som para junto (nunca fica um laço sem dono).")


func test_at_100_percent_the_minute_hand_stops_at_twelve_and_the_dial_ticks_once() -> void:
	var view: LoadingView = _view()
	view.set_progress(0.5)
	view.tick(0.016)
	assert_almost_eq(view.tick_glow(), 0.0, 0.0001, "Antes do fim não há brilho.")
	assert_false(view.tick_happened())
	view.set_progress(1.0)
	view.tick(0.016)
	assert_almost_eq(view.minute_angle(), TAU, 0.0001, "Regra: no 100% o ponteiro de minuto está exatamente no XII (a volta inteira).")
	assert_true(view.tick_happened(), "O tique do 100% começou.")
	assert_gt(view.tick_glow(), 0.1, "com brilho dourado")
	var peak: float = view.tick_glow()
	for i: int in 3:
		view.tick(0.016)
		peak = maxf(peak, view.tick_glow())
	assert_gt(peak, 0.5, "O brilho sobe depressa (o tique é curto, 0,15 s).")
	for i: int in 20:
		view.tick(0.016)
	assert_almost_eq(view.tick_glow(), 0.0, 0.0001, "Em 0,15 s o brilho acabou.")
	view.set_progress(1.0)
	view.tick(0.016)
	assert_almost_eq(view.tick_glow(), 0.0, 0.0001, "Regra: o tique é UMA vez por carregamento (100% de novo não repete).")


func test_a_long_frame_does_not_eat_the_tick() -> void:
	var view: LoadingView = _view()
	view.set_progress(1.0)
	view.tick(0.4)  # o quadro longo da montagem da sala
	assert_gt(view.tick_glow(), 0.3, "Regra: o relógio do tique anda no máximo 1/30 s por quadro: depois de um quadro longo o brilho ainda aparece.")


func test_the_tick_can_be_switched_off_in_the_data() -> void:
	var dial: Dictionary = UiMenuData.sub(UiMenuData.section("carga"), "mostrador").duplicate(true)
	var tick: Dictionary = UiMenuData.sub(dial, "tique").duplicate(true)
	tick["enabled"] = false
	dial["tique"] = tick
	var view: LoadingView = _view({"mostrador": dial})
	view.set_progress(1.0)
	view.tick(0.016)
	assert_false(view.tick_happened(), "Regra: carga.mostrador.tique.enabled falso, nada de tique.")
	assert_almost_eq(view.tick_glow(), 0.0, 0.0001)
	assert_almost_eq(view.minute_angle(), TAU, 0.0001, "O ponteiro continua no XII.")


func test_the_opening_delay_only_exists_when_the_screen_was_shown_and_revealing_comes_once() -> void:
	var fast: Gauge = Gauge.new()
	fast.value = 1.0
	var quick: LoadingScreen = _screen(fast)
	await wait_for_signal(quick.ready_for_game, 3.0)
	assert_almost_eq(quick.opening_delay(), 0.0, 0.0001, "Regra: sem tela de carregamento a abertura não espera nada.")
	quick.reveal()
	await wait_for_signal(quick.finished, 3.0)
	assert_signal_emit_count(quick, "revealing", 1, "O sinal revealing sai uma vez, quando a íris começa a abrir.")
	var slow: Gauge = Gauge.new()
	slow.value = 0.3
	var shown: LoadingScreen = _screen(slow)
	await wait_seconds(0.3)
	slow.value = 1.0
	await wait_for_signal(shown.ready_for_game, 3.0)
	assert_almost_eq(shown.opening_delay(), GameData.num(UiMenuData.section("carga"), "titulo_atraso_s", 0.2), 0.0001,
			"Regra: com a tela mostrada a abertura espera carga.titulo_atraso_s.")
	assert_gt(shown.opening_delay(), 0.0)
	shown.reveal()
	assert_signal_emit_count(shown, "revealing", 0, "Antes de a íris abrir o sinal não saiu.")
	await wait_for_signal(shown.finished, 3.0)
	assert_signal_emit_count(shown, "revealing", 1)


func test_the_hour_hand_walks_one_twelfth_of_the_minute_hand_and_the_data_can_freeze_it() -> void:
	var view: LoadingView = _view()
	view.set_progress(1.0)
	view.tick(0.016)
	assert_almost_eq(view.hour_angle(), TAU / 12.0, 0.001, "Regra: o ponteiro de hora (curto) em 100% marca I, 1/12 da volta; o de minuto marca XII.")
	assert_almost_eq(view.minute_angle(), TAU, 0.0001)
	var dial: Dictionary = UiMenuData.sub(UiMenuData.section("carga"), "mostrador").duplicate(true)
	var hands: Dictionary = UiMenuData.sub(dial, "ponteiros").duplicate(true)
	var hour: Dictionary = UiMenuData.sub(hands, "hora").duplicate(true)
	hour["fracao_da_volta"] = 0.0
	hands["hora"] = hour
	dial["ponteiros"] = hands
	var frozen: LoadingView = _view({"mostrador": dial})
	frozen.set_progress(1.0)
	frozen.tick(0.016)
	assert_almost_eq(frozen.hour_angle(), 0.0, 0.0001, "'fracao_da_volta': 0 deixa o ponteiro de hora no XII.")
