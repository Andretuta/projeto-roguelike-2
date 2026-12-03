extends Node
## Fotos dos números de dano flutuantes ([2] Programador de UI e HUD): o jogo de verdade, 3 inimigos da sala 1 levando
## um golpe de cada tipo (comum, 3º golpe, eco, Ferrugem, Estilhaço, Tempo Guardado, Estalo) e os ícones de estado juntos.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_numeros_dano_fotos.tscn -- --sem-titulo --seed=3 ##       --shots=res://production/qa/evidence/numeros-de-dano/rodada-2

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/numeros-de-dano/sonda"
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


func _hit(enemy: Enemy, damage: float, kind: StringName = Strike.KIND_ATTACK, tag: StringName = &"", echo: bool = false, combo: int = -1) -> void:
	var strike: Strike = Strike.new()
	strike.damage = damage
	strike.kind = kind
	strike.tag = tag
	strike.is_echo = echo
	strike.combo_index = combo
	enemy.take_hit(strike)


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	await _wait(4.5)
	var enemies: Array[Enemy] = run.room.world.enemies
	for enemy: Enemy in enemies:
		enemy.max_health = 100000.0
		enemy.health = 100000.0
	print("[sonda] inimigos=%d atlas_digitos=%s" % [enemies.size(), DigitAtlas.is_baked()])
	enemies[0].status.apply_stop(3.0)
	enemies[0].status.apply_slow(0.5, 4.0)
	enemies[0].status.apply_rust(5, run.room.hero, 2.0)
	enemies[1].status.apply_rust(3, run.room.hero, 2.0)
	# Os sete tipos, um a cada 0,09 s, rodando pelos 3 inimigos (como numa luta de verdade), e a foto no meio da subida.
	var plan: Array = [[0, 17.0, &"attack", &"", false, -1], [1, 34.0, &"attack", &"", false, 2], [2, 12.0, &"attack", &"", true, -1],
			[0, 6.0, &"dot", &"", false, -1], [1, 48.0, &"attack", &"estilhaco", false, -1], [2, 55.0, &"attack", &"tempo_guardado", false, -1],
			[0, 120.0, &"special", &"estalo", false, -1]]
	for step: Array in plan:
		_hit(enemies[int(step[0])], float(step[1]), step[2], step[3], bool(step[4]), int(step[5]))
		await _wait(0.09)
	await _wait(0.05)
	_shot("01-os-sete-tipos-em-sequencia")
	await _wait(0.2)
	_shot("02-numeros-subindo-e-sumindo")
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
