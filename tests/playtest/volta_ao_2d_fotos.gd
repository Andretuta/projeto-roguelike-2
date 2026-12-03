extends Node
## Fotos da VOLTA AO 2D (Programador de Inimigos e Projéteis, 02/12/2026), dentro do jogo oficial, sem janela:
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/volta_ao_2d_fotos.tscn -- --shots=res://production/qa/evidence/volta-ao-2d/rodada-1
## Três cenas, cada uma numa sala de verdade (combat_room) com o mundo parado e os estados forçados por código:
##   casa_pesos_1: herói 2D + Corda-Curta + Tique (o Tique na reserva: Corda-Curta a 55%);
##   casa_pesos_3: herói 2D + Atirador 2D (de frente e de costas);
##   o herói atacando (golpe 1, quadro ativo, a 8 direções de uma vez não: 4 direções) numa sala vazia.
## Grava cada cena inteira (1920x1080) e um recorte 3x em volta dos bonecos, e dados.json com o que cada boneco usa (atlas ou tira).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ZOOM: int = 3

var _shots: String = ""
var _room: CombatRoom = null
var _input: FakeInput = null
var _count: int = 0
var _data: Dictionary = {"cenas": []}


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.aim = current.aim
		return current


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if _shots == "" or ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	get_tree().create_timer(170.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _open_room(room_id: String, override: Dictionary = {}) -> void:
	if _room != null:
		_room.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	_input = FakeInput.new()
	var cfg: Dictionary = override
	if cfg.is_empty():
		cfg = (GameData.room(room_id) as Dictionary).duplicate(true)
		cfg["waves"] = []
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = cfg
	add_child(_room)
	await get_tree().process_frame
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.health = _room.hero.max_health
	await _wait(0.5)


func _spawn(actor: String, at: Vector2, toward: Vector2) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[actor]
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(actor), cfg, 0.0)
	_room.world.add_enemy(enemy, at)
	var facing: Vector2 = (toward - at).normalized()
	enemy.facing = facing
	enemy.aim_dir = facing
	enemy._shake_left = 0.0
	enemy._walk_left = 0.0
	enemy._strike_clock = -1.0
	enemy._anim_clock = 0.3
	enemy._set_state(Enemy.State.MOVING)
	enemy._update_sprite(0.0)
	return enemy


func _info(label: String, node: Node2D, sprite: ActorSprite) -> Dictionary:
	var feet: Vector2 = node.get_global_transform_with_canvas().origin
	return {"quem": label, "pe": [feet.x, feet.y], "usa_atlas": not sprite._atlas.is_empty() if sprite != null else false,
			"arte": sprite._art if sprite != null else "", "lado": sprite.shown_side() if sprite != null else "",
			"animacao": sprite.shown_animation() if sprite != null else "", "quadro": sprite.frame_index() if sprite != null else -1,
			"escala": sprite.get_global_transform_with_canvas().get_scale().x if sprite != null else 0.0}


