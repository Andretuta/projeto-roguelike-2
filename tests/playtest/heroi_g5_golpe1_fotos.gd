extends Node
## Prova em foto do G5, rodada 2: o golpe 1 INTEIRO (ataque1: preparo q0 q1 q2 e ativo q3 q4 q5 q6) do herói
## nas 8 direções do mouse, dentro do jogo real, com a luz da sala e uma seta da mira no chão. Sem janela:
##   python tools/run_hidden.py --timeout 180 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/heroi_g5_golpe1_fotos.tscn -- --shots=res://production/qa/evidence/heroi-g5-preparo/rodada-2/quadros
## Grava <direção>_q<N>.png (1280x720) e, no log, onde o pé do herói está na tela (para recortar e ampliar).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const LAST_Q: int = 6
const EIGHT_DIRS: Array[Dictionary] = [
	{"id": "1-L", "screen": Vector2(1.0, 0.0)},
	{"id": "2-SE", "screen": Vector2(1.0, 1.0)},
	{"id": "3-S", "screen": Vector2(0.0, 1.0)},
	{"id": "4-SO", "screen": Vector2(-1.0, 1.0)},
	{"id": "5-O", "screen": Vector2(-1.0, 0.0)},
	{"id": "6-NO", "screen": Vector2(-1.0, -1.0)},
	{"id": "7-N", "screen": Vector2(0.0, -1.0)},
	{"id": "8-NE", "screen": Vector2(1.0, -1.0)},
]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


## Seta da mira por cima da tela, saindo do pé do herói na direção do mouse (na tela).
class AimArrow extends Control:
	var origin: Vector2 = Vector2.ZERO
	var dir: Vector2 = Vector2.ZERO

	func _draw() -> void:
		if dir == Vector2.ZERO:
			return
		var tail: Vector2 = origin + dir * 38.0
		var tip: Vector2 = origin + dir * 118.0
		var side: Vector2 = Vector2(-dir.y, dir.x)
		var color: Color = Color(1.0, 0.92, 0.1, 0.95)
		draw_line(tail, tip, color, 3.0)
		draw_colored_polygon(PackedVector2Array([tip + dir * 12.0, tip + side * 8.0, tip - side * 8.0]), color)


var _shots: String = "res://production/qa/evidence/heroi-g5-preparo/rodada-2/quadros"
var _room: CombatRoom = null
var _input: FakeInput = null
var _arrow: AimArrow = null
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
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_arrow = AimArrow.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_arrow)
	get_tree().create_timer(150.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	var hero: Hero = _room.hero
	var sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	await _wait_frames(3)
	var step: float = 1.0 / 60.0
	var missing: int = 0
	for entry: Dictionary in EIGHT_DIRS:
		var label: String = str(entry["id"])
		var screen_dir: Vector2 = (entry["screen"] as Vector2).normalized()
		var ground_dir: Vector2 = Iso.to_ground((entry["screen"] as Vector2) * 100.0).normalized()
		hero.ground_pos = Vector2(15.0, 10.0)
		_input.next.aim = ground_dir
		_input.next.attack_pressed = true
		var wanted: int = 0
		for _i: int in 80:
			_room.world.step(step)
			var idx: int = sprite.frame_index()
			if hero.state == Hero.State.ATTACK and idx >= wanted:
				if idx > wanted:
					print("[sonda] %s q%d PULADO (foi direto para q%d)" % [label, wanted, idx])
					missing += 1
				var feet: Vector2 = sprite.get_global_transform_with_canvas().origin
				_arrow.origin = feet
				_arrow.dir = screen_dir
				_arrow.queue_redraw()
				await _wait_frames(2)
				_log_state("%s q%d" % [label, idx], hero, sprite, feet)
				_shot("%s_q%d" % [label, idx])
				wanted = idx + 1
				if idx >= LAST_Q:
					break
			_input.next.aim = ground_dir
		if wanted <= LAST_Q:
			print("[sonda] %s FALTOU chegar a q%d (parou em q%d)" % [label, LAST_Q, wanted - 1])
			missing += 1
		# Termina o ataque e deixa o combo vencer, para o próximo sempre ser o ataque1.
		for _j: int in 110:
			_room.world.step(step)
	_finish("fotos: %d faltas: %d" % [_count, missing], 0 if missing == 0 else 4)


func _log_state(label: String, hero: Hero, sprite: ActorSprite, feet: Vector2) -> void:
	var tex_name: String = sprite.texture.resource_path.get_file() if sprite.texture != null else "null"
	print("[sonda] %s | state=%d anim=%s q=%d flip=%s lit=%s tex=%s pe_na_tela=(%.1f,%.1f)" % [
		label, int(hero.state), sprite.animation_name(), sprite.frame_index(),
		str(sprite.flip_h), str(sprite.is_lit()), tex_name, feet.x, feet.y])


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
