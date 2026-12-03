extends Node
## Prova em foto do Tique 3D dentro do jogo, SEM trocar o oficial (Programador de Inimigos e Projéteis, 01/12/2026).
## O atlas 3D vem da pasta de QA (production/qa/tripo-inimigos/tique/render/atlas/, ou --atlas=<res://sem a extensão>),
## lido do disco e posto só em memória: nada é copiado para assets/art/characters, o actor_sprites.json oficial não muda
## (o bloco "tique" proposto em plano_tique.md é posto só em memória, na hora), sem import = sem mipmaps.
## Uma sala comum (casa_pesos_1, piso 3D novo do kit n1), o mundo parado, e cada estado forçado por código. Da esquerda
## para a direita: o Tique de hoje (arte do Corda-Curta a 55%), o Tique 3D e o herói (referência de tamanho, parado).
## Quatro linhas = quatro direções do chão: se (1,0), sw (0,1, espelho do se), nw (-1,0, espelho do ne), ne (0,-1).
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/tique_3d_fotos.tscn -- --shots=res://production/qa/evidence/tique-3d-no-jogo/rodada-1
## Opções depois do "--": --atlas=res://caminho/char_tique_atlas_unico (sem .png), --estados=idle,andar,aviso,... (padrão:
## idle,aviso,aviso_sem_brilho,ataque).

const ROOM_ID: String = "casa_pesos_1"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ACTOR: String = "tique"
const ART: String = "tique"
const TODAY_ART: String = "corda_curta"
const DEFAULT_ATLAS: String = "res://production/qa/tripo-inimigos/tique/render/atlas/char_tique_atlas_unico"
## O bloco do plano_tique.md (secão 1), só em memória.
const ACTOR_BLOCK: Dictionary = {
	"art": "tique", "frame_px": 128, "pivot_px": [64, 92],
	"rim": {"color": "6fa8ff", "alpha": 0.35, "width_px": 2},
	"animations": {
		"idle": {"fps": 6, "loop": true}, "andar": {"fps": 10, "loop": true}, "aviso": {},
		"ataque": {"phases": [0, 1, 2], "tail": 0.3}, "dano": {"fps": 12}, "morte": {"seconds": 0.5},
	},
}
## Colunas (gx - gy) e linhas (gx + gy) no chão; o herói de pé em (16, 11): gx - gy = 5, gx + gy = 27.
const COLUMN_TODAY: float = -3.0
const COLUMN_THREE: float = 1.0
const ROWS: Array[float] = [21.0, 25.0, 29.0, 33.0]
const FACINGS: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
const FACING_NAMES: Array[String] = ["se", "sw", "nw", "ne"]
const ZOOM: int = 3
const CROP_W: int = 330
const CROP_H: int = 120

var _shots: String = "res://production/qa/evidence/tique-3d-no-jogo/sonda"
var _atlas_path: String = DEFAULT_ATLAS
## Atlas posto na coluna da esquerda no lugar do Tique de hoje (a foto v1 ao lado do v2); vazio = o Tique de hoje.
var _left_atlas_path: String = ""
var _left_atlas: Dictionary = {}
## --oficial: o Tique como o jogo o monta (atlas e bloco oficiais, nada injetado); a coluna da esquerda é a reserva (art_3d falso).
var _official: bool = false
var _positions: Dictionary = {"estados": {}}
var _states: Array[String] = ["idle", "aviso", "aviso_sem_brilho", "ataque"]
var _room: CombatRoom = null
var _count: int = 0
var _pairs: Array[Dictionary] = []
var _three_atlas: Dictionary = {}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--atlas="):
			_atlas_path = argument.trim_prefix("--atlas=")
		elif argument == "--oficial":
			_official = true
		elif argument.begins_with("--esquerda="):
			_left_atlas_path = argument.trim_prefix("--esquerda=")
		elif argument.begins_with("--estados="):
			_states.clear()
			for state: String in argument.trim_prefix("--estados=").split(",", false):
				_states.append(state)
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_three_atlas = {"oficial": true} if _official else _load_qa_atlas(_atlas_path)
	if _three_atlas.is_empty():
		_finish("ATLAS DE QA NÃO CARREGOU", 4)
		return
	if _left_atlas_path != "":
		_left_atlas = _load_qa_atlas(_left_atlas_path)
		if _left_atlas.is_empty():
			_finish("ATLAS DA ESQUERDA NÃO CARREGOU", 4)
			return
	var cfg: Dictionary = (GameData.room(ROOM_ID) as Dictionary).duplicate(true)
	cfg["waves"] = []
	# Sem os pilares da sala (só na sonda): um pilar na frente esconde o boneco e estraga a medida.
	cfg["pillars"] = []
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	add_child(_room)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


