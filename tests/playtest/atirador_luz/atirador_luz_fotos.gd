extends Node
## Luz da sala no Atirador 3D (v6): fotos antes x depois e custo ([2] Artista Técnico, 02/12/2026; pedido do chefe 596373a3).
## Irmã de tests/playtest/tique_luz/tique_luz_fotos.gd. O Atirador como o jogo o monta (atlas e bloco oficiais); só o bloco
## "lighting" muda, e só em memória:
##   --sem-luz               tira o bloco "lighting" do Atirador (o "antes");
##   --luz=<arquivo.json>    põe este bloco "lighting" no Atirador (um candidato);
##   sem nenhum dos dois     vale o actor_sprites.json do disco.
## Fotos (sala casa_pesos_1, sem pilares, mundo parado; o herói parado como referência de claro):
##   linha se: perto da lanterna da parede esquerda, a meia distância, no escuro, na beira da lanterna do fundo;
##   linha ne (costas): em cima das 2 manchas de luz das janelas no piso, no escuro, e no escuro perto do herói.
## Estados: idle, aviso_meio (com o pisca do jogo), aviso_meio_sem_brilho, aviso_travado (o pisca branco), tiro (o virote
## de verdade, 0,02 s depois de sair: ranged_enemy._perform_strike). Para cada um, "mascara_<estado>": o Atirador em magenta
## puro e o herói em verde puro, para medir só os pixels de cada um.
## Custo (--medir): sala casa_pesos_3 com 5 Atiradores atirando (o herói não morre), 360 quadros.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_luz/atirador_luz_fotos.tscn -- --shots=<pasta nova, caminho do disco> [--sem-luz | --luz=<json>] [--medir]

const ACTOR: String = "atirador_ponteiros"
const ROOM_PHOTOS: String = "casa_pesos_1"
const ROOM_COST: String = "casa_pesos_3"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const SPOTS: Array = [
	[Vector2(4.0, 14.0), Vector2(9.0, 15.0), Vector2(13.5, 10.5), Vector2(17.0, 2.0)],
	[Vector2(2.5, 8.5), Vector2(7.8, 2.5), Vector2(11.0, 19.0), Vector2(21.0, 15.0)],
]
const FACINGS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, -1.0)]
const FACING_NAMES: Array[String] = ["se", "ne"]
const MASK: Color = Color(1.0, 0.0, 1.0)
const HERO_MASK: Color = Color(0.0, 1.0, 0.0)

var _shots: String = ""
var _mode: String = "disco"
var _measure: bool = false
var _states: Array[String] = ["idle", "aviso_meio", "aviso_meio_sem_brilho", "aviso_travado", "tiro"]
var _room: CombatRoom = null
var _list: Array[Dictionary] = []
var _info: Dictionary = {"estados": {}}
var _count: int = 0


func _ready() -> void:
	var block_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument == "--sem-luz":
			_mode = "sem-luz"
		elif argument.begins_with("--luz="):
			_mode = "luz"
			block_path = argument.trim_prefix("--luz=")
		elif argument == "--medir":
			_measure = true
	if _shots == "" or ShotGuard.refuses(_shots):
		_finish("PASTA DE SAÍDA FALTANDO OU COM FOTOS", 2)
		return
	DirAccess.make_dir_recursive_absolute(_shots)
	var actors: Dictionary = GameData._read(GameData.ACTOR_SPRITES_PATH)["actors"]
	var block: Dictionary = actors[ACTOR]
	if _mode == "sem-luz":
		block.erase("lighting")
	elif _mode == "luz":
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(block_path))
		if not parsed is Dictionary:
			_finish("BLOCO DE LUZ NÃO LEU: %s" % block_path, 4)
			return
		block["lighting"] = parsed
	_info["modo"] = _mode
	_info["lighting"] = block.get("lighting", {})
	print("[luz] modo %s, lighting %s" % [_mode, JSON.stringify(_info["lighting"])])
	var cfg: Dictionary = (GameData.room(ROOM_COST if _measure else ROOM_PHOTOS) as Dictionary).duplicate(true)
	cfg["waves"] = []
	cfg.erase("wave_variants")
	if not _measure:
		cfg["pillars"] = []
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	add_child(_room)
	get_tree().create_timer(140.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	if _measure:
		_cost.call_deferred()
	else:
		_photos.call_deferred()


func _spawn(id: String, at: Vector2, facing: Vector2) -> Enemy:
	var all: Dictionary = GameData.load_json("res://assets/data/combat_enemies.json")["enemies"]
	var cfg: Dictionary = (all[id] as Dictionary).duplicate(true)
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(id), cfg, 0.0)
	_room.world.add_enemy(enemy, at)
	enemy.facing = facing
	enemy.aim_dir = facing
	return enemy


