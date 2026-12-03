extends Node
## Herói v2 no jogo ([2] Artista Técnico, 01/12/2026): fotos do herói instalado em assets/art/characters/ (hoje ou
## v2, na cópia do projeto), sala casa_pesos_1 com inimigos, de um lado (--lado=se|ne):
## parado, corrida (1 ciclo), combo ataque1 -> ataque2 -> ataque3 (cada quadro, com o rastro), especial (anel),
## esquiva, 1 foto na Hora Parada e a queda (morte). Grava por foto: animação, quadro, estado, golpe ativo,
## pivô na tela e o golpe (origem, direção, alcance, arco). Nada muda em assets/ nem em src/.
##
##   python tools/run_hidden.py --timeout 300 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/heroi_v2/heroi_jogo.tscn -- --room=casa_pesos_1 --sem-salvar --shots=res://<pasta nova> \
##       --lado=se [--perto]

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ATLAS_JSON: String = "res://assets/art/characters/char_heroi_atlas_unico.json"
const SLOW: float = 0.1

class AimInput:
	extends HeroInputSource
	var aim_dir: Vector2 = Vector2.ZERO
	var move_dir: Vector2 = Vector2.ZERO
	var trigger_attack: bool = false
	var trigger_special: bool = false
	var trigger_dodge: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.move = move_dir
		inp.aim = aim_dir
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		if trigger_special:
			inp.special_pressed = true
			trigger_special = false
		if trigger_dodge:
			inp.dodge_pressed = true
			trigger_dodge = false
		return inp

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _side: String = "se"
var _lookup: Dictionary = {}
var _input: AimInput = AimInput.new()
var _report: Dictionary = {}
var _entries: Array = []
var _close: bool = false
var _close_target: Vector2 = Vector2.ZERO
var _seen: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--lado="):
			_side = arg.trim_prefix("--lado=")
		elif arg == "--perto":
			_close = true
	if _shots == "" or ShotGuard.refuses(_shots):
		print("[heroi_v2] RECUSADO: falta --shots ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_JSON))
	for animation: String in meta["animations"]:
		var k: int = 0
		for rec: Dictionary in meta["animations"][animation][_side]:
			_lookup[Rect2(float(rec["x"]), float(rec["y"]), float(rec["w"]), float(rec["h"]))] = [animation, k]
			k += 1
	_report["atlas_size"] = meta.get("size", [])
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(280.0, true, false, true).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(4.2).timeout
	var hero: Hero = world.hero
	hero.input_source = _input
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["lado"] = _side
	_report["perto"] = _close
	_report["zoom_jogo"] = world.camera.zoom_level()
	_report["memoria_texturas_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.01)
	_report["memoria_video_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.01)
	var dir: Vector2 = Vector2(1.0, 0.0) if _side == "se" else Vector2(0.0, -1.0)
	var sprite: ActorSprite = hero.get(&"_sprite")
	var atlas_tex: Texture2D = sprite.texture
	_report["textura_heroi"] = [atlas_tex.get_width(), atlas_tex.get_height()] if atlas_tex != null else []
	# parado
	await _place(world, hero, dir)
	await _wait_frames(6)
	_save(sprite, hero, "parado", true)
	# corrida
	await _place(world, hero, dir)
	Engine.time_scale = SLOW
	_input.move_dir = dir
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		await RenderingServer.frame_post_draw
		_follow(hero)
		_save(sprite, hero, "corrida", false)
		if _count("corrida") >= 10:
			break
	_input.move_dir = Vector2.ZERO
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.5).timeout
	# combo: ataque1 -> ataque2 -> ataque3, o seguinte quando o anterior termina
	await _place(world, hero, dir)
	Engine.time_scale = SLOW
	var started: int = 1
	_input.trigger_attack = true
	var was: bool = false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000:
		await RenderingServer.frame_post_draw
		_follow(hero)
		var attacking: bool = int(hero.state) == int(Hero.State.ATTACK)
		if attacking:
			was = true
		elif was:
			was = false
			if started >= 3:
				break
			_input.trigger_attack = true
			started += 1
		_save(sprite, hero, "combo", false)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.6).timeout
	# especial (anel)
	await _place(world, hero, dir)
	Engine.time_scale = SLOW
	_input.trigger_special = true
	var seen_special: bool = false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await RenderingServer.frame_post_draw
		_follow(hero)
		var special: bool = int(hero.state) == int(Hero.State.SPECIAL)
		if special:
			seen_special = true
			_save(sprite, hero, "especial", false)
		elif seen_special:
			break
	Engine.time_scale = 1.0
	_report["especial_visto"] = seen_special
	await get_tree().create_timer(0.6).timeout
	# esquiva
	await _place(world, hero, dir)
	Engine.time_scale = SLOW
	_input.trigger_dodge = true
	var seen_dodge: bool = false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		await RenderingServer.frame_post_draw
		_follow(hero)
		var dodging: bool = int(hero.state) == int(Hero.State.DODGE)
		if dodging:
			seen_dodge = true
		elif seen_dodge:
			break
		_save(sprite, hero, "esquiva", false)
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.6).timeout
	# Hora Parada: 1 foto no meio da parada
	await _place(world, hero, dir)
	var stop: HoraParada = world.time_stop
	if stop != null:
		stop.set_corda(stop.corda_max())
		stop.toggle()
		await get_tree().create_timer(0.6).timeout
		_report["hora_parada"] = stop.is_stopped()
		_save(sprite, hero, "hora_parada", true)
		if stop.is_stopped():
			stop.toggle()
		await get_tree().create_timer(2.0).timeout
	# queda (morte)
	await _place(world, hero, dir)
	var kill: Strike = Strike.new()
	kill.damage = 99999.0
	kill.direction = -dir
	kill.origin = hero.ground_pos + dir
	if not world.enemies.is_empty():
		kill.source = world.enemies[0]
	Engine.time_scale = 0.25
	hero.take_hit(kill)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		await RenderingServer.frame_post_draw
		_save(sprite, hero, "queda", false)
		if _count("morte") >= 20:
			break
	Engine.time_scale = 1.0
	_report["fotos"] = _entries
	_write_json()
	_finish("OK")


