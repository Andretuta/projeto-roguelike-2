extends Node
## Sonda do [2] Artista Técnico (30/11/2026), pedido do [2] Diretor de Arte:
## antes e depois do parapeito da frente (face de arcos e tampo de blocos) no
## MESMO quadro. A sala fica parada (inimigos segurados), a sonda fotografa com a
## arte de hoje, troca a textura dos polígonos do parapeito pelas cópias de
## production/qa/arte-qc/consertos/environment_parapeito/ (só na memória, nada em
## assets) e fotografa de novo. Duas fotos de antes, com 0,3 s entre elas, medem o
## ruído da própria sala (a chama tremula). Três pontos de câmera:
##   01-inicio   a câmera do jogo no começo da sala
##   02-canto    a quina da frente no meio da tela
##   03-combate  a quina embaixo, como na foto 03-combate do robô
##
## Rodar sempre escondido (tools/run_hidden.py), com tempo limite:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/parapeito_probe.tscn -- \
##       --shots=res://production/qa/arte-qc/parapeito/mesmo-quadro-opengl3
##   --fonte=<pasta>  de onde vêm as cópias (padrão consertos/environment_parapeito/)

const MAIN_SCENE: String = "res://scenes/main.tscn"
const KIT_DIR: String = "res://assets/art/environment/"
const NEW_DIR: String = "res://production/qa/arte-qc/consertos/environment_parapeito/"
const FILES: Array[String] = ["env_torre01_parede_frente_arcos_tile_768x448.png", "env_torre01_tampo_blocos_tile_1024x96.png"]
## Onde a quina do tampo cai na tela, em fração da tela, por ponto de câmera.
const VIEWS: Array[Dictionary] = [
	{"name": "01-inicio", "corner": Vector2(-1.0, -1.0)},
	{"name": "02-canto", "corner": Vector2(0.5, 0.7)},
	{"name": "03-combate", "corner": Vector2(0.52, 0.88)},
]

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = "res://production/qa/arte-qc/parapeito/mesmo-quadro"
var _source: String = NEW_DIR
var _new: Dictionary = {}
var _parts: Array[Polygon2D] = []
var _old: Dictionary = {}
var _corner: Vector2 = Vector2.ZERO
var _view: int = 0
var _time: float = 0.0
var _busy: bool = false
var _hold: bool = false


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--fonte="):
			_source = argument.trim_prefix("--fonte=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	for file: String in FILES:
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(_source.path_join(file)))
		image.generate_mipmaps()
		_new[KIT_DIR + file] = ImageTexture.create_from_image(image)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	room.world.hold_enemies(9999.0)


func _collect() -> void:
	var walls: FrontWalls = _room.world.front_walls
	for child: Node in walls.get_children():
		var shape: Polygon2D = child as Polygon2D
		if shape != null and shape.texture != null and _new.has(shape.texture.resource_path):
			_parts.append(shape)
			_old[shape] = shape.texture
	var size: Vector2 = walls.get(&"_size")
	var cut: float = walls.get(&"_cut")
	_corner = walls.get_global_transform() * (Iso.to_screen(size + Vector2(1.5, 1.5)) + Vector2(0.0, -cut))
	print("[sonda] partes do parapeito: %d  quina na tela do mundo %s" % [_parts.size(), str(_corner)])


func _swap(to_new: bool) -> void:
	for shape: Polygon2D in _parts:
		shape.texture = _new[(_old[shape] as Texture2D).resource_path] if to_new else _old[shape]


func _process(delta: float) -> void:
	if _room == null or _busy:
		return
	_time += delta
	if _parts.is_empty():
		if _time > 1.2:
			_collect()
			if _parts.is_empty():
				_finish("SEM PARAPEITO")
		return
	if _view >= VIEWS.size():
		_finish("OK")
		return
	var view: Dictionary = VIEWS[_view]
	_hold = (view["corner"] as Vector2).x >= 0.0
	if _time > 1.6:
		_shoot_view(str(view["name"]))


func _shoot_view(view_name: String) -> void:
	_busy = true
	await _shoot(view_name + "-antes")
	await get_tree().create_timer(0.3).timeout
	await _shoot(view_name + "-antes-ruido")
	_swap(true)
	await _shoot(view_name + "-depois")
	_swap(false)
	_view += 1
	_time = 0.0
	_busy = false


func _hold_camera() -> void:
	if not _hold or _room == null or _room.world.camera == null or _view >= VIEWS.size():
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	var screen: Vector2 = camera.get_viewport_rect().size / camera.zoom
	var at: Vector2 = VIEWS[_view]["corner"]
	var center: Vector2 = _corner + (Vector2(0.5, 0.5) - at) * screen
	camera.position = (camera.get_parent() as Node2D).get_global_transform().affine_inverse() * center
	camera.reset_smoothing()
	camera.force_update_scroll()


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = get_viewport().get_texture().get_image().save_png(path)
	print("[sonda] foto %s: %s" % [shot_name, "ok" if error == OK else "falhou"])


func _finish(reason: String) -> void:
	print("[sonda] FIM: %s  driver=%s" % [reason, RenderingServer.get_current_rendering_driver_name()])
	get_tree().quit(0 if reason == "OK" else 1)
