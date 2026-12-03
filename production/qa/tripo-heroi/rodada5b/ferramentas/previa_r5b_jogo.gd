extends Node
## Previa da Rodada 5b no jogo de verdade (sem alterar nenhum arquivo oficial do jogo!).
## Carrega o atlas recortado + mapa de normais 1/2x de rodada5b/atlas_recortado/,
## instancia o shader real actor_sprite.gdshader com a luz calibrada do Diretor de Arte
## (ambient 7c90c2, ambient_mix 0.45, light_cap 1.12, rim 84b0f0 alpha 0.36 width_px 2.0)
## e fotografa lado a lado (R5 oficial no jogo a esquerda vs R5b nova a direita) + todos os
## pontos corrigidos da 5b (itens a-e + Dir. de Arte 1-4) nos dois drivers.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const SHADER: Shader = preload("res://src/shaders/actor_sprite.gdshader")
const CLOSE_ZOOM: float = 2.0

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _atlas_dir: String = ""
var _tex_cor: ImageTexture = null
var _tex_nor: ImageTexture = null
var _meta: Dictionary = {}
var _r5b_holder: Node2D = null
var _r5b_sprite: Sprite2D = null
var _r5b_mat: ShaderMaterial = null
var _lights: Array[Dictionary] = []
var _lighting: Dictionary = {}
var _close: bool = false
var _close_target: Vector2 = Vector2.ZERO
var _zoom_before: Vector2 = Vector2.ONE
var _limits_before: Vector4 = Vector4(-10000000, -10000000, 10000000, 10000000)
var _report: Dictionary = {}

# Luz exata pedida pelo Diretor de Arte (ambient_mix 0.45, light_cap 1.12, rim 84b0f0/0.36/2px)
const R5B_RIM: Dictionary = {"color": "84b0f0", "alpha": 0.36, "width_px": 2.0}
const R5B_LIGHTING: Dictionary = {
	"enabled": true,
	"amount": 1.0,
	"ambient": "7c90c2",
	"ambient_mix": 0.45,
	"light_gain": 1.70,
	"rim_gain": 2.8,
	"rim_dark": 0.45,
	"key_rim": 1.0,
	"ink": "0b0c16",
	"ink_mix": 0.65,
	"reach_scale": 2.2,
	"max_lights": 4,
	"body_center_px": 96,
	"map_tint": 0.25,
	"shade_contrast": 1.05,
	"shade_desat": 0.12,
	"light_band": [0.32, 0.78],
	"light_cap": 1.12,
	"head_px": [96, 112],
	"head_shade": 0.38,
	"shade_gain": 1.06,
	"signature": 1.0,
}


class SoftShadowNode:
	extends Node2D
	var radius: float = 0.35

	func _draw() -> void:
		GroundDraw.contact_shadow(self, Vector2.ZERO, radius * 1.45)


func _ready() -> void:
	process_priority = 100000
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--atlas="):
			_atlas_dir = arg.trim_prefix("--atlas=")
	if _shots == "" or _atlas_dir == "":
		print("[r5b] faltou --shots ou --atlas")
		get_tree().quit(2)
		return
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	if not _load_atlas():
		get_tree().quit(3)
		return
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	RenderingServer.frame_pre_draw.connect(_hold_camera)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _load_atlas() -> bool:
	var jpath: String = _atlas_dir.path_join("char_heroi_atlas_unico.json")
	var f: FileAccess = FileAccess.open(jpath, FileAccess.READ)
	if f == null:
		print("[r5b] nao abriu %s" % jpath)
		return false
	_meta = JSON.parse_string(f.get_as_text())
	f.close()
	var im_c: Image = Image.load_from_file(_atlas_dir.path_join("char_heroi_atlas_unico.png"))
	var im_n: Image = Image.load_from_file(_atlas_dir.path_join("char_heroi_atlas_unico_n.png"))
	if im_c == null or im_n == null:
		print("[r5b] nao carregou imagens do atlas")
		return false
	_tex_cor = ImageTexture.create_from_image(im_c)
	_tex_nor = ImageTexture.create_from_image(im_n)
	return true


