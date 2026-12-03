extends Node
## Sonda de fotos da pausa limpa (polimento, item 8; [2] Programador de UI e HUD, 01/12/2026).
## Abre o jogo de verdade (Main), limpa a sala 1, escolhe a carta 1 e fotografa o brilho da carta escolhida e a vaga acesa.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/ui_vaga_brilho_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/oferta-cartas/rodada-7-brilho

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/oferta-cartas/sonda-brilho"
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
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	var hud: CombatHud = _main.get(&"hud")
	await _wait(2.0)
	run.room.room_cleared.emit({"on_time": false})
	var waited: float = 0.0
	while not screen.is_open() and waited < 4.0:
		await _wait(0.1)
		waited += 0.1
	await _wait(1.0)
	_shot("01-oferta-antes-de-escolher")
	screen.choose(0)
	await _wait(0.2)
	_shot("02-brilho-da-carta-escolhida-0-2s")
	await _wait(0.9)
	var slots: CardSlots = hud.get(&"_card_slots")
	for slot: StringName in [&"attack", &"special", &"dodge"]:
		slots.light(slot)
	await get_tree().process_frame
	await get_tree().process_frame
	_shot("03-vaga-acesa")
	_finish("fotos: %d" % _count, 0)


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
