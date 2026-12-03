extends SceneTree
## PROVA (descartável) do [2] Diretor Técnico, 30/11/2026: quanto custa ter
## muitos inimigos vivos na sala. Não é usada pelo jogo.
##
## Abre a cena inicial (sala 1), mantém --vivos=N inimigos vivos e alertados em
## volta do herói (2 Corda-Curtas para cada Atirador; o herói não morre e não
## ataca), sem vsync, e mede --quadros=N quadros depois de 2 s: tempo de quadro
## (média, 99% e pior), chamadas de desenho, processo e desenho na CPU e na GPU.
## No fim mede quanto custa criar um inimigo e um projétil (para decidir pooling).
## Sempre pelo tools/run_hidden.py (render de verdade, sem janela na tela):
##   python tools/run_hidden.py --timeout 240 -- --windowed --resolution 1280x720 \
##       -s res://prototypes/perf_inimigos/inimigos.gd -- --vivos=14

const WARMUP: int = 120

var _wanted: int = 14
var _frames_wanted: int = 900
var _scenes: Dictionary = {}
var _cfg: Dictionary = {}
var _room: CombatRoom = null
var _frame: int = 0
var _last: int = 0
var _times: Array[float] = []
var _draw: Array[float] = []
var _proc_sum: float = 0.0
var _cpu_sum: float = 0.0
var _gpu_sum: float = 0.0
var _proj_max: int = 0
var _spawned: int = 0
## --projeteis=N: mantém N projéteis no ar, longe do herói (padrões de tiro).
var _bullets: int = 0
## --marcas: põe a Marca da Hora Parada nos inimigos (pior caso: presa a cada um,
## intercalada com os bonecos): até 3 traços cada, 30 no total, e um anel de 12 marcas.
var _marks: bool = false
var _marked: Dictionary = {}
var _strokes: int = 0
var _mark_material: CanvasItemMaterial = null
var _fired: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--vivos="):
			_wanted = int(arg.trim_prefix("--vivos="))
		elif arg.begins_with("--projeteis="):
			_bullets = int(arg.trim_prefix("--projeteis="))
		elif arg == "--marcas":
			_marks = true
		elif arg.begins_with("--quadros="):
			_frames_wanted = int(arg.trim_prefix("--quadros="))
	_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	var enemies: Dictionary = _cfg.get("enemies", {})
	for id: String in enemies:
		_scenes[id] = load(str(enemies[id].get("scene", "")))
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	process_frame.connect(_tick)


func _tick() -> void:
	_frame += 1
	if _room == null:
		var rooms: Array[Node] = root.find_children("*", "CombatRoom", true, false)
		if rooms.is_empty():
			return
		_room = rooms[0]
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var hero: Hero = _room.hero
	if hero == null:
		return
	hero.health = hero.max_health
	_top_up(hero)
	var now: int = Time.get_ticks_usec()
	if _frame > WARMUP and _last > 0:
		_times.append(float(now - _last) / 1000.0)
		_draw.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_cpu_sum += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) \
				+ RenderingServer.get_frame_setup_time_cpu()
		_gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		_proj_max = maxi(_proj_max, _room.world.projectiles.size())
	_last = now
	if _times.size() >= _frames_wanted:
		_report()


# Mantém N vivos: 2 Corda-Curtas para cada Atirador, num anel de 3 a 6 U do herói.
func _top_up(hero: Hero) -> void:
	var world: CombatWorld = _room.world
	var all: Dictionary = _cfg.get("enemies", {})
	while world.enemies.size() < _wanted:
		var id: String = "atirador_ponteiros" if _spawned % 3 == 2 else "corda_curta"
		var enemy: Enemy = (_scenes[id] as PackedScene).instantiate()
		enemy.setup(StringName(id), (all[id] as Dictionary).duplicate(true), 0.1, true)
		var angle: float = TAU * float(_spawned) / 7.3
		var at: Vector2 = hero.ground_pos + Vector2.from_angle(angle) * (3.0 + float(_spawned % 4))
		world.add_enemy(enemy, world.clamp_to_floor(at, enemy.body_radius))
		_spawned += 1
	if _marks:
		_mark_enemies(world)
	# Projéteis num anel a 7 U do herói, voando de lado (não acertam ninguém).
	while world.projectiles.size() < _bullets:
		var angle_p: float = TAU * float(_fired) / 37.0
		var spot: Vector2 = hero.ground_pos + Vector2.from_angle(angle_p) * 7.0
		var projectile: Projectile = Projectile.new()
		projectile.setup(Vector2.from_angle(angle_p + PI * 0.5) * 3.0, 0.25, 0.0, 4.0, 80.0, null)
		world.add_projectile(projectile, world.clamp_to_floor(spot, 0.3))
		_fired += 1