func _build_r5b_sprite(hero: Hero) -> void:
	_lighting = R5B_LIGHTING.duplicate(true)
	_r5b_sprite = Sprite2D.new()
	_r5b_sprite.name = "HeroiR5bAtlas"
	_r5b_sprite.centered = false
	_r5b_sprite.region_enabled = true
	_r5b_sprite.region_filter_clip_enabled = true
	_r5b_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_r5b_sprite.texture = _tex_cor
	_r5b_mat = ShaderMaterial.new()
	_r5b_mat.shader = SHADER
	var rc: Color = Color(str(R5B_RIM["color"]))
	rc.a = float(R5B_RIM["alpha"])
	_r5b_mat.set_shader_parameter("rim_color", rc)
	_r5b_mat.set_shader_parameter("rim_px", float(R5B_RIM["width_px"]))
	var amb: Color = Color(str(_lighting["ambient"]))
	amb.a = float(_lighting["ambient_mix"])
	var ink: Color = Color(str(_lighting["ink"]))
	ink.a = float(_lighting["ink_mix"])
	_r5b_mat.set_shader_parameter("lighting", float(_lighting["amount"]))
	_r5b_mat.set_shader_parameter("ambient", amb)
	_r5b_mat.set_shader_parameter("ink", ink)
	_r5b_mat.set_shader_parameter("light_gain", float(_lighting["light_gain"]))
	_r5b_mat.set_shader_parameter("rim_gain", float(_lighting["rim_gain"]))
	_r5b_mat.set_shader_parameter("rim_dark", float(_lighting["rim_dark"]))
	_r5b_mat.set_shader_parameter("shade_contrast", float(_lighting["shade_contrast"]))
	_r5b_mat.set_shader_parameter("shade_desat", float(_lighting["shade_desat"]))
	_r5b_mat.set_shader_parameter("light_band", Vector2(float(_lighting["light_band"][0]), float(_lighting["light_band"][1])))
	_r5b_mat.set_shader_parameter("light_cap", float(_lighting["light_cap"]))
	_r5b_mat.set_shader_parameter("head_px", Vector2(float(_lighting["head_px"][0]), float(_lighting["head_px"][1])))
	_r5b_mat.set_shader_parameter("head_shade", float(_lighting["head_shade"]))
	_r5b_mat.set_shader_parameter("shade_gain", float(_lighting["shade_gain"]))
	_r5b_mat.set_shader_parameter("signature", float(_lighting["signature"]))
	_r5b_mat.set_shader_parameter("normal_tex", _tex_nor)
	_r5b_mat.set_shader_parameter("use_normals", 1.0)
	_r5b_sprite.material = _r5b_mat

	_r5b_holder = SoftShadowNode.new()
	_r5b_holder.name = "HeroiR5bHolder"
	(_r5b_holder as SoftShadowNode).radius = float(hero.get(&"body_radius"))
	_r5b_holder.add_child(_r5b_sprite)
	hero.get_parent().add_child(_r5b_holder)


func _show_r5b(anim: String, dir_name: String, index: int, flipped: bool) -> void:
	var frames: Array = (_meta["animations"][anim] as Dictionary)[dir_name]
	var rec: Dictionary = frames[clampi(index, 0, frames.size() - 1)]
	var x: float = float(rec["x"])
	var y: float = float(rec["y"])
	var w: float = float(rec["w"])
	var h: float = float(rec["h"])
	var ox: float = float(rec["ox"])
	var oy: float = float(rec["oy"])
	var px: float = float(_meta["pivot_px"][0])
	var py: float = float(_meta["pivot_px"][1])
	_r5b_sprite.flip_h = flipped
	_r5b_sprite.region_rect = Rect2(x, y, w, h)
	_r5b_sprite.offset = Vector2(px - ox - w if flipped else ox - px, oy - py)
	var sw: float = float(_meta["size"][0])
	var sh: float = float(_meta["size"][1])
	_r5b_mat.set_shader_parameter("normal_flip", -1.0 if flipped else 1.0)
	_r5b_mat.set_shader_parameter("frame_uv", Vector4(x / sw, y / sh, (x + w) / sw, (y + h) / sh))