func _photos() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.health = _room.hero.max_health
	await _wait(0.6)
	_info["sala"] = ROOM_PHOTOS
	_info["fontes"] = _sources_info()
	_shot("_vazio")
	for row_index: int in SPOTS.size():
		for at: Vector2 in SPOTS[row_index]:
			var enemy: Enemy = _spawn(ACTOR, at, FACINGS[row_index])
			_list.append({"enemy": enemy, "lado": FACING_NAMES[row_index], "chao": at})
	print("[luz] Atirador aceso: %s" % str((_list[0]["enemy"] as Enemy)._sprite.is_lit()))
	for state: String in _states:
		for _i: int in 2:
			_force_all(state)
			_room.world._update_interior(0.0)
			await _wait(0.2)
		_force_all(state)
		if state == "tiro":
			for projectile: Projectile in _room.world.projectiles.duplicate():
				projectile.queue_free()
			_room.world.projectiles.clear()
			for item: Dictionary in _list:
				(item["enemy"] as Enemy)._perform_strike()
			for projectile: Projectile in _room.world.projectiles:
				projectile.tick(0.02)
				projectile.queue_redraw()
		_room.world._update_interior(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		_report(state)
		_shot(state)
		# A máscara: a mesma pose, o Atirador em magenta e o herói em verde (sem o tinto do mapa).
		for item: Dictionary in _list:
			var enemy: Enemy = item["enemy"]
			enemy.modulate = Color.WHITE
			enemy._sprite.set_flash(false)
			enemy._sprite.set_glow(MASK, 1.0)
		var hero_modulate: Color = _room.hero.modulate
		_room.hero.modulate = Color.WHITE
		_room.hero._sprite.set_glow(HERO_MASK, 1.0)
		await get_tree().process_frame
		await get_tree().process_frame
		_shot("mascara_" + state)
		_room.hero.modulate = hero_modulate
		_room.hero._update_sprite()
	_save_info()
	_finish("fotos: %d" % _count, 0)


func _force_all(state: String) -> void:
	for item: Dictionary in _list:
		_force(item["enemy"] as Enemy, state)


func _force(enemy: Enemy, state: String) -> void:
	enemy._shake_left = 0.0
	enemy._walk_left = 0.0
	enemy._strike_clock = -1.0
	enemy._anim_clock = 0.3
	enemy._set_state(Enemy.State.MOVING)
	match state:
		"aviso_meio", "aviso_meio_sem_brilho":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.5
		"aviso_travado":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.99
		"tiro":
			enemy._set_state(Enemy.State.STRIKING)
			enemy._strike_clock = 0.01
	enemy._update_sprite(0.0)
	if state.ends_with("sem_brilho"):
		enemy._sprite.set_glow(Palette.DANGER, 0.0)
	enemy.queue_redraw()


func _report(state: String) -> void:
	var ratio: float = float(get_viewport().get_texture().get_image().get_width()) / get_viewport().get_visible_rect().size.x
	var list: Array = []
	for item: Dictionary in _list:
		var enemy: Enemy = item["enemy"]
		var feet: Vector2 = enemy.get_global_transform_with_canvas().origin * ratio
		var ground: Vector2 = item["chao"]
		list.append({"lado": item["lado"], "chao": [ground.x, ground.y], "pe": [feet.x, feet.y],
				"anim": enemy._sprite.shown_animation(), "quadro": enemy._sprite.frame_index(),
				"modulate": enemy.modulate.to_html(false)})
	var hero_feet: Vector2 = _room.hero.get_global_transform_with_canvas().origin * ratio
	(_info["estados"] as Dictionary)[state] = list
	_info["heroi_pe"] = [hero_feet.x, hero_feet.y]


func _sources_info() -> Array:
	var out: Array = []
	for source: Dictionary in ActorLighting.collect(_room.world.kit_scenery()):
		var at: Vector2 = source["at"]
		out.append({"at": [at.x, at.y], "height_px": source["height_px"], "radius_u": source["radius_u"],
				"power": source["power"], "color": (source["color"] as Color).to_html(false)})
	return out


# Custo: a sala com 5 Atiradores andando e atirando. Mede 360 quadros depois de 1 s de assentar.
func _cost() -> void:
	await _wait(0.8)
	var points: Array = (GameData.room(ROOM_COST).get("spawn_points", []) as Array).duplicate()
	var hero_at: Vector2 = _room.hero.ground_pos
	points.sort_custom(func(a: Array, b: Array) -> bool:
		return Vector2(a[0], a[1]).distance_to(hero_at) < Vector2(b[0], b[1]).distance_to(hero_at))
	var shooters: Array[Enemy] = []
	for i: int in 5:
		var p: Array = points[i]
		shooters.append(_spawn(ACTOR, Vector2(p[0], p[1]), Vector2(1.0, 0.0)))
	await _wait(1.0)
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var frames: int = 360
	var proc: PackedFloat64Array = PackedFloat64Array()
	var cpu_draw: PackedFloat64Array = PackedFloat64Array()
	var gpu: PackedFloat64Array = PackedFloat64Array()
	var calls: PackedFloat64Array = PackedFloat64Array()
	var light_us: PackedFloat64Array = PackedFloat64Array()
	var shots: int = 0
	var scenery: RoomScenery = _room.world.kit_scenery()
	var lit: bool = shooters[0]._sprite.is_lit()
	for _f: int in frames:
		_room.hero.health = _room.hero.max_health
		await get_tree().process_frame
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		cpu_draw.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		shots = maxi(shots, _room.world.projectiles.size())
		# O mesmo trabalho que o gancho do enemy.gd faz neste quadro para os 5 Atiradores, cronometrado.
		var t0: int = Time.get_ticks_usec()
		for enemy: Enemy in shooters:
			if is_instance_valid(enemy):
				ActorLighting.light(enemy._sprite, scenery, enemy.ground_pos)
		light_us.append(float(Time.get_ticks_usec() - t0))
	_info["custo"] = {"sala": ROOM_COST, "quadros": frames, "atiradores": 5, "atirador_aceso": lit,
			"tiros_no_ar_max": shots, "processo_ms": _stats(proc), "desenho_cpu_ms": _stats(cpu_draw),
			"desenho_gpu_ms": _stats(gpu), "chamadas_de_desenho": _stats(calls), "luz_5_atiradores_us": _stats(light_us),
			"memoria_textura_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0}
	print("[luz] custo %s" % JSON.stringify(_info["custo"]))
	_save_info()
	_finish("medida pronta", 0)


func _stats(values: PackedFloat64Array) -> Dictionary:
	var sorted: Array = Array(values)
	sorted.sort()
	var total: float = 0.0
	for value: float in sorted:
		total += value
	return {"media": total / maxf(sorted.size(), 1.0), "p50": sorted[sorted.size() / 2],
			"p95": sorted[int(sorted.size() * 0.95)], "max": sorted[-1]}


func _save_info() -> void:
	var file: FileAccess = FileAccess.open("%s/info.json" % _shots, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_info, "  "))
		file.close()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [_shots, label])
	_count += 1


func _finish(message: String, code: int) -> void:
	print("[luz] %s" % message)
	get_tree().quit(code)
