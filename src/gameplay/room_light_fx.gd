class_name RoomLightFx
extends Node2D
## Fachos das janelas e poças quentes no chão da sala fechada, em mistura aditiva
## (ADR-0002 item 11: formas da engine, sem luz 2D; até 48 por sala no
## budget().lights).
##
## Do [2] Artista Técnico (30/11/2026), pedido do chefe; régua: a imagem-alvo
## assets/art/concept/alvo_salao_interior_2688x1520.png (coluna de luz da lua
## descendo do vidro, grade dos caixilhos desenhada no piso, luz quente
## espalhada no chão sob lanternas, braseiros e lustres).
##
## Quatro nós filhos, um por material, cada um 1 chamada de desenho:
##   Floor: a mancha de cada janela no piso (window_shaft.gdshader, mode 0);
##   Air:   a coluna de luz do vidro até o chão (mode 1);
##   PoolTint e Pools: as poças quentes deitadas no piso; a primeira
##          multiplica o chão por âmbar, a segunda soma a luz.
## Números no bloco "light_fx" do kit (scenery_kits.json), com padrões aqui.

const SHADER: Shader = preload("res://src/shaders/window_shaft.gdshader")
const POOL_SHADER: Shader = preload("res://src/shaders/light_pool.gdshader")
const POOL_TINT_SHADER: Shader = preload("res://src/shaders/light_pool_tint.gdshader")
const COLD: Color = Color("8fb8ff")
const WARM: Color = Color("ffb35c")
## Força padrão das poças, por tipo de luz.
const POOL_ALPHA: Dictionary = {"lantern": 0.34, "chandelier": 0.34, "fire": 0.36}

## Quantas formas aditivas este nó acrescenta (para o budget().lights).
var light_count: int = 0

var _cfg: Dictionary = {}
var _windows: Array[Dictionary] = []
var _pools: Array[Dictionary] = []
var _floor: Node2D = null
var _air: Node2D = null
var _pool_node: Node2D = null
var _tint_node: Node2D = null
static var _white: ImageTexture = null


## Monta os fachos e as poças. windows: os pontos das janelas do RoomScenery
## ({"wall", "inward", "mirror", "glass_top" opcional}); sources: as luzes da sala
## (ActorLighting.collect); cfg: o bloco "light_fx".
func setup(windows: Array, sources: Array[Dictionary], cfg: Dictionary) -> void:
	_cfg = cfg
	for value: Variant in windows:
		if value is Dictionary:
			_windows.append(value)
	for source: Dictionary in sources:
		_pools.append(source)
	_floor = _layer("Floor", 0)
	_air = _layer("Air", 1)
	var pools: Dictionary = _cfg.get("pools", {})
	var color: Color = Color(str(pools.get("color", WARM.to_html(false))))
	# Primeiro tinge (multiplica o piso por âmbar), depois soma a luz.
	_tint_node = _pool_layer("PoolTint", POOL_TINT_SHADER)
	(_tint_node.material as ShaderMaterial).set_shader_parameter("tint",
			Color(str(pools.get("tint", "ffd68c"))))
	(_tint_node.material as ShaderMaterial).set_shader_parameter("tint_amount", GameData.num(pools, "tint_amount", 1.6))
	_pool_node = _pool_layer("Pools", POOL_SHADER)
	(_pool_node.material as ShaderMaterial).set_shader_parameter("pool_color", color)
	_floor.draw.connect(_draw_floor)
	_air.draw.connect(_draw_air)
	light_count = _windows.size() * 2 + _pools.size() * 2


func _pool_layer(layer_name: String, shader: Shader) -> Node2D:
	var node: Node2D = Node2D.new()
	node.name = layer_name
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	node.material = material
	node.draw.connect(_draw_pools.bind(node))
	add_child(node)
	return node


