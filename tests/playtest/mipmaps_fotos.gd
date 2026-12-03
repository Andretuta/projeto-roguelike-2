extends Node
## Foto antes x depois de tirar os mipmaps dos atlas de boneco (production/orcamento-cenario-3d.md, 3.1): o herói
## (idle e preparo do golpe) e o Atirador, 1 quadro cada, dentro do jogo e com a luz da sala, sempre a mesma
## sequência de passos para as duas rodadas ficarem idênticas. Sem janela na tela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/mipmaps_fotos.tscn -- --shots=res://production/qa/evidence/mipmaps-bonecos/antes

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


var _shots: String = "res://production/qa/evidence/mipmaps-bonecos/sonda"
var _room: CombatRoom = null
var _input: FakeInput = null
var _count: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = {
		"size_u": [30, 20],
		"hero_start": [15, 10],
		"attack_tokens": {"melee": 1, "ranged": 1},
		"token_rest": 0.0,
		"waves": [],
	}
	add_child(_room)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	var hero: Hero = _room.hero
	await _wait_frames(3)
	var enemies: Dictionary = GameData.load_json("res://assets/data/combat_enemies.json")["enemies"]
	var shooter: RangedEnemy = (load(str((enemies["atirador_ponteiros"] as Dictionary)["scene"])) as PackedScene).instantiate()
	shooter.setup(&"atirador_ponteiros", enemies["atirador_ponteiros"], 0.0)
	_room.world.add_enemy(shooter, Vector2(19.0, 10.0))
	var step: float = 1.0 / 60.0
	for _i: int in 12:
		_room.world.step(step)
	await _wait_frames(2)
	print("[sonda] idle: heroi tex=%s atirador tex=%s" % [_tex_name(hero), _tex_name(shooter)])
	_shot("1-idle-heroi-e-atirador")
	# O preparo do golpe do herói (atlas de preparo, mira para a direita), quadro 1.
	_input.next.aim = Iso.to_ground(Vector2(1.0, 0.0) * 100.0).normalized()
	_input.next.attack_pressed = true
	_room.world.step(step)
	await _wait_frames(2)
	print("[sonda] preparo: heroi tex=%s" % _tex_name(hero))
	_shot("2-preparo-heroi")
	_finish("fotos: %d" % _count, 0)


func _tex_name(node: Node) -> String:
	var sprite: ActorSprite = node.get_node_or_null(^"Sprite") as ActorSprite
	return sprite.texture.resource_path.get_file() if sprite != null and sprite.texture != null else "null"


func _wait_frames(n: int) -> void:
	for _i: int in n:
		await get_tree().process_frame


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