# O atlas de QA lido do disco como o ActorSprite lê o oficial, mas sem import: ImageTexture sem mipmaps.
func _load_qa_atlas(path: String) -> Dictionary:
	# O bloco do Tique só em memória (o JSON oficial não é tocado) para a conferência e o ActorSprite acharem a arte.
	var actors: Dictionary = GameData._read(GameData.ACTOR_SPRITES_PATH)["actors"]
	if not actors.has(ACTOR):
		actors[ACTOR] = ACTOR_BLOCK.duplicate(true)
	var data: Dictionary = GameData.load_json(path + ".json")
	var color: Image = Image.load_from_file(ProjectSettings.globalize_path(path + ".png"))
	if data.is_empty() or color == null:
		return {}
	var normal: Texture2D = null
	var normal_image: Image = Image.load_from_file(ProjectSettings.globalize_path(path + "_n.png"))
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
			path, animations.size(), str(texture.get_size()), str(problems)])
	if not problems.is_empty():
		return {}
	return atlas


func _spawn(column: float, row: float, facing: Vector2, three: bool) -> Enemy:
	var cfg: Dictionary = ((GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR] as Dictionary).duplicate(true)
	if _official:
		# Como o jogo: a coluna 3D usa o bloco e o atlas oficiais; a da esquerda desliga a chave (a reserva de hoje).
		cfg["art_3d"] = three
	elif three or not _left_atlas.is_empty():
		cfg["art"] = ART
		cfg["art_scale"] = 1.0
		ActorSprite._atlases[ART] = _three_atlas if three else _left_atlas
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(ACTOR), cfg, 0.0)
	_room.world.add_enemy(enemy, Vector2((row + column) * 0.5, (row - column) * 0.5))
	enemy.facing = facing
	enemy.aim_dir = facing
	return enemy


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.health = _room.hero.max_health
	await _wait(0.6)
	var empty: Image = get_viewport().get_texture().get_image()
	_positions["ratio"] = float(empty.get_width()) / get_viewport().get_visible_rect().size.x
	_positions["sala"] = ROOM_ID
	_positions["heroi"] = _vec(_screen_of(_room.hero) * float(_positions["ratio"]))
	_shot("_vazio")
	await _wait(0.3)
	_shot("_vazio2")
	var list: Array[Dictionary] = []
	for index: int in FACINGS.size():
		var today: Enemy = _spawn(COLUMN_TODAY, ROWS[index], FACINGS[index], false)
		var three: Enemy = _spawn(COLUMN_THREE, ROWS[index], FACINGS[index], true)
		list.append({"today": today, "three": three, "name": FACING_NAMES[index]})
	_pairs = list
	var first: Dictionary = list[0]
	print("[sonda] hoje usa atlas: %s | 3D usa atlas: %s | escala hoje %.2f, 3D %.2f" % [
			not ((first["today"] as Enemy)._sprite._atlas.is_empty()), not ((first["three"] as Enemy)._sprite._atlas.is_empty()),
			(first["today"] as Enemy).art_scale, (first["three"] as Enemy).art_scale])
	for state: String in _states:
		for pair: Dictionary in _pairs:
			for who: String in ["today", "three"]:
				_force(pair[who] as Enemy, state)
		await _wait(0.25)
		for pair: Dictionary in _pairs:
			for who: String in ["today", "three"]:
				_force(pair[who] as Enemy, state)
		await get_tree().process_frame
		_report(state)
		_shot(state)
		if state.begins_with("aviso") or state == "ataque" or state == "barra":
			_crops(state)
	_save_positions()
	_finish("fotos: %d" % _count, 0)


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
		"barra":
			# Parado com 60% da vida: a barra de vida e a sombra aparecem.
			enemy.health = enemy.max_health * 0.6
		"aviso":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.99
		"aviso_q0", "aviso_q1", "aviso_q2", "aviso_q0_sem_brilho", "aviso_q1_sem_brilho", "aviso_q2_sem_brilho":
			# O quadro 0, 1 ou 2 do aviso (o meio de cada terço do aviso; o q2 é o travado), com o pisca do jogo ou sem ele.
			var quadro: int = int(state.substr(7, 1))
			var progress: float = [0.15, 0.5, 0.99][quadro]
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * progress
		"aviso_sem_brilho":
			# O mesmo quadro do vermelho sem o pisca do aviso: as cores do boneco, sem o branco por cima.
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.9
		"ataque":
			enemy._set_state(Enemy.State.STRIKING)
			enemy._strike_clock = 0.01
		"dano":
			enemy._shake_left = 0.08
		"morte":
			enemy._set_state(Enemy.State.DYING)
			enemy._state_time = enemy._death_time * 0.6
	enemy._update_sprite(0.0)
	if state.ends_with("sem_brilho"):
		enemy._sprite.set_glow(Palette.DANGER, 0.0)
	enemy.queue_redraw()


