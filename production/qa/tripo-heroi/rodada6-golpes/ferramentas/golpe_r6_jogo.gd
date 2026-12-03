extends Node
## Rodada 6 ([2] Artista Técnico, 01/12/2026): fotos do ataque1 no jogo de verdade, de frente (se) e de
## costas (ne), uma por quadro do golpe, com um inimigo na frente para o acerto. Com --atlas=<pasta>
## o atlas de PRÉVIA (oficial + ataque1 novo) entra no cache do ActorSprite antes de o herói nascer:
## nenhum arquivo oficial muda. Sem --atlas, fotografa o atlas oficial (a 5b), para comparar.
## Também grava a posição do herói (chão e tela) em cada foto, para medir o pé no mundo.
##
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://production/qa/tripo-heroi/rodada6-golpes/ferramentas/golpe_r6_jogo.tscn -- \
##       --shots=res://production/qa/tripo-heroi/rodada6-golpes/<pasta-nova> [--atlas=res://.../atlas_previa]

const MAIN_SCENE: String = "res://scenes/main.tscn"
const OFFICIAL_JSON: String = "res://assets/art/characters/char_heroi_atlas_unico.json"
const SLOW: float = 0.1

class AimInput:
	extends HeroInputSource
	var aim_dir: Vector2 = Vector2.ZERO
	var trigger_attack: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.move = Vector2.ZERO
		inp.aim = aim_dir
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		return inp

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _atlas_dir: String = ""
var _regions: Dictionary = {}  # "se"/"ne" -> Array[Rect2] do ataque1
var _input: AimInput = AimInput.new()
var _report: Dictionary = {"lados": {}}
var _close: bool = false  # --perto: câmera parada em zoom 2x no ponto de partida do herói
var _close_target: Vector2 = Vector2.ZERO


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--atlas="):
			_atlas_dir = arg.trim_prefix("--atlas=")
		elif arg == "--perto":
			_close = true
	if _shots == "" or ShotGuard.refuses(_shots):
		print("[r6] RECUSADO: falta --shots ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	var json_path: String = OFFICIAL_JSON
	if _atlas_dir != "":
		json_path = _atlas_dir.path_join("char_heroi_atlas_unico.json")
		if not _inject_atlas(json_path):
			get_tree().quit(3)
			return
	_report["atlas"] = json_path
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	for side: String in ["se", "ne"]:
		var list: Array[Rect2] = []
		for rec: Dictionary in meta["animations"]["ataque1"][side]:
			list.append(Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"])))
		_regions[side] = list
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(100.0, true, false, true).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


# Mesmo formato de ActorSprite._load_atlas, lido de fora do jogo (Image.load_from_file, sem importar).
func _inject_atlas(json_path: String) -> bool:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	var im_c: Image = Image.load_from_file(_atlas_dir.path_join("char_heroi_atlas_unico.png"))
	var im_n: Image = Image.load_from_file(_atlas_dir.path_join("char_heroi_atlas_unico_n.png"))
	if data.is_empty() or im_c == null or im_n == null:
		print("[r6] atlas de prévia não carregou")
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
	print("[r6] atlas de prévia no cache: %s" % str(color.get_size()))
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


func _shoot_side(world: CombatWorld, hero: Hero, side: String) -> void:
	var dir: Vector2 = Vector2(1.0, 0.0) if side == "se" else Vector2(0.0, -1.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var spot: Vector2 = world.clamp_to_floor(world.size * Vector2(0.45, 0.55), 1.5)
	hero.ground_pos = spot
	# Inimigos longe: na 1ª tentativa eles cobriam o corpo do herói na foto.
	for i: int in world.enemies.size():
		var enemy: Enemy = world.enemies[i]
		enemy.ground_pos = world.clamp_to_floor(world.size * Vector2(0.05 + 0.1 * i, 0.95), 1.0)
	_input.aim_dir = dir
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(0.7).timeout
	world.camera.snap_to(hero.position)
	_close_target = hero.position + Vector2(20.0, -70.0)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var sprite: ActorSprite = hero.get(&"_sprite")
	var shots: Array = []
	var start_ground: Vector2 = hero.ground_pos
	Engine.time_scale = SLOW
	_input.trigger_attack = true
	var seen_attack: bool = false
	var last_k: int = -1
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		await RenderingServer.frame_post_draw
		var attacking: bool = int(hero.state) == int(Hero.State.ATTACK)
		if attacking:
			seen_attack = true
		elif seen_attack:
			break
		var k: int = (_regions[side] as Array).find(sprite.region_rect)
		if k >= 0 and k != last_k:
			last_k = k
			var shot_name: String = "%s-q%d" % [side, k]
			var img: Image = get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png"))
			var ct: Transform2D = get_viewport().get_canvas_transform()
			var sp: Vector2 = ct * hero.global_position
			shots.append({
				"quadro": k, "foto": shot_name + ".png",
				"ground_u": [snappedf(hero.ground_pos.x, 0.0001), snappedf(hero.ground_pos.y, 0.0001)],
				"avanco_u": snappedf((hero.ground_pos - start_ground).length(), 0.0001),
				"pivo_tela_px": [snappedf(sp.x, 0.01), snappedf(sp.y, 0.01)],
				"escala_camera": snappedf(ct.get_scale().x, 0.0001),
				"flip_h": sprite.flip_h,
			})
	Engine.time_scale = 1.0
	_report["lados"][side] = shots
	await get_tree().create_timer(0.5).timeout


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
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("golpe_r6.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	Engine.time_scale = 1.0
	print("[r6] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