func _apply_lights_r5b(ground: Vector2) -> void:
	var reach_scale: float = float(_lighting["reach_scale"])
	var picked: Array[Dictionary] = []
	for source: Dictionary in _lights:
		var at: Vector2 = source["at"]
		var reach: float = float(source["radius_u"]) * reach_scale
		var dist: float = at.distance_to(ground)
		if dist >= reach:
			continue
		var fade: float = 1.0 - dist / reach
		picked.append({"source": source, "strength": float(source["power"]) * pow(fade, 1.5)})
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["strength"]) > float(b["strength"]))
	var positions: PackedVector4Array = PackedVector4Array()
	var colors: PackedVector4Array = PackedVector4Array()
	positions.resize(4)
	colors.resize(4)
	var count: int = mini(picked.size(), 4)
	var key: Vector2 = Vector2.ZERO
	var key_sum: Vector3 = Vector3.ZERO
	var key_weight: float = 0.0
	var feet: Vector2 = Iso.to_screen(ground)
	var body_px: float = float(_lighting["body_center_px"])
	for i: int in count:
		var src: Dictionary = picked[i]["source"]
		var strength: float = float(picked[i]["strength"])
		var delta: Vector2 = Iso.to_screen(src["at"]) - feet
		var height: float = float(src["height_px"])
		positions[i] = Vector4(delta.x, height, delta.y * 2.0, 0.0)
		var col: Color = src["color"]
		colors[i] = Vector4(col.r, col.g, col.b, strength)
		var toward: Vector2 = Vector2(delta.x, -(height - body_px) + delta.y)
		key += toward.normalized() * strength
		key_sum += Vector3(col.r, col.g, col.b) * strength
		key_weight += strength
	var key_rgb: Vector3 = key_sum / maxf(key_weight, 0.001)
	_r5b_mat.set_shader_parameter("light_count", count)
	_r5b_mat.set_shader_parameter("light_pos", positions)
	_r5b_mat.set_shader_parameter("light_col", colors)
	_r5b_mat.set_shader_parameter("key_dir", key.normalized() if key.length() > 0.001 else Vector2(0.0, -1.0))
	_r5b_mat.set_shader_parameter("key_col", Color(key_rgb.x, key_rgb.y, key_rgb.z,
			clampf(key.length(), 0.0, 1.0) * float(_lighting["key_rim"])))
	var map_col: Color = _room.world.light_at(ground)
	var mt: float = float(_lighting["map_tint"])
	_r5b_sprite.modulate = Color.WHITE.lerp(map_col, mt)


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(0.6).timeout
	_lights = ActorLighting.collect(scenery)
	var hero: Hero = world.hero
	_build_r5b_sprite(hero)

	var lanterna_spot: Vector2 = world.size * Vector2(0.45, 0.5)
	for source: Dictionary in _lights:
		if float(source["height_px"]) > 120.0 and float(source["height_px"]) < 400.0:
			lanterna_spot = world.clamp_to_floor((source["at"] as Vector2) + Vector2(-0.8, 2.6), 0.6)
			break
	var centro_spot: Vector2 = world.clamp_to_floor(world.size * Vector2(0.42, 0.54), 1.0)

	# 1. Lado a lado (R5 oficial a esquerda vs R5b nova a direita): guarda idle, ponta da espada, marfim e halo!
	await _place_pair(centro_spot, Vector2(1.0, 1.0).normalized(), "idle", "se", 0, false, false)
	await _shoot("01-sala-lado-a-lado-se")
	await _place_pair(centro_spot, Vector2(1.0, 1.0).normalized(), "idle", "se", 0, false, true)
	await _shoot("02-sala-lado-a-lado-se-perto")
	await _place_pair(centro_spot, Vector2(-0.4, -1.0).normalized(), "idle", "ne", 0, false, true)
	await _shoot("03-sala-lado-a-lado-ne-costas-perto")
	await _place_pair(centro_spot, Vector2(-0.4, 1.0).normalized(), "idle", "se", 0, true, true)
	await _shoot("04-sala-lado-a-lado-sw-espelho-perto")

	# 2. Lado a lado PERTO DA LANTERNA (checar marfim sem estourar!)
	await _place_pair(lanterna_spot, Vector2(1.0, 1.0).normalized(), "idle", "se", 0, false, false)
	await _shoot("05-lanterna-lado-a-lado-se")
	await _place_pair(lanterna_spot, Vector2(1.0, 1.0).normalized(), "idle", "se", 0, false, true)
	await _shoot("06-lanterna-lado-a-lado-se-perto")
	await _place_pair(lanterna_spot, Vector2(-0.4, -1.0).normalized(), "idle", "ne", 0, false, true)
	await _shoot("07-lanterna-lado-a-lado-ne-perto")

	# 3. Close-ups de TODOS os itens corrigidos na 5b (a-e + Dir. de Arte 1-4)
	hero.visible = false
	var acoes_shots: Array = [
		["08-r5b-corrida-se-q0", "corrida", "se", 0, false],
		["08b-r5b-corrida-se-q5", "corrida", "se", 5, false],
		["09-r5b-ataque1-ativo1-se", "ataque1", "se", 2, false],
		["09b-r5b-ataque1-ativo2-se", "ataque1", "se", 3, false],
		["10-r5b-ataque1-ativo-ne", "ataque1", "ne", 2, false],
		["10b-r5b-ataque2-ativo-ne", "ataque2", "ne", 3, false],
		["11-r5b-ataque2-ativo-se", "ataque2", "se", 3, false],
		["12-r5b-ataque3-ativo-se", "ataque3", "se", 5, false],
		["12b-r5b-ataque3-rec2-se", "ataque3", "se", 8, false],
		["12c-r5b-ataque3-rec4-se", "ataque3", "se", 10, false],
		["13-r5b-esquiva-se", "esquiva", "se", 2, false],
		["13b-r5b-esquiva-ne", "esquiva", "ne", 2, false],
		["14-r5b-morte-meio-se", "morte", "se", 9, false],
		["15-r5b-morte-chao-se", "morte", "se", 19, false],
		["15b-r5b-morte-chao-ne", "morte", "ne", 19, false],
	]
	for item: Array in acoes_shots:
		await _set_r5b_pos(centro_spot, str(item[1]), str(item[2]), int(item[3]), bool(item[4]), true)
		await _shoot(str(item[0]))
	hero.visible = true

	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["draw_calls"] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_report["vram_texturas_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.01)
	_report["fps"] = Performance.get_monitor(Performance.TIME_FPS)
	_report["luzes"] = _lights.size()
	_report["r5b_lighting"] = R5B_LIGHTING
	_report["r5b_rim"] = R5B_RIM
	var out_j: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("previa_r5b.json"), FileAccess.WRITE)
	if out_j != null:
		out_j.store_string(JSON.stringify(_report, " "))
		out_j.close()
	print("[r5b] resumo=%s" % JSON.stringify(_report))
	_finish("OK")


