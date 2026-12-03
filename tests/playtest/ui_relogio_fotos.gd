extends Node
## Fotos do relógio "Na hora" no HUD ([2] Programador de UI e HUD): o jogo de verdade, o relógio da sala andando, e depois o relógio
## empurrado para 44 s (dentro da meta, ciano) e 47 s (fora, apagado).
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/ui_relogio_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/relogio-na-hora/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/relogio-na-hora/sonda-real"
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
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	await _wait(7.0)
	var room: CombatRoom = run.room
	print("[sonda] sala=%s tem_relogio=%s meta=%.0f relogio=%.1f" % [room.room_id, room.has_clock(), room.par_seconds(), room.clock_seconds()])
	_shot("01-relogio-andando")
	room.world.set(&"_clock", 44.0)
	await _wait(0.3)
	print("[sonda] na_hora=%s" % room.is_on_time())
	_shot("02-dentro-da-meta")
	room.world.set(&"_clock", 47.0)
	await _wait(0.3)
	print("[sonda] na_hora=%s" % room.is_on_time())
	_shot("03-fora-da-meta")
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
