extends Node
## Protótipo do caminho B (3D ao vivo dentro do jogo 2D), só para registro
## ([2] Artista Técnico, 01/12/2026; pedido do chefe f95c939f item 2 e as três
## condições do [2] Diretor Técnico em production/decisao-bonecos-3d.md).
##
## Forma do "atlas ao vivo": UMA SubViewport (5 × 4 células de 256 px) com um mundo
## 3D próprio e uma câmera ortográfica na vista do jogo (30° de elevação, 0,01
## unidade por px); cada boneco 3D (herói do Tripo reduzido a 10 mil triângulos,
## com esqueleto e a corrida) ocupa uma célula. No jogo, cada boneco é um Sprite2D
## que mostra a sua célula, no y_sort dos atores (_actors), então fica atrás ou
## na frente dos pilares como os outros. Luz: toon de 3 valores + as lanternas da
## sala (até 4 por boneco, na conta do actor_sprite.gdshader). Contorno: casco
## invertido (next_pass).
##
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/prototipo_b/prototipo_b.tscn -- \
##       --room=casa_pesos_1 --shots=res://production/qa/tripo-heroi/rodada1/<pasta-nova>

const MAIN_SCENE: String = "res://scenes/main.tscn"
const MODEL: String = "res://tests/playtest/prototipo_b/heroi_10k.glb"
const TOON: Shader = preload("res://tests/playtest/prototipo_b/toon_b.gdshader")
const OUTLINE: Shader = preload("res://tests/playtest/prototipo_b/contorno_b.gdshader")
const COLS: int = 5
const ROWS: int = 4
const CELL: int = 256
const PIVOT: Vector2 = Vector2(128.0, 224.0)
const PX: float = 0.01
const SCALE: float = 1.52  # a mesma escala da ferramenta (144 px de figura em pé, direção se)
const ELEV: float = 30.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _report: Dictionary = {}
var _deltas: Array[float] = []
var _viewport: SubViewport = null
var _camera: Camera3D = null
var _bonecos: Array[Dictionary] = []
var _lights: Array[Dictionary] = []
var _hip_offset: Vector3 = Vector3.INF
var _lights_off: bool = false
var _ambient: Color = Color(1, 1, 1, 0)


