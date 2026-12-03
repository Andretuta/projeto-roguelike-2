extends GutTest
## O aquecimento da 1ª sala (Programador Líder, 02/12/2026; assets/data/first_room_warmup.json, src/gameplay/first_room_warmup.gd):
## enquanto o título está na tela a torre pede em segundo plano os arquivos que a 1ª sala lê no clique.
##   (a) a lista só tem arquivos que existem, e a chave "enabled" é uma só (desligada: nada é criado, a torre começa como antes);
##   (b) o pedido anda por quadros (no mínimo 1 arquivo por quadro) e tudo o que carrega fica guardado até a sala montar;
##   (c) clique ANTES de o pedido acabar: a sala monta normal, o que ainda carrega termina sozinho e nada fica preso;
##   (d) clique depois de tudo pronto: a sala monta com o aquecimento já guardado, que é solto em seguida;
##   (e) sair do jogo com pedido no ar não deixa nada preso;
##   (f) sem janela (--headless) o jogo, que chama sem lista, NÃO aquece sozinho (a corrida de texturas do renderizador sem janela);
##       a chave "em_headless" volta a ligar, e quem passa a própria lista (testes, sondas) não é afetado.
## Sem janela.

const SMALL_FILES: Array[String] = [
	"res://assets/art/environment/env_n1_decal_risco_fresco_a_9x37.png",
	"res://assets/art/environment/env_n1_decal_risco_fresco_b_12x62.png",
	"res://assets/art/environment/env_n1_decal_risco_fresco_c_14x33.png",
	"res://assets/art/environment/env_n1_decal_risco_fresco_d_22x48.png",
	"res://assets/art/environment/env_n1_decal_risco_fresco_e_8x48.png",
]


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


var _saved_parsed: Variant = null


func after_each() -> void:
	if _saved_parsed != null:
		GameData._parsed[FirstRoomWarmup.DATA_PATH] = _saved_parsed
		_saved_parsed = null


func _run() -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	add_child_autofree(run)
	run.set_process(false)
	return run


# Passa quadros do aquecimento até ele acabar ou ficar esperando o clique (ou até o limite, para o teste não travar).
func _finish(run: TowerRun) -> int:
	var ticks: int = 0
	while run._warmup != null and ticks < 5000:
		run._tick_warmup()
		var waiting_for_the_click: bool = run._warmup != null and not run._warmup.is_released() 				and run._warmup.queued() == 0 and run._warmup.in_flight() == 0
		if waiting_for_the_click:
			break
		ticks += 1
		OS.delay_msec(2)
	return ticks


func test_the_data_file_lists_only_files_that_exist_and_has_the_one_switch() -> void:
	var cfg: Dictionary = GameData.load_json(FirstRoomWarmup.DATA_PATH)
	assert_true(bool(cfg.get("enabled", false)), "Regra: vai ligado (a chave única é 'enabled').")
	assert_gt(GameData.num(cfg, "frame_budget_ms", 0.0), 0.0, "O orçamento por quadro vem dos dados.")
	var files: Array = cfg.get("files", [])
	assert_gt(files.size(), 60, "A 1ª sala lê cerca de 64 texturas e 3 cenas; a lista as traz.")
	var png_count: int = 0
	for entry: Variant in files:
		var path: String = str(entry)
		assert_true(ResourceLoader.exists(path), "Regra: o arquivo da lista existe (refaça com tests/playtest/gerar_lista_aquecimento.py): %s" % path)
		if path.ends_with(".png"):
			png_count += 1
	assert_gt(png_count, 55, "A lista é de texturas, em sua maior parte.")
	assert_true("res://assets/art/characters/char_heroi_idle_se_256.png" in files, "A tira idle do herói (2D) vai na lista.")


