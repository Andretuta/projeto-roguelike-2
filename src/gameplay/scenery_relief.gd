class_name SceneryRelief
extends RefCounted
## Relevo de luz do cenário (01/12/2026, Programador Líder; pedido do chefe 6ffde6c2, combinado com o
## Artista Técnico): peças de hoje (cor intocada) ganham um mapa de normais ("_n_<tamanho>" ao lado da cor,
## RoomKit.normal_for) e a luz das lanternas escorrega pelo relevo. Chão, parede e objetos em pé (pilar,
## peso, corda, portão), todos pelo relief_light.gdshaderinc.
##
## DESLIGADO POR PADRÃO: sem "relief.enabled" no kit (scenery_kits.json) o RoomScenery nem cria isto
## (SceneryRelief.from_kit devolve null) e nada muda na tela, no custo ou na memória. Ligado, só peça que tem
## mapa leva material novo; as outras seguem como estão.
##
## Esta classe só guarda o que o shader precisa: as luzes da sala empacotadas no quadro de cada tipo de
## superfície, os materiais criados (um por peça com mapa) e a luz do herói. Quem monta o cenário (RoomScenery)
## pede o material de cada peça; as luzes vêm de RoomScenery.light_sources().

## Tipos de superfície (o quadro em que as luzes são empacotadas).
enum Kind { FLOOR, WALL_GX, WALL_GY, UPRIGHT }

const SHADER_WALL: Shader = preload("res://src/shaders/scenery_relief.gdshader")
const MAX_LIGHTS: int = 7
const ARRAY_SIZE: int = 8
# O giro do chão para a tela (o mesmo de Iso.to_screen).
const INV_SQRT2: float = 0.70710678

# Bloco "relief" do kit, já juntado com o do kit base.
var _cfg: Dictionary = {}
var _reach_scale: float = 1.2
var _max_lights: int = MAX_LIGHTS
var _flicker_gain: float = 0.5
# As luzes da sala, da mais forte para a mais fraca, e onde fica a origem da sala no mundo (px).
var _sources: Array[Dictionary] = []
var _origin: Vector2 = Vector2.ZERO
# Por tipo: {"pos": PackedVector4Array, "col": PackedVector4Array, "count": int}.
var _packed: Dictionary = {}
# Cada material criado: {"material": ShaderMaterial, "kind": Kind}.
var _entries: Array[Dictionary] = []
var _cache: Dictionary = {}
var _floor_materials: Array[ShaderMaterial] = []
var _flicker: float = 0.0
# Luz do herói (bloco "hero_light"); desligada por padrão.
var _hero_cfg: Dictionary = {}
# Luz-chave das janelas (bloco "key_light"): direção para a luz no chão (gx, gy, para cima) e força.
var _key_dir: Vector3 = Vector3.ZERO
var _key_power: float = 0.0
var _hero_ground: Vector2 = Vector2(-1000.0, -1000.0)


## O relevo do kit, ou null se ele está desligado ("relief.enabled" falso ou ausente).
static func from_kit(kit_cfg: Dictionary) -> SceneryRelief:
	var cfg: Dictionary = kit_cfg.get("relief", {})
	if not bool(cfg.get("enabled", false)):
		return null
	var relief: SceneryRelief = SceneryRelief.new()
	relief._read(cfg)
	return relief


## O fator mínimo e máximo que o relevo pode dar à cor de um tipo ("floor", "wall", "prop" no bloco do kit):
## [1 - teto de sombra, 1 + teto de luz]. Os tetos do Diretor de Arte moram nos dados, não no shader.
func factor_range(section: String) -> Vector2:
	var block: Dictionary = _cfg.get(section, {})
	return Vector2(1.0 - GameData.num(block, "dark_max", 0.14), 1.0 + GameData.num(block, "light_max", 0.18))


## Material do chão para a cor dada: uma cópia de base (o floor_lit do RoomScenery) com o mapa de normais da
## peça. Se a peça não tem mapa, devolve a própria base. Cada cópia entra em floor_materials() (o RoomScenery
## repassa a elas o que muda a cada quadro).
func floor_material(base: ShaderMaterial, color: Texture2D) -> ShaderMaterial:
	var normal: Texture2D = RoomKit.normal_for(color)
	if normal == null or base == null:
		return base
	var key: String = "floor|%s" % color.resource_path
	if _cache.has(key):
		return _cache[key]
	var material: ShaderMaterial = base.duplicate() as ShaderMaterial
	material.set_shader_parameter("relief_on", 1.0)
	material.set_shader_parameter("normal_tex", normal)
	_floor_materials.append(material)
	_register(material, Kind.FLOOR)
	_cache[key] = material
	return material


## Material da parede (o quadro da parede) para a cor dada; null se a peça não tem mapa.
func wall_material(color: Texture2D, along_gx: bool) -> ShaderMaterial:
	var normal: Texture2D = RoomKit.normal_for(color)
	if normal == null:
		return null
	var key: String = "wall|%d|%s" % [1 if along_gx else 0, color.resource_path]
	if _cache.has(key):
		return _cache[key]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER_WALL
	material.set_shader_parameter("normal_tex", normal)
	material.set_shader_parameter("mode", 0.0)
	_register(material, Kind.WALL_GX if along_gx else Kind.WALL_GY)
	_cache[key] = material
	return material


