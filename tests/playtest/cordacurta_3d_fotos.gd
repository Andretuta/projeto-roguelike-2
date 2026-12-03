extends Node
## Prova em foto do Corda-Curta 3D dentro do jogo, SEM trocar o oficial (Programador de Inimigos e Projéteis, 01/12/2026).
## O atlas 3D vem da pasta de QA (production/qa/tripo-inimigos/cordacurta/render/atlas/), lido do disco e posto só em
## memória (nada é copiado para assets/art/characters, actor_sprites.json não muda, sem import = sem mipmaps).
## Uma sala comum (casa_pesos_1, o piso 3D novo do kit n1), o mundo parado, e cada estado forçado por código:
## idle, andar, aviso (último quadro, q3), ataque (1º quadro ativo, q0), brecha, dano e morte, de frente (se) e de
## costas (ne), com o desenho de hoje (tiras 2D, à esquerda) e o 3D (atlas, à direita) na MESMA sala e luz.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/cordacurta_3d_fotos.tscn -- --shots=res://production/qa/evidence/cordacurta-3d-no-jogo/rodada-1

const ROOM_ID: String = "casa_pesos_1"
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ACTOR: String = "corda_curta"
const ART: String = "cordacurta"
const QA_ATLAS: String = "res://production/qa/tripo-inimigos/cordacurta/render/atlas/char_cordacurta_atlas_unico"
# Pares (2D, 3D): mesma linha de chão (gx + gy igual), afastados na horizontal da tela; em volta do herói parado.
const FRONT_2D: Vector2 = Vector2(14.0, 13.0)
const FRONT_3D: Vector2 = Vector2(17.0, 10.0)
const BACK_SHIFT: Vector2 = Vector2(4.0, 4.0)
const ZOOM: int = 4
const CROP_W: int = 400
const CROP_H: int = 190

var _shots: String = "res://production/qa/evidence/cordacurta-3d-no-jogo/sonda"
var _room: CombatRoom = null
var _count: int = 0
var _pairs: Array[Dictionary] = []
var _three_atlas: Dictionary = {}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_three_atlas = _load_qa_atlas()
	if _three_atlas.is_empty():
		_finish("ATLAS DE QA NÃO CARREGOU", 4)
		return
	var cfg: Dictionary = (GameData.room(ROOM_ID) as Dictionary).duplicate(true)
	cfg["waves"] = []
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = cfg
	add_child(_room)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


# O atlas de QA lido do disco como o ActorSprite lê o oficial, mas sem import: ImageTexture sem mipmaps.
func _load_qa_atlas() -> Dictionary:
	var data: Dictionary = GameData.load_json(QA_ATLAS + ".json")
	var color: Image = Image.load_from_file(ProjectSettings.globalize_path(QA_ATLAS + ".png"))
	if data.is_empty() or color == null:
		return {}
	var normal: Texture2D = null
	var normal_image: Image = Image.load_from_file(ProjectSettings.globalize_path(QA_ATLAS + "_n.png"))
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
	print("[sonda] atlas de QA: %d animações, %s, problemas da conferência: %s" % [
			animations.size(), str(texture.get_size()), str(problems)])
	if not problems.is_empty():
		return {}
	return atlas


func _spawn(at: Vector2, facing: Vector2, use_atlas: bool) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[ACTOR]
	# O desenho de hoje: a arte sem atlas ({} no cache), só para este boneco. O 3D: o atlas de QA no cache.
	ActorSprite._atlases[ART] = _three_atlas if use_atlas else {}
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(ACTOR), cfg, 0.0)
	_room.world.add_enemy(enemy, at)
	enemy.facing = facing
	enemy.aim_dir = facing
	return enemy