func test_switched_off_creates_nothing_and_the_tower_starts_as_before() -> void:
	var off: Dictionary = {"enabled": false, "files": SMALL_FILES}
	assert_null(FirstRoomWarmup.create(off), "Regra: desligado, o aquecimento nem é criado.")
	var run: TowerRun = _run()
	assert_false(run.warm_first_room(off), "A torre não liga nada.")
	assert_null(run._warmup)
	run.start(0)
	assert_not_null(run.room, "A torre começa como sempre.")
	assert_true(is_instance_valid(run.room.hero))
	assert_null(FirstRoomWarmup.create({"enabled": true, "files": []}), "Sem arquivos, nada a fazer.")


func test_each_frame_requests_at_least_one_file_and_stays_inside_the_budget_when_asked() -> void:
	var warmup: FirstRoomWarmup = FirstRoomWarmup.create({"enabled": true, "frame_budget_ms": 0.0, "files": SMALL_FILES})
	assert_not_null(warmup)
	assert_eq(warmup.queued(), 5)
	warmup.pump()
	assert_eq(warmup.requested_count, 1, "Regra: com orçamento 0, 1 arquivo por quadro (e nunca zero).")
	assert_eq(warmup.queued(), 4)
	warmup.pump()
	assert_eq(warmup.requested_count, 2)
	var guard: int = 0
	while warmup.pump() and guard < 5000:
		guard += 1
		OS.delay_msec(2)
	assert_eq(warmup.requested_count, 5, "No fim, todos foram pedidos.")
	assert_eq(warmup.held(), 5, "e todos ficam guardados à espera da sala.")
	var roomy: FirstRoomWarmup = FirstRoomWarmup.create({"enabled": true, "frame_budget_ms": 1000.0, "max_in_flight": 100, "files": SMALL_FILES})
	roomy.pump()
	assert_eq(roomy.requested_count, 5, "Com orçamento folgado e sem limite de pedidos no ar, saem todos de uma vez.")
	roomy.drain()
	var capped: FirstRoomWarmup = FirstRoomWarmup.create({"enabled": true, "frame_budget_ms": 1000.0, "max_in_flight": 2, "files": SMALL_FILES})
	capped.pump()
	assert_eq(capped.requested_count, 2, "Regra: no máximo 'max_in_flight' pedidos carregando ao mesmo tempo (o envio das texturas à placa não pode cair todo no mesmo quadro).")
	assert_eq(capped.queued(), 3)
	capped.drain()
	warmup.drain()


# A lista do jogo, como está nos dados (cópia): sem janela a chamada SEM lista (a da Main) não aquece, então os testes passam a sua.
func _data_cfg() -> Dictionary:
	return GameData.load_json(FirstRoomWarmup.DATA_PATH).duplicate(true)


# A lista do jogo com o orçamento trocado (0 = 1 arquivo por quadro, para o clique vir com arquivos ainda por pedir).
func _game_cfg(budget_ms: float) -> Dictionary:
	var cfg: Dictionary = GameData.load_json(FirstRoomWarmup.DATA_PATH)
	cfg["frame_budget_ms"] = budget_ms
	return cfg


func test_click_before_the_end_with_files_still_to_request_builds_the_room_and_leaves_nothing_stuck() -> void:
	var run: TowerRun = _run()
	assert_true(run.warm_first_room(_game_cfg(0.0)), "Com os arquivos do jogo o aquecimento começa.")
	var warm: FirstRoomWarmup = run._warmup
	run._tick_warmup()
	run._tick_warmup()
	assert_eq(warm.requested_count, 2, "2 quadros, 2 arquivos pedidos.")
	assert_gt(warm.queued(), 50, "Ainda há muito por pedir quando o clique vem.")
	run.start(0)
	assert_not_null(run.room, "Regra: clicar antes do fim monta a sala normal, sem travar nem quebrar.")
	assert_true(is_instance_valid(run.room.hero))
	assert_true(warm.is_released(), "Montada a sala, o aquecimento para de pedir.")
	assert_eq(warm.queued(), 0, "O que não tinha sido pedido a sala leu sozinha: nada mais é pedido.")
	assert_eq(warm.held(), 0, "e o que guardava foi solto (a sala segura o que usa).")
	_finish(run)
	assert_null(run._warmup, "O que ainda carregava terminou e o aquecimento sumiu.")
	assert_ne(ResourceLoader.load_threaded_get_status("res://assets/art/characters/char_heroi_atlas_unico.png"),
			ResourceLoader.THREAD_LOAD_IN_PROGRESS, "Nada ficou carregando solto.")


