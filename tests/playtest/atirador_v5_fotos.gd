extends Node
## Prova em foto do Atirador v5 dentro do jogo, SEM trocar o atlas oficial (Programador de Inimigos e Projéteis,
## 02/12/2026). O v5 vem da pasta de QA (production/qa/tripo-inimigos/atirador/render/atlas/, ou --atlas=<res://sem
## a extensão>), lido do disco e posto só em memória (nada copiado para assets/art/characters; sem import = sem
## mipmaps). O Atirador "de hoje" (v4) é o atlas oficial, como o jogo o carrega.
## Da esquerda para a direita, numa linha do chão: v4, v5 e o herói parado (referência de tamanho). Quatro linhas =
## quatro direções: se (1,0), sw (0,1, espelho do se), nw (-1,0, espelho do ne), ne (0,-1).
## Antes de pôr os bonecos tira duas fotos do piso vazio (_vazio, _vazio2) e escreve posicoes.json: tools/medir_boneco_piso.py
## acha o boneco pela diferença para o piso vazio e mede a luz (L*) dele e do piso que ele cobre.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_v5_fotos.tscn -- --shots=res://production/qa/evidence/atirador-3d-no-jogo/rodada-3/casa_pesos_1
## Opções depois do "--": --sala=<id de combat_rooms.json> (padrão casa_pesos_1), --ancora=gx,gy (onde fica o herói; as
## linhas e colunas saem em volta dele), --estados=idle,andar,aviso,ataque,dano,morte, --so-piso (só as fotos do piso
## vazio, para escolher o piso), --andar (as sequências de caminhada em vez das poses).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ACTOR: String = "atirador_ponteiros"
const ART: String = "atirador"
const DEFAULT_ATLAS: String = "res://production/qa/tripo-inimigos/atirador/render/atlas/char_atirador_atlas_unico"
## Posições relativas ao herói: (gx - gy) = ancora + coluna; (gx + gy) = ancora + linha.
const COLUMN_OLD: float = -8.0
const COLUMN_NEW: float = -4.0
const ROW_OFFSETS: Array[float] = [-12.0, -4.0, 4.0, 12.0]
const FACINGS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const FACING_NAMES: Array[String] = ["se", "sw", "nw", "ne"]
const ZOOM: int = 3
const CROP_W: int = 430
const CROP_H: int = 235
const WALK_STEPS: int = 12
const WALK_STEP_SECONDS: float = 0.125

