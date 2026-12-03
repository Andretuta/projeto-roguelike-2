extends Node
## Sonda de fotos do ponteiro do Atirador (Programador de Inimigos e Projéteis, 01/12/2026): as 16 direções do
## desenho 3D em volta do herói, e depois um ponteiro cravado no pilar e um caindo. Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/projetil_ponteiro_fotos.tscn -- --shots=res://production/qa/evidence/projetil-ponteiro/rodada-1

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"

var _shots: String = "res://production/qa/evidence/projetil-ponteiro/sonda"
var _room: CombatRoom = null
var _count: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = {"size_u": [30, 20], "hero_start": [15, 10], "attack_tokens": {"melee": 2, "ranged": 1},
			"token_rest": 0.0, "waves": [], "pillars": [[22, 6]]}
	add_child(_room)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _shoot(at: Vector2, direction: Vector2, speed: float, max_range: float) -> Projectile:
	var shot: Projectile = Projectile.new()
	shot.setup(direction.normalized() * speed, 0.25, 0.0, max_range, 84.0, null)
	shot.configure(&"ponteiro")
	_room.world.add_projectile(shot, at)
	return shot


func _play() -> void:
	await _wait(1.0)
	var hero: Hero = _room.hero
	hero.health = hero.max_health
	var center: Vector2 = Vector2(15.0, 10.0)
	var solo: bool = OS.get_cmdline_user_args().has("--solo")
	# 16 ponteiros quase parados (0,001 U/s) em duas voltas, cada um apontando para um dos 16 ângulos.
	for i: int in (0 if solo else 16):
		var ring: float = 3.0 if i % 2 == 0 else 5.0
		var angle: float = float(i) * TAU / 16.0
		var at: Vector2 = center + Vector2.from_angle(angle + 0.2) * ring
		_shoot(at, Vector2.from_angle(angle), 0.001, 30.0)
	await _wait(0.3)
	if not solo:
		_shot("01-16-direcoes")
	# Um ponteiro que bate no pilar e fica cravado, e um que cai no fim do alcance.
	if not solo:
		_shoot(Vector2(27.0, 6.0), Vector2.LEFT, 10.0, 14.0)
		_shoot(Vector2(8.0, 14.0), Vector2.RIGHT, 10.0, 3.0)
		await _wait(0.55)
		_shot("02-cravado-e-caindo")
	# Voando de verdade (6 U/s) em 8 direções do chão, para ver o corpo alinhado com o rastro.
	for i: int in 8:
		var angle: float = float(i) * TAU / 8.0
		var from: Vector2 = Vector2(15.0, 10.0) + Vector2.from_angle(angle) * 1.5
		_shoot(from, Vector2.from_angle(angle), 6.0, 5.0)
	await _wait(0.25)
	_shot("03-voando-8-direcoes")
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
	get_tree().quit(code)
