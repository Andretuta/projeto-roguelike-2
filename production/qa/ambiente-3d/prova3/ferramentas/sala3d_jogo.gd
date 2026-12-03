extends Node
## Prova 3 do ambiente em 3D ([2] Artista de Ambiente 3D, 02/12/2026), a partir da sala3d_jogo.gd da prova 1 do
## [2] Artista Técnico. Mudanças: cenas novas (chão aberto, peso), modo arena (--modo=arena, com --room=mostrador_iv).
## Prova 1 do ambiente em 3D ([2] Artista Técnico, 01/12/2026): fotos da sala 1 do jam (casa_pesos_1, kit n1)
## com o herói e 2 inimigos dentro, na câmera normal e de perto, mais as medidas: tempo de quadro (CPU e GPU),
## chamadas de desenho, memória de vídeo e as texturas do cenário carregadas (tamanho, formato, mipmaps).
## Roda igual no projeto de hoje (kit 2D) e na cópia com as peças 3D, para as fotos saírem lado a lado.
## Nada muda em assets/ nem em src/: só segura os inimigos, põe o herói e os inimigos no lugar e fotografa.
##
##   python tools/run_hidden.py --timeout 240 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://production/qa/ambiente-3d/prova1/ferramentas/sala3d_jogo.tscn -- --shots=res://<pasta nova>