var _shots: String = "res://production/qa/evidence/atirador-3d-no-jogo/sonda"
var _atlas_path: String = DEFAULT_ATLAS
var _room_id: String = "casa_pesos_1"
var _anchor: Vector2 = Vector2.INF
var _states: Array[String] = ["idle", "andar", "aviso", "ataque", "dano", "morte"]
var _columns: Vector2 = Vector2(COLUMN_OLD, COLUMN_NEW)
var _dirs: Array[int] = [0, 1, 2, 3]
var _rows: Array[float] = ROW_OFFSETS.duplicate()
var _hero_at: Vector2 = Vector2.INF
var _only_floor: bool = false
var _walk: bool = false
var _room: CombatRoom = null
var _count: int = 0
var _pairs: Array[Dictionary] = []
var _new_atlas: Dictionary = {}
var _positions: Dictionary = {"estados": {}}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--atlas="):
			_atlas_path = argument.trim_prefix("--atlas=")
		elif argument.begins_with("--sala="):
			_room_id = argument.trim_prefix("--sala=")
		elif argument.begins_with("--ancora="):
			var parts: PackedStringArray = argument.trim_prefix("--ancora=").split(",")
			_anchor = Vector2(float(parts[0]), float(parts[1]))
		elif argument.begins_with("--estados="):
			_states.clear()
			for state: String in argument.trim_prefix("--estados=").split(",", false):
				_states.append(state)
		elif argument.begins_with("--colunas="):
			var cols: PackedStringArray = argument.trim_prefix("--colunas=").split(",")
			_columns = Vector2(float(cols[0]), float(cols[1]))
		elif argument.begins_with("--direcao="):
			# Uma direção só, numa linha só (para o piso pequeno e escuro): se, sw, nw ou ne.
			_dirs = [FACING_NAMES.find(argument.trim_prefix("--direcao="))]
			_rows = [0.0]
		elif argument.begins_with("--heroi="):
			var hero_parts: PackedStringArray = argument.trim_prefix("--heroi=").split(",")
			_hero_at = Vector2(float(hero_parts[0]), float(hero_parts[1]))
		elif argument == "--so-piso":
			_only_floor = true
		elif argument == "--andar":
			_walk = true
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_new_atlas = _load_qa_atlas()
	if _new_atlas.is_empty():
		_finish("ATLAS DE QA NÃO CARREGOU", 4)
		return
	var cfg: Dictionary = (GameData.room(_room_id) as Dictionary).duplicate(true)
	cfg["waves"] = []
	# Sem os pilares da sala (só na sonda): um pilar na frente esconde o boneco que está atrás dele e estraga a medida.
	cfg["pillars"] = []
	if not _anchor.is_finite():
		_anchor = GameData.vec2(cfg, "hero_start", Vector2(16.0, 11.0))
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	_room.hero_start_override = _hero_at if _hero_at.is_finite() else _anchor
	add_child(_room)
	get_tree().create_timer(170.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


# O atlas de QA lido do disco como o ActorSprite lê o oficial, mas sem import: ImageTexture sem mipmaps.
func _load_qa_atlas() -> Dictionary:
	var data: Dictionary = GameData.load_json(_atlas_path + ".json")
	var color: Image = Image.load_from_file(ProjectSettings.globalize_path(_atlas_path + ".png"))
	if data.is_empty() or color == null:
		return {}
	var normal: Texture2D = null
	var normal_image: Image = Image.load_from_file(ProjectSettings.globalize_path(_atlas_path + "_n.png"))
	if normal_image != null:
		normal = ImageTexture.create_from_image(normal_image)
	var animations: Dictionary = {}
	var listed: Dictionary = data.get("animations", {})
	for animation: Variant in listed:
		var sides: Dictionary = {}
		var side_lists: Dictionary = listed[animation]
		for side: Variant in side_lists:
			var frames: Array = []
			for raw: Variant in side_lists[side]:
				var rec: Dictionary = raw
				frames.append({
					"region": Rect2(GameData.num(rec, "x"), GameData.num(rec, "y"), GameData.num(rec, "w"), GameData.num(rec, "h")),
					"origin": Vector2(GameData.num(rec, "ox"), GameData.num(rec, "oy")),
				})
			sides[str(side)] = frames
		animations[str(animation)] = sides
	var texture: Texture2D = ImageTexture.create_from_image(color)
	var atlas: Dictionary = {"color": texture, "normal": normal, "size": texture.get_size(), "animations": animations}
	var problems: Array[String] = EnemyAtlas.problems(atlas, GameData.actor_sprite(ACTOR))
	print("[sonda] atlas de QA %s: %d animações, %s, problemas da conferência: %s" % [
			_atlas_path, animations.size(), str(texture.get_size()), str(problems)])
	if not problems.is_empty():
		return {}
	return atlas


func _spawn(column: float, row: float, facing: Vector2, new_art: bool) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR]
	if new_art:
		ActorSprite._atlases[ART] = _new_atlas
	else:
		ActorSprite._atlases.erase(ART)
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(ACTOR), cfg, 0.0)
	var base_s: float = _anchor.x + _anchor.y
	var base_c: float = _anchor.x - _anchor.y
	_room.world.add_enemy(enemy, Vector2((base_s + row + base_c + column) * 0.5, (base_s + row - base_c - column) * 0.5))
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
	_positions["ancora"] = [_anchor.x, _anchor.y]
	_positions["heroi"] = _vec(_screen_of(_room.hero) * float(_positions["ratio"]))
	_shot("_vazio")
	await _wait(0.3)
	_shot("_vazio2")
	if _only_floor:
		_save_positions()
		_finish("só o piso: %d fotos" % _count, 0)
		return
	if _walk:
		# Na caminhada o herói sai da tela: o v5 passa por onde ele estava.
		_room.hero.visible = false
		await _play_walk()
	else:
		await _play_poses()
	_save_positions()
	_finish("fotos: %d" % _count, 0)


