extends Node
## Roteiro de demonstração da trilha C da versão do jam ([2] Artista Técnico,
## 01/12/2026): friso dourado do elite e o visual da Hora Parada (tela fria,
## Marca ciano, clarão do Estalo), no jogo de verdade, com 12 Corda-Curtas
## segurados em volta do herói. Serve de exemplo de como ligar (veja _hora_parada).
##
## Rodar sempre escondido, com tempo limite, numa pasta NOVA de fotos:
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/jam_vfx_demo.tscn -- \
##       --modo=fotos --shots=res://production/qa/vfx/jam/<pasta-nova>
## Modos:
##   --modo=fotos      fotos do friso e da Hora Parada (--sem-passe: sem o passe de tela)
##   --modo=medir      --saida=<arquivo.json>: custo por quadro, 12 marcados
##   --modo=igualdade  --velho=<pasta com os .gdshader antigos>: mesmo quadro com os
##                     shaders antigos e os novos, tudo desligado (tem de dar igual)

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ENEMY_ID: String = "corda_curta"
const COUNT: int = 12

var _main: Node = null
var _room: CombatRoom = null
var _mode: String = "fotos"
var _shots: String = ""
var _out: String = ""
var _old_dir: String = ""
var _no_pass: bool = false
var _enemies: Array[Enemy] = []
var _vfx: HoraParadaVfx = null
var _stamps: Array[int] = []
var _clocks: Array[Node] = []
var _report: Dictionary = {}


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--modo="):
			_mode = argument.trim_prefix("--modo=")
		elif argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--saida="):
			_out = argument.trim_prefix("--saida=")
		elif argument.begins_with("--velho="):
			_old_dir = argument.trim_prefix("--velho=")
		elif argument == "--sem-passe":
			_no_pass = true
	if _shots != "" and _has_png(_shots):
		print("[demo] RECUSADO: a pasta de fotos já tem PNG: %s" % _shots)
		get_tree().quit(2)
		return
	if _mode == "medir":
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		for priority: int in [-1000000, 1000000]:
			var clock: Node = (load("res://tests/playtest/jam_vfx_clock.gd") as GDScript).new()
			clock.process_priority = priority
			add_child(clock)
			_clocks.append(clock)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	RenderingServer.frame_post_draw.connect(func() -> void: _stamps.append(Time.get_ticks_usec()))
	get_tree().create_timer(180.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	await get_tree().create_timer(1.0).timeout
	world.hero.ground_pos = world.size * Vector2(0.45, 0.5)
	_spawn_ring()
	await get_tree().create_timer(2.0).timeout
	print("[demo] driver=%s inimigos=%d" % [RenderingServer.get_current_rendering_driver_name(), world.enemies.size()])
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	if _no_pass:
		for node: Node in get_tree().root.find_children("ScreenGrade", "CanvasLayer", true, false):
			node.free()
	match _mode:
		"fotos":
			await _photos()
		"medir":
			await _measure()
		"igualdade":
			await _equality()
	_finish("OK")


func _spawn_ring() -> void:
	var world: CombatWorld = _room.world
	var cfg: Dictionary = GameData.load_json(GameData.ENEMIES_PATH).get("enemies", {}).get(ENEMY_ID, {})
	var center: Vector2 = world.hero.ground_pos
	for i: int in COUNT:
		var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
		enemy.setup(StringName(ENEMY_ID), cfg.duplicate(true), 0.1)
		var ring: float = 2.4 if i < 6 else 4.0
		var angle: float = TAU * float(i % 6) / 6.0 + (0.5 if i >= 6 else 0.0)
		world.add_enemy(enemy, center + Vector2.from_angle(angle) * ring)
		_enemies.append(enemy)


# ------------------------------------------------------------------ fotos

func _photos() -> void:
	var hero: Hero = _room.world.hero
	var elite: Enemy = _enemies[1]
	_report["elite_na_tela"] = _to_image(elite.position - Vector2(0.0, 70.0))
	await _shoot("el-00-sem-friso")
	EliteTrim.apply(elite)
	for i: int in 6:
		await get_tree().create_timer(0.4).timeout
		await _shoot("el-%02d-friso" % (i + 1))
	# --- Hora Parada: é assim que a lógica liga o visual ---
	_vfx = HoraParadaVfx.create(_room.world)
	_vfx.manual_clock = true
	_vfx.reached.connect(func(enemy: Node2D) -> void: print("[demo] estalo chegou em %s" % enemy.name))
	await _shoot("hp-00-antes")
	_vfx.begin_stop()
	_vfx.step(0.07)
	await _shoot("hp-01-esfriando")
	_vfx.step(0.2)
	await _shoot("hp-02-fria")
	var fria: Node = _vfx.get_node_or_null("HoraParadaFria")
	if fria != null:
		var rect: ColorRect = fria.get_child(0) as ColorRect
		print("[demo] camada reserva: visivel=%s cor=%s tamanho=%s" % [rect.is_visible_in_tree(), str(rect.color), str(rect.size)])
	for i: int in 3:
		for k: int in i + 1:
			_vfx.mark(_enemies[i])
	_vfx.step(0.03)
	await _shoot("hp-03-marcas-3-golpe-saltando")
	for i: int in range(3, COUNT):
		_vfx.mark(_enemies[i])
		if i % 3 == 0:
			_vfx.mark(_enemies[i])
	_vfx.step(0.3)
	await _shoot("hp-04-marcas-12")
	_vfx.release(hero)
	var t: float = 0.0
	for at: float in [0.0, 0.03, 0.06, 0.1, 0.15, 0.22, 0.3, 0.45]:
		_vfx.step(at - t)
		t = at
		await _shoot("hp-05-estalo-%03d" % int(round(at * 1000.0)))
	_vfx.step(1.0)
	await _shoot("hp-06-depois")
	_report["hud_layer"] = 20
	_write_json(_shots.path_join("demo.json"))


func _to_image(local: Vector2) -> Array:
	var canvas: Vector2 = (_room.world as Node2D).get_global_transform_with_canvas() * local
	var image: Vector2 = get_viewport().get_final_transform() * canvas
	return [image.x, image.y]


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = get_viewport().get_texture().get_image().save_png(path)
	print("[demo] foto %s: %s" % [shot_name, "ok" if error == OK else "falhou"])


func _has_png(folder: String) -> bool:
	var dir: DirAccess = DirAccess.open(ProjectSettings.globalize_path(folder))
	if dir == null:
		return false
	for file: String in dir.get_files():
		if file.ends_with(".png"):
			return true
	return false


# ------------------------------------------------------------------ igualdade

func _equality() -> void:
	_room.world.process_mode = Node.PROCESS_MODE_DISABLED
	var swaps: Array[Dictionary] = []
	for pair: Array in [["actor_sprite.gdshader", "res://src/shaders/actor_sprite.gdshader"],
			["screen_grade.gdshader", "res://src/shaders/screen_grade.gdshader"]]:
		var old_shader: Shader = Shader.new()
		old_shader.code = FileAccess.get_file_as_string(_old_dir.path_join(str(pair[0])))
		swaps.append({"new": load(str(pair[1])), "old": old_shader})
	await _shoot("igual-novo-a")
	_swap_shaders(swaps, true)
	await _shoot("igual-velho")
	_swap_shaders(swaps, false)
	await _shoot("igual-novo-b")


func _swap_shaders(swaps: Array[Dictionary], to_old: bool) -> void:
	var swapped: int = 0
	for node: Node in get_tree().root.find_children("*", "CanvasItem", true, false):
		var material: ShaderMaterial = (node as CanvasItem).material as ShaderMaterial
		if material == null:
			continue
		for swap: Dictionary in swaps:
			if material.shader == (swap["old"] if not to_old else swap["new"]):
				var params: Dictionary = {}
				for info: Dictionary in material.shader.get_shader_uniform_list():
					params[info["name"]] = material.get_shader_parameter(info["name"])
				material.shader = swap["old"] if to_old else swap["new"]
				for key: String in params:
					material.set_shader_parameter(key, params[key])
				swapped += 1
	print("[demo] materiais trocados para o shader %s: %d" % ["antigo" if to_old else "novo", swapped])


# ------------------------------------------------------------------ medidas

func _measure() -> void:
	var rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await _frames(60)
	_report["base"] = await _row()
	var t0: int = Time.get_ticks_usec()
	EliteTrim.apply(_enemies[0])
	_report["friso_aplicar_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	_report["friso_1"] = await _row()
	for enemy: Enemy in _enemies:
		EliteTrim.apply(enemy)
	_report["friso_12"] = await _row()
	for enemy: Enemy in _enemies:
		EliteTrim.remove(enemy)
	_vfx = HoraParadaVfx.create(_room.world)
	await _frames(10)
	# Primeira vez de cada coisa: tempo da chamada e o quadro seguinte.
	_stamps.clear()
	await RenderingServer.frame_post_draw
	t0 = Time.get_ticks_usec()
	_vfx.begin_stop()
	var stop_call: float = (Time.get_ticks_usec() - t0) / 1000.0
	var after_stop: Array[float] = await _frames(6)
	t0 = Time.get_ticks_usec()
	_vfx.mark(_enemies[0])
	var mark_call: float = (Time.get_ticks_usec() - t0) / 1000.0
	var after_mark: Array[float] = await _frames(6)
	_report["primeira_vez"] = {"begin_stop_ms": stop_call, "quadros_depois_ms": after_stop,
			"mark_ms": mark_call, "quadros_depois_da_marca_ms": after_mark}
	await _frames(30)
	_report["fria"] = await _row()
	for enemy: Enemy in _enemies:
		_vfx.mark(enemy)
		_vfx.mark(enemy)
	await _frames(30)
	_report["fria_12_marcas"] = await _row()
	var rounds: Array = []
	for round_: int in 5:
		if round_ > 0:
			_vfx.begin_stop()
			for enemy: Enemy in _enemies:
				_vfx.mark(enemy)
			await _frames(30)
		_stamps.clear()
		await RenderingServer.frame_post_draw
		t0 = Time.get_ticks_usec()
		_vfx.release(_room.world.hero)
		var call_ms: float = (Time.get_ticks_usec() - t0) / 1000.0
		var start: int = Time.get_ticks_usec()
		var process: Array = []
		var calls: Array = []
		while Time.get_ticks_usec() - start < 600000:
			await RenderingServer.frame_post_draw
			process.append((_clocks[1].stamp - _clocks[0].stamp) / 1000.0)
			calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var frames: Array = []
		for i: int in range(1, _stamps.size()):
			frames.append((_stamps[i] - _stamps[i - 1]) / 1000.0)
		rounds.append({"release_ms": snappedf(call_ms, 0.001), "quadro_ms": _stats(frames), "process_ms": _stats(process),
				"draw_calls": _stats(calls)})
		print("[demo] estalo %d: %s" % [round_, str(rounds[-1])])
		await _frames(30)
	_report["estalo"] = rounds
	_report["depois"] = await _row()
	_write_json(_out)


func _row() -> Dictionary:
	var rid: RID = get_viewport().get_viewport_rid()
	await _frames(20)
	var process: Array = []
	var calls: Array = []
	var gpu: Array = []
	_stamps.clear()
	for i: int in 181:
		await RenderingServer.frame_post_draw
		process.append((_clocks[1].stamp - _clocks[0].stamp) / 1000.0)
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	var frames: Array = []
	for i: int in range(1, _stamps.size()):
		frames.append((_stamps[i] - _stamps[i - 1]) / 1000.0)
	var row: Dictionary = {"quadro_ms": _stats(frames), "process_ms": _stats(process), "draw_calls": _stats(calls),
			"gpu_ms": _stats(gpu)}
	print("[demo] linha: %s" % str(row))
	return row


func _frames(count: int) -> Array[float]:
	_stamps.clear()
	for i: int in count + 1:
		await RenderingServer.frame_post_draw
	var out: Array[float] = []
	for i: int in range(1, _stamps.size()):
		out.append(snappedf((_stamps[i] - _stamps[i - 1]) / 1000.0, 0.01))
	return out


func _stats(values: Array) -> Dictionary:
	var sorted: Array = values.duplicate()
	sorted.sort()
	if sorted.is_empty():
		return {}
	return {"mediana": snappedf(sorted[sorted.size() / 2], 0.001), "p95": snappedf(sorted[int(sorted.size() * 0.95)], 0.001),
			"max": snappedf(sorted[sorted.size() - 1], 0.001)}


func _write_json(path: String) -> void:
	if path == "":
		return
	var full: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(full.get_base_dir())
	var file: FileAccess = FileAccess.open(full, FileAccess.WRITE)
	file.store_string(JSON.stringify(_report, "  "))
	file.close()


func _finish(reason: String) -> void:
	print("[demo] FIM: %s  driver=%s" % [reason, RenderingServer.get_current_rendering_driver_name()])
	get_tree().quit(0 if reason == "OK" else 1)