func _mark_enemies(world: CombatWorld) -> void:
	if _mark_material == null:
		_mark_material = CanvasItemMaterial.new()
		_mark_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for enemy: Enemy in world.enemies:
		if _marked.has(enemy):
			continue
		_marked[enemy] = true
		var ring: Node2D = MarkRing.new()
		ring.material = _mark_material
		ring.z_index = -1
		enemy.add_child(ring)
		for i: int in 3:
			if _strokes >= 30:
				break
			var line: Line2D = Line2D.new()
			line.points = PackedVector2Array([Vector2(-30, -40 - 18 * i), Vector2(30, -70 - 18 * i)])
			line.width = 4.0
			line.default_color = Color(0.45, 0.95, 1.0, 0.85)
			line.material = _mark_material
			enemy.add_child(line)
			_strokes += 1


class MarkRing:
	extends Node2D
	func _draw() -> void:
		for i: int in 12:
			var a: float = TAU * float(i) / 12.0
			var at: Vector2 = Vector2(cos(a) * 56.0, sin(a) * 28.0)
			draw_line(at * 0.85, at, Color(0.45, 0.95, 1.0, 0.9), 3.0)


func _report() -> void:
	var sorted: Array[float] = _times.duplicate()
	sorted.sort()
	var n: float = float(_times.size())
	var total: float = 0.0
	for t: float in _times:
		total += t
	var draw_total: float = 0.0
	var draw_max: float = 0.0
	for d: float in _draw:
		draw_total += d
		draw_max = maxf(draw_max, d)
	print("[inimigos] vivos=%d projeteis=%d marcas=%s driver=%s quadros=%d: média %.2f ms, 99%% %.2f ms, pior %.2f ms; desenho CPU %.2f ms, GPU %.2f ms; chamadas média %.0f, máximo %.0f; projéteis no ar até %d" % [
			_wanted, _bullets, str(_marks), RenderingServer.get_current_rendering_driver_name(), _times.size(), total / n,
			sorted[int(n * 0.99) - 1], sorted[-1], _cpu_sum / n, _gpu_sum / n,
			draw_total / n, draw_max, _proj_max])
	_measure_creation()
	quit(0)


# Custo de criar (instanciar + setup + entrar na árvore) e tirar um inimigo e um projétil.
func _measure_creation() -> void:
	var world: CombatWorld = _room.world
	var all: Dictionary = _cfg.get("enemies", {})
	for id: String in _scenes:
		var started: int = Time.get_ticks_usec()
		var made: Array[Enemy] = []
		for i: int in 20:
			var enemy: Enemy = (_scenes[id] as PackedScene).instantiate()
			enemy.setup(StringName(id), (all[id] as Dictionary).duplicate(true), 0.1, true)
			world.add_enemy(enemy, world.clamp_to_floor(_room.hero.ground_pos + Vector2(8.0, 0.0), 0.5))
			made.append(enemy)
		var per: float = float(Time.get_ticks_usec() - started) / 1000.0 / 20.0
		print("[inimigos] criar um %s: %.3f ms" % [id, per])
	var started_p: int = Time.get_ticks_usec()
	for i: int in 50:
		var projectile: Projectile = Projectile.new()
		projectile.setup(Vector2(1.0, 0.0), 0.25, 1.0, 10.0, 80.0, null)
		world.add_projectile(projectile, _room.hero.ground_pos + Vector2(0.0, 9.0))
	print("[inimigos] criar um projétil: %.3f ms" % [float(Time.get_ticks_usec() - started_p) / 1000.0 / 50.0])
