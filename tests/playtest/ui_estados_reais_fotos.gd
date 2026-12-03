extends Node
## Fotos dos ícones de estado com o EnemyStatus REAL do Líder (P7a; [2] Programador de UI e HUD): Parado, Lento e
## Ferrugem aplicados pelos métodos do próprio status nos inimigos da sala, o HUD de verdade (camada de ícones), a
## Hora Parada de verdade e a barra do Vigia com um chefe de teste que tem status.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/ui_estados_reais_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/estados-no-inimigo/rodada-6-status-real

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/estados-no-inimigo/sonda-real"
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
	var world: CombatWorld = run.room.world
	var enemies: Array[Enemy] = world.enemies
	var layer: Node = world.get_node_or_null("StatusLayer")
	print("[sonda] camada=%s inimigos=%d" % [layer != null, enemies.size()])
	# O 1º inimigo leva os três estados; os outros, um cada.
	if enemies.size() > 0:
		enemies[0].status.apply_stop(3.0)
		enemies[0].status.apply_slow(0.5, 4.0)
		enemies[0].status.apply_rust(5, run.room.hero, 2.0)
	if enemies.size() > 1:
		enemies[1].status.apply_slow(0.5, 4.0)
	if enemies.size() > 2:
		enemies[2].status.apply_rust(3, run.room.hero, 2.0)
	await _wait(0.9)
	print("[sonda] ícones na camada: %d" % (layer as EnemyStatusLayer).icon_count())
	_shot("01-status-real-nos-inimigos")
	var held: bool = false
	world.time_stop.set_corda(world.time_stop.corda_max())
	world.time_stop.toggle()
	await _wait(0.4)
	held = world.time_stop.is_stopped()
	print("[sonda] hora parada ativa: %s" % held)
	_shot("02-hora-parada-icones-apagados")
	world.time_stop.abort()
	# Barra do Vigia com um chefe de teste que tem EnemyStatus de verdade.
	var boss: Enemy = Enemy.new()
	boss.max_health = 2400.0
	boss.health = 1700.0
	boss.state = Enemy.State.MOVING
	add_child(boss)
	boss.status.apply_stop(3.0)
	boss.status.apply_slow(0.5, 4.0)
	boss.status.apply_rust(4, null, 1.0)
	var bar: BossBar = BossBar.new()
	add_child(bar)
	bar.bind(boss)
	await _wait(0.5)
	_shot("03-barra-do-vigia-status-real")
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
