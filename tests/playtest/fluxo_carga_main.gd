extends Node
## O fluxo REAL da Main com a tela de carregamento à mostra: o aquecimento da 1ª sala é posto lento (1 arquivo por quadro) para a
## tela aparecer de verdade, o título é clicado logo e a sonda fotografa a carga, a íris abrindo e a abertura do jogo ("Dia 4.381.")
## entrando DEPOIS do atraso (carga.titulo_atraso_s). [2] Programador Líder, 02/12/2026. Sem janela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/fluxo_carga_main.tscn -- --shots=res://production/qa/evidence/carga-animada/fluxo-real-lento
## Imprime os instantes (relógio do jogo) em que a carga aparece, a íris começa a abrir e a abertura começa a aparecer.

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/carga-animada/fluxo-real-lento"
var _count: int = 0
var _game_time: float = 0.0
var _main: Node = null


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	JamSave.persist = false
	get_tree().create_timer(100.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _process(delta: float) -> void:
	_game_time += delta


func _play() -> void:
	# Aquecimento lento: 1 arquivo por quadro, para o clique logo depois do título pegar a tela de carregamento.
	var warm: Dictionary = GameData.load_json(FirstRoomWarmup.DATA_PATH).duplicate(true)
	warm["frame_budget_ms"] = 0.0
	warm["max_in_flight"] = 1
	GameData._parsed[FirstRoomWarmup.DATA_PATH] = warm
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_packed(load(MAIN_SCENE) as PackedScene)
	await get_tree().process_frame
	await get_tree().process_frame
	_main = get_tree().current_scene
	await get_tree().create_timer(0.3, true).timeout
	var title: TitleScreen = _main.get(&"title") as TitleScreen
	title.begin()
	var loading: LoadingScreen = null
	var guard: int = 0
	while guard < 600:
		await get_tree().process_frame
		loading = _main.get(&"loading") as LoadingScreen
		if loading != null and loading.is_content_visible():
			break
		guard += 1
	if loading == null or not loading.is_content_visible():
		print("[fluxo] a tela de carregamento NÃO apareceu (o aquecimento acabou antes?)")
		_finish("sem carga", 4)
		return
	var t_content: float = _game_time
	print("[fluxo] a tela de carregamento apareceu no instante %.3f s" % t_content)
	await get_tree().create_timer(0.35, true).timeout
	_shot("01-carga-no-fluxo-real")
	var screens: RunScreens = _main.get(&"screens") as RunScreens
	var band: CanvasItem = screens.get("_opening_band")
	var guard2: int = 0
	while loading != null and loading.phase_name() != "REVEALING" and guard2 < 3000:
		await get_tree().process_frame
		guard2 += 1
	Engine.time_scale = 0.2
	var t_reveal: float = _game_time
	print("[fluxo] a íris começou a abrir no instante %.3f s (progresso da carga %.2f, %s)" % [t_reveal, loading.shown_progress(), loading.phase_name()])
	var appeared: float = -1.0
	for step: Array in [[0.1, "02-iris-0s1"], [0.2, "03-iris-0s2"], [0.3, "04-iris-0s3"], [0.45, "05-iris-0s45"], [0.7, "06-iris-0s7"], [1.0, "07-iris-1s0"]]:
		while _game_time - t_reveal < float(step[0]):
			await get_tree().process_frame
			if appeared < 0.0 and screens.mode == RunScreens.Mode.OPENING and band.modulate.a > 0.01:
				appeared = _game_time - t_reveal
		_shot(str(step[1]))
	print("[fluxo] a abertura do jogo começou a aparecer %.3f s depois de a íris começar a abrir (atraso configurado %.2f s)" % [
			appeared, loading.opening_delay() if loading != null else GameData.num(UiMenuData.section("carga"), "titulo_atraso_s", 0.2)])
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.0, true).timeout
	_main.queue_free()
	await get_tree().process_frame
	_finish("fotos: %d" % _count, 0)


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
