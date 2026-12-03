extends Node
## Sonda de captura "herói no salão" ([2] Artista Técnico, 30/11/2026).
## Abre o jogo, segura os inimigos, põe o herói em pontos fixos da sala (entrada,
## sob um lustre, junto de uma lanterna) e, em cada um, tira uma foto com a
## câmera do jogo e uma de perto (zoom 2), e mede chamadas de desenho e tempo
## de quadro. Serve para comparar antes e depois no mesmo lugar.
##
## Sempre sem janela na tela (production/TIME.md, "Rodar sem aparecer na tela"):
##   python tools/run_hidden.py --timeout 180 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/heroi_luz_probe.tscn -- \
##       --shots=res://production/qa/evidence/heroi-no-salao/depois-opengl3
## Argumentos depois do segundo "--": --shots=<pasta>, --hold=<s> (padrão 1.4),
## --sem-luz (desliga o bloco "lighting" do herói: é o "antes").
## O map_tint já é lido pelo CombatWorld (Programador Líder, 30/11/2026): a prévia ficou desligada.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const CLOSE_ZOOM: float = 2.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = "res://production/qa/evidence/heroi-no-salao/sonda"
var _hold: float = 1.4
var _points: Array[Dictionary] = []
var _index: int = -1
var _time: float = 0.0
var _phase: int = 0
var _close: bool = false
var _close_center: Vector2 = Vector2.ZERO
var _preview_tint: bool = false
# --fx: prévia dos fachos e poças do RoomLightFx (no lugar do FloorLight).
var _fx: bool = false
var _zoom_before: Vector2 = Vector2.ONE
var _limits_before: Vector4 = Vector4(-10000000, -10000000, 10000000, 10000000)
var _frames: int = 0
var _frame_ms_sum: float = 0.0
var _draw_max: float = 0.0
var _last_tick: int = 0
var _report: Array[String] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--hold="):
			_hold = maxf(0.5, float(argument.trim_prefix("--hold=")))
		elif argument == "--fx":
			_fx = true
		elif argument == "--sem-previa-tinta":
			_preview_tint = false
		elif argument == "--sem-luz":
			# "Antes": desliga o bloco "lighting" do herói só nesta execução.
			var all: Dictionary = GameData._read(GameData.ACTOR_SPRITES_PATH)
			var hero_cfg: Dictionary = (all.get("actors", {}) as Dictionary).get("heroi", {})
			var lighting: Dictionary = hero_cfg.get("lighting", {})
			lighting["enabled"] = false
			print("[sonda] luz do herói desligada (antes)")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	_main.connect(&"room_started", _on_room_started)
	# A primeira sala já começou dentro do add_child (Main._ready).
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room_started.call_deferred(first)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))