func _play_poses() -> void:
	var list: Array[Dictionary] = []
	for slot: int in _dirs.size():
		var index: int = _dirs[slot]
		var old_one: Enemy = _spawn(_columns.x, _rows[slot], FACINGS[index], false)
		var new_one: Enemy = _spawn(_columns.y, _rows[slot], FACINGS[index], true)
		list.append({"v4": old_one, "v5": new_one, "name": FACING_NAMES[index]})
	_pairs = list
	var first: Dictionary = list[0]
	print("[sonda] v4 usa atlas: %s | v5 usa atlas: %s | escala %.2f e %.2f" % [
			not ((first["v4"] as Enemy)._sprite._atlas.is_empty()), not ((first["v5"] as Enemy)._sprite._atlas.is_empty()),
			(first["v4"] as Enemy).art_scale, (first["v5"] as Enemy).art_scale])
	for state: String in _states:
		for pair: Dictionary in _pairs:
			for who: String in ["v4", "v5"]:
				_force(pair[who] as Enemy, state)
		await _wait(0.25)
		for pair: Dictionary in _pairs:
			for who: String in ["v4", "v5"]:
				_force(pair[who] as Enemy, state)
		await get_tree().process_frame
		_report(state)
		_shot(state)
		if state == "idle" or state == "aviso" or state == "ataque":
			_crops(state)


