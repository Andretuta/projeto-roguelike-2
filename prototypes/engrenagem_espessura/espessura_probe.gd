extends Node
## Sonda do [2] Artista Técnico (30/11/2026), engrenagens v3 (decisão do chefe):
## giro liso na engine; o Blender dá o chanfro (mapas de normais de frente) e a
## cor da lateral (faixa de latão), e a espessura vem das cópias empilhadas da
## silhueta, já dentro do desenho de cada peça (shader protótipo
## espessura.gdshader). Tudo trocado só nesta execução; o jogo não muda.
##
## Mesmo enquadramento das provas anteriores: câmera do jogo em zoom 2 no centro
## da coroa G. Fotos: 1-hoje, 2-novo; quadros do GIF de cada estado em gif-hoje/
## e gif-novo/ (10 por segundo, 3 s); chamadas de desenho e memória de textura
## no log.
##
## Rodar sempre escondido (tools/run_hidden.py), com tempo limite:
##   python tools/run_hidden.py --timeout 180 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://prototypes/engrenagem_espessura/espessura_probe.tscn -- \
##       --shots=res://production/qa/evidence/engrenagens-blender/v3/jogo-opengl3

const MAIN_SCENE: String = "res://scenes/main.tscn"
const SHADER: Shader = preload("res://prototypes/engrenagem_espessura/espessura.gdshader")
const ZOOM: float = 2.0
const GIF_FPS: float = 10.0
const GIF_SECONDS: float = 3.0
## Tamanho da pintura da peça (px) -> mapa de normais novo.
const SWAP: Dictionary = {
	256: "frente_g_coroa_256_n.png", 192: "frente_m_coroa_192_n.png", 128: "frente_p_coroa_128_n.png",
	80: "frente_g_cubo_80_n.png", 64: "frente_m_cubo_64_n.png", 56: "frente_p_cubo_56_n.png",
}
const BAND_WIDTH: float = 512.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = "res://production/qa/evidence/engrenagens-blender/v3/jogo"
var _normals: String = "res://production/qa/evidence/engrenagens-blender/v3/normais-1x"
var _band_path: String = "res://production/qa/evidence/engrenagens-blender/v3/render/lateral_latao.png"
var _back_shade: float = 0.55
var _side_light: float = 0.6
var _target: WallRelief = null
var _reliefs: Array[WallRelief] = []
var _time: float = 0.0
var _step: int = 0
var _frame: int = 0
var _busy: bool = false


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--normais="):
			_normals = argument.trim_prefix("--normais=")
		elif argument.begins_with("--faixa="):
			_band_path = argument.trim_prefix("--faixa=")
		elif argument.begins_with("--fundo="):
			_back_shade = float(argument.trim_prefix("--fundo="))
		elif argument.begins_with("--luz-lateral="):
			_side_light = float(argument.trim_prefix("--luz-lateral="))
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(150.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	room.world.hold_enemies(9999.0)
	_collect(room.world)
	print("[sonda] peças de engrenagem com mapa de normais: %d; alvo %s" % [_reliefs.size(),
			str(_target.get_path()) if _target != null else "-"])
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
					if _target == null and art.get_width() == 256:
						_target = child
		_collect(child)


func _process(delta: float) -> void:
	if _target == null or _busy:
		return
	_time += delta
	match _step:
		0:
			if _time > 1.5:
				_shoot("1-hoje")
				_begin_gif()
		1:
			_gif_tick("gif-hoje")
		2:
			_measure("hoje", delta)
		3:
			_swap()
			_step = 4
			_time = 0.0
		4:
			if _time > 0.6:
				_shoot("2-novo")
				_begin_gif()
		5:
			_gif_tick("gif-novo")
		6:
			_measure("novo", delta)
		7:
			_finish("OK")


var _frames: int = 0
var _sum: float = 0.0
var _worst: float = 0.0


# Tempo de quadro médio e pior em 3 s, sem fotos, sem vsync.
func _measure(label: String, delta: float) -> void:
	if _time < 0.5:
		return
	_frames += 1
	_sum += delta
	_worst = maxf(_worst, delta)
	if _time > 3.5:
		print("[sonda] tempo de quadro %s: média %.2f ms, pior %.2f ms (%d quadros); chamadas de desenho %.0f" % [label,
				_sum / _frames * 1000.0, _worst * 1000.0, _frames,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		_frames = 0
		_sum = 0.0
		_worst = 0.0
		_step += 1
		_time = 0.0


func _begin_gif() -> void:
	_step += 1
	_time = 0.0
	_frame = 0


func _gif_tick(folder: String) -> void:
	if _time >= float(_frame) / GIF_FPS:
		_shoot("%s/%03d" % [folder, _frame], false)
		_frame += 1
		if float(_frame) / GIF_FPS >= GIF_SECONDS:
			_step += 1
			_time = 0.0


func _swap() -> void:
	var memory_before: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var band: ImageTexture = _load_texture(_band_path)
	var cache: Dictionary = {}
	for relief: WallRelief in _reliefs:
		var old: ShaderMaterial = relief.material as ShaderMaterial
		var art: Texture2D = old.get_shader_parameter("art")
		var file: String = str(SWAP[int(art.get_width())])
		if not cache.has(file):
			cache[file] = _load_texture(_normals.path_join(file))
		# Material novo com o shader protótipo e os mesmos valores do antigo.
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER
		for uniform: Dictionary in old.shader.get_shader_uniform_list():
			var key: String = str(uniform["name"])
			mat.set_shader_parameter(key, old.get_shader_parameter(key))
		mat.set_shader_parameter("art_normal", cache[file])
		mat.set_shader_parameter("side_band", band)
		mat.set_shader_parameter("use_band", true)
		mat.set_shader_parameter("band_turns", maxf(1.0, roundf(art.get_width() * PI / BAND_WIDTH)))
		mat.set_shader_parameter("side_back_shade", _back_shade)
		mat.set_shader_parameter("side_light", _side_light)
		relief.material = mat
		relief.set("_material", mat)
		if relief == _target:
			for key: String in ["out_dir", "lean", "depth", "thickness", "angle", "light_dir", "side_steps", "art_offset", "art_size"]:
				print("[sonda] %s: antes %s depois %s" % [key, str(old.get_shader_parameter(key)), str(mat.get_shader_parameter(key))])
	print("[sonda] material protótipo em %d peças; textura +%.2f MB (%d mapas + faixa)" % [_reliefs.size(),
			(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) - memory_before) / 1048576.0, cache.size()])


func _load_texture(path: String) -> ImageTexture:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _hold_camera() -> void:
	if _target == null or _room == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.zoom = Vector2(ZOOM, ZOOM)
	var box: Rect2 = Rect2(_target.polygon[0], Vector2.ZERO)
	for point: Vector2 in _target.polygon:
		box = box.expand(point)
	var center: Vector2 = _target.get_global_transform() * box.get_center()
	camera.position = (camera.get_parent() as Node2D).get_global_transform().affine_inverse() * center
	camera.reset_smoothing()
	camera.force_update_scroll()


func _shoot(shot_name: String, report: bool = true) -> void:
	_busy = true
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = get_viewport().get_texture().get_image().save_png(path)
	if report:
		print("[sonda] foto %s: %s; chamadas de desenho %.0f; textura %.1f MB; quadro %.2f ms" % [path,
				"ok" if error == OK else "falhou",
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	_busy = false


func _finish(reason: String) -> void:
	print("[sonda] FIM: %s  driver=%s" % [reason, RenderingServer.get_current_rendering_driver_name()])
	get_tree().quit(0 if reason == "OK" else 1)
