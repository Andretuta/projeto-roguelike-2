extends Node
## Sonda de fotos dos ícones de estado (P7a; [2] Programador de UI e HUD). Abre o jogo de verdade (Main), pega os
## inimigos da sala 1 e liga os ícones a um DUBLÊ do EnemyStatus (o do Líder ainda não existe no código), com
## Parado, Lento e Ferrugem 1 a 5; depois põe um status no Vigia de mentira da BossBar. Quando o EnemyStatus real
## chegar, trocar o dublê por enemy.status e repetir.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/ui_estados_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/estados-no-inimigo/rodada-4

const MAIN_SCENE: String = "res://scenes/main.tscn"
const StatusDouble: GDScript = preload("res://tests/unit/status_double.gd")

var _shots: String = "res://production/qa/evidence/estados-no-inimigo/sonda"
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
	await _wait(4.5)
	var enemies: Array[Enemy] = run.room.world.enemies
	var combos: Array = [[[&"parado", 1, 1.5]], [[&"lento", 1, 3.0]], [[&"ferrugem", 3, 4.0]],
			[[&"parado", 1, 1.5], [&"lento", 1, 3.0], [&"ferrugem", 5, 4.0]]]
	var doubles: Array = []
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	run.room.world.add_child(layer)
	for index: int in mini(enemies.size(), combos.size()):
		var status: RefCounted = StatusDouble.new()
		layer.watch_with(enemies[index], status)
		for entry: Array in combos[index]:
			status.apply(entry[0], entry[1], entry[2])
		# Metade do tempo já passou, para o arco aparecer pela metade.
		status.tick(float((combos[index][0] as Array)[2]) * 0.4)
		doubles.append(status)
	print("[sonda] inimigos com ícone: %d de %d" % [doubles.size(), enemies.size()])
	await _wait(0.4)
	_shot("01-icones-nos-inimigos")
	if not doubles.is_empty():
		(doubles[doubles.size() - 1] as RefCounted).pulsed.emit(5, 8.0)
		await get_tree().process_frame
		_shot("02-pulso-da-ferrugem")
		(doubles[doubles.size() - 1] as RefCounted).paused = true
		await _wait(0.3)
		_shot("03-hora-parada-icones-apagados")
	# Barra do Vigia, com um chefe de mentira.
	var boss: Enemy = Enemy.new()
	boss.max_health = 2400.0
	boss.health = 1700.0
	boss.state = Enemy.State.MOVING
	add_child(boss)
	var boss_status: RefCounted = StatusDouble.new()
	boss_status.apply(&"parado", 1, 1.5)
	boss_status.apply(&"lento", 1, 3.0)
	boss_status.apply(&"ferrugem", 4, 4.0)
	boss_status.tick(0.6)
	var bar: BossBar = BossBar.new()
	add_child(bar)
	bar.bind(boss)
	var icons: EnemyStatusIcons = EnemyStatusIcons.new()
	icons.position = Vector2(BossBar.BAR.end.x + 28.0, BossBar.BAR.position.y + BossBar.BAR.size.y * 0.5)
	(bar.get(&"_root") as Control).add_child(icons)
	icons.bind(boss_status, "chefe")
	await _wait(0.5)
	_shot("04-barra-do-vigia")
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