const MAIN_SCENE: String = "res://scenes/main.tscn"
## Cenas: [nome, herói (U), inimigo 1 (U), inimigo 2 (U), alvo da câmera de perto em px acima do herói]
const CENAS_CASA: Array = [
	["a_portao", Vector2(23.0, 6.0), Vector2(26.5, 8.5), Vector2(20.0, 9.0), Vector2(60.0, -150.0)],
	["b_corda_pilar", Vector2(35.5, 22.0), Vector2(38.5, 21.0), Vector2(33.5, 25.5), Vector2(30.0, -40.0)],
	["c_chao_aberto", Vector2(22.0, 15.5), Vector2(26.0, 16.5), Vector2(19.0, 13.5), Vector2(20.0, -20.0)],
	["d_peso_pilar", Vector2(31.0, 11.0), Vector2(34.5, 12.5), Vector2(28.0, 13.5), Vector2(10.0, -80.0)],
]
## Arena do Vigia: o chefe fica onde nasce (não move inimigos).
const CENAS_ARENA: Array = [
	["e_arena_chegada", Vector2(18.0, 30.0), Vector2.ZERO, Vector2.ZERO, Vector2(0.0, -60.0)],
	["f_arena_centro", Vector2(18.0, 23.0), Vector2.ZERO, Vector2.ZERO, Vector2(0.0, -30.0)],
	["g_arena_borda", Vector2(10.0, 18.0), Vector2.ZERO, Vector2.ZERO, Vector2(0.0, -30.0)],
	## rodada 1 de ajustes (pedido do DA): o aviso vermelho de golpe (Pêndulo) por cima dos anéis do mostrador
	["h_arena_aviso", Vector2(18.5, 21.5), Vector2.ZERO, Vector2.ZERO, Vector2(0.0, -30.0)],
]
var CENAS: Array = CENAS_CASA
const MEDIR_QUADROS: int = 180

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _report: Dictionary = {"cenas": {}}
var _close: bool = false
var _close_target: Vector2 = Vector2.ZERO


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		if arg == "--modo=arena":
			CENAS = CENAS_ARENA
	if _shots == "" or ShotGuard.refuses(_shots):
		print("[sala3d] RECUSADO: falta --shots ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(200.0, true, false, true).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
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
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	# o título "Dia 4.381" some em 3 s
	await get_tree().create_timer(4.2).timeout
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["sala"] = str(room.get(&"room_id"))
	_report["adaptador"] = RenderingServer.get_video_adapter_name()
	_report["zoom_jogo"] = world.camera.zoom_level()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	for cena: Array in CENAS:
		await _shoot(world, cena)
	_report["texturas_cenario"] = _scenery_textures(room)
	_write_json()
	_finish("OK")


func _shoot(world: CombatWorld, cena: Array) -> void:
	var hero: Hero = world.hero
	hero.ground_pos = world.clamp_to_floor(cena[1], 1.0)
	for i: int in world.enemies.size():
		if CENAS == CENAS_ARENA:
			break
		var enemy: Enemy = world.enemies[i]
		if i == 0:
			enemy.ground_pos = world.clamp_to_floor(cena[2], 1.0)
		elif i == 1:
			enemy.ground_pos = world.clamp_to_floor(cena[3], 1.0)
		else:
			enemy.ground_pos = world.clamp_to_floor(Vector2(43.0, 29.0) if cena[0] == "a_portao" else Vector2(2.0, 2.0), 1.0)
	_close = false
	if cena[0] == "h_arena_aviso":
		# solta o chefe 0,5 s no golpe B (aviso de 1,1 s) e segura de novo: o aviso fica desenhado na foto
		for e: Enemy in world.enemies:
			if e is Vigia:
				(e as Vigia).begin_attack("B")
		world.hold_enemies(0.0)
		await get_tree().create_timer(0.5).timeout
		world.hold_enemies(9999.0)
	for k: int in 5:
		world.camera.snap_to(hero.position)
		await get_tree().create_timer(0.5).timeout
	_report["camera_" + str(cena[0])] = [snappedf(world.camera.get_screen_center_position().x, 0.1), snappedf(world.camera.get_screen_center_position().y, 0.1), snappedf(hero.position.x, 0.1), snappedf(hero.position.y, 0.1)]
	var medida: Dictionary = await _measure()
	_save("%s_1_normal" % cena[0])
	_close = true
	_close_target = hero.position + (cena[4] as Vector2)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_save("%s_2_perto" % cena[0])
	_close = false
	# a câmera da sala só põe o zoom no começo: volta o zoom de jogo antes da cena seguinte
	world.camera.zoom = Vector2(world.camera.zoom_level(), world.camera.zoom_level())
	world.camera.snap_to(hero.position)
	await RenderingServer.frame_post_draw
	_report["cenas"][cena[0]] = medida


func _measure() -> Dictionary:
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var cpu: Array = []
	var gpu: Array = []
	var frame: Array = []
	var draws: Array = []
	var last: int = Time.get_ticks_usec()
	for i: int in MEDIR_QUADROS:
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		frame.append(float(now - last) / 1000.0)
		last = now
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	return {
		"quadro_ms": _stats(frame.slice(20)), "render_cpu_ms": _stats(cpu.slice(20)), "render_gpu_ms": _stats(gpu.slice(20)),
		"chamadas_desenho": _stats(draws.slice(20)),
		"memoria_video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.01),
		"memoria_texturas_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.01),
	}


func _stats(values: Array) -> Dictionary:
	var v: Array = values.duplicate()
	v.sort()
	var total: float = 0.0
	for x: float in v:
		total += x
	return {"media": snappedf(total / maxf(1.0, v.size()), 0.001), "mediana": snappedf(v[v.size() / 2], 0.001),
			"p95": snappedf(v[int(v.size() * 0.95)], 0.001), "pior": snappedf(v[v.size() - 1], 0.001)}


## Texturas do cenário que a sala desenhou (nós da sala e parâmetros de shader), com o custo na memória de
## vídeo: largura x altura x bytes por pixel do formato importado (x 4/3 com mipmaps).
func _scenery_textures(room: Node) -> Dictionary:
	var seen: Dictionary = {}
	_collect(room, seen)
	var lista: Array = []
	var total: float = 0.0
	for path: String in seen:
		var tex: Texture2D = seen[path]
		var img: Image = tex.get_image()
		if img == null:
			continue
		var w: int = tex.get_width()
		var h: int = tex.get_height()
		var fmt: int = img.get_format()
		var bpp: float = 4.0
		match fmt:
			Image.FORMAT_BPTC_RGBA, Image.FORMAT_DXT5, Image.FORMAT_ETC2_RGBA8, Image.FORMAT_RGTC_RG:
				bpp = 1.0
			Image.FORMAT_DXT1, Image.FORMAT_ETC2_RGB8, Image.FORMAT_RGTC_R:
				bpp = 0.5
			Image.FORMAT_RGB8:
				bpp = 4.0
			Image.FORMAT_LA8:
				bpp = 2.0
			Image.FORMAT_L8, Image.FORMAT_R8:
				bpp = 1.0
		var mb: float = float(w * h) * bpp * (4.0 / 3.0 if img.has_mipmaps() else 1.0) / 1048576.0
		total += mb
		lista.append({"arquivo": path, "tam": [w, h], "formato": img.get_format(), "mipmaps": img.has_mipmaps(),
				"mb": snappedf(mb, 0.001)})
	return {"total_mb": snappedf(total, 0.01), "n": lista.size(), "lista": lista}


func _collect(node: Node, seen: Dictionary) -> void:
	for prop: String in ["texture", "normal_map"]:
		if prop in node:
			var t: Variant = node.get(prop)
			if t is Texture2D and (t as Texture2D).resource_path.contains("/environment/"):
				seen[(t as Texture2D).resource_path] = t
	if node is CanvasItem:
		var mat: Material = (node as CanvasItem).material
		if mat is ShaderMaterial:
			var sm: ShaderMaterial = mat
			if sm.shader != null:
				for u: Dictionary in sm.shader.get_shader_uniform_list():
					var t2: Variant = sm.get_shader_parameter(u["name"])
					if t2 is Texture2D and (t2 as Texture2D).resource_path.contains("/environment/"):
						seen[(t2 as Texture2D).resource_path] = t2
	for child: Node in node.get_children():
		_collect(child, seen)


func _save(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(_shots).path_join(name + ".png"))


func _hold_camera() -> void:
	if _room == null or _room.world == null or _room.world.camera == null:
		return
	if not _close:
		# sem o deslocamento da câmera pelo ponteiro (a janela escondida muda de lugar entre rodadas)
		_room.world.camera.offset = Vector2.ZERO
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.zoom = Vector2(2.0, 2.0)
	camera.position = _close_target
	camera.offset = Vector2.ZERO


func _write_json() -> void:
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("sala3d_jogo.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))


func _finish(reason: String) -> void:
	print("[sala3d] fim: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