# Que quadro cada boneco mostra (animação, lado, quadro) e onde fica o pé na tela.
func _report(state: String) -> void:
	var list: Array = []
	for pair: Dictionary in _pairs:
		for who: String in ["today", "three"]:
			var enemy: Enemy = pair[who]
			var sprite: ActorSprite = enemy._sprite
			print("[sonda] %s %s %s: anim=%s lado=%s quadro=%d pé na tela=%s" % [
					state, str(pair["name"]), who, sprite.shown_animation(), sprite.shown_side(),
					sprite.frame_index(), str(_screen_of(enemy))])
			var label: String = ("v3" if _official else "v2") if who == "three" else ("v1" if not _left_atlas.is_empty() else "hoje")
			list.append({"nome": str(pair["name"]), "quem": label, "pe": _vec(_screen_of(enemy) * float(_positions["ratio"])),
					"lado": sprite.shown_side(), "quadro": sprite.frame_index()})
	(_positions["estados"] as Dictionary)[state] = list


func _vec(value: Vector2) -> Array:
	return [value.x, value.y]


func _save_positions() -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/posicoes.json" % _shots), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_positions, "  "))
		file.close()


func _screen_of(node: Node2D) -> Vector2:
	return node.get_global_transform_with_canvas().origin


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


# Recorte ampliado (3x, sem suavizar) das direções se e ne: hoje à esquerda, 3D à direita.
func _crops(state: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	for pair: Dictionary in _pairs:
		if str(pair["name"]) != "se" and str(pair["name"]) != "ne":
			continue
		var feet_a: Vector2 = _screen_of(pair["today"] as Enemy) * ratio
		var feet_b: Vector2 = _screen_of(pair["three"] as Enemy) * ratio
		var middle: Vector2 = (feet_a + feet_b) * 0.5 + Vector2(0.0, -34.0)
		var rect: Rect2i = Rect2i(int(middle.x) - CROP_W / 2, int(middle.y) - CROP_H / 2, CROP_W, CROP_H)
		rect = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
		var piece: Image = image.get_region(rect)
		piece.resize(piece.get_width() * ZOOM, piece.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		var label: String = "%s_%s_3x" % [state, str(pair["name"])]
		piece.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
		_count += 1
		print("[sonda] recorte %s (%s)" % [label, str(rect)])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
