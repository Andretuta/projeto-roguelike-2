extends Node
## Sonda de fotos da tela de carregamento (pedido do chefe, 02/12/2026; [2] Programador Líder).
## A LoadingScreen de verdade, com o progresso GUIADO pela sonda (0%, 50%, 100%; é a única forma de fotografar um
## instante exato, porque o aquecimento real anda na hora que o disco quiser), por cima de uma foto do jogo (para a
## saída mostrar a íris abrindo no jogo). As fotos 01 a 03 são o progresso 0, 50 e 100%; 04 a 06, a saída.
## Sempre sem janela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/carga_fotos.tscn -- --shots=res://production/qa/evidence/carga-animada/rodada-1
##   --medir: só mede o quadro (sem fotos); --sem-conteudo: liga a chave carga.enabled como está, mas sem o herói etc. (não usado)

const GAME_PHOTO: String = "res://production/qa/evidence/hud-animado/rodada-2/a1-vida-100.png"

var _shots: String = "res://production/qa/evidence/carga-animada/sonda"
var _measure_only: bool = false
var _count: int = 0
var _value: float = 0.0
var _screen: LoadingScreen = null
var _screens: RunScreens = null
var _game_time: float = 0.0
var _logging: bool = false
var _frames: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		if argument == "--medir":
			_measure_only = true
	if ShotGuard.refuses(_shots) and not _measure_only:
		get_tree().quit(2)
		return
	if not _measure_only:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	JamSave.persist = false
	get_tree().create_timer(100.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _process(delta: float) -> void:
	_game_time += delta
	if _logging:
		_frames.append(delta * 1000.0)


func get_value() -> float:
	return _value


func _play() -> void:
	_add_game_backdrop()
	# A abertura do jogo ("Dia 4.381.") como a Main a solta: na hora em que a íris começa a abrir, depois do atraso da carga.
	_screens = RunScreens.new()
	add_child(_screens)
	_screen = LoadingScreen.new()
	add_child(_screen)
	_screen.revealing.connect(func() -> void: _screens.show_opening(4381, "hist.abertura", 3.0, _screen.opening_delay()))
	_screen.start(Callable(self, "get_value"))
	_logging = true
	await _wait_until(func() -> bool: return _screen.is_content_visible())
	await _wait(0.45)
	_shot("01-carga-0pct")
	await _wait(0.12)
	_shot("01b-carga-0pct-120ms-depois")
	_value = 0.5
	await _wait(1.0)
	_shot("02-carga-50pct")
	if not _measure_only:
		Engine.time_scale = 0.2
	_value = 1.0
	await _wait_until(func() -> bool: return _screen.shown_progress() >= 0.999)
	var t100: float = _game_time
	# O tique do 100% (0,15 s de brilho dourado): quatro instantes.
	for step: Array in [[0.0, "03a-carga-100pct-tique-0s"], [0.04, "03b-tique-0s04"], [0.08, "03c-tique-0s08"], [0.14, "03d-tique-0s14"]]:
		await _until(t100, float(step[0]))
		_shot(str(step[1]))
	await _wait_until(func() -> bool: return _screen.phase_name() == "HANDED")
	await _until(t100, 0.3)
	_shot("03e-carga-100pct-depois-do-tique")
	var t0: float = _game_time
	_screen.reveal()
	for step: Array in [[0.12, "04-saida-0s12"], [0.2, "05-saida-0s2"], [0.3, "06-saida-0s3"], [0.45, "07-saida-0s45"], [0.7, "08-saida-0s7-titulo-entrando"],
			[1.0, "09-saida-1s0-titulo"]]:
		await _until(t0, float(step[0]))
		_shot(str(step[1]))
	Engine.time_scale = 1.0
	await _wait_until(func() -> bool: return _screen.phase_name() == "DONE")
	_logging = false
	_report()
	_finish("fotos: %d" % _count, 0)


func _report() -> void:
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
	print("[quadros] tela de carregamento: %d quadros, média %.1f ms, pior %.1f ms, acima de 33 ms: %d; acima de 20 ms: %s" % [
			_frames.size(), total / float(_frames.size()), worst, over, ", ".join(slow)])
	print("[memoria] textura na placa com a tela de carregamento no fim: %.1f MB" % [
			float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576.0])


# Uma foto do jogo atrás da tela, para a íris abrir sobre algo.
func _add_game_backdrop() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(GAME_PHOTO))
	var rect: TextureRect = TextureRect.new()
	rect.size = UiMenuData.VIEW
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	if image != null:
		rect.texture = ImageTexture.create_from_image(image)
	layer.add_child(rect)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _until(t0: float, seconds: float) -> void:
	while _game_time - t0 < seconds:
		await get_tree().process_frame


func _wait_until(condition: Callable) -> void:
	var guard: int = 0
	while not bool(condition.call()) and guard < 2000:
		await get_tree().process_frame
		guard += 1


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
