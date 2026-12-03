extends Node
## Fotos do botão de sugestões nas 3 telas ([2] Programador de UI e HUD, 03/12/2026): o menu do título (com o item "Sugestões" em foco e
## sem foco), a tela de morte e a final (com o botão e com ele escolhido pelo teclado). A URL de exemplo (https://example.com/formulario)
## só existe aqui, injetada na memória: nunca é gravada em jam.json; o abridor é falso (nenhum navegador abre). Sempre sem janela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 ##       res://tests/playtest/botao_sugestoes_fotos.tscn -- --sem-titulo --seed=3 --start-floor=2 --shots=res://production/qa/evidence/botao-sugestoes/rodada-1
##   --sem-link: com a URL vazia (prova de que o botão não aparece em lugar nenhum).

const MAIN_SCENE: String = "res://scenes/main.tscn"
const EXAMPLE_URL: String = "https://example.com/formulario"

var _shots: String = "res://production/qa/evidence/botao-sugestoes/sonda"
var _count: int = 0
var _opened: Array[String] = []
var _title: TitleScreen = null
var _screens: RunScreens = null


func _ready() -> void:
	var with_link: bool = true
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		if argument == "--sem-link":
			with_link = false
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	JamSave.persist = false
	var jam: Dictionary = GameData.load_json(GameData.JAM_PATH)
	jam["feedback_url"] = EXAMPLE_URL if with_link else ""
	GameData._parsed[GameData.JAM_PATH] = jam
	FeedbackLink.opener = func(target: String) -> void: _opened.append(target)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	# 1. o menu do título
	_title = TitleScreen.new()
	_title.name = "Title"
	add_child(_title)
	await _wait(3.4)
	await _shot("01-titulo-sem-foco-no-botao")
	_key(KEY_DOWN)
	_key(KEY_DOWN)
	await _wait(0.4)
	await _shot("02-titulo-foco-em-sugestoes")
	_key(KEY_ENTER)
	await _wait(0.2)
	print("[sonda] titulo: item=%s abridos=%s comecou=%s" % [str(_title.feedback_item() != null), str(_opened), str(_title.has_begun())])
	_title.queue_free()
	await get_tree().process_frame
	# 2. a tela de morte e a final, as de verdade, por cima do jogo de verdade (precisa de --sem-titulo --start-floor=2 --seed=3)
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(main)
	await _wait(1.5)
	main.get(&"room").world.hold_enemies(9999.0)
	_screens = main.get(&"screens")
	_screens.show_death(4381, 4382, "hist.morte.03", 0.25, 0.0)
	await _wait(2.1)
	await _shot("03-morte")
	_action(&"ui_down")
	await _wait(0.2)
	await _shot("04-morte-botao-escolhido")
	_screens.hide_screens(0.05)
	await _wait(0.4)
	_screens.show_final(4382, true)
	await _wait(3.6)
	await _shot("05-final")
	_action(&"ui_down")
	await _wait(0.2)
	await _shot("06-final-botao-escolhido")
	_action(&"ui_accept")
	print("[sonda] final: botao=%s abridos=%s" % [str(_screens.feedback_button().visible), str(_opened)])
	_finish("fotos: %d" % _count, 0)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		_title._unhandled_input(event)


func _action(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_screens._unhandled_input(event)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	FeedbackLink.opener = Callable()
	get_tree().quit(code)
