extends Node
## Troca do casaco consertado ([2] Artista Técnico, 01/12/2026): fotos no jogo, de perto, frente e costas, de
## cada quadro do combo ataque1 -> ataque2 -> ataque3, da esquiva e da corrida (1 ciclo), com o atlas passado em
## --atlas (só na memória; nenhum arquivo oficial muda). Base: golpe_e4_jogo.gd da etapa 4.
##
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 ##       --rendering-driver opengl3 res://production/qa/tripo-heroi/rodada6-golpes/troca-casaco/ferramentas/casaco_jogo.tscn -- ##       --shots=res://<pasta-nova> --atlas=res://<pasta do atlas> [--perto] [--fases=3,4,5]

const MAIN_SCENE: String = "res://scenes/main.tscn"
const SLOW: float = 0.1
var _phases: Dictionary = {"ataque1": [3, 4, 5], "ataque2": [3, 4, 5], "ataque3": [4, 4, 8], "especial": [4, 4, 8]}
var _keep_phases: bool = false

class AimInput:
	extends HeroInputSource
	var aim_dir: Vector2 = Vector2.ZERO
	var move_dir: Vector2 = Vector2.ZERO
	var trigger_attack: bool = false
	var trigger_dodge: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.move = move_dir
		inp.aim = aim_dir
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		if trigger_dodge:
			inp.dodge_pressed = true
			trigger_dodge = false
		return inp

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _atlas_dir: String = ""
var _lookup: Dictionary = {}  # side -> {Rect2: [anim, k]}
var _input: AimInput = AimInput.new()
var _report: Dictionary = {"lados": {}}
var _close: bool = false
var _close_target: Vector2 = Vector2.ZERO


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--atlas="):
			_atlas_dir = arg.trim_prefix("--atlas=")
		elif arg == "--fases-oficiais":
			_keep_phases = true
		elif arg == "--perto":
			_close = true
	if _shots == "" or ShotGuard.refuses(_shots):
		print("[casaco] RECUSADO: falta --shots ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	var json_path: String = "res://assets/art/characters/char_heroi_atlas_unico.json"
	if _atlas_dir != "":
		json_path = _atlas_dir.path_join("char_heroi_atlas_unico.json")
		if not _inject_atlas(json_path):
			get_tree().quit(3)
			return
	_report["atlas"] = json_path
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	for side: String in ["se", "ne"]:
		var table: Dictionary = {}
		for animation: String in meta["animations"]:
			var k: int = 0
			for rec: Dictionary in meta["animations"][animation][side]:
				table[Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"]))] = [animation, k]
				k += 1
		_lookup[side] = table
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(400.0, true, false, true).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _inject_atlas(json_path: String) -> bool:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	var im_c: Image = Image.load_from_file(_atlas_dir.path_join("char_heroi_atlas_unico.png"))
	var im_n: Image = Image.load_from_file(_atlas_dir.path_join("char_heroi_atlas_unico_n.png"))
	if data.is_empty() or im_c == null or im_n == null:
		print("[casaco] atlas de prévia não carregou")
		return false
	var color: Texture2D = ImageTexture.create_from_image(im_c)
	var normal: Texture2D = ImageTexture.create_from_image(im_n)
	var animations: Dictionary = {}
	var listed: Dictionary = data["animations"]
	for animation: String in listed:
		var sides: Dictionary = {}
		for side: String in listed[animation]:
			var frames: Array = []
			for rec: Dictionary in listed[animation][side]:
				frames.append({
					"region": Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"])),
					"origin": Vector2(float(rec["ox"]), float(rec["oy"])),
				})
			sides[side] = frames
		animations[animation] = sides
	ActorSprite._atlases["heroi"] = {"color": color, "normal": normal, "size": color.get_size(), "animations": animations}
	print("[casaco] atlas de prévia no cache: %s" % str(color.get_size()))
	return true


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(0.6).timeout
	var hero: Hero = world.hero
	hero.input_source = _input
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["perto"] = _close
	for side: String in ["se", "ne"]:
		await _shoot_side(world, hero, side)
	_write_json()
	_finish("OK")


func _place(world: CombatWorld, hero: Hero, dir: Vector2) -> void:
	var spot: Vector2 = world.clamp_to_floor(world.size * Vector2(0.45, 0.55), 1.5)
	hero.ground_pos = spot
	for i: int in world.enemies.size():
		var enemy: Enemy = world.enemies[i]
		enemy.ground_pos = world.clamp_to_floor(world.size * Vector2(0.05 + 0.1 * i, 0.95), 1.0)
	_input.aim_dir = dir
	world.camera.snap_to(hero.position)


func _shoot_side(world: CombatWorld, hero: Hero, side: String) -> void:
	var dir: Vector2 = Vector2(1.0, 0.0) if side == "se" else Vector2(0.0, -1.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_place(world, hero, dir)
	await get_tree().create_timer(0.7).timeout
	world.camera.snap_to(hero.position)
	_close_target = hero.position + Vector2(20.0, -70.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var sprite: ActorSprite = hero.get(&"_sprite")
	var entries: Array = []
	var start_ground: Vector2 = hero.ground_pos
	# idle
	_save(sprite, hero, side, start_ground, entries, true)
	var anims: Dictionary = sprite.get(&"_animations")
	if not _keep_phases:
		for animation: String in _phases:
			if anims.has(animation):
				(anims[animation] as Dictionary)["phases"] = _phases[animation]
	_report["fases"] = {}
	for animation: String in ["ataque1", "ataque2", "ataque3", "especial"]:
		if anims.has(animation):
			_report["fases"][animation] = (anims[animation] as Dictionary).get("phases", [])
	# combo: ataque1 -> ataque2 -> ataque3, o próximo pedido assim que o anterior termina
	Engine.time_scale = SLOW
	var started: int = 1
	_input.trigger_attack = true
	var was_attacking: bool = false
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await RenderingServer.frame_post_draw
		var attacking: bool = int(hero.state) == int(Hero.State.ATTACK)
		if attacking:
			was_attacking = true
		elif was_attacking:
			was_attacking = false
			if started >= 3:
				_save(sprite, hero, side, start_ground, entries, false)
				break
			_input.trigger_attack = true
			started += 1
		_save(sprite, hero, side, start_ground, entries, false)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.6).timeout
	# esquiva
	_place(world, hero, dir)
	await get_tree().create_timer(0.7).timeout
	world.camera.snap_to(hero.position)
	await RenderingServer.frame_post_draw
	start_ground = hero.ground_pos
	_close_target = hero.position + Vector2(20.0, -70.0)
	Engine.time_scale = SLOW
	_input.trigger_dodge = true
	var seen: bool = false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		await RenderingServer.frame_post_draw
		_close_target = hero.position + Vector2(20.0, -70.0)
		var dodging: bool = int(hero.state) == int(Hero.State.DODGE)
		if dodging:
			seen = true
		elif seen:
			break
		_save(sprite, hero, side, start_ground, entries, false)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.6).timeout
	# corrida: um ciclo inteiro
	_place(world, hero, dir)
	await get_tree().create_timer(0.7).timeout
	world.camera.snap_to(hero.position)
	await RenderingServer.frame_post_draw
	start_ground = hero.ground_pos
	Engine.time_scale = SLOW
	_input.move_dir = dir
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		await RenderingServer.frame_post_draw
		_close_target = hero.position + Vector2(20.0, -70.0)
		_save(sprite, hero, side, start_ground, entries, false)
		var vistos: int = 0
		for rec: Dictionary in entries:
			if rec["animacao"] == "corrida":
				vistos += 1
		if vistos >= 10:
			break
	_input.move_dir = Vector2.ZERO
	Engine.time_scale = 1.0
	_report["lados"][side] = entries
	await get_tree().create_timer(0.5).timeout


func _save(sprite: ActorSprite, hero: Hero, side: String, start_ground: Vector2, entries: Array, force: bool) -> void:
	var hit: Variant = (_lookup[side] as Dictionary).get(sprite.region_rect, null)
	if hit == null:
		return
	var animation: String = hit[0]
	var k: int = hit[1]
	var key: String = "%s-%s-q%d" % [side, animation, k]
	for rec: Dictionary in entries:
		if rec["chave"] == key and not force:
			return
	var rec: Dictionary = {
		"chave": key, "animacao": animation, "quadro": k, "estado": int(hero.state),
		"ground_u": [snappedf(hero.ground_pos.x, 0.0001), snappedf(hero.ground_pos.y, 0.0001)],
		"avanco_u": snappedf((hero.ground_pos - start_ground).length(), 0.0001),
		"flip_h": sprite.flip_h, "foto": "",
	}
	if force or animation.begins_with("ataque") or animation == "esquiva" or animation == "corrida":
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(_shots).path_join(key + ".png"))
		var ct: Transform2D = get_viewport().get_canvas_transform()
		rec["foto"] = key + ".png"
		rec["pivo_tela_px"] = [snappedf((ct * hero.global_position).x, 0.01), snappedf((ct * hero.global_position).y, 0.01)]
	entries.append(rec)


func _hold_camera() -> void:
	if not _close or _room == null or _room.world == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.zoom = Vector2(2.0, 2.0)
	camera.position = _close_target
	camera.offset = Vector2.ZERO


func _write_json() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("casaco_jogo.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	Engine.time_scale = 1.0
	print("[casaco] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
