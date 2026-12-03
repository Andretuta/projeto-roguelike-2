extends Node
## Sonda de fotos da entrada animada do número nas telas de morte e vitória (pedido do chefe, parte 3, 02/12/2026;
## [2] Programador Líder). A RunScreens de verdade, por cima de uma foto do jogo, em câmera lenta (Engine.time_scale 0,2:
## a foto de cada instante sai com o relógio do jogo, não com o do PC). Sempre sem janela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/fim_fotos.tscn -- --shots=res://production/qa/evidence/fim-animado/rodada-1 [--parte=morte|final|tudo]
##   --medir: só mede o quadro (sem fotos, sem câmera lenta); --sem-animacao: desliga fim.enabled (a tela de antes, para comparar).
## Fotos da morte: 01 a 08 (a entrada do dia antigo e a troca para o novo); da final: 11 a 16.

const GAME_PHOTO: String = "res://production/qa/evidence/hud-animado/rodada-2/a1-vida-100.png"
const DEATH_STEPS: Array = [
	[0.2, "01-morte-0s2-veu"], [0.36, "02-morte-0s36-numero-entrando"], [0.48, "03-morte-0s48"], [0.6, "04-morte-0s6"],
	[0.75, "05-morte-0s75"], [0.88, "06-morte-0s88-quase-pousado"], [0.96, "07-morte-0s96-troca-do-dia"],
	[1.06, "08-morte-1s06-troca"], [1.2, "09-morte-1s2-pousou"], [1.6, "10-morte-1s6-fala"]]
const FINAL_STEPS: Array = [
	[0.6, "11-final-0s6-continua"], [1.3, "12-final-1s3-numero-entrando"], [1.45, "13-final-1s45"], [1.6, "14-final-1s6"],
	[1.8, "15-final-1s8"], [2.2, "16-final-2s2-botao"]]

var _shots: String = "res://production/qa/evidence/fim-animado/sonda"
var _measure_only: bool = false
var _part: String = "tudo"
var _count: int = 0
var _game_time: float = 0.0
var _logging: bool = false
var _frames: PackedFloat32Array = PackedFloat32Array()
var _screens: RunScreens = null


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		if argument.begins_with("--parte="):
			_part = argument.trim_prefix("--parte=")
		if argument == "--medir":
			_measure_only = true
		if argument == "--sem-animacao":
			_switch_off()
	if ShotGuard.refuses(_shots) and not _measure_only:
		get_tree().quit(2)
		return
	if not _measure_only:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	JamSave.persist = false
	get_tree().create_timer(140.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _process(delta: float) -> void:
	_game_time += delta
	if _logging:
		_frames.append(delta * 1000.0)


func _switch_off() -> void:
	var all: Dictionary = GameData.load_json(UiMenuData.DATA_PATH).duplicate(true)
	var fim: Dictionary = UiMenuData.section("fim").duplicate(true)
	fim["enabled"] = false
	all["fim"] = fim
	GameData._parsed[UiMenuData.DATA_PATH] = all


func _play() -> void:
	_add_game_backdrop()
	_screens = RunScreens.new()
	add_child(_screens)
	await get_tree().process_frame
	if not _measure_only:
		Engine.time_scale = 0.2
	_logging = true
	if _part == "morte" or _part == "tudo":
		var t0: float = _game_time
		_screens.show_death(4381, 4382, "hist.morte.03", 0.25, 0.0)
		for step: Array in DEATH_STEPS:
			await _until(t0, float(step[0]))
			_shot(str(step[1]))
		await _until(t0, 2.0)
		_screens.hide_screens(0.1)
		await _until(t0, 2.3)
	if _part == "final" or _part == "tudo":
		var t1: float = _game_time
		_screens.show_final(4382, false)
		for step: Array in FINAL_STEPS:
			await _until(t1, float(step[0]))
			_shot(str(step[1]))
	Engine.time_scale = 1.0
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
	print("[quadros] telas de fim: %d quadros, média %.1f ms, pior %.1f ms, acima de 33 ms: %d" % [
			_frames.size(), total / float(_frames.size()), worst, over])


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


func _until(t0: float, seconds: float) -> void:
	while _game_time - t0 < seconds:
		await get_tree().process_frame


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