func _place_pair(spot: Vector2, toward: Vector2, anim: String, dir_name: String, idx: int, flipped: bool, close: bool) -> void:
	var hero: Hero = _room.world.hero
	hero.ground_pos = spot
	hero.facing = toward
	var hs: ActorSprite = hero.get(&"_sprite") as ActorSprite
	if hs != null:
		hs.play_span(anim, 0.0, toward)
		hs.set_lights(_lights, spot)
	var r5b_spot: Vector2 = spot + Vector2(1.15, -1.15)
	_r5b_holder.position = Iso.to_screen(r5b_spot)
	_show_r5b(anim, dir_name, idx, flipped)
	_apply_lights_r5b(r5b_spot)
	_close = close
	_close_target = (hero.position + _r5b_holder.position) * 0.5 + Vector2(0.0, -76.0)
	_room.world.camera.snap_to(_close_target)
	await get_tree().create_timer(0.15).timeout


func _set_r5b_pos(spot: Vector2, anim: String, dir_name: String, idx: int, flipped: bool, close: bool) -> void:
	_room.world.hero.ground_pos = spot
	_r5b_holder.position = Iso.to_screen(spot)
	_show_r5b(anim, dir_name, idx, flipped)
	_apply_lights_r5b(spot)
	_close = close
	_close_target = _r5b_holder.position + Vector2(0.0, -78.0)
	_room.world.camera.snap_to(_close_target)
	await get_tree().create_timer(0.08).timeout


func _hold_camera() -> void:
	if _room == null or _room.world == null or _room.world.camera == null:
		return
	var camera: RoomCamera = _room.world.camera
	if _close:
		if camera.zoom.x < CLOSE_ZOOM - 0.01:
			_zoom_before = camera.zoom
			_limits_before = Vector4(camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom)
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		camera.zoom = Vector2(CLOSE_ZOOM, CLOSE_ZOOM)
		camera.position = _close_target
	elif camera.zoom.x > CLOSE_ZOOM - 0.01:
		camera.zoom = _zoom_before
		camera.limit_left = int(_limits_before.x)
		camera.limit_top = int(_limits_before.y)
		camera.limit_right = int(_limits_before.z)
		camera.limit_bottom = int(_limits_before.w)


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var folder: String = ProjectSettings.globalize_path(_shots)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join(shot_name + ".png")
	var err: Error = get_viewport().get_texture().get_image().save_png(path)
	print("[r5b] foto %s: %s" % [shot_name, "ok" if err == OK else "erro %d" % err])


func _finish(reason: String) -> void:
	print("[r5b] FIM: %s" % reason)
	get_tree().quit(0 if reason == "OK" else 1)
