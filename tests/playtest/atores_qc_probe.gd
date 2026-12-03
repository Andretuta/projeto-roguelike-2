extends Node
## Sonda do [2] Artista Técnico (30/11/2026): fotos do herói (parado e correndo)
## e do Corda-Curta no jogo, com a câmera do jogo em zoom 2, para conferir as
## tiras consertadas pelo controle de qualidade da arte (tools/arte_qc.py).
## Os inimigos ficam segurados; o herói corre apertando move_right por 0,6 s.
##
## Rodar sempre escondido (tools/run_hidden.py), com tempo limite:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/atores_qc_probe.tscn -- \
##       --shots=res://production/qa/arte-qc/fotos/opengl3

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ZOOM: float = 2.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = "res://production/qa/arte-qc/fotos/jogo"
var _focus: Node2D = null
var _time: float = 0.0
var _step: int = 0
var _busy: bool = false


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument == "--antes":
			_use_originals()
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
	get_tree().create_timer(100.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))


## --antes: as tiras de antes do conserto (assets/art/characters/antigo/
## *_antes_do_qc.png) tomam o lugar das de hoje, só nesta execução.
var _originals: Array[Texture2D] = []


func _use_originals() -> void:
	var folder: String = "res://assets/art/characters/antigo"
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with("_antes_do_qc.png"):
			continue
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(folder.path_join(file)))
		var texture: ImageTexture = ImageTexture.create_from_image(image)
		texture.take_over_path("res://assets/art/characters/" + file.trim_suffix("_antes_do_qc.png") + ".png")
		_originals.append(texture)
	print("[sonda] tiras de antes no lugar: %d" % _originals.size())


func _on_room(room: CombatRoom) -> void:
	if _room == null:
		_room = room
		room.world.hold_enemies(9999.0)


func _corda() -> Enemy:
	for enemy: Enemy in _room.world.enemies:
		if String(enemy.enemy_id) == "corda_curta":
			return enemy
	return null


func _process(delta: float) -> void:
	if _room == null or _busy:
		return
	_time += delta
	var hero: Node2D = _room.world.hero
	match _step:
		0:
			_focus = hero
			if _time > 1.5:
				_shoot("1-heroi-parado")
				_step = 1
				_time = 0.0
				Input.action_press("move_right")
		1:
			if _time > 0.45:
				_shoot("2-heroi-correndo")
				Input.action_release("move_right")
				_step = 2
				_time = 0.0
		2:
			var corda: Enemy = _corda()
			if corda != null and _time > 0.8:
				_focus = corda
				_step = 3
				_time = 0.0
			elif _time > 20.0:
				print("[sonda] nenhum Corda-Curta na sala; inimigos: %d" % _room.world.enemies.size())
				_finish("SEM CORDA-CURTA")
		3:
			if _time > 0.6:
				_shoot("3-cordacurta")
				_step = 4
		4:
			if not _busy:
				_finish("OK")


func _hold_camera() -> void:
	if _room == null or _focus == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.zoom = Vector2(ZOOM, ZOOM)
	var at: Vector2 = _focus.get_global_transform() * Vector2(0.0, -90.0)
	camera.position = (camera.get_parent() as Node2D).get_global_transform().affine_inverse() * at
	camera.reset_smoothing()
	camera.force_update_scroll()


func _shoot(shot_name: String) -> void:
	_busy = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path: String = ProjectSettings.globalize_path(_shots).path_join(shot_name + ".png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = get_viewport().get_texture().get_image().save_png(path)
	print("[sonda] foto %s: %s (chamadas de desenho %.0f)" % [shot_name, "ok" if error == OK else "falhou",
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	_busy = false


func _finish(reason: String) -> void:
	Input.action_release("move_right")
	print("[sonda] FIM: %s  driver=%s" % [reason, RenderingServer.get_current_rendering_driver_name()])
	get_tree().quit(0 if reason == "OK" else 1)
