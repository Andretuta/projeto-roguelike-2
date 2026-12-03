extends Node
## Mede a posicao real do pe do heroi em pixels na tela em cada quadro da corrida
## em linha reta (se) e do ataque1 completo (q0..q7), sem travar o physics_process com fotos.

const MAIN_SCENE: String = "res://scenes/main.tscn"

class StraightInput:
	extends HeroInputSource
	var move_dir: Vector2 = Vector2.ZERO
	var trigger_attack: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.move = move_dir
		inp.aim = move_dir
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		return inp

var _main: Node = null
var _room: CombatRoom = null
var _hero: Hero = null
var _sprite: ActorSprite = null
var _input: StraightInput = StraightInput.new()
var _out_json: String = ""
var _phase: String = "wait"
var _phase_t: float = 0.0
var _attack_seen: bool = false
var _samples: Array[Dictionary] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_json = arg.trim_prefix("--out=")
	if _out_json == "":
		print("[mede_pe] faltou --out")
		get_tree().quit(2)
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(25.0).timeout.connect(func() -> void: _done("TIMEOUT"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	_room.world.hold_enemies(9999.0)
	var scenery: RoomScenery = _room.world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(0.4).timeout
	_hero = _room.world.hero
	_sprite = _hero.get(&"_sprite") as ActorSprite
	_hero.input_source = _input
	var start_spot: Vector2 = _room.world.clamp_to_floor(_room.world.size * Vector2(0.18, 0.50), 1.0)
	_hero.ground_pos = start_spot
	_room.world.camera.snap_to(_hero.position)
	await get_tree().create_timer(0.1).timeout

	_phase = "corrida"
	_phase_t = 0.0
	_input.move_dir = Vector2(1.0, 0.0) # linha reta no piso (direcao se na tela)


func _physics_process(delta: float) -> void:
	if _phase == "wait" or _phase == "done" or _hero == null or _sprite == null:
		return
	_phase_t += delta
	var reg: Rect2 = _sprite.region_rect
	var ct: Transform2D = get_viewport().get_canvas_transform()
	var gp: Vector2 = _hero.global_position
	var sp: Vector2 = ct * gp
	var sc: Vector2 = ct.get_scale()
	_samples.append({
		"phase": _phase,
		"t": snappedf(_phase_t, 0.0001),
		"state": int(_hero.state),
		"ground_u": [snappedf(_hero.ground_pos.x, 0.001), snappedf(_hero.ground_pos.y, 0.001)],
		"world_pivot_px": [snappedf(gp.x, 0.01), snappedf(gp.y, 0.01)],
		"screen_pivot_px": [snappedf(sp.x, 0.01), snappedf(sp.y, 0.01)],
		"cam_scale": [snappedf(sc.x, 0.001), snappedf(sc.y, 0.001)],
		"region": [reg.position.x, reg.position.y, reg.size.x, reg.size.y],
		"offset": [snappedf(_sprite.offset.x, 0.01), snappedf(_sprite.offset.y, 0.01)],
		"flip_h": _sprite.flip_h,
		"tex_size": [_sprite.texture.get_width(), _sprite.texture.get_height()] if _sprite.texture != null else [0, 0],
	})

	if _phase == "corrida" and _phase_t >= 0.80:
		_phase = "ataque1"
		_phase_t = 0.0
		_attack_seen = false
		_input.move_dir = Vector2(1.0, 0.0)
		_input.trigger_attack = true
	elif _phase == "ataque1":
		if int(_hero.state) == int(Hero.State.ATTACK):
			_attack_seen = true
		if (_attack_seen and int(_hero.state) != int(Hero.State.ATTACK)) or _phase_t >= 0.60:
			_phase = "done"
			_input.move_dir = Vector2.ZERO
			_save_and_quit()


func _save_and_quit() -> void:
	var out_abs: String = ProjectSettings.globalize_path(_out_json)
	var payload: Dictionary = {
		"driver": RenderingServer.get_current_rendering_driver_name(),
		"viewport": [get_viewport().size.x, get_viewport().size.y],
		"tex_size": [_sprite.texture.get_width(), _sprite.texture.get_height()] if _sprite.texture != null else [0, 0],
		"samples": _samples,
	}
	var f: FileAccess = FileAccess.open(out_abs, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, " "))
		f.close()
	print("[mede_pe] OK samples=%d tex=%s driver=%s" % [_samples.size(), str(payload["tex_size"]), str(payload["driver"])])
	_done("OK")


func _done(reason: String) -> void:
	print("[mede_pe] FIM: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