func _place(world: CombatWorld, hero: Hero, dir: Vector2) -> void:
	var spot: Vector2 = world.clamp_to_floor(Vector2(17.0, 15.0), 1.5)
	hero.ground_pos = spot
	_input.aim_dir = dir
	_input.move_dir = Vector2.ZERO
	for i: int in world.enemies.size():
		var enemy: Enemy = world.enemies[i]
		var at: Vector2 = spot + (Vector2(3.4, -1.6) if i == 0 else (Vector2(-1.6, 3.4) if i == 1 else Vector2(20.0, 12.0)))
		enemy.ground_pos = world.clamp_to_floor(at, 1.0)
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(0.5).timeout
	world.camera.snap_to(hero.position)
	_follow(hero)
	await RenderingServer.frame_post_draw


func _follow(hero: Hero) -> void:
	_close_target = hero.position + Vector2(20.0, -70.0)


func _wait_frames(n: int) -> void:
	for i: int in n:
		await RenderingServer.frame_post_draw


func _count(animation: String) -> int:
	var n: int = 0
	for rec: Dictionary in _entries:
		if rec["animacao"] == animation:
			n += 1
	return n


func _save(sprite: ActorSprite, hero: Hero, phase: String, force: bool) -> void:
	var hit: Variant = _lookup.get(sprite.region_rect, null)
	var animation: String = "?" if hit == null else hit[0]
	var k: int = -1 if hit == null else hit[1]
	var key: String = "%s-%s-%s-q%d" % [_side, phase, animation, k]
	if phase == "hora_parada":
		key = "%s-hora_parada" % _side
	if _seen.has(key) and not force:
		return
	if hit == null and not force:
		return
	_seen[key] = true
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(_shots).path_join(key + ".png"))
	var ct: Transform2D = get_viewport().get_canvas_transform()
	var rec: Dictionary = {
		"chave": key, "fase": phase, "animacao": animation, "quadro": k, "estado": int(hero.state),
		"golpe_ativo": hero.is_strike_active(), "foto": key + ".png", "flip_h": sprite.flip_h,
		"ground_u": [snappedf(hero.ground_pos.x, 0.001), snappedf(hero.ground_pos.y, 0.001)],
		"pivo_tela_px": [snappedf((ct * hero.global_position).x, 0.01), snappedf((ct * hero.global_position).y, 0.01)],
		"escala_tela": snappedf(ct.get_scale().x, 0.0001),
		"sprite_escala": [snappedf(sprite.global_scale.x, 0.0001), snappedf(sprite.global_scale.y, 0.0001)],
		"sprite_offset": [sprite.offset.x, sprite.offset.y], "sprite_pos": [snappedf(sprite.position.x, 0.01), snappedf(sprite.position.y, 0.01)],
		"region": [sprite.region_rect.position.x, sprite.region_rect.position.y, sprite.region_rect.size.x, sprite.region_rect.size.y],
	}
	var strike: Strike = hero.get(&"_strike")
	if strike != null:
		rec["golpe"] = {"forma": int(strike.shape), "origem_u": [strike.origin.x, strike.origin.y],
				"direcao": [strike.direction.x, strike.direction.y], "alcance_u": strike.reach, "arco_graus": strike.arc_degrees}
	_entries.append(rec)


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
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("heroi_jogo.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	Engine.time_scale = 1.0
	if _report.get("fotos", null) == null:
		_report["fotos"] = _entries
		_report["fim"] = reason
		_write_json()
	print("[heroi_v2] fim: %s (%d fotos)" % [reason, _entries.size()])
	get_tree().quit(0 if reason == "OK" else 1)