# Centro médio (no chão) do quadril durante a corrida, menos o do descanso, no
# espaço do modelo (sem giro nem escala).
func _measure_hip(model: Node3D) -> Vector3:
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		return Vector3.ZERO
	var skeleton: Skeleton3D = skeletons[0] as Skeleton3D
	var player: AnimationPlayer = players[0] as AnimationPlayer
	var hip: int = skeleton.find_bone("Hip")
	if hip < 0:
		return Vector3.ZERO
	var anim_name: StringName = player.get_animation_list()[0]
	for n: StringName in player.get_animation_list():
		if String(n).to_lower().contains("run"):
			anim_name = n
	var to_model: Transform3D = model.global_transform.affine_inverse() * skeleton.global_transform
	var rest: Vector3 = to_model * skeleton.get_bone_global_rest(hip).origin
	player.play(anim_name)
	var length: float = player.get_animation(anim_name).length
	var sum: Vector3 = Vector3.ZERO
	var count: int = 24
	for k: int in count:
		player.seek(length * float(k) / float(count), true)
		sum += to_model * skeleton.get_bone_global_pose(hip).origin
	var mean: Vector3 = sum / float(count)
	player.stop()
	return Vector3(mean.x - rest.x, 0.0, mean.z - rest.z)


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if _shots == "" or _has_png(_shots):
		print("[b] RECUSADO: falta --shots ou a pasta já tem PNG")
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
	if _room == null:
		return
	for b: Dictionary in _bonecos:
		if (b["sprite"] as Sprite2D).visible:
			_place(b)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	await get_tree().create_timer(1.5).timeout
	_lights = ActorLighting.collect(world.kit_scenery())
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["luzes_da_sala"] = _lights.size()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_make_viewport()
	RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(), true)
	var hero: Hero = world.hero
	for node: Node in hero.find_children("*", "", true, false):
		if not node is CanvasItem:
			continue
		var mat: ShaderMaterial = (node as CanvasItem).material as ShaderMaterial
		if mat != null and mat.get_shader_parameter("ambient") != null:
			_ambient = mat.get_shader_parameter("ambient")
			break
	_report["ambiente"] = [_ambient.r, _ambient.g, _ambient.b, _ambient.a]
	# lugares: 0 ao lado do herói (lado a lado), 1 atrás e 2 na frente do mesmo
	# pilar, 3 perto da lanterna mais forte, o resto numa roda em volta do herói
	var spots: Array[Vector2] = [hero.ground_pos + Vector2(1.0, -1.0)]
	var faces: Array[Vector2] = [Vector2(1.0, 0.0)]
	var pillar: Pillar = _nearest_pillar(hero.ground_pos)
	if pillar != null:
		_report["pilar"] = [pillar.ground_pos.x, pillar.ground_pos.y]
		# atrás: 20 px acima e 25 px à direita do pé do pilar (meio escondido);
		# na frente: 30 px abaixo e 25 px à esquerda (cobre a base)
		spots.append(pillar.ground_pos + Vector2(-0.175, -0.725))
		faces.append(Vector2(1.0, 1.0))
		spots.append(pillar.ground_pos + Vector2(0.375, 0.925))
		faces.append(Vector2(1.0, 0.0))
	var lamp: Dictionary = _strongest_light()
	if not lamp.is_empty():
		# ao lado da lanterna (ela fica à direita do boneco na tela), virado para a câmera
		var at: Vector2 = lamp["at"]
		var spot: Vector2 = (at + Vector2(-1.4, 0.7)).clamp(Vector2(0.8, 0.8), world.size - Vector2(0.8, 0.8))
		spots.append(spot)
		faces.append(Vector2(0.0, 1.0))
		_report["lanterna"] = {"at": [at.x, at.y], "boneco": [spot.x, spot.y],
				"cor": (lamp["color"] as Color).to_html(), "forca": lamp["power"]}
	for i: int in 80:
		if spots.size() >= 20:
			break
		var angle: float = TAU * float(i) / 17.0
		var ring: float = 3.2 + 1.3 * float(i % 4)
		var at: Vector2 = hero.ground_pos + Vector2.from_angle(angle) * ring
		if at.x < 1.0 or at.y < 1.0 or at.x > world.size.x - 1.0 or at.y > world.size.y - 1.0:
			continue
		if pillar != null and at.distance_to(pillar.ground_pos) < 2.4:
			continue
		var crowded: bool = false
		for other: Vector2 in spots:
			if at.distance_to(other) < 1.6 or at.distance_to(spots[0]) < 2.6:
				crowded = true
		if crowded:
			continue
		spots.append(at)
		faces.append([Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)][i % 4])
	var t0: int = Time.get_ticks_usec()
	_add(0, spots[0], faces[0])
	_report["criar_1_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	for i: int in range(1, spots.size()):
		_add(i, spots[i], faces[i])
	_report["criar_mais_%d_ms" % (spots.size() - 1)] = (Time.get_ticks_usec() - t0) / 1000.0
	_report["bonecos"] = _bonecos.size()
	_set_active(_bonecos.size())
	_report["primeiros_quadros_ms"] = await _first_frames(12)
	# --- custo: 0, 1 e 20 bonecos, alternados 5 vezes (a máquina tem ruído) ---
	var rounds: Dictionary = {0: [], 1: [], 20: []}
	for rep: int in 5:
		for n: int in [0, 1, 20]:
			_set_active(n)
			(rounds[n] as Array).append(await _measure(150))
	for n: int in [0, 1, 20]:
		_report["custo_%d" % n] = _summary(rounds[n])
	_report["custo_rodadas"] = {"0": rounds[0], "1": rounds[1], "20": rounds[20]}
	_report["extra_20_ms"] = snappedf(float(_report["custo_20"]["quadro_ms"]) - float(_report["custo_0"]["quadro_ms"]), 0.01)
	_report["extra_1_ms"] = snappedf(float(_report["custo_1"]["quadro_ms"]) - float(_report["custo_0"]["quadro_ms"]), 0.01)
	print("[b] custo: 0=%s 1=%s 20=%s extra20=%s" % [_report["custo_0"], _report["custo_1"], _report["custo_20"], _report["extra_20_ms"]])
	# --- fotos ---
	_set_active(_bonecos.size())
	Engine.max_fps = 60
	_report["tela_heroi"] = _to_image(hero.position)
	var where: Array = []
	for b: Dictionary in _bonecos:
		where.append(_to_image((b["sprite"] as Sprite2D).position))
	_report["tela_bonecos"] = where
	if pillar != null:
		_report["tela_pilar"] = _to_image(Iso.to_screen(pillar.ground_pos) + Vector2(0.0, world.scenery_drop))
	for k: int in 4:
		await get_tree().create_timer(0.13).timeout
		await _shoot("b-%02d" % k)
	await _shoot_atlas("atlas")
	# lanterna: o herói vai para o lado do boneco 3 (o da lanterna), a câmera vai
	# junto; foto com a luz dela e sem ela (só no 3D), para ver o que ela acende
	if not lamp.is_empty() and _bonecos.size() > 3:
		var lamp_spot: Vector2 = _bonecos[3]["ground"]
		hero.ground_pos = (lamp_spot + Vector2(0.9, -0.9)).clamp(Vector2(0.8, 0.8), world.size - Vector2(0.8, 0.8))
		await get_tree().create_timer(2.0).timeout
		_report["lanterna_tela_heroi"] = _to_image(hero.position)
		_report["lanterna_tela_boneco"] = _to_image((_bonecos[3]["sprite"] as Sprite2D).position)
		_report["lanterna_tela_luz"] = _to_image(Iso.to_screen(lamp["at"]))
		await _shoot("c-lanterna")
		_lights_off = true
		await _shoot("c-lanterna-sem-luz-no-3d")
		_lights_off = false
	_write_json(_shots.path_join("b.json"))
	_finish("OK")


func _strongest_light() -> Dictionary:
	var best: Dictionary = {}
	for source: Dictionary in _lights:
		if best.is_empty() or float(source["power"]) * float(source["radius_u"]) > float(best["power"]) * float(best["radius_u"]):
			best = source
	return best


# Liga só os n primeiros bonecos (os outros sem desenho e sem animação); com 0,
# a SubViewport para de desenhar.
func _set_active(n: int) -> void:
	for i: int in _bonecos.size():
		var on: bool = i < n
		var pivot: Node3D = _bonecos[i]["pivot"]
		pivot.visible = on
		pivot.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		(_bonecos[i]["sprite"] as Sprite2D).visible = on
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if n > 0 else SubViewport.UPDATE_DISABLED


func _summary(list: Array) -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["quadro_ms", "quadro_p95_ms", "chamadas", "gpu_ms", "cpu_render_ms"]:
		var values: Array = []
		for m: Dictionary in list:
			values.append(float(m[key]))
		values.sort()
		out[key] = values[values.size() / 2]
	return out


func _make_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "AtlasAoVivo"
	_viewport.size = Vector2i(COLS * CELL, ROWS * CELL)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.size = float(ROWS * CELL) * PX
	_camera.near = 0.1
	_camera.far = 100.0
	_camera.rotation_degrees = Vector3(-ELEV, 0.0, 0.0)
	_viewport.add_child(_camera)
	_camera.position = -_camera.global_basis.z * -20.0  # 20 unidades para trás
	_camera.make_current()
	_report["atlas_px"] = [COLS * CELL, ROWS * CELL]


# Um boneco: o modelo 3D numa célula do atlas e um Sprite2D no jogo.
func _add(index: int, ground: Vector2, toward: Vector2) -> void:
	var scene: PackedScene = load(MODEL) as PackedScene
	var model: Node3D = scene.instantiate() as Node3D
	# o modelo fica dentro de um pivô (o pé); o centro médio do quadril na corrida
	# vai para cima do pé, como a ferramenta das tiras faz (o Hip da corrida fica
	# ~0,56 unidade à frente do descanso)
	var pivot: Node3D = Node3D.new()
	_viewport.add_child(pivot)
	pivot.add_child(model)
	if _hip_offset == Vector3.INF:
		_hip_offset = _measure_hip(model)
		_report["quadril_centro"] = [_hip_offset.x, _hip_offset.z]
	model.position = -_hip_offset
	var cell: Vector2i = Vector2i(index % COLS, index / COLS)
	var px: Vector2 = Vector2(cell) * float(CELL) + PIVOT - Vector2(COLS * CELL, ROWS * CELL) * 0.5
	var basis: Basis = _camera.global_basis
	var center: Vector3 = _camera.global_position + (-basis.z) * 20.0
	pivot.global_position = center + basis.x * px.x * PX - basis.y * px.y * PX
	# para onde olha: o chão do jogo é o plano XZ girado 45°; o modelo olha para +X
	var dir: Vector2 = toward.normalized()
	var wx: float = (dir.x - dir.y) / sqrt(2.0)
	var wz: float = (dir.x + dir.y) / sqrt(2.0)
	pivot.rotation = Vector3(0.0, atan2(-wz, wx), 0.0)
	pivot.scale = Vector3.ONE * SCALE
	var materials: Array[ShaderMaterial] = []
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for s: int in mesh.mesh.get_surface_count():
			var source: Material = mesh.get_active_material(s)
			var toon: ShaderMaterial = ShaderMaterial.new()
			toon.shader = TOON
			toon.set_shader_parameter("ambient", _ambient)
			if source is BaseMaterial3D:
				toon.set_shader_parameter("albedo_tex", (source as BaseMaterial3D).albedo_texture)
			var outline: ShaderMaterial = ShaderMaterial.new()
			outline.shader = OUTLINE
			outline.set_shader_parameter("width", 1.2 * PX / SCALE)
			toon.next_pass = outline
			mesh.set_surface_override_material(s, toon)
			materials.append(toon)
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var player: AnimationPlayer = players[0] as AnimationPlayer
		for anim_name: StringName in player.get_animation_list():
			if String(anim_name).to_lower().contains("run"):
				player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
				player.play(anim_name)
				player.seek(fmod(0.137 * float(index), 1.25), true)
				break
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Boneco3D_%d" % index
	sprite.texture = _viewport.get_texture()
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(Vector2(cell) * float(CELL), Vector2(CELL, CELL))
	sprite.offset = -PIVOT
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_room.world.hero.get_parent().add_child(sprite)
	var b: Dictionary = {"ground": ground, "sprite": sprite, "materials": materials, "pivot": pivot}
	_bonecos.append(b)
	_place(b)


func _place(b: Dictionary) -> void:
	var world: CombatWorld = _room.world
	var ground: Vector2 = b["ground"]
	(b["sprite"] as Sprite2D).position = Iso.to_screen(ground) + Vector2(0.0, world.scenery_drop)
	# lanternas: a mesma conta do ActorSprite.set_lights (as 4 mais fortes)
	var picked: Array[Dictionary] = []
	for source: Dictionary in _lights:
		var reach: float = float(source["radius_u"]) * 1.8
		var distance: float = (source["at"] as Vector2).distance_to(ground)
		if distance < reach:
			picked.append({"s": source, "k": float(source["power"]) * pow(1.0 - distance / reach, 1.5)})
	picked.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["k"]) > float(y["k"]))
	var pos: PackedVector4Array = PackedVector4Array()
	var col: PackedVector4Array = PackedVector4Array()
	pos.resize(4)
	col.resize(4)
	var feet: Vector2 = Iso.to_screen(ground)
	var count: int = 0 if _lights_off else mini(picked.size(), 4)
	for i: int in count:
		var source: Dictionary = picked[i]["s"]
		var delta: Vector2 = Iso.to_screen(source["at"]) - feet
		pos[i] = Vector4(delta.x, float(source["height_px"]), delta.y * 2.0, 0.0)
		var c: Color = source["color"]
		col[i] = Vector4(c.r, c.g, c.b, float(picked[i]["k"]))
	for m: ShaderMaterial in b["materials"]:
		m.set_shader_parameter("light_count", count)
		m.set_shader_parameter("light_pos", pos)
		m.set_shader_parameter("light_col", col)