# As caminhadas: os dois bonecos (v4 e v5) andam lado a lado na velocidade do jogo, em se (para baixo e à direita) e
# em ne (para cima e à direita, de costas), um quadro do andar (1/8 s) por foto, WALK_STEPS fotos.
func _play_walk() -> void:
	var speed: float = GameData.num((GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR], "move_speed", 2.0)
	var walkers: Array[Dictionary] = []
	for index: int in 2:
		var facing: Vector2 = FACINGS[0] if index == 0 else FACINGS[3]
		var row: float = ROW_OFFSETS[1] if index == 0 else ROW_OFFSETS[3]
		# Começa para trás do caminho, para o fim do passeio cair onde a linha foi pensada.
		var back: float = speed * WALK_STEP_SECONDS * float(WALK_STEPS) * 0.5
		var shift_s: float = -back if index == 0 else back
		var old_one: Enemy = _spawn(_columns.x, row + shift_s, facing, false)
		var new_one: Enemy = _spawn(_columns.y, row + shift_s, facing, true)
		walkers.append({"v4": old_one, "v5": new_one, "dir": facing, "name": FACING_NAMES[0] if index == 0 else FACING_NAMES[3],
				"start_v4": old_one.ground_pos, "start_v5": new_one.ground_pos})
	_positions["velocidade_u_por_s"] = speed
	_positions["passo_s"] = WALK_STEP_SECONDS
	var rects: Dictionary = {}
	# 1ª passada: o retângulo que cobre o caminho todo de cada par.
	for walker: Dictionary in walkers:
		var low: Vector2 = Vector2(INF, INF)
		var high: Vector2 = Vector2(-INF, -INF)
		for step: int in WALK_STEPS:
			for who: String in ["v4", "v5"]:
				var enemy: Enemy = walker[who]
				enemy.ground_pos = (walker["start_" + who] as Vector2) + (walker["dir"] as Vector2) * speed * WALK_STEP_SECONDS * float(step)
				var feet: Vector2 = _screen_of(enemy) * float(_positions["ratio"])
				low = Vector2(minf(low.x, feet.x), minf(low.y, feet.y))
				high = Vector2(maxf(high.x, feet.x), maxf(high.y, feet.y))
		rects[walker["name"]] = Rect2i(int(low.x) - 90, int(low.y) - 190, int(high.x - low.x) + 180, int(high.y - low.y) + 215)
	for step: int in WALK_STEPS:
		for walker: Dictionary in walkers:
			for who: String in ["v4", "v5"]:
				var enemy: Enemy = walker[who]
				enemy.ground_pos = (walker["start_" + who] as Vector2) + (walker["dir"] as Vector2) * speed * WALK_STEP_SECONDS * float(step)
				enemy._shake_left = 0.0
				enemy._strike_clock = -1.0
				enemy._walk_left = 1.0
				enemy._anim_clock = WALK_STEP_SECONDS * float(step) + 0.001
				enemy._set_state(Enemy.State.MOVING)
				enemy._update_sprite(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		var image: Image = get_viewport().get_texture().get_image()
		for walker: Dictionary in walkers:
			var rect: Rect2i = (rects[walker["name"]] as Rect2i).intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
			image.get_region(rect).save_png(ProjectSettings.globalize_path("%s/andar_%s_%02d.png" % [_shots, walker["name"], step]))
			_count += 1
			var feet_list: Array = []
			for who: String in ["v4", "v5"]:
				feet_list.append(_vec(_screen_of(walker[who] as Enemy)))
			(_positions["estados"] as Dictionary)["andar_%s_%02d" % [walker["name"], step]] = {"recorte": [rect.position.x, rect.position.y, rect.size.x, rect.size.y], "pes": feet_list}
	print("[sonda] caminhada: %d quadros por direção, velocidade %.2f U/s, passo %.3f s" % [WALK_STEPS, speed, WALK_STEP_SECONDS])


# Põe o inimigo no estado pedido, no meio dele, e atualiza o desenho.
func _force(enemy: Enemy, state: String) -> void:
	enemy._shake_left = 0.0
	enemy._walk_left = 0.0
	enemy._strike_clock = -1.0
	enemy._anim_clock = 0.3
	enemy._set_state(Enemy.State.MOVING)
	match state:
		"andar":
			enemy._walk_left = 1.0
		"aviso":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.99
		"ataque":
			enemy._set_state(Enemy.State.STRIKING)
			enemy._strike_clock = 0.01
		"dano":
			enemy._shake_left = 0.08
		"morte":
			enemy._set_state(Enemy.State.DYING)
			enemy._state_time = enemy._death_time * 0.6
	enemy._update_sprite(0.0)
	enemy.queue_redraw()


func _report(state: String) -> void:
	var list: Array = []
	for pair: Dictionary in _pairs:
		for who: String in ["v4", "v5"]:
			var enemy: Enemy = pair[who]
			var sprite: ActorSprite = enemy._sprite
			print("[sonda] %s %s %s: anim=%s lado=%s quadro=%d pé na tela=%s" % [
					state, str(pair["name"]), who, sprite.shown_animation(), sprite.shown_side(),
					sprite.frame_index(), str(_screen_of(enemy))])
			list.append({"nome": str(pair["name"]), "quem": who, "pe": _vec(_screen_of(enemy) * float(_positions["ratio"])),
					"lado": sprite.shown_side(), "quadro": sprite.frame_index()})
	(_positions["estados"] as Dictionary)[state] = list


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


# Recorte ampliado (3x, sem suavizar) das direções se e ne: v4 à esquerda, v5 à direita.
func _crops(state: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ratio: float = float(_positions["ratio"])
	for pair: Dictionary in _pairs:
		if str(pair["name"]) != "se" and str(pair["name"]) != "ne":
			continue
		var feet_a: Vector2 = _screen_of(pair["v4"] as Enemy) * ratio
		var feet_b: Vector2 = _screen_of(pair["v5"] as Enemy) * ratio
		var middle: Vector2 = (feet_a + feet_b) * 0.5 + Vector2(0.0, -85.0)
		var rect: Rect2i = Rect2i(int(middle.x) - CROP_W / 2, int(middle.y) - CROP_H / 2, CROP_W, CROP_H)
		rect = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
		var piece: Image = image.get_region(rect)
		piece.resize(piece.get_width() * ZOOM, piece.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		var label: String = "%s_%s_3x" % [state, str(pair["name"])]
		piece.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
		_count += 1
		print("[sonda] recorte %s (%s)" % [label, str(rect)])


func _save_positions() -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/posicoes.json" % _shots), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_positions, "  "))
		file.close()


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