func test_click_while_the_threads_are_still_decoding_waits_for_them_and_builds_the_room() -> void:
	var run: TowerRun = _run()
	assert_true(run.warm_first_room(_data_cfg()), "Com os dados do jogo (ligado) o aquecimento começa.")
	var warm: FirstRoomWarmup = run._warmup
	run._tick_warmup()
	assert_eq(warm.requested_count, 4, "Com threads, o 1º quadro já pede os 4 que cabem no ar (max_in_flight dos dados).")
	assert_true(warm.in_flight() > 0 or warm.held() > 0, "e eles já estão carregando (ou prontos).")
	run.start(0)
	assert_not_null(run.room, "Regra: a sala monta mesmo com os pedidos ainda no ar (o load espera cada um, como sempre).")
	assert_true(is_instance_valid(run.room.hero))
	assert_true(warm.is_released())
	_finish(run)
	assert_null(run._warmup, "O que ainda carregava terminou e o aquecimento sumiu.")


func test_click_after_everything_is_ready_builds_the_room_with_the_warm_files_in_hand() -> void:
	var run: TowerRun = _run()
	run.warm_first_room(_data_cfg())
	var warm: FirstRoomWarmup = run._warmup
	var ticks: int = _finish(run)
	assert_lt(ticks, 5000, "O aquecimento acaba sozinho.")
	assert_eq(warm.queued(), 0)
	assert_gt(warm.requested_count, 60, "Pediu a lista inteira (cerca de 67 arquivos).")
	assert_eq(warm.held(), warm.collected_count, "Tudo o que carregou ficou guardado à espera do clique.")
	assert_true(ResourceLoader.has_cached("res://assets/art/characters/char_heroi_idle_se_256.png"), "A tira idle do herói está no cache antes do clique.")
	assert_not_null(run._warmup, "Enquanto não há clique, o aquecimento fica (guardando os arquivos).")
	run.start(0)
	assert_not_null(run.room)
	assert_true(warm.is_released())
	assert_eq(warm.held(), 0, "Montada a sala, o aquecimento solta o que guardava.")
	run._tick_warmup()
	assert_null(run._warmup, "e some.")


func test_a_second_call_or_a_call_after_the_start_does_nothing() -> void:
	var run: TowerRun = _run()
	assert_true(run.warm_first_room(_data_cfg()))
	assert_false(run.warm_first_room(_data_cfg()), "Já está aquecendo.")
	run.start(0)
	_finish(run)
	assert_false(run.warm_first_room(_data_cfg()), "Depois do início da torre não há 1ª sala a aquecer.")


func test_leaving_with_requests_in_flight_leaves_nothing_stuck() -> void:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	add_child(run)
	run.set_process(false)
	run.warm_first_room({"enabled": true, "frame_budget_ms": 1000.0, "files": SMALL_FILES})
	run._tick_warmup()
	var warm: FirstRoomWarmup = run._warmup
	assert_not_null(warm)
	remove_child(run)
	run.free()
	assert_eq(warm.queued(), 0, "Regra: a saída esvazia a fila.")
	for path: String in SMALL_FILES:
		assert_ne(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_IN_PROGRESS, "Nada ficou carregando: %s" % path)


# --- o progresso REAL (a tela de carregamento do clique mostra este número; nada de barra inventada) ---

