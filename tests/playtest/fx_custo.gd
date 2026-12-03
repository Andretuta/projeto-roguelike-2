extends Node
## Custo e quadro a quadro dos efeitos de combate de hoje (CombatFx: corte,
## anel da Badalada, faísca do acerto, estouro de morte), no jogo de verdade
## ([2] Artista Técnico, 01/12/2026; pedido do chefe f95c939f item 3). Só mede e
## fotografa: não muda nada do jogo. O mundo fica parado e o relógio dos efeitos
## anda à mão, 1/60 s por quadro, para as fotos e as medidas serem repetíveis.
##
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/fx_custo.tscn -- \
##       --room=casa_pesos_1 --shots=res://production/qa/tripo-heroi/rodada1/<pasta-nova>

const MAIN_SCENE: String = "res://scenes/main.tscn"
const STEP: float = 1.0 / 60.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _report: Dictionary = {}
var _deltas: Array[float] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if _shots == "" or _has_png(_shots):
		print("[fx] RECUSADO: falta --shots ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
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
	var hero: Hero = world.hero
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	var at: Vector2 = hero.ground_pos
	var kinds: Dictionary = {
		"nada": func() -> void: pass,
		"corte": func() -> void: world.fx.slash(at, Vector2(1.0, 0.0), 1.6, 110.0, false),
		"corte_forte": func() -> void: world.fx.slash(at, Vector2(1.0, 0.0), 1.9, 140.0, true),
		"badalada": func() -> void: world.fx.ring(at, 3.0),
		"faisca": func() -> void: world.fx.spark(at + Vector2(1.2, 0.0), 60.0, false),
		"estouro": func() -> void: world.fx.burst(at + Vector2(1.2, 0.6), 50.0, Color("b8862f"), 40.0),
		"combo": func() -> void:
			world.fx.slash(at, Vector2(1.0, 0.0), 1.9, 140.0, true)
			world.fx.ring(at, 3.0)
			for i: int in 3:
				world.fx.spark(at + Vector2(1.2, -0.6 + 0.6 * i), 60.0, true)
			for i: int in 2:
				world.fx.burst(at + Vector2(1.6, -0.4 + 0.8 * i), 50.0, Color("b8862f"), 40.0),
	}
	var custo: Dictionary = {}
	for kind: String in kinds:
		(kinds[kind] as Callable).call()
		world.fx.tick(0.05)  # meio do efeito, parado
		custo[kind] = await _measure(90)
		world.fx.tick(10.0)  # some
		await RenderingServer.frame_post_draw
	_report["custo"] = custo
	print("[fx] custo: %s" % JSON.stringify(custo))
	# quadro a quadro (60 por segundo) de cada efeito, para ver onde "pisca"
	Engine.max_fps = 60
	for kind: String in ["corte_forte", "badalada", "faisca", "estouro"]:
		(kinds[kind] as Callable).call()
		for frame: int in 20:
			await _shoot("%s-%02d" % [kind, frame])
			world.fx.tick(STEP)
		world.fx.tick(10.0)
	_report["tela_heroi"] = _to_image(hero.position)
	_write_json(_shots.path_join("fx.json"))
	_finish("OK")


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


func _has_png(folder: String) -> bool:
	var dir: DirAccess = DirAccess.open(ProjectSettings.globalize_path(folder))
	if dir == null:
		return false
	for file: String in dir.get_files():
		if file.ends_with(".png"):
			return true
	return false


func _write_json(path: String) -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	print("[fx] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
