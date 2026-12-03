extends Node
## Sonda de fotos do menu animado e da transição para o jogo (pedido do chefe, 02/12/2026; [2] Programador Líder).
## Fotografa a entrada do título (letras caindo, botões subindo), o foco (teclado e mouse), o brilho do nome, o clique
## e a íris em 5 instantes. Depois, com o Main de verdade, a íris fechando sobre o título e abrindo no jogo.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/menu_fotos.tscn -- --shots=res://production/qa/evidence/menu-animado/rodada-1
##   (--parte=titulo ou --parte=transicao escolhe só uma das duas)

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/menu-animado/sonda"
var _part: String = "tudo"
var _measure_only: bool = false
## Segundos de título antes do clique (a pessoa lendo): com pouco, o aquecimento ainda está no meio e a tela de carregamento aparece de verdade.
var _wait_before_click: float = 3.5
var _count: int = 0
var _main: Node = null
var _title: TitleScreen = null
# Medida dos quadros (ms) enquanto _logging: o aceite do Diretor Técnico é média <= 8 ms e nenhum quadro acima de 33 ms.
var _logging: bool = false
var _frames: PackedFloat32Array = PackedFloat32Array()
var _frame_label: String = ""
# Tempo de jogo (já com a escala de tempo): as fotos são marcadas por ele, não pelo relógio da parede, porque salvar
# uma foto demora e a íris (0,4 s) anda no tempo de jogo.
var _game_time: float = 0.0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		if argument.begins_with("--parte="):
			_part = argument.trim_prefix("--parte=")
		if argument == "--medir":
			_measure_only = true
		if argument.begins_with("--espera="):
			_wait_before_click = float(argument.trim_prefix("--espera="))
	if ShotGuard.refuses(_shots) and not _measure_only:
		get_tree().quit(2)
		return
	if not _measure_only:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	JamSave.persist = false
	get_tree().create_timer(110.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _process(delta: float) -> void:
	_game_time += delta
	if _logging:
		_frames.append(delta * 1000.0)


func _log_start(label: String) -> void:
	_frame_label = label
	_frames = PackedFloat32Array()
	_logging = true


func _log_stop() -> void:
	_logging = false
	if _frames.is_empty():
		return
	var total: float = 0.0
	var worst: float = 0.0
	var over: int = 0
	for ms: float in _frames:
		total += ms
		worst = maxf(worst, ms)
		if ms > 33.0:
			over += 1
	var slow: PackedStringArray = PackedStringArray()
	for i: int in _frames.size():
		if _frames[i] > 20.0:
			slow.append("#%d=%.0f" % [i, _frames[i]])
	print("[quadros] %s: %d quadros, média %.1f ms, pior %.1f ms, acima de 33 ms: %d; acima de 20 ms: %s" % [
			_frame_label, _frames.size(), total / float(_frames.size()), worst, over, ", ".join(slow)])


func _play() -> void:
	if _part == "tudo" or _part == "titulo":
		await _part_title()
	if _part == "tudo" or _part == "transicao":
		await _part_transition()
	_finish("fotos: %d" % _count, 0)


# O título sozinho, fotografado por instante desde que apareceu.
func _part_title() -> void:
	_title = TitleScreen.new()
	_title.name = "Title"
	add_child(_title)
	_log_start("título entrando e parado")
	var t0: float = _game_time
	for step: Array in [[0.25, "01-entrada-0s25"], [0.65, "02-letras-caindo-0s65"], [1.0, "03-letras-pousando-1s0"],
			[1.5, "04-botoes-subindo-1s5"], [2.6, "05-tudo-no-lugar-2s6"]]:
		await _until(t0, float(step[0]))
		_shot(str(step[1]))
	# Foco por teclado: Para baixo vai ao botão de som.
	_key(KEY_DOWN)
	await _wait(0.3)
	_shot("06-foco-no-som")
	_key(KEY_UP)
	await _wait(0.3)
	_shot("07-foco-no-jogar")
	# O brilho do nome (o 1º vem em ~2,3 s; espera até pegá-lo a meio caminho).
	await _wait(5.2)
	_shot("08-brilho-passando")
	await _wait(0.25)
	_shot("09-brilho-passando-2")
	_log_stop()
	_title.queue_free()
	await get_tree().process_frame


# O jogo de verdade: título, clique, íris fechando, tela de carregamento (se aparecer) e íris abrindo.
func _part_transition() -> void:
	# O Main só mostra o título quando é a cena atual: a sonda sai do caminho (vira filha da raiz) e a Main entra
	# pelo change_scene, como no jogo.
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_packed(load(MAIN_SCENE) as PackedScene)
	await get_tree().process_frame
	await get_tree().process_frame
	_main = get_tree().current_scene
	await _wait(_wait_before_click)
	var title: TitleScreen = _main.get(&"title") as TitleScreen
	_shot("10-titulo-antes-do-clique")
	_print_memory("com o título na tela")
	if not _measure_only:
		Engine.time_scale = 0.2
	var t1: float = _game_time
	_log_start("clique, íris e sala 1")
	title.begin()
	for step: Array in [[0.1, "11-iris-0s1"], [0.2, "12-iris-0s2"], [0.3, "13-iris-0s3"], [0.45, "14-iris-fechada"],
			[0.75, "15-iris-abrindo-no-jogo"], [1.15, "16-jogo"]]:
		await _until(t1, float(step[0]))
		_shot(str(step[1]))
	_log_stop()
	Engine.time_scale = 1.0
	await _wait(1.0)
	_print_memory("na sala 1, 1 s depois do clique (título e carregamento já soltos)")
	_main.queue_free()
	await get_tree().process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		_title._unhandled_input(event)


func _until(t0: float, seconds: float) -> void:
	while _game_time - t0 < seconds:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	if _measure_only:
		return
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)


# Memória de textura na placa (MB) segundo o motor: o título guarda 4 camadas de 2112 x 1188 e as solta ao entrar no jogo.
func _print_memory(label: String) -> void:
	print("[memoria] textura na placa %s: %.1f MB" % [label,
			float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576.0])
