extends Node
## Prova em foto do G5 (preparo do golpe do herói em 8 direções) dentro do jogo real, com a luz da sala.
## Captura o 1º quadro do preparo (ataque1, q0) nas 8 direções do mouse, e a costura do último quadro
## do preparo (q2) para o 1º quadro do ativo (q3) em SE e L. Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/heroi_g5_fotos.tscn -- --shots=res://production/qa/evidence/heroi-g5-preparo/rodada-1

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const EIGHT_DIRS: Array[Dictionary] = [
	{"id": "01-L", "screen": Vector2(1.0, 0.0)},
	{"id": "02-SE", "screen": Vector2(1.0, 1.0)},
	{"id": "03-S", "screen": Vector2(0.0, 1.0)},
	{"id": "04-SO", "screen": Vector2(-1.0, 1.0)},
	{"id": "05-O", "screen": Vector2(-1.0, 0.0)},
	{"id": "06-NO", "screen": Vector2(-1.0, -1.0)},
	{"id": "07-N", "screen": Vector2(0.0, -1.0)},
	{"id": "08-NE", "screen": Vector2(1.0, -1.0)},
]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


var _shots: String = "res://production/qa/evidence/heroi-g5-preparo/sonda"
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
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	var hero: Hero = _room.hero
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	await _wait_frames(3)
	var step: float = 1.0 / 60.0
	for entry: Dictionary in EIGHT_DIRS:
		var label: String = str(entry["id"])
		var ground_dir: Vector2 = Iso.to_ground((entry["screen"] as Vector2) * 100.0).normalized()
		hero.ground_pos = Vector2(15.0, 10.0)
		_input.next.aim = ground_dir
		_input.next.attack_pressed = true
		_room.world.step(step)
		await _wait_frames(2)
		_log_state(label, hero, sprite)
		_shot(label)
		# Em SE e L, captura também o último quadro do preparo (q2) e o 1º quadro do ativo (q3).
		if label == "02-SE" or label == "01-L":
			var tag: String = "SE" if label == "02-SE" else "L"
			var prefix: String = "09" if label == "02-SE" else "11"
			var next_prefix: String = "10" if label == "02-SE" else "12"
			var got_q2: bool = false
			var got_q3: bool = false
			for _i: int in 40:
				_room.world.step(step)
				var idx: int = sprite.frame_index()
				if not got_q2 and hero.state == Hero.State.ATTACK and idx == 2:
					await _wait_frames(2)
					_log_state("%s-%s-preparo-q2" % [prefix, tag], hero, sprite)
					_shot("%s-%s-preparo-q2" % [prefix, tag])
					got_q2 = true
				elif got_q2 and not got_q3 and hero.state == Hero.State.ATTACK and idx == 3:
					await _wait_frames(2)
					_log_state("%s-%s-ativo-q3" % [next_prefix, tag], hero, sprite)
					_shot("%s-%s-ativo-q3" % [next_prefix, tag])
					got_q3 = true
					break
		# Termina o ataque e deixa o combo vencer para o próximo sempre ser ataque1.
		for _j: int in 60:
			_room.world.step(step)
	_finish("fotos: %d" % _count, 0)


func _log_state(label: String, hero: Hero, sprite: ActorSprite) -> void:
	var tex_name: String = sprite.texture.resource_path.get_file() if sprite.texture != null else "null"
	var norm: Texture2D = sprite._material.get_shader_parameter("normal_tex") as Texture2D
	var norm_name: String = norm.resource_path.get_file() if norm != null else "null"
	print("[sonda] %s | state=%d anim=%s q=%d flip=%s lit=%s tex=%s norm=%s" % [
		label, int(hero.state), sprite.animation_name(), sprite.frame_index(),
		str(sprite.flip_h), str(sprite.is_lit()), tex_name, norm_name])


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
