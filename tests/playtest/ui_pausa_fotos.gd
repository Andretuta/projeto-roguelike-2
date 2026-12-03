extends Node
## Sonda de fotos da pausa limpa (polimento, item 8; [2] Programador de UI e HUD, 01/12/2026).
## Abre o jogo de verdade (Main), mostra a abertura ("Dia 4.381."), aperta a pausa, solta a pausa e fotografa os 3 momentos.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_pausa_fotos.tscn -- --sem-titulo --seed=3 ##       --shots=res://production/qa/evidence/pausa-limpa/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/pausa-limpa/sonda"
var _main: Node = null
var _count: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var screens: RunScreens = _main.get(&"screens")
	await _wait(2.0)
	screens.show_opening(4381, "hist.abertura", 8.0)
	await _wait(1.6)
	_shot("01-abertura-sem-pausa")
	_press_pause()
	await _wait(0.5)
	_shot("02-pausa-com-abertura-escondida")
	_press_pause()
	await _wait(0.4)
	_shot("03-pausa-solta-abertura-volta")
	_finish("fotos: %d" % _count, 0)


func _press_pause() -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"pause"
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
