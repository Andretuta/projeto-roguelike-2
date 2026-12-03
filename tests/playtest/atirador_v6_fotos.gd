extends Node
## Fotos do Atirador (atlas v6, o oficial depois de entrar) dentro do jogo, sem janela na tela (Programador de Inimigos e
## Projéteis, 02/12/2026). O atlas é o de assets/art/characters, como o jogo o carrega; nada é injetado.
## Uma linha do chão por direção (se, sw = espelho do se, nw = espelho do ne, ne) com o Atirador à esquerda e o herói
## parado à direita (referência de tamanho). Estados: idle, aviso (q3), tiro (o projétil sai: 0,02 s e 0,15 s depois), dano,
## morte; --andar = a caminhada de verdade (velocidade do jogo, um quadro do andar por foto) em se e ne, com folha e GIF
## montados por tools/atirador_andar_cabeca.py.
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_v6_fotos.tscn -- --shots=res://production/qa/evidence/atirador-3d-no-jogo/rodada-4/casa_pesos_1
## Opções depois do "--": --sala=<id> (padrão casa_pesos_1), --estados=idle,aviso,tiro,dano,morte, --andar.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ACTOR: String = "atirador_ponteiros"
const COLUMN: float = -6.0
const ROW_OFFSETS: Array[float] = [-12.0, -4.0, 4.0, 12.0]
const FACINGS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const FACING_NAMES: Array[String] = ["se", "sw", "nw", "ne"]
const ZOOM: int = 3
const CROP_W: int = 330
const CROP_H: int = 235
const WALK_STEPS: int = 12
const WALK_STEP_SECONDS: float = 0.125

var _shots: String = "res://production/qa/evidence/atirador-3d-no-jogo/sonda"
var _room_id: String = "casa_pesos_1"
var _states: Array[String] = ["idle", "aviso", "tiro", "dano", "morte"]
var _walk: bool = false
var _anchor: Vector2 = Vector2.INF
var _room: CombatRoom = null
var _count: int = 0
var _list: Array[Dictionary] = []
var _positions: Dictionary = {"estados": {}}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--sala="):
			_room_id = argument.trim_prefix("--sala=")
		elif argument.begins_with("--estados="):
			_states.clear()
			for state: String in argument.trim_prefix("--estados=").split(",", false):
				_states.append(state)
		elif argument == "--andar":
			_walk = true
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var cfg: Dictionary = (GameData.room(_room_id) as Dictionary).duplicate(true)
	cfg["waves"] = []
	# Sem os pilares da sala (só na sonda): um pilar na frente esconde o boneco.
	cfg["pillars"] = []
	_anchor = GameData.vec2(cfg, "hero_start", Vector2(16.0, 11.0))
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	_room.hero_start_override = _anchor
	add_child(_room)
	get_tree().create_timer(170.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _spawn(row: float, facing: Vector2) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR]
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(ACTOR), cfg, 0.0)
	var base_s: float = _anchor.x + _anchor.y
	var base_c: float = _anchor.x - _anchor.y
	_room.world.add_enemy(enemy, Vector2((base_s + row + base_c + COLUMN) * 0.5, (base_s + row - base_c - COLUMN) * 0.5))
	enemy.facing = facing
	enemy.aim_dir = facing
	return enemy


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.health = _room.hero.max_health
	await _wait(0.6)
	var image: Image = get_viewport().get_texture().get_image()
	_positions["ratio"] = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	_positions["sala"] = _room_id
	_positions["heroi"] = _vec(_screen_of(_room.hero) * float(_positions["ratio"]))
	_shot("_vazio")
	await _wait(0.3)
	_shot("_vazio2")
	if _walk:
		_room.hero.visible = false
		await _play_walk()
	else:
		await _play_poses()
	_save_positions()
	_finish("fotos: %d" % _count, 0)