func _play() -> void:
	# ---- Cena 1: casa_pesos_1, herói + Corda-Curta + Tique
	await _open_room("casa_pesos_1")
	var hero: Hero = _room.hero
	var base: Vector2 = hero.ground_pos
	var hero_sprite: ActorSprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	hero.facing = Vector2(1.0, 0.0)
	hero._update_sprite()
	var melee: Enemy = _spawn("corda_curta", base + Vector2(3.5, -3.5), base)
	var tique_a: Enemy = _spawn("tique", base + Vector2(-3.0, 3.0), base)
	var tique_b: Enemy = _spawn("tique", base + Vector2(-4.5, 1.5), base)
	await _wait(0.3)
	var records: Array = [_info("heroi", hero, hero_sprite), _info("corda_curta", melee, melee._sprite),
			_info("tique", tique_a, tique_a._sprite), _info("tique", tique_b, tique_b._sprite)]
	_save_scene("casa_pesos_1", records, [hero, melee, tique_a, tique_b])
	# ---- Cena 2: casa_pesos_3, herói + Atirador (de frente e de costas)
	await _open_room("casa_pesos_3")
	hero = _room.hero
	base = hero.ground_pos
	hero_sprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	hero.facing = Vector2(-1.0, 0.0)
	hero._update_sprite()
	var shooter_a: Enemy = _spawn("atirador_ponteiros", base + Vector2(4.5, -4.5), base)
	var shooter_b: Enemy = _spawn("atirador_ponteiros", base + Vector2(-4.0, -4.0), base + Vector2(-9.0, -9.0))
	await _wait(0.3)
	records = [_info("heroi", hero, hero_sprite), _info("atirador_de_frente", shooter_a, shooter_a._sprite),
			_info("atirador_de_costas", shooter_b, shooter_b._sprite)]
	_save_scene("casa_pesos_3", records, [hero, shooter_a, shooter_b])
	# ---- Cena 3: o herói atacando (golpe 1 em 4 direções), sala vazia
	await _open_room("", {"size_u": [30, 20], "hero_start": [15, 10], "attack_tokens": {"melee": 1, "ranged": 1}, "token_rest": 0.0, "waves": []})
	hero = _room.hero
	hero_sprite = hero.get_node_or_null(^"Sprite") as ActorSprite
	var directions: Array[Dictionary] = [{"id": "SE", "screen": Vector2(1.0, 1.0)}, {"id": "SO", "screen": Vector2(-1.0, 1.0)},
			{"id": "NO", "screen": Vector2(-1.0, -1.0)}, {"id": "NE", "screen": Vector2(1.0, -1.0)}]
	var attack_records: Array = []
	for entry: Dictionary in directions:
		var ground_dir: Vector2 = Iso.to_ground((entry["screen"] as Vector2) * 100.0).normalized()
		hero.ground_pos = Vector2(15.0, 10.0)
		_input.next.aim = ground_dir
		_input.next.attack_pressed = true
		var shot_taken: bool = false
		for _i: int in 800:
			_room.world.step(1.0 / 240.0)
			_input.next.aim = ground_dir
			if hero.state == Hero.State.ATTACK and hero_sprite.frame_index() >= 2 and not shot_taken:
				await _wait_frames(2)
				var rec: Dictionary = _info("heroi_ataca_" + str(entry["id"]), hero, hero_sprite)
				attack_records.append(rec)
				_save_crop("heroi_ataca_" + str(entry["id"]), [hero], 1)
				shot_taken = true
				break
		if not shot_taken:
			print("[sonda] FALTOU o quadro ativo em %s" % str(entry["id"]))
		for _j: int in 110:
			_room.world.step(1.0 / 60.0)
	(_data["cenas"] as Array).append({"cena": "heroi_atacando", "bonecos": attack_records})
	# Um quadro cheio do herói atacando (a primeira direção) para a foto 3 inteira
	hero.ground_pos = Vector2(15.0, 10.0)
	var first_dir: Vector2 = Iso.to_ground(Vector2(1.0, 1.0) * 100.0).normalized()
	_input.next.aim = first_dir
	_input.next.attack_pressed = true
	for _k: int in 800:
		_room.world.step(1.0 / 240.0)
		_input.next.aim = first_dir
		if hero.state == Hero.State.ATTACK and hero_sprite.frame_index() >= 2:
			break
	await _wait_frames(2)
	_save_full("heroi_atacando_cena")
	var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path("%s/dados.json" % _shots), FileAccess.WRITE)
	out.store_string(JSON.stringify(_data, "  "))
	out.close()
	_finish("fotos: %d" % _count, 0)


func _save_scene(label: String, records: Array, nodes: Array) -> void:
	(_data["cenas"] as Array).append({"cena": label, "bonecos": records})
	_save_full(label)
	_save_crop(label + "_recorte", nodes, ZOOM)


func _save_full(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1


# Recorte em volta dos pés dos bonecos (caixa que cabe todos, com folga), ampliado.
func _save_crop(label: String, nodes: Array, zoom: int) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	var box: Rect2 = Rect2()
	var first: bool = true
	for node: Node2D in nodes:
		var feet: Vector2 = node.get_global_transform_with_canvas().origin * ratio
		var one: Rect2 = Rect2(feet.x - 130.0, feet.y - 260.0, 260.0, 290.0)
		box = one if first else box.merge(one)
		first = false
	var rect: Rect2i = Rect2i(box).intersection(Rect2i(0, 0, image.get_width(), image.get_height()))
	var piece: Image = image.get_region(rect)
	if zoom > 1:
		piece.resize(piece.get_width() * zoom, piece.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	piece.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _wait_frames(n: int) -> void:
	for _i: int in n:
		await get_tree().process_frame


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