func _nearest_pillar(at: Vector2) -> Pillar:
	var best: Pillar = null
	var best_d: float = INF
	for p: Pillar in _room.world.pillars:
		var d: float = p.ground_pos.distance_to(at)
		if d < best_d:
			best_d = d
			best = p
	return best


func _first_frames(count: int) -> Array:
	_deltas.clear()
	for i: int in count:
		await RenderingServer.frame_post_draw
	var out: Array = []
	for d: float in _deltas:
		out.append(snappedf(d * 1000.0, 0.01))
	return out


func _measure(frames: int) -> Dictionary:
	for i: int in 20:
		await RenderingServer.frame_post_draw
	_deltas.clear()
	var calls: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	for i: int in frames:
		await RenderingServer.frame_post_draw
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var g: float = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		var c: float = RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())
		if _viewport != null and _viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			g += RenderingServer.viewport_get_measured_render_time_gpu(_viewport.get_viewport_rid())
			c += RenderingServer.viewport_get_measured_render_time_cpu(_viewport.get_viewport_rid())
		gpu.append(g)
		cpu.append(c)
	var d: Array = _deltas.duplicate()
	d.sort()
	calls.sort()
	gpu.sort()
	cpu.sort()
	return {"quadro_ms": snappedf(1000.0 * float(d[d.size() / 2]), 0.01),
			"quadro_p95_ms": snappedf(1000.0 * float(d[int(d.size() * 0.95)]), 0.01),
			"chamadas": calls[calls.size() / 2], "gpu_ms": snappedf(gpu[gpu.size() / 2], 0.01),
			"cpu_render_ms": snappedf(cpu[cpu.size() / 2], 0.01)}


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
	print("[b] foto %s" % shot_name)


func _shoot_atlas(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	_viewport.get_texture().get_image().save_png(path)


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
	print("[b] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