func _play_poses() -> void:
	for index: int in FACINGS.size():
		_list.append({"enemy": _spawn(ROW_OFFSETS[index], FACINGS[index]), "name": FACING_NAMES[index]})
	var first: Enemy = _list[0]["enemy"]
	print("[sonda] atirador usa atlas: %s (%s) | escala %.2f" % [not first._sprite._atlas.is_empty(),
			str((first._sprite._atlas.get("size", Vector2.ZERO))), first.art_scale])
	for state: String in _states:
		for entry: Dictionary in _list:
			_force(entry["enemy"] as Enemy, state)
		await _wait(0.25)
		for entry: Dictionary in _list:
			_force(entry["enemy"] as Enemy, state)
		await get_tree().process_frame
		if state == "tiro":
			# O tiro de verdade: o projétil nasce na saída da besta (ranged_enemy._perform_strike) e voa 0,02 s e 0,15 s.
			for step: Array in [["tiro", 0.02], ["tiro_voo", 0.13]]:
				for entry: Dictionary in _list:
					var enemy: Enemy = entry["enemy"]
					if str(step[0]) == "tiro":
						enemy._perform_strike()
					enemy._set_state(Enemy.State.STRIKING)
					enemy._strike_clock = 0.01 + (0.0 if str(step[0]) == "tiro" else 0.13)
					enemy._update_sprite(0.0)
				for projectile: Projectile in _room.world.projectiles:
					projectile.tick(float(step[1]))
					projectile.queue_redraw()
				await get_tree().process_frame
				await get_tree().process_frame
				_report(str(step[0]))
				_shot(str(step[0]))
				_crops(str(step[0]))
			continue
		_report(state)
		_shot(state)
		if state == "idle" or state == "aviso":
			_crops(state)


# A caminhada: o Atirador anda na velocidade do jogo em se (para baixo e à direita) e em ne (para cima e à direita, de
# costas), um quadro do andar (1/8 s) por foto, WALK_STEPS fotos por direção. A primeira foto de cada sequência (00) é o
# idle (parado) no mesmo lugar, para ver a passagem de parado para andando.
func _play_walk() -> void:
	var speed: float = GameData.num((GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR], "move_speed", 2.0)
	var walkers: Array[Dictionary] = []
	for index: int in 2:
		var facing: Vector2 = FACINGS[0] if index == 0 else FACINGS[3]
		var row: float = ROW_OFFSETS[1] if index == 0 else ROW_OFFSETS[3]
		var back: float = speed * WALK_STEP_SECONDS * float(WALK_STEPS) * 0.5
		var enemy: Enemy = _spawn(row - back if index == 0 else row + back, facing)
		walkers.append({"enemy": enemy, "dir": facing, "name": FACING_NAMES[0] if index == 0 else FACING_NAMES[3], "start": enemy.ground_pos})
	_positions["velocidade_u_por_s"] = speed
	_positions["passo_s"] = WALK_STEP_SECONDS
	var rects: Dictionary = {}
	for walker: Dictionary in walkers:
		var low: Vector2 = Vector2(INF, INF)
		var high: Vector2 = Vector2(-INF, -INF)
		for step: int in WALK_STEPS:
			var enemy: Enemy = walker["enemy"]
			enemy.ground_pos = (walker["start"] as Vector2) + (walker["dir"] as Vector2) * speed * WALK_STEP_SECONDS * float(step)
			var feet: Vector2 = _screen_of(enemy) * float(_positions["ratio"])
			low = Vector2(minf(low.x, feet.x), minf(low.y, feet.y))
			high = Vector2(maxf(high.x, feet.x), maxf(high.y, feet.y))
		rects[walker["name"]] = Rect2i(int(low.x) - 90, int(low.y) - 190, int(high.x - low.x) + 180, int(high.y - low.y) + 215)
	# A sequência: passo -1 = parado (idle) no ponto de partida; 0 a WALK_STEPS-1 = andando.
	for step: int in range(-1, WALK_STEPS):
		for walker: Dictionary in walkers:
			var enemy: Enemy = walker["enemy"]
			var at: int = maxi(step, 0)
			enemy.ground_pos = (walker["start"] as Vector2) + (walker["dir"] as Vector2) * speed * WALK_STEP_SECONDS * float(at)
			enemy._shake_left = 0.0
			enemy._strike_clock = -1.0
			enemy._walk_left = 1.0 if step >= 0 else 0.0
			enemy._anim_clock = WALK_STEP_SECONDS * float(at) + 0.001
			enemy._set_state(Enemy.State.MOVING)
			enemy._last_ground = enemy.ground_pos
			enemy._update_sprite(0.0)
			if step < 0:
				enemy._walk_left = 0.0
				enemy._sprite.play_clock("idle", 0.0, enemy.facing)
		await get_tree().process_frame
		await get_tree().process_frame
		var image: Image = get_viewport().get_texture().get_image()
		for walker: Dictionary in walkers:
			var rect: Rect2i = (rects[walker["name"]] as Rect2i).intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
			var label: String = "andar_%s_%02d" % [walker["name"], step + 1]
			image.get_region(rect).save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
			_count += 1
			var sprite: ActorSprite = (walker["enemy"] as Enemy)._sprite
			(_positions["estados"] as Dictionary)[label] = {"recorte": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
					"pe": _vec(_screen_of(walker["enemy"] as Enemy)), "anim": sprite.shown_animation(), "lado": sprite.shown_side(), "quadro": sprite.frame_index()}
	print("[sonda] caminhada: %d quadros (o 00 é o idle) por direção, velocidade %.2f U/s, passo %.3f s" % [WALK_STEPS, speed, WALK_STEP_SECONDS])