func _on_room_started(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	# Prévia do combinado com o [2] Programador Líder: quem já recebe a luz pelo
	# shader leva menos tinta do mapa no modulate ("map_tint" do bloco "lighting").
	# Só nesta sonda, até ele ler o dado no CombatWorld.
	var tint: float = ActorLighting.map_tint("heroi")
	if tint >= 0.0 and _preview_tint:
		world.set(&"_light_strength", tint)
		print("[sonda] prévia map_tint = %.2f (tinta do mapa no corpo)" % tint)
	if _fx and scenery != null and scenery.get_node_or_null(^"RoomLightFx") != null:
		print("[sonda] o RoomLightFx já está no jogo; --fx não faz nada")
	elif _fx and scenery != null:
		var windows: Array = scenery.get(&"_windows")
		var old_light: Node = scenery.get_node_or_null(^"FloorLight")
		if old_light != null:
			(old_light as CanvasItem).visible = false
		var fx: RoomLightFx = RoomLightFx.new()
		fx.name = "RoomLightFx"
		fx.setup(windows, ActorLighting.collect(scenery), GameData.scenery_kit(str(scenery.get(&"_kit"))).get("light_fx", {}))
		scenery.add_child(fx)
		if old_light != null:
			scenery.move_child(fx, old_light.get_index())
		print("[sonda] RoomLightFx: %d janelas, %d formas aditivas; budget antes %s" % [windows.size(), fx.light_count, str(scenery.budget())])
	_points.append({"name": "1-entrada", "at": room.hero.ground_pos})
	if scenery != null:
		var center: Vector2 = world.size * 0.5
		var lamps: Array[Vector2] = scenery.chandelier_spots()
		if not lamps.is_empty():
			var best: Vector2 = lamps[0]
			for spot: Vector2 in lamps:
				if spot.distance_to(center) < best.distance_to(center):
					best = spot
			# Um pouco à frente e à esquerda do lustre: a luz vem de cima e de trás, à direita.
			_points.append({"name": "2-lustre", "at": world.clamp_to_floor(best + Vector2(2.6, 3.4), 0.6)})
		for source: Dictionary in ActorLighting.collect(scenery):
			# As lanternas de parede vêm primeiro na lista (ActorLighting.collect).
			if float(source["height_px"]) > 120.0 and float(source["height_px"]) < 400.0:
				var at: Vector2 = source["at"]
				_points.append({"name": "3-lanterna", "at": world.clamp_to_floor(at + Vector2(-0.8, 2.6), 0.6)})
				break
	if scenery != null:
		var wins: Array = scenery.get(&"_windows")
		if not wins.is_empty():
			var win: Dictionary = wins[0]
			_points.append({"name": "4-janela", "at": world.clamp_to_floor(Vector2(win["wall"]) + Vector2(win["inward"]) * 4.5 + Vector2(1.5, 1.5), 0.6)})
	print("[sonda] pontos: %s" % str(_points.map(func(p: Dictionary) -> String: return "%s %s" % [p["name"], p["at"]])))
	_next_point()


func _process(delta: float) -> void:
	if _room == null or _index < 0 or _index >= _points.size():
		return
	_time += delta
	_room.hero.ground_pos = _points[_index]["at"]
	_measure()
	match _phase:
		0:
			if _time > _hold:
				_shoot(str(_points[_index]["name"]))
				_phase = 1
				_time = 0.0
				_close = true
		1:
			if _time > 0.35:
				_shoot(str(_points[_index]["name"]) + "-perto")
				_phase = 2
				_time = 0.0
		2:
			if _time > 0.3:
				_close = false
				var sprite: Sprite2D = _room.hero.get_node_or_null(^"Sprite") as Sprite2D
				if sprite != null and sprite.material is ShaderMaterial:
					var mat: ShaderMaterial = sprite.material
					_report.append("[sonda] %s: luzes no herói %s, pos %s, cor %s, borda %s %s" % [_points[_index]["name"],
							str(mat.get_shader_parameter("light_count")), str(mat.get_shader_parameter("light_pos")),
							str(mat.get_shader_parameter("light_col")), str(mat.get_shader_parameter("key_dir")),
							str(mat.get_shader_parameter("key_col"))])
				_report.append("[sonda] %s: chamadas de desenho (máx) %.0f, quadro médio %.2f ms (%.0f FPS), %d quadros" % [
						_points[_index]["name"], _draw_max, _frame_ms_sum / maxf(1.0, float(_frames)),
						1000.0 / maxf(0.001, _frame_ms_sum / maxf(1.0, float(_frames))), _frames])
				_next_point()


func _next_point() -> void:
	_index += 1
	_time = 0.0
	_phase = 0
	_frames = 0
	_frame_ms_sum = 0.0
	_draw_max = 0.0
	_last_tick = 0
	if _index >= _points.size():
		_finish("OK")


func _measure() -> void:
	var now: int = Time.get_ticks_usec()
	if _phase == 0 and _time > 0.4:
		if _last_tick > 0:
			_frame_ms_sum += float(now - _last_tick) / 1000.0
			_frames += 1
		_draw_max = maxf(_draw_max, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_last_tick = now


func _hold_camera() -> void:
	if _room == null or _room.world == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	if _close:
		if camera.zoom.x < CLOSE_ZOOM - 0.01:
			_zoom_before = camera.zoom
			_limits_before = Vector4(camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom)
		# Sem os limites da câmera no close: o herói fica no meio da foto.
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		camera.zoom = Vector2(CLOSE_ZOOM, CLOSE_ZOOM)
		camera.position = _room.hero.position + Vector2(0.0, -90.0)
	elif camera.zoom.x > CLOSE_ZOOM - 0.01:
		camera.zoom = _zoom_before
		camera.limit_left = int(_limits_before.x)
		camera.limit_top = int(_limits_before.y)
		camera.limit_right = int(_limits_before.z)
		camera.limit_bottom = int(_limits_before.w)


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_shots)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(shot_name + ".png")
	var image: Image = get_viewport().get_texture().get_image()
	var error: Error = image.save_png(path)
	# Onde o pé do herói caiu na foto (px da imagem), para recortar igual antes e depois.
	var feet: Vector2 = get_viewport().get_final_transform() * _room.hero.get_global_transform_with_canvas().origin
	var spot: FileAccess = FileAccess.open(path.get_basename() + ".pe.txt", FileAccess.WRITE)
	if spot != null:
		spot.store_string("%d %d" % [int(feet.x), int(feet.y)])
		spot.close()
	print("[sonda] foto %s: %s" % [path, "ok" if error == OK else "falhou (%d)" % error])


func _finish(reason: String) -> void:
	for line: String in _report:
		print(line)
	print("[sonda] FIM: %s  driver=%s  memória de textura %.1f MB" % [reason,
			RenderingServer.get_current_rendering_driver_name(),
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0 if reason == "OK" else 1)
