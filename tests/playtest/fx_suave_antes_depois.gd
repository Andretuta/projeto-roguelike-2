extends Node
## Antes e depois dos efeitos fluidos ([2] Artista Técnico, 01/12/2026): cada
## efeito do CombatFx desenhado do jeito de antes (suave = null) e do novo
## (CombatFxSuave), no jogo de verdade, quadro a quadro a 60 por segundo, mais o
## custo (chamadas de desenho e tempo de quadro) com o efeito parado no meio.
## Também a poeira (só existe no novo) e o piscar do dano de um inimigo.
## Só mede e fotografa: não muda nada do jogo.
##
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/fx_suave_antes_depois.tscn -- \
##       --shots=res://production/qa/vfx/efeitos-fluidos/<pasta-nova>

const MAIN_SCENE: String = "res://scenes/main.tscn"
const STEP: float = 1.0 / 60.0
const FRAMES: int = 24

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _report: Dictionary = {}
var _deltas: Array[float] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if _shots == "" or ShotGuard.refuses(_shots):
		print("[fxs] RECUSADO: falta --shots ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(170.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _process(delta: float) -> void:
	_deltas.append(delta)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	await get_tree().create_timer(1.5).timeout
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var fx: CombatFx = world.fx
	var suave: CombatFxSuave = CombatFxSuave.create()
	var hero: Hero = world.hero
	if OS.get_cmdline_user_args().has("--frio"):
		var hp: HoraParadaVfx = null
		for node: Node in fx.get_children():
			if node is HoraParadaVfx:
				hp = node
		if hp == null:
			hp = HoraParadaVfx.create(world)
		hp.begin_stop()
		for i: int in 30:
			hp.process_mode = Node.PROCESS_MODE_ALWAYS
			await RenderingServer.frame_post_draw
		_report["frio"] = true
	var decals: CanvasItem = _ground_layer(world)
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["suave_ligado_no_json"] = fx.suave != null
	var at: Vector2 = hero.ground_pos
	var kinds: Dictionary = {
		"nada": func() -> void: pass,
		"corte": func() -> void: fx.slash(at, Vector2(1.0, 0.0), 1.6, 110.0, false),
		"corte_forte": func() -> void: fx.slash(at, Vector2(1.0, 0.0), 1.9, 140.0, true),
		"badalada": func() -> void: fx.ring(at, 3.0),
		"faisca": func() -> void: fx.spark(at + Vector2(1.2, 0.0), 60.0, false),
		"faisca_forte": func() -> void: fx.spark(at + Vector2(1.2, 0.0), 60.0, true),
		"morte": func() -> void: fx.burst(at + Vector2(1.2, 0.6), 50.0, Color("b8862f"), 40.0),
		"poeira": func() -> void:
			fx.dust(at + Vector2(-0.3, 0.2), Vector2(1.0, 0.0), &"step")
			fx.dust(at + Vector2(0.4, -0.2), Vector2(0.0, 1.0), &"dodge_start")
			fx.dust(at + Vector2(0.0, 0.6), Vector2.ZERO, &"special"),
		"combo": func() -> void:
			fx.slash(at, Vector2(1.0, 0.0), 1.9, 140.0, true)
			fx.ring(at, 3.0)
			for i: int in 3:
				fx.spark(at + Vector2(1.2, -0.6 + 0.6 * i), 60.0, true)
			for i: int in 2:
				fx.burst(at + Vector2(1.6, -0.4 + 0.8 * i), 50.0, Color("b8862f"), 40.0)
			for i: int in 4:
				fx.dust(at + Vector2(-0.5 + 0.3 * i, 0.4), Vector2(1.0, 0.0), &"step"),
	}
	var custo: Dictionary = {}
	for mode: String in ["antes", "depois"]:
		fx.suave = null if mode == "antes" else suave
		var by_kind: Dictionary = {}
		for kind: String in kinds:
			(kinds[kind] as Callable).call()
			fx.tick(0.06)  # meio do efeito, parado
			fx.queue_redraw()
			decals.queue_redraw()
			by_kind[kind] = await _measure(90)
			fx.tick(10.0)
			fx.queue_redraw()
			decals.queue_redraw()
			await RenderingServer.frame_post_draw
		custo[mode] = by_kind
	_report["custo"] = custo
	print("[fxs] custo: %s" % JSON.stringify(custo))
	Engine.max_fps = 60
	for mode: String in ["antes", "depois"]:
		fx.suave = null if mode == "antes" else suave
		for kind: String in ["corte", "corte_forte", "badalada", "faisca_forte", "morte", "poeira"]:
			(kinds[kind] as Callable).call()
			for frame: int in FRAMES:
				fx.queue_redraw()
				decals.queue_redraw()
				await _shoot("%s-%s-%02d" % [kind, mode, frame])
				fx.tick(STEP)
			fx.tick(10.0)
	fx.suave = suave
	_report["tela_heroi"] = _to_image(hero.position)
	await _flash_shots(world)
	_write_json(_shots.path_join("fx.json"))
	_finish("OK")


# Piscar do dano: o inimigo mais perto do herói, piscando, ao lado dele sem piscar.
func _flash_shots(world: CombatWorld) -> void:
	if world.enemies.is_empty():
		_report["piscar"] = "sem inimigo na sala"
		return
	var enemy: Enemy = world.enemies[0]
	_report["tela_inimigo"] = _to_image(enemy.position)
	var sprite: ActorSprite = enemy.get(&"_sprite")
	if sprite == null:
		_report["piscar"] = "inimigo sem ActorSprite"
		return
	sprite.set_flash(false)
	await _shoot("piscar-inimigo-0-normal")
	sprite.set_flash(true)
	await _shoot("piscar-inimigo-1-piscando")
	sprite.set_flash(false)
	var hero_sprite: ActorSprite = world.hero.get(&"_sprite")
	if hero_sprite != null:
		hero_sprite.set_flash(true)
		await _shoot("piscar-heroi-1-piscando")
		hero_sprite.set_flash(false)


func _ground_layer(world: CombatWorld) -> CanvasItem:
	for node: Node in world.find_children("*", "", true, false):
		if node is GroundLayer:
			return node as CanvasItem
	return world


func _measure(frames: int) -> Dictionary:
	for i: int in 10:
		await RenderingServer.frame_post_draw
	_deltas.clear()
	var calls: Array[float] = []
	var gpu: Array[float] = []
	for i: int in frames:
		await RenderingServer.frame_post_draw
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	var d: Array = _deltas.duplicate()
	d.sort()
	calls.sort()
	gpu.sort()
	return {"quadro_ms": snappedf(1000.0 * float(d[d.size() / 2]), 0.01), "chamadas": calls[calls.size() / 2],
			"gpu_ms": snappedf(gpu[gpu.size() / 2], 0.01)}


func _to_image(local: Vector2) -> Array:
	var canvas: Vector2 = (_room.world.hero.get_parent() as Node2D).get_global_transform_with_canvas() * local
	var image: Vector2 = get_viewport().get_final_transform() * canvas
	return [image.x, image.y]


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	get_viewport().get_texture().get_image().save_png(path)


func _write_json(path: String) -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	print("[fxs] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