func test_progress_is_the_real_share_of_files_collected() -> void:
	var warm: FirstRoomWarmup = FirstRoomWarmup.create({"enabled": true, "frame_budget_ms": 0.0, "files": SMALL_FILES})
	assert_not_null(warm)
	assert_eq(warm.total(), 5, "O total é a lista inteira.")
	assert_almost_eq(warm.progress(), 0.0, 0.0001, "Nada recolhido ainda: 0%.")
	var guard: int = 0
	var last: float = 0.0
	while warm.pump() and guard < 5000:
		var now: float = warm.progress()
		assert_true(now >= last, "Regra: o progresso nunca anda para trás.")
		assert_true(now <= 1.0)
		last = now
		guard += 1
		OS.delay_msec(2)
	assert_almost_eq(warm.progress(), float(warm.collected_count + warm.skipped_count) / 5.0, 0.0001, "É recolhidos+pulados sobre o total.")
	assert_almost_eq(warm.progress(), 1.0, 0.0001, "Tudo recolhido: 100%.")
	warm.drain()


func test_a_missing_file_counts_as_done_so_the_bar_cannot_get_stuck() -> void:
	var files: Array[String] = ["res://assets/art/nao_existe_arquivo_de_teste.png", SMALL_FILES[0]]
	var warm: FirstRoomWarmup = FirstRoomWarmup.create({"enabled": true, "frame_budget_ms": 1000.0, "files": files})
	assert_not_null(warm)
	var guard: int = 0
	while warm.pump() and guard < 5000:
		guard += 1
		OS.delay_msec(2)
	assert_eq(warm.skipped_count, 1, "O arquivo que não existe é pulado, e a sala o lê sozinha.")
	assert_almost_eq(warm.progress(), 1.0, 0.0001, "Pulado conta como feito: a barra chega a 100% mesmo assim.")
	warm.drain()


func test_progress_is_one_when_released_or_without_a_warmup() -> void:
	var run: TowerRun = _run()
	assert_almost_eq(run.first_room_progress(), 1.0, 0.0001, "Sem aquecimento (desligado, ou depois da torre começar) não há nada a esperar.")
	assert_true(run.warm_first_room(_game_cfg(0.0)))
	run._tick_warmup()
	assert_lt(run.first_room_progress(), 1.0, "Com 1 ou 2 arquivos de ~67, ainda falta muito.")
	run.start(0)
	assert_almost_eq(run.first_room_progress(), 1.0, 0.0001, "Montada a sala, o aquecimento foi solto: 100%.")
	_finish(run)


func test_without_a_window_the_game_does_not_warm_on_its_own() -> void:
	assert_eq(DisplayServer.get_name(), "headless", "Estes testes rodam sem janela.")
	assert_true(FirstRoomWarmup.skipped_here(), "Regra: sem janela e sem 'em_headless' ligado, o aquecimento do jogo não sobe (corrida do renderizador sem janela).")
	var run: TowerRun = _run()
	assert_false(run.warm_first_room(), "Chamado como a Main chama (sem lista): nada é criado...")
	assert_null(run._warmup)
	assert_almost_eq(run.first_room_progress(), 1.0, 0.0001, "...e a tela de carregamento não tem o que esperar.")
	assert_true(run.warm_first_room({"enabled": true, "frame_budget_ms": 1000.0, "files": SMALL_FILES}), "Com uma lista dada (testes, sondas) o aquecimento sobe como sempre.")
	run._warmup.drain()


func test_the_data_key_em_headless_turns_it_back_on() -> void:
	var cfg: Dictionary = _data_cfg()
	_saved_parsed = GameData.load_json(FirstRoomWarmup.DATA_PATH)
	cfg["em_headless"] = true
	cfg["frame_budget_ms"] = 1000.0
	cfg["files"] = SMALL_FILES.duplicate()
	GameData._parsed[FirstRoomWarmup.DATA_PATH] = cfg
	assert_false(FirstRoomWarmup.skipped_here(), "Regra: com a chave ligada o aquecimento volta a subir sem janela.")
	var run: TowerRun = _run()
	assert_true(run.warm_first_room(), "Sem lista, como a Main chama, ele sobe com os dados.")
	assert_eq(run._warmup.total(), 5)
	run._warmup.drain()