## Material de objeto em pé (peso, corda, caixote) para a cor dada; null se a peça não tem mapa.
func upright_material(color: Texture2D) -> ShaderMaterial:
	var normal: Texture2D = RoomKit.normal_for(color)
	if normal == null:
		return null
	var key: String = "up|%s" % color.resource_path
	if _cache.has(key):
		return _cache[key]
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER_WALL
	material.set_shader_parameter("normal_tex", normal)
	material.set_shader_parameter("mode", 1.0)
	_register(material, Kind.UPRIGHT)
	_cache[key] = material
	return material


## Liga o relevo num material que já existe (o dos pilares, do HoleSet), com o mapa dado, no quadro "em pé".
func attach_upright(material: ShaderMaterial, normal: Texture2D) -> void:
	if material == null or normal == null:
		return
	material.set_shader_parameter("relief_on", 1.0)
	material.set_shader_parameter("normal_tex", normal)
	_register(material, Kind.UPRIGHT)


## Liga o relevo na face de um WallRelief (enfeite de parede, como o portão do elevador): o mapa de normais da
## peça e onde fica o pivô dela no quadro da parede (x ao longo, y para cima, px).
func attach_wall_relief(material: ShaderMaterial, normal: Texture2D, along_gx: bool, origin: Vector2) -> void:
	if material == null or normal == null:
		return
	material.set_shader_parameter("relief_on", 1.0)
	material.set_shader_parameter("relief_normal", normal)
	material.set_shader_parameter("relief_origin", origin)
	_register(material, Kind.WALL_GX if along_gx else Kind.WALL_GY)


## Os materiais de chão que têm mapa (para o RoomScenery repassar flicker e mapa de luz).
func floor_materials() -> Array[ShaderMaterial]:
	return _floor_materials


## Quantos materiais de relevo existem (para os testes e a medida).
func material_count() -> int:
	return _entries.size()


## As luzes da sala (RoomScenery.light_sources) e a origem da sala no mundo, em px. Pode ser chamada de novo
## (a sala andou): os materiais já criados recebem as luzes novas.
func set_lights(sources: Array[Dictionary], origin: Vector2) -> void:
	_origin = origin
	var sorted: Array[Dictionary] = sources.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["power"]) > float(b["power"]))
	_sources = sorted.slice(0, _max_lights)
	for kind: int in Kind.values():
		_packed[kind] = _pack(kind)
	for entry: Dictionary in _entries:
		_send(entry)


## Quantas luzes entram (as mais fortes, até max_lights).
func light_count() -> int:
	return _sources.size()


## O tremor da lanterna (perto de 0): multiplica a força das luzes fixas, só uma parte dele ("flicker_gain").
func set_flicker(flicker: float) -> void:
	var value: float = flicker * _flicker_gain
	if absf(value - _flicker) < 0.002:
		return
	_flicker = value
	for entry: Dictionary in _entries:
		(entry["material"] as ShaderMaterial).set_shader_parameter("relief_flicker", _flicker)


## Verdadeiro se a luz do herói está ligada nos dados ("hero_light.enabled").
func has_hero_light() -> bool:
	return bool(_hero_cfg.get("enabled", false))


## A luz do herói, no pé dele (U). Só vale com hero_light ligada.
func set_hero_light(ground: Vector2) -> void:
	if not has_hero_light() or ground.distance_squared_to(_hero_ground) < 0.0004:
		return
	_hero_ground = ground
	for entry: Dictionary in _entries:
		_send_hero(entry)


## A luz-chave no quadro de um tipo de superfície: xyz = direção para a luz (comprimento 1), w = força.
## Vector4.ZERO quando a luz-chave está desligada (dados) ou sem direção.
func key_light_for(kind: int) -> Vector4:
	if _key_power <= 0.0 or _key_dir.length_squared() < 0.0001:
		return Vector4.ZERO
	var d: Vector3 = _key_dir.normalized()
	var frame: Vector3 = d
	match kind:
		# Parede: a luz das janelas bate no chão e na parede só chega o repique, então a luz-chave vem sempre de
		# DENTRO da sala (o componente para dentro entra em valor absoluto).
		Kind.WALL_GX:
			frame = Vector3(d.x, d.z, absf(d.y))
		Kind.WALL_GY:
			frame = Vector3(d.y, d.z, absf(d.x))
		Kind.UPRIGHT:
			# Girar o chão para a tela: direita = (gx - gy) / raiz de 2; profundidade (para a câmera) = (gx + gy) / raiz de 2.
			frame = Vector3((d.x - d.y) * INV_SQRT2, d.z, (d.x + d.y) * INV_SQRT2)
	frame = frame.normalized()
	return Vector4(frame.x, frame.y, frame.z, _key_power)


