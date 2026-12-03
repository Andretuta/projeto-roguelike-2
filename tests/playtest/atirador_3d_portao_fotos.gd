extends Node
## Portão de QA do Atirador 3D, parte com imagem (QA Lead, 01/12/2026). Na sala real do Salão, mundo parado:
## (1) medida em pixel no jogo: foto com e sem o inimigo, a diferença dá a caixa na tela e o pé;
## (2) lado a lado 2D (tiras) x 3D (atlas), mesma sala e luz; (3) atrás e na frente de um pilar;
## (4) rente à parede da frente. Sempre sem janela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/atirador_3d_portao_fotos.tscn -- --shots=res://production/qa/evidence/atirador-3d-no-jogo/rodada-2/opengl3
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ART: String = "atirador"
var _shots: String = ""
var _room: CombatRoom = null
var _count: int = 0

func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): _shots = a.trim_prefix("--shots=")
	if _shots == "" or ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_id = "salao_andar_1"
	add_child(_room)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()

func _spawn(at: Vector2, facing: Vector2, atlas: bool) -> Enemy:
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["atirador_ponteiros"]
	var held: Variant = ActorSprite._atlases.get(ART, null)
	if not atlas: ActorSprite._atlases[ART] = {}
	elif held != null and (held as Dictionary).is_empty(): ActorSprite._atlases.erase(ART)
	var e: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	e.setup(&"atirador_ponteiros", cfg, 0.0)
	_room.world.add_enemy(e, at)
	e.time_factor = 0.0
	e._set_state(Enemy.State.MOVING)
	e._anim_clock = 0.3
	e.facing = facing
	e.aim_dir = facing
	return e

func _look_at(ground: Vector2) -> void:
	_room.hero.visible = false
	_room.hero.ground_pos = ground + Vector2(2.5, 2.5)
	_room.hero.position = Iso.to_screen(_room.hero.ground_pos)
	_room.world.camera.snap_to(Iso.to_screen(ground))

func _settle() -> void:
	for i: int in 4:
		await get_tree().process_frame
	await get_tree().create_timer(0.3, true).timeout

func _image() -> Image:
	return get_viewport().get_texture().get_image()

func _save(img: Image, label: String) -> void:
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[portao] foto %s (%dx%d)" % [label, img.get_width(), img.get_height()])

# Caixa (px da tela) onde as duas fotos diferem.
func _diff_box(a: Image, b: Image, region: Rect2i) -> Rect2i:
	var minx: int = 99999; var miny: int = 99999; var maxx: int = -1; var maxy: int = -1
	for y: int in range(maxi(region.position.y, 0), mini(region.end.y, a.get_height())):
		for x: int in range(maxi(region.position.x, 0), mini(region.end.x, a.get_width())):
			var p: Color = a.get_pixel(x, y); var q: Color = b.get_pixel(x, y)
			if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.35:
				minx = mini(minx, x); maxx = maxi(maxx, x); miny = mini(miny, y); maxy = maxi(maxy, y)
	if maxx < 0: return Rect2i()
	return Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)

func _measure(at: Vector2, label: String, atlas: bool) -> void:
	_look_at(at)
	var e: Enemy = _spawn(at, Vector2(1, 0), atlas)
	e._update_sprite(0.0)
	await _settle()
	var with_img: Image = _image()
	e.visible = false
	await _settle()
	var without: Image = _image()
	e.visible = true
	var foot_screen: Vector2 = get_viewport().get_final_transform() * e.get_global_transform_with_canvas().origin
	var box: Rect2i = _diff_box(with_img, without, Rect2i(int(foot_screen.x) - 70, int(foot_screen.y) - 150, 140, 190))
	print("[portao] medida %s: caixa=%s altura=%d largura=%d base=%d pé_esperado_y=%.0f pé_x=%.0f centro_x=%d" % [
			label, box, box.size.y, box.size.x, box.end.y, foot_screen.y, foot_screen.x, box.position.x + box.size.x / 2])
	_save(with_img, "medida-" + label)
	e.queue_free()
	_room.world.enemies.erase(e)
	await _settle()

