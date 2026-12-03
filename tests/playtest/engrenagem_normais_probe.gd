extends Node
## Sonda do [2] Artista Técnico (30/11/2026): a engrenagem G do Salão de perto
## (zoom 2), com os mapas de normais de hoje e depois com os de frente feitos no
## Blender (desde a v3: coroa e cubo de G, M e P) (tools/blender/engrenagens_pintadas.py), trocados só nesta execução.
## O giro continua o do jogo (WallRelief); nada do kit muda.
##
## Rodar sempre escondido (tools/run_hidden.py), com tempo limite:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/engrenagem_normais_probe.tscn -- \
##       --shots=res://production/qa/evidence/engrenagens-blender/v2/jogo-opengl3 \
##       --normais=res://production/qa/evidence/engrenagens-blender/v2/normais-1x

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ZOOM: float = 2.0
## Tamanho da pintura da peça (px) -> arquivo do mapa novo.
const SWAP: Dictionary = {
	256: "frente_g_coroa_256_n.png", 192: "frente_m_coroa_192_n.png", 128: "frente_p_coroa_128_n.png",
	80: "frente_g_cubo_80_n.png", 64: "frente_m_cubo_64_n.png", 56: "frente_p_cubo_56_n.png",
}

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = "res://production/qa/evidence/engrenagens-blender/v2/jogo"
var _normals: String = "res://production/qa/evidence/engrenagens-blender/v3/normais-1x"
var _target: WallRelief = null
var _reliefs: Array[WallRelief] = []
var _time: float = 0.0
var _step: int = 0
var _logged: bool = false
## Qual coroa G enquadrar (0 = a primeira achada), de --alvo=N.
var _pick: int = 0
var _crowns: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--normais="):
			_normals = argument.trim_prefix("--normais=")
		elif argument.begins_with("--alvo="):
			_pick = int(argument.trim_prefix("--alvo="))
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	room.world.hold_enemies(9999.0)
	_collect(room.world)
	print("[sonda] engrenagens G achadas: %d partes com mapa de normais; alvo %s, %d pontos" % [_reliefs.size(), str(_target.get_path()) if _target != null else "-", _target.polygon.size() if _target != null else 0])
	if _target == null:
		_finish("SEM ENGRENAGEM G")


func _collect(node: Node) -> void:
	for child: Node in node.get_children():
		if child is WallRelief:
			var mat: ShaderMaterial = (child as WallRelief).material as ShaderMaterial
			if mat != null and mat.get_shader_parameter("use_normal") == true:
				var art: Texture2D = mat.get_shader_parameter("art")
				if art != null and SWAP.has(int(art.get_width())) and art.get_width() == art.get_height():
					_reliefs.append(child)
					if art.get_width() == 256:
						print("[sonda] coroa G %d em %s" % [_crowns, str(child.get_parent().get_path())])
						if _crowns == _pick:
							_target = child
						_crowns += 1
		_collect(child)


func _process(delta: float) -> void:
	if _target == null:
		return
	_time += delta
	match _step:
		0:
			if _time > 1.5:
				_shoot("1-hoje")
				_step = 1
				_time = 0.0
		1:
			if _time > 1.0:
				_shoot("2-hoje-1s-depois")
				_swap()
				_step = 2
				_time = 0.0
		2:
			if _time > 0.6:
				_shoot("3-blender")
				_step = 3
				_time = 0.0
		3:
			if _time > 1.0:
				_shoot("4-blender-1s-depois")
				_step = 4
				_finish("OK")


func _swap() -> void:
	var cache: Dictionary = {}
	for relief: WallRelief in _reliefs:
		var mat: ShaderMaterial = relief.material as ShaderMaterial
		var art: Texture2D = mat.get_shader_parameter("art")
		var file: String = str(SWAP[int(art.get_width())])
		if not cache.has(file):
			var image: Image = Image.load_from_file(ProjectSettings.globalize_path(_normals.path_join(file)))
			image.generate_mipmaps()
			cache[file] = ImageTexture.create_from_image(image)
		mat.set_shader_parameter("art_normal", cache[file])
	print("[sonda] mapas trocados em %d partes" % _reliefs.size())


func _hold_camera() -> void:
	if _target == null or _room == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.zoom = Vector2(ZOOM, ZOOM)
	# O centro do desenho da peça: o meio do polígono do WallRelief, no mundo.
	var box: Rect2 = Rect2(_target.polygon[0], Vector2.ZERO)
	for point: Vector2 in _target.polygon:
		box = box.expand(point)
	var center: Vector2 = _target.get_global_transform() * box.get_center()
	camera.position = (camera.get_parent() as Node2D).get_global_transform().affine_inverse() * center
	camera.reset_smoothing()
	camera.force_update_scroll()
	if not _logged:
		_logged = true
		var active: Camera2D = get_viewport().get_camera_2d()
		print("[sonda] camera %s atual=%s ativa=%s zoom=%s centro=%s pai=%s" % [camera.get_path(), camera.is_current(),
				active.get_path() if active != null else "-", str(camera.zoom), str(center), str(camera.get_parent().get_path())])


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_shots)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(shot_name + ".png")
	var error: Error = get_viewport().get_texture().get_image().save_png(path)
	print("[sonda] foto %s: %s (chamadas de desenho %.0f)" % [path, "ok" if error == OK else "falhou",
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _finish(reason: String) -> void:
	print("[sonda] FIM: %s  driver=%s" % [reason, RenderingServer.get_current_rendering_driver_name()])
	get_tree().quit(0 if reason == "OK" else 1)