# Lê o bloco do kit.
func _read(cfg: Dictionary) -> void:
	_cfg = cfg
	_reach_scale = GameData.num(cfg, "reach_scale", 1.2)
	_max_lights = clampi(int(GameData.num(cfg, "max_lights", float(MAX_LIGHTS))), 1, MAX_LIGHTS)
	_flicker_gain = GameData.num(cfg, "flicker_gain", 0.5)
	_hero_cfg = cfg.get("hero_light", {})
	var key: Dictionary = cfg.get("key_light", {})
	if bool(key.get("enabled", false)):
		var dir: Array = key.get("dir", [0.0, 0.0, 1.0])
		_key_dir = Vector3(float(dir[0]), float(dir[1]), float(dir[2]))
		_key_power = GameData.num(key, "power", 0.0)


func _register(material: ShaderMaterial, kind: Kind) -> void:
	var entry: Dictionary = {"material": material, "kind": kind}
	_entries.append(entry)
	_send(entry)
	_send_hero(entry)


# Empacota as luzes no quadro do tipo: posição (xyz) e alcance (w) em px; cor (rgb) e força (a).
func _pack(kind: int) -> Dictionary:
	var positions: PackedVector4Array = PackedVector4Array()
	var colors: PackedVector4Array = PackedVector4Array()
	positions.resize(ARRAY_SIZE)
	colors.resize(ARRAY_SIZE)
	for index: int in _sources.size():
		var source: Dictionary = _sources[index]
		var color: Color = source["color"]
		positions[index] = _place(kind, source["at"], float(source["height_px"]), float(source["radius_u"]))
		colors[index] = Vector4(color.r, color.g, color.b, float(source["power"]))
	return {"pos": positions, "col": colors, "count": _sources.size()}


# Onde uma luz fica no quadro do tipo. at: o ponto do chão (U); height: a altura da chama (px); radius_u: o raio dela.
# O alcance é medido no chão (radius_u x reach_scale): a luz fica no alto (300 px), então o alcance da conta em
# 3D é a hipotenusa dele com a altura; senão a poça do relevo ficaria menor que a do mapa de luz.
func _place(kind: int, at: Vector2, height: float, radius_u: float) -> Vector4:
	var reach: float = Vector2(radius_u * _reach_scale * Iso.UNIT_PX, height).length()
	match kind:
		Kind.FLOOR:
			return Vector4(at.x * Iso.UNIT_PX, at.y * Iso.UNIT_PX, height, reach)
		Kind.WALL_GX:
			# Parede ao longo de +gx, no plano gy = 0: "ao longo" é gx, "para dentro" é gy.
			return Vector4(at.x * Iso.UNIT_PX, height, at.y * Iso.UNIT_PX, reach)
		Kind.WALL_GY:
			# Parede ao longo de +gy, no plano gx = 0: "ao longo" é gy, "para dentro" é gx.
			return Vector4(at.y * Iso.UNIT_PX, height, at.x * Iso.UNIT_PX, reach)
	# Em pé: px do mundo; a profundidade é o y da tela x 2 (como o actor_sprite.gdshader).
	var screen: Vector2 = Iso.to_screen(at) + _origin
	return Vector4(screen.x, height, screen.y * 2.0, reach)


func _limits_for(kind: int) -> Vector4:
	var section: String = "floor" if kind == Kind.FLOOR else ("prop" if kind == Kind.UPRIGHT else "wall")
	var block: Dictionary = _cfg.get(section, {})
	var amount: float = clampf(GameData.num(_cfg, "amount", 1.0), 0.0, 1.0)
	return Vector4(GameData.num(block, "gain", 1.0), GameData.num(block, "light_max", 0.18),
			GameData.num(block, "dark_max", 0.14), amount)


func _send(entry: Dictionary) -> void:
	var kind: int = entry["kind"]
	var material: ShaderMaterial = entry["material"]
	var packed: Dictionary = _packed.get(kind, {})
	material.set_shader_parameter("relief_limits", _limits_for(kind))
	material.set_shader_parameter("relief_flicker", _flicker)
	material.set_shader_parameter("relief_key", key_light_for(kind))
	if packed.is_empty():
		material.set_shader_parameter("relief_count", 0)
		return
	material.set_shader_parameter("relief_pos", packed["pos"])
	material.set_shader_parameter("relief_col", packed["col"])
	material.set_shader_parameter("relief_count", packed["count"])


func _send_hero(entry: Dictionary) -> void:
	var material: ShaderMaterial = entry["material"]
	if not has_hero_light():
		material.set_shader_parameter("relief_dyn_col", Vector4.ZERO)
		return
	var color: Color = Color(str(_hero_cfg.get("color", "ffe2a8")))
	var power: float = GameData.num(_hero_cfg, "power", 0.5)
	material.set_shader_parameter("relief_dyn_pos", _place(entry["kind"], _hero_ground,
			GameData.num(_hero_cfg, "height_px", 110.0), GameData.num(_hero_cfg, "radius_u", 3.0)))
	material.set_shader_parameter("relief_dyn_col", Vector4(color.r, color.g, color.b, power))
