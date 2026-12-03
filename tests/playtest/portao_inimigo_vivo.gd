extends Node
## Portão de QA (QA Lead, 02/12/2026): um inimigo de verdade, em tempo real, contra o herói parado e com vida enorme.
## Nasce, anda, avisa, ataca, leva dano e morre; o robô anota por quadro o estado, a animação e o quadro do desenho
## e fotografa (recorte 3x) os momentos. Com --count=8 (Tique) conta quantos estão mordendo ao mesmo tempo.
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/portao_inimigo_vivo.tscn -- --enemy=tique --count=8 --art3d=1 --shots=res://<pasta nova>
const ROOM: Dictionary = {"size_u": [30, 20], "hero_start": [15, 10], "attack_tokens": {"melee": 1, "ranged": 1, "swarm": 2},
		"token_rest": 0.0, "waves": []}

class QuietInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()

var _id: String = "tique"
var _count: int = 1
var _art3d: bool = true
var _shots: String = ""
var _seconds: float = 9.0
var _room: CombatRoom = null
var _log: PackedStringArray = []
var _taken: Dictionary = {}

func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--enemy="): _id = a.trim_prefix("--enemy=")
		elif a.begins_with("--count="): _count = int(a.trim_prefix("--count="))
		elif a.begins_with("--art3d="): _art3d = a.trim_prefix("--art3d=") == "1"
		elif a.begins_with("--shots="): _shots = a.trim_prefix("--shots=")
		elif a.begins_with("--seconds="): _seconds = float(a.trim_prefix("--seconds="))
	if _shots == "" or ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var all: Dictionary = GameData._read("res://assets/data/combat_enemies.json")["enemies"]
	if _id == "tique": (all["tique"] as Dictionary)["art_3d"] = _art3d
	_room = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	_room.hero_input_source = QuietInput.new()
	_room.room_override = ROOM
	add_child(_room)
	_room.hero.max_health = 1000000.0
	_room.hero.health = 1000000.0
	get_tree().create_timer(_seconds + 40.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()

func _spawn_all() -> Array[Enemy]:
	var cfg: Dictionary = (GameData._read("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[_id]
	var out: Array[Enemy] = []
	for i: int in _count:
		var e: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
		e.setup(StringName(_id), cfg, 0.0)
		var spot: Vector2 = Vector2(15.0 + 6.5, 10.0) if _count == 1 else Vector2(15.0 + 5.0 + float(i % 4) * 1.0, 8.0 + float(i / 4) * 1.0)
		_room.world.add_enemy(e, spot)
		out.append(e)
	return out

func _foot(e: Enemy) -> Vector2:
	return get_viewport().get_final_transform() * e.get_global_transform_with_canvas().origin

func _crop(e: Enemy, label: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	var f: Vector2 = _foot(e)
	var r: Rect2i = Rect2i(int(f.x) - 100, int(f.y) - 150, 200, 200).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var c: Image = img.get_region(r)
	c.resize(r.size.x * 3, r.size.y * 3, Image.INTERPOLATE_NEAREST)
	c.save_png(ProjectSettings.globalize_path("%s/%s_3x.png" % [_shots, label]))
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	print("[vivo] foto %s" % label)

func _once(key: String) -> bool:
	if _taken.has(key): return false
	_taken[key] = true
	return true

func _play() -> void:
	var list: Array[Enemy] = _spawn_all()
	var first: Enemy = list[0]
	var t: float = 0.0
	var max_attackers: int = 0
	var max_tokens: int = 0
	var max_telegraph: int = 0
	var times: Array[float] = []
	var hurt_done: bool = false
	var die_done: bool = false
	var last_us: int = Time.get_ticks_usec()
	var sprite_info: String = "sem desenho"
	if first._sprite != null:
		sprite_info = "atlas=%s art=%s escala=%.2f" % [not first._sprite._atlas.is_empty(), str(first._sprite.get("art")), first.art_scale]
	print("[vivo] %s x%d art3d=%s: %s" % [_id, _count, _art3d, sprite_info])
	while t < _seconds:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append(float(now - last_us) / 1000.0)
		last_us = now
		t += get_process_delta_time()
		var attackers: int = 0
		for e: Enemy in list:
			if is_instance_valid(e) and (e.state == Enemy.State.TELEGRAPH or e.state == Enemy.State.STRIKING): attackers += 1
		max_attackers = maxi(max_attackers, attackers)
		var tele: int = 0
		for e: Enemy in list:
			if is_instance_valid(e) and e.state == Enemy.State.TELEGRAPH: tele += 1
		max_telegraph = maxi(max_telegraph, tele)
		var token_name: StringName = StringName(str(((GameData._read("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)[_id] as Dictionary).get("token", "melee")))
		max_tokens = maxi(max_tokens, _room.world.tokens.in_use(token_name))
		if is_instance_valid(first) and first._sprite != null:
			_log.append("%.2f,%d,%s,%d,%d,%d" % [t, first.state, first._sprite.animation_name(), first._sprite.frame_index(), _room.world.projectiles.size(), attackers])
			if first.state == Enemy.State.TELEGRAPH and _once("aviso"): _crop(first, "aviso")
			if first.state == Enemy.State.TELEGRAPH and first.is_aim_locked() and _once("aviso_travado"): _crop(first, "aviso_travado")
			if (first.state == Enemy.State.STRIKING or _room.world.projectiles.size() > 0) and _once("ataque"): _crop(first, "ataque")
			if _room.world.projectiles.size() > 0 and _once("tiro_voo"):
				await get_tree().create_timer(0.1, true).timeout
				_crop(first, "tiro_voo")
			if first.state == Enemy.State.MOVING and first._walk_left > 0.0 and _once("andar"): _crop(first, "andar")
		if not hurt_done and t > 5.0 and is_instance_valid(first):
			hurt_done = true
			var s: Strike = Strike.new()
			s.damage = 5.0
			s.origin = _room.hero.ground_pos
			first.take_hit(s)
			await get_tree().process_frame
			await get_tree().process_frame
			_crop(first, "dano")
			print("[vivo] barra de vida: topo em %.0f px acima do pé; corpo do desenho %.0f px; vida %.0f/%.0f" % [
					first._body_height_px() * first.art_scale + 18.0, first._body_height_px(), first.health, first.max_health])
		if not die_done and t > 7.0 and is_instance_valid(first):
			die_done = true
			var k: Strike = Strike.new()
			k.damage = 100000.0
			k.origin = _room.hero.ground_pos
			first.take_hit(k)
			await get_tree().create_timer(0.25, true).timeout
			if is_instance_valid(first): _crop(first, "morte")
	times.sort()
	var total: float = 0.0
	for x: float in times: total += x
	var parts: PackedStringArray = []
	parts.append("máximo mordendo ao mesmo tempo: %d (de %d); avisando (TELEGRAPH) ao mesmo tempo: %d; fichas em uso: %d" % [max_attackers, _count, max_telegraph, max_tokens])
	parts.append("quadro: média %.2f ms, p95 %.2f ms, pior %.2f ms" % [total / times.size(), times[int(times.size() * 0.95)], times[times.size() - 1]])
	for p: String in parts: print("[vivo] " + p)
	var f: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots + "/linha_do_tempo.csv"), FileAccess.WRITE)
	f.store_line("t,estado,animacao,quadro,projeteis,atacando")
	for l: String in _log: f.store_line(l)
	f.close()
	_finish("ok", 0)

func _finish(msg: String, code: int) -> void:
	print("[vivo] %s" % msg)
	get_tree().quit(code)
