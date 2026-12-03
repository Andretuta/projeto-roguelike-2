extends Node
## Sonda do [2] Artista Técnico (30/11/2026): fotos de cada peça com volume
## (WallRelief e WallMachine) da primeira sala, com zoom 2, para conferir a cor
## da lateral por material (latão, ferro, pedra, tecido; bloco "relief_sides" do
## kit). Primeiro tudo como está no jogo ("depois"); em seguida a sonda volta a
## lateral de todas as peças à cor lisa de antes, só nesta execução ("antes"),
## e fotografa de novo no mesmo enquadramento. Chamadas de desenho no log.
##
## Rodar sempre escondido (tools/run_hidden.py), com tempo limite:
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/relevo_pecas_probe.tscn -- \
##       --shots=res://production/qa/evidence/engrenagens-blender/v4/pecas-opengl3

const MAIN_SCENE: String = "res://scenes/main.tscn"
const ZOOM: float = 2.0
## Enfeites soltos (WallRelief direto na parede), pelo nome da arte.
const ART_TARGETS: Array[String] = ["parede_porta", "parede_portao_elevador", "parede_estandarte"]
## Cor da lateral de antes (side_color padrão do shader).
const OLD_SIDE: Color = Color(0.227, 0.157, 0.063)

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = "res://production/qa/evidence/engrenagens-blender/v4/pecas"
var _targets: Array[Dictionary] = []
var _reliefs: Array[WallRelief] = []
var _focus: Rect2 = Rect2()
var _time: float = 0.0
var _index: int = 0
var _pass: String = "depois"
var _busy: bool = false


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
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
	get_tree().create_timer(150.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	room.world.hold_enemies(9999.0)
	_collect(room.world)
	for target: Dictionary in _targets:
		print("[sonda] alvo %s em %s" % [target["name"], str(target["rect"])])
	if _targets.is_empty():
		_finish("SEM PEÇAS")


func _collect(node: Node) -> void:
	for child: Node in node.get_children():
		if child is WallMachine:
			var box: Rect2 = Rect2()
			var first: bool = true
			for part: Node in child.get_children():
				if part is Polygon2D:
					var rect: Rect2 = _global_rect(part as Polygon2D)
					box = rect if first else box.merge(rect)
					first = false
			if not first:
				_targets.append({"name": str(child.name).to_snake_case(), "rect": box})
		if child is WallRelief:
			_reliefs.append(child)
			var mat: ShaderMaterial = (child as WallRelief).material as ShaderMaterial
			var art: Texture2D = mat.get_shader_parameter("art") if mat != null else null
			if art != null and not (child.get_parent() is WallMachine):
				for key: String in ART_TARGETS:
					var file: String = art.resource_path.get_file()
					if file.contains(key + "_") and not _has_target(key):
						_targets.append({"name": key, "rect": _global_rect(child as Polygon2D)})
		_collect(child)


func _has_target(target_name: String) -> bool:
	for target: Dictionary in _targets:
		if target["name"] == target_name:
			return true
	return false


func _global_rect(polygon: Polygon2D) -> Rect2:
	var xf: Transform2D = polygon.get_global_transform()
	var box: Rect2 = Rect2(xf * polygon.polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon.polygon:
		box = box.expand(xf * point)
	return box


func _process(delta: float) -> void:
	if _room == null or _targets.is_empty() or _busy:
		return
	_time += delta
	if _index < _targets.size():
		_focus = _targets[_index]["rect"]
		if _time > (1.5 if _index == 0 and _pass == "depois" else 0.4):
			_shoot("%s-%s" % [_targets[_index]["name"], _pass])
			_index += 1
			_time = 0.0
	elif _pass == "depois":
		_old_sides()
		_pass = "antes"
		_index = 0
		_time = 0.0
	else:
		_finish("OK")


# A lateral de antes: cor lisa, sem faixa, sem escurecer ao fundo, sem luz.
func _old_sides() -> void:
	for relief: WallRelief in _reliefs:
		var mat: ShaderMaterial = relief.material as ShaderMaterial
		mat.set_shader_parameter("use_band", false)
		mat.set_shader_parameter("side_color", OLD_SIDE)
		mat.set_shader_parameter("side_back_shade", 1.0)
		mat.set_shader_parameter("side_light", 0.0)
	print("[sonda] lateral de antes em %d peças" % _reliefs.size())


func _hold_camera() -> void:
	if _room == null or _room.world.camera == null or _focus.size == Vector2.ZERO:
		return
	var camera: RoomCamera = _room.world.camera
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000
	camera.zoom = Vector2(ZOOM, ZOOM)
	camera.position = (camera.get_parent() as Node2D).get_global_transform().affine_inverse() * _focus.get_center()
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
	print("[sonda] FIM: %s  driver=%s" % [reason, RenderingServer.get_current_rendering_driver_name()])
	get_tree().quit(0 if reason == "OK" else 1)