func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.visible = false
	_room.hero.health = _room.hero.max_health
	await _wait(0.5)
	var list: Array[Dictionary] = []
	for back: bool in [false, true]:
		var shift: Vector2 = BACK_SHIFT if back else Vector2.ZERO
		var facing: Vector2 = Vector2(-1.0, 0.0) if back else Vector2(1.0, 0.0)
		var three: Enemy = _spawn(FRONT_3D + shift, facing, true)
		var flat: Enemy = _spawn(FRONT_2D + shift, facing, false)
		list.append({"flat": flat, "three": three, "back": back})
	_pairs = list
	print("[sonda] 2D usa atlas: %s | 3D usa atlas: %s | escala 2D %.2f, 3D %.2f" % [
			not ((list[0]["flat"] as Enemy)._sprite._atlas.is_empty()), not ((list[0]["three"] as Enemy)._sprite._atlas.is_empty()),
			(list[0]["flat"] as Enemy).art_scale, (list[0]["three"] as Enemy).art_scale])
	for state: String in ["idle", "andar", "aviso", "aviso_sem_brilho", "ataque", "brecha", "dano", "morte"]:
		for pair: Dictionary in _pairs:
			for who: String in ["flat", "three"]:
				_force(pair[who] as Enemy, state)
		await _wait(0.25)
		# Os estados que o tempo mexe (dano, ataque) são reforçados no quadro da foto.
		for pair: Dictionary in _pairs:
			for who: String in ["flat", "three"]:
				_force(pair[who] as Enemy, state)
		await get_tree().process_frame
		_report(state)
		_shot(state)
		if state.begins_with("aviso") or state == "ataque":
			_crops(state)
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
			enemy._anim_clock = 0.3
		"aviso":
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.99
		"aviso_sem_brilho":
			# O mesmo quadro q3 sem o pisca do aviso: as cores do boneco, sem o branco por cima.
			enemy._set_state(Enemy.State.TELEGRAPH)
			enemy._state_time = enemy._num("telegraph") * 0.9
		"ataque":
			enemy._set_state(Enemy.State.STRIKING)
			enemy._strike_clock = 0.01
		"brecha":
			enemy._set_state(Enemy.State.STUNNED)
			enemy._state_time = 0.35
		"dano":
			enemy._shake_left = 0.08
		"morte":
			enemy._set_state(Enemy.State.DYING)
			enemy._state_time = 0.3
	enemy._update_sprite(0.0)
	if state == "aviso_sem_brilho":
		enemy._sprite.set_glow(Palette.DANGER, 0.0)
	enemy.queue_redraw()


# Que quadro cada boneco mostra (animação, lado, recorte no atlas) e onde fica o pé na tela.
func _report(state: String) -> void:
	for pair: Dictionary in _pairs:
		for who: String in ["flat", "three"]:
			var enemy: Enemy = pair[who]
			var sprite: ActorSprite = enemy._sprite
			print("[sonda] %s %s %s: anim=%s lado=%s quadro=%d pé na tela=%s" % [
					state, "costas" if bool(pair["back"]) else "frente", who, sprite.shown_animation(), sprite.shown_side(),
					sprite.frame_index(), str(_screen_of(enemy))])


func _screen_of(node: Node2D) -> Vector2:
	return node.get_global_transform_with_canvas().origin


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


# Recorte ampliado (4x, sem suavizar) de cada par: 2D à esquerda, 3D à direita.
func _crops(state: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	for pair: Dictionary in _pairs:
		var feet_a: Vector2 = _screen_of(pair["flat"] as Enemy) * ratio
		var feet_b: Vector2 = _screen_of(pair["three"] as Enemy) * ratio
		var middle: Vector2 = (feet_a + feet_b) * 0.5 + Vector2(0.0, -72.0)
		var rect: Rect2i = Rect2i(int(middle.x) - CROP_W / 2, int(middle.y) - CROP_H / 2, CROP_W, CROP_H)
		rect = rect.intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
		var piece: Image = image.get_region(rect)
		piece.resize(piece.get_width() * ZOOM, piece.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
		var name: String = "%s_%s_4x" % [state, "costas" if bool(pair["back"]) else "frente"]
		piece.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, name]))
		_count += 1
		print("[sonda] recorte %s (%s)" % [name, str(rect)])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