func _layer(layer_name: String, mode: int) -> Node2D:
	var node: Node2D = Node2D.new()
	node.name = layer_name
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	var shaft: Dictionary = _cfg.get("shaft", {})
	material.set_shader_parameter("mode", mode)
	material.set_shader_parameter("light_color", Color(str(shaft.get("color", COLD.to_html(false)))))
	material.set_shader_parameter("strength",
			GameData.num(shaft, "floor_strength" if mode == 0 else "air_strength", 0.45 if mode == 0 else 0.08))
	material.set_shader_parameter("panes", GameData.vec2(shaft, "panes", Vector2(3.0, 4.0)))
	material.set_shader_parameter("bar_width", GameData.num(shaft, "bar_width", 0.09))
	material.set_shader_parameter("bar_dark", GameData.num(shaft, "bar_dark", 0.75))
	material.set_shader_parameter("edge_soft", GameData.num(shaft, "edge_soft", 0.18))
	material.set_shader_parameter("fade_start", GameData.num(shaft, "fade_start" if mode == 0 else "air_fade_start", 0.35 if mode == 0 else 0.4))
	material.set_shader_parameter("dust", GameData.num(shaft, "dust", 0.35))
	node.material = material
	add_child(node)
	return node


# Geometria da mancha no chão de uma janela, em U: os quatro cantos (perto A,
# perto B, longe B, longe A).
func _patch(window: Dictionary) -> Array[Vector2]:
	var shaft: Dictionary = _cfg.get("shaft", {})
	var at: Vector2 = window["wall"]
	var inward: Vector2 = window["inward"]
	var side_dir: Vector2 = Vector2(inward.y, inward.x)
	var side: Vector2 = side_dir * GameData.num(shaft, "half_u", 1.3)
	var slant: float = GameData.num(shaft, "slant_u", 2.5) * (1.0 if bool(window.get("mirror", false)) else -1.0)
	var start: Vector2 = inward * GameData.num(shaft, "start_u", 0.3)
	var far: Vector2 = inward * GameData.num(shaft, "reach_u", 6.0) + side_dir * slant
	return [at + start - side, at + start + side, at + side + far, at - side + far]


func _draw_floor() -> void:
	for window: Dictionary in _windows:
		var corners: Array[Vector2] = _patch(window)
		var points: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in corners:
			points.append(Iso.to_screen(corner))
		_floor.draw_polygon(points, PackedColorArray([Color.WHITE]),
				PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), _white_texture())


func _draw_air() -> void:
	var shaft: Dictionary = _cfg.get("shaft", {})
	var land: float = GameData.num(shaft, "air_land", 0.75)
	for window: Dictionary in _windows:
		if not window.has("glass_top"):
			continue
		var top: Array = window["glass_top"]
		var corners: Array[Vector2] = _patch(window)
		var near_a: Vector2 = corners[0].lerp(corners[3], land)
		var near_b: Vector2 = corners[1].lerp(corners[2], land)
		var points: PackedVector2Array = PackedVector2Array([top[0], top[1],
				Iso.to_screen(near_b), Iso.to_screen(near_a)])
		_air.draw_polygon(points, PackedColorArray([Color.WHITE]),
				PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), _white_texture())


func _draw_pools(node: Node2D) -> void:
	var pools: Dictionary = _cfg.get("pools", {})
	var inward_u: float = GameData.num(pools, "lantern_inward_u", 1.2)
	for source: Dictionary in _pools:
		var at: Vector2 = source["at"]
		var height: float = float(source.get("height_px", 0.0))
		var kind: String = "chandelier" if height > 380.0 else ("lantern" if height > 120.0 else "fire")
		var radius: float = float(source.get("radius_u", 4.0)) * GameData.num(pools, kind + "_scale", 0.6)
		var alpha: float = GameData.num(pools, kind + "_alpha", float(POOL_ALPHA.get(kind, 0.25)))
		if kind == "lantern":
			# A lanterna fica numa parede do fundo (gy = 0 ou gx = 0): a poça
			# nasce um pouco para dentro da sala, sob ela.
			at += (Vector2(0.0, 1.0) if at.y <= at.x else Vector2(1.0, 0.0)) * inward_u
		var size: float = radius * Iso.UNIT_PX * 2.0
		node.draw_set_transform_matrix(Iso.floor_transform(at))
		node.draw_texture_rect(_white_texture(), Rect2(-size * 0.5, -size * 0.5, size, size), false,
				Color(1.0, 1.0, 1.0, alpha))
	node.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _white_texture() -> Texture2D:
	if _white == null:
		var image: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	return _white