func _force(enemy: Enemy, state: String) -> void:
	enemy._shake_left = 0.0
	enemy._walk_left = 0.0
	enemy._strike_clock = -1.0
	enemy._anim_clock = 0.3
	enemy._set_state(Enemy.State.MOVING)
	match state:
		"aviso":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.99
		"dano":
			enemy._shake_left = 0.08
		"morte":
			enemy._set_state(Enemy.State.DYING)
			enemy._state_time = enemy._death_time * 0.6
	enemy._update_sprite(0.0)
	enemy.queue_redraw()


func _report(state: String) -> void:
	var out: Array = []
	for entry: Dictionary in _list:
		var enemy: Enemy = entry["enemy"]
		var sprite: ActorSprite = enemy._sprite
		print("[sonda] %s %s: anim=%s lado=%s quadro=%d pé na tela=%s" % [state, str(entry["name"]), sprite.shown_animation(),
				sprite.shown_side(), sprite.frame_index(), str(_screen_of(enemy))])
		out.append({"nome": str(entry["name"]), "pe": _vec(_screen_of(enemy) * float(_positions["ratio"])),
				"lado": sprite.shown_side(), "quadro": sprite.frame_index()})
	(_positions["estados"] as Dictionary)[state] = out


func _vec(value: Vector2) -> Array:
	return [value.x, value.y]


func _screen_of(node: Node2D) -> Vector2:
	return node.get_global_transform_with_canvas().origin


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


# Recorte ampliado (3x, sem suavizar) das direções se e ne; no tiro o recorte é mais largo (o projétil sai para o lado).
func _crops(state: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ratio: float = float(_positions["ratio"])
	var wide: bool = state.begins_with("tiro")
	for entry: Dictionary in _list:
		if str(entry["name"]) != "se" and str(entry["name"]) != "ne":
			continue
		var feet: Vector2 = _screen_of(entry["enemy"] as Enemy) * ratio
		var width: int = CROP_W + (160 if wide else 0)
		var rect: Rect2i = Rect2i(int(feet.x) - CROP_W / 2 + (60 if wide else 0) - (0 if wide else 0), int(feet.y) - 85 - CROP_H / 2, width, CROP_H)
		rect = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
		var piece: Image = image.get_region(rect)
		piece.resize(piece.get_width() * ZOOM, piece.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		piece.save_png(ProjectSettings.globalize_path("%s/%s_%s_3x.png" % [_shots, state, str(entry["name"])]))
		_count += 1


func _save_positions() -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/posicoes.json" % _shots), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_positions, "  "))
		file.close()


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