func _play() -> void:
	_room.set_process(false)
	_room.world.set_process(false)
	await _settle()
	# 1) medidas em pixel, no jogo
	var open: Vector2 = Vector2(22, 15)
	await _measure(open, "3d-idle", true)
	await _measure(open, "2d-idle", false)
	# 2) lado a lado, mesma sala e luz (a luz do Salão varia pela posição: pares na mesma linha de chão)
	_look_at(Vector2(22, 15))
	var f2: Enemy = _spawn(Vector2(20.0, 16.5), Vector2(1, 0), false)
	var f3: Enemy = _spawn(Vector2(24.0, 12.5), Vector2(1, 0), true)
	for e: Enemy in [f2, f3]: e._update_sprite(0.0)
	await _settle()
	_save(_image(), "01-lado-a-lado-2d-esquerda-3d-direita")
	f2.queue_free(); f3.queue_free(); _room.world.enemies.clear()
	# 3) pilar [10, 7.5]: atrás, na frente e no lado
	var pillar: Vector2 = Vector2(10, 7.5)
	_look_at(pillar)
	var behind: Enemy = _spawn(pillar + Vector2(0.0, -0.8), Vector2(1, 0), true)
	var behind2: Enemy = _spawn(pillar + Vector2(-0.8, 0.0), Vector2(1, 0), false)
	var front: Enemy = _spawn(pillar + Vector2(1.6, 1.6), Vector2(1, 0), true)
	for e: Enemy in [behind, behind2, front]: e._update_sprite(0.0)
	await _settle()
	_save(_image(), "02-pilar-3d-atras-direita-2d-atras-esquerda-3d-na-frente")
	behind.queue_free(); behind2.queue_free(); front.queue_free(); _room.world.enemies.clear()
	# 4) rente à parede da frente (a que recorta): borda de baixo da sala
	var size_u: Vector2 = _room.world.size
	var wall: Vector2 = Vector2(22, size_u.y - 0.9)
	_look_at(wall)
	var near: Enemy = _spawn(wall, Vector2(1, 0), true)
	var near2: Enemy = _spawn(wall + Vector2(3, -0.0), Vector2(1, 0), false)
	for e: Enemy in [near, near2]: e._update_sprite(0.0)
	await _settle()
	_save(_image(), "03a-sem-passo-do-mundo-parede-")
	for i: int in 30:
		_room.world.step(1.0 / 60.0)
	_look_at(wall)
	for e: Enemy in [near, near2]: e._update_sprite(0.0)
	await _settle()
	_save(_image(), "03-parede-da-frente-3d-esquerda-2d-direita")
	# 5) custo de quadro: 4 Atiradores 3D em vista, com atlas e luz, o mundo andando (inimigos parados no tempo)
	near.queue_free(); near2.queue_free(); _room.world.enemies.clear()
	_look_at(Vector2(22, 15))
	for i: int in (0 if OS.get_cmdline_user_args().has("--sem-inimigos") else 4):
		var e: Enemy = _spawn(Vector2(19.0 + i * 1.5, 14.0 + (i % 2) * 2.0), Vector2(1, 0), true)
		e._update_sprite(0.0)
	_room.world.set_process(true)
	await _settle()
	var times: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for i: int in 240:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
	times.sort()
	var total: float = 0.0
	for t: float in times: total += t
	print("[portao] custo 4 Atiradores 3D: média %.2f ms, p95 %.2f ms, pior %.2f ms (vsync pode limitar a 16,7)" % [
			total / times.size(), times[int(times.size() * 0.95)], times[times.size() - 1]])
	_finish("fotos: %d" % _count, 0)

func _finish(msg: String, code: int) -> void:
	print("[portao] %s" % msg)
	get_tree().quit(code)
