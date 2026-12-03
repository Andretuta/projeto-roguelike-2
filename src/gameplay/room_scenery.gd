class_name RoomScenery
extends Node2D
## Cenário da sala montado com o kit do andar (ADR-0002; production/TIME.md,
## item "Cenário modular"; design/direcao-de-arte.md, seção 5): superfície plana
## é textura sem perspectiva, a 64 px por U, que se repete e que a engine projeta.
##
## De trás para a frente:
## - as duas paredes do fundo: parede lisa em fileiras deslocadas, frisos, cano,
##   correntes, rodapé, pilastras, enfeites, o escurecimento até a tinta, as
##   janelas (o vão não escurece) e a ponta escura de cada parede;
## - as bordas abertas da plataforma;
## - o piso em três texturas (base, gasto e incrustado), cada zona um polígono;
## - medalhão e decalques pequenos; sombras de contato; lanternas com brilho;
## - luz aditiva: poças quentes, manchas frias das janelas e recorte nas bordas;
## - poeira no ar e vapor nos ralos.
##
## O que entra e como (peças, alturas, quantidades) está em
## assets/data/scenery_kits.json; onde cada peça fica na sala, na chave "scenery"
## da sala em combat_rooms.json. Tudo o que é sorteado (zonas de piso, decalques)
## usa a semente fixa da sala ("seed"): a mesma sala sai sempre igual, sem padrão
## visível. As peças vêm de RoomKit, pelo nome do arquivo; a que faltar é
## pulada ou vira forma da engine.
##
## Pilares e objetos em pé não ficam aqui: são ordenados por Y com os
## personagens (make_props e pillar_art entregam a arte ao CombatWorld).
##
## Sala fechada (kit com "interior" ligado; ADR-0002 revisão 1, TIME.md "Sala
## fechada"): atrás de tudo vai a massa do prédio; as paredes do fundo sobem
## altas, com névoa no alto e a vista de fora só dentro das janelas; saem as
## bordas abertas, o filete e a luz de recorte delas. O piso é multiplicado pelo
## mapa de luz da sala (RoomLightMap, shader floor_lit). As paredes da frente
## cortadas são de FrontWalls; os lustres, de Chandeliers (CombatWorld monta os
## dois com as posições daqui).
##
## Limites por sala (TIME.md, "Limites por sala", revistos em 30/11/2026): até 72
## peças de cenário (cada mecanismo de parede conta como uma; objetos em pé,
## quinas, lustres e o teto entram na conta), até 48 partes soltas de mecanismo,
## 48 decalques, 48 luzes aditivas e 6 janelas. A receita que passar de um teto
## perde a peça, com um aviso (push_warning) que diz a sala e a peça cortada.

const INK: Color = Color("0b0c16")
const CAP_COLOR: Color = Color("0e1430")
const GLOW_COLOR: Color = Color("ffe2a8")
const COLD_COLOR: Color = Color("6f8ad6")
const RIM_COLOR: Color = Color("6fa8ff")
const RIGHT_EDGE_TINT: Color = Color(0.55, 0.56, 0.72)
const RIM_WIDTH_U: float = 1.4
## Abaixo da arte da borda da plataforma, a tinta some nesta altura, em px.
const EDGE_FADE_PX: float = 260.0
const MAX_SPRITES: int = 72
const MAX_MACHINE_PARTS: int = 48
## Mecanismos de parede que fazem barulho: o nome do enfeite na receita e o evento de ambiente.
const WALL_SOUND_KINDS: Dictionary = {
	"engrenagens": &"gear", "par_engrenagens": &"gear", "trem_engrenagens": &"gear",
	"guincho": &"winch",
}
const MAX_DECALS: int = 48
const MAX_LIGHTS: int = 48
const MAX_WINDOWS: int = 6
const FLOOR_LIT: Shader = preload("res://src/shaders/floor_lit.gdshader")

## Ligue antes do setup para montar os mecanismos de parede aos poucos, um por
## quadro, em vez de todos de uma vez. É para a sala que chega na cena de subida:
## ela ainda está fora da tela, e montar tudo junto estourava o tempo de troca.
var spread_build: bool = false


## Sombras de contato e o filete da borda, desenhados por cima do piso.
class FloorDetail extends Node2D:
	var size: Vector2 = Vector2.ZERO
	## Faixas de sombra junto às paredes: (alcance em U, opacidade), da parede
	## para dentro.
	var shadow_bands: Array[Vector2] = []
	var prop_shadows: Array[Vector2] = []

	func _draw() -> void:
		var from: float = 0.0
		for band: Vector2 in shadow_bands:
			var color: Color = Palette.alpha(RoomScenery.INK, band.y)
			draw_colored_polygon(RoomScenery.ground_quad(
					Rect2(from, from, size.x - from, band.x - from)), color)
			draw_colored_polygon(RoomScenery.ground_quad(
					Rect2(from, band.x, band.x - from, size.y - band.x)), color)
			from = band.x
		for spot: Vector2 in prop_shadows:
			GroundDraw.contact_shadow(self, spot + Vector2(0.15, 0.15), 0.75, 0.4)
		# Filete de latão nas duas bordas abertas.
		draw_polyline(PackedVector2Array([
				Iso.to_screen(Vector2(0.0, size.y)), Iso.to_screen(size),
				Iso.to_screen(Vector2(size.x, 0.0))]), Palette.alpha(Palette.BRASS, 0.85), 3.0)


## Luz no chão em mistura aditiva: mancha fria diante de cada janela e luz de
## recorte nas duas bordas abertas. Na sala fechada não há recorte: o facho da
## janela entra inclinado ("slant", U) e ganha a coluna de luz no ar, do vidro
## até o chão ("glass_top" do ponto da janela, alfa "air").
class FloorLight extends Node2D:
	var size: Vector2 = Vector2.ZERO
	var rim_alpha: float = 0.14
	var color: Color = RoomScenery.COLD_COLOR
	## Manchas das janelas: {"at": pé da parede (U), "inward": para dentro (U),
	## "half": meia largura (U), "reach": comprimento (U), "alpha", "slant",
	## "air" e, opcional, "glass_top" (dois pontos do mundo, px)}.
	var patches: Array[Dictionary] = []

	func _draw() -> void:
		for patch: Dictionary in patches:
			var at: Vector2 = patch["at"]
			var inward: Vector2 = patch["inward"]
			var side_dir: Vector2 = Vector2(inward.y, inward.x)
			var side: Vector2 = side_dir * float(patch["half"])
			var far: Vector2 = inward * float(patch["reach"]) + side_dir * float(patch.get("slant", 0.0))
			var lit: Color = Palette.alpha(color, float(patch["alpha"]))
			var none: Color = Palette.alpha(color, 0.0)
			var near_a: Vector2 = Iso.to_screen(at - side)
			var near_b: Vector2 = Iso.to_screen(at + side)
			var far_b: Vector2 = Iso.to_screen(at + side + far)
			var far_a: Vector2 = Iso.to_screen(at - side + far)
			draw_polygon(PackedVector2Array([near_a, near_b, far_b, far_a]),
					PackedColorArray([lit, lit, none, none]))
			if patch.has("glass_top") and float(patch.get("air", 0.0)) > 0.0:
				var top: Array = patch["glass_top"]
				var air: Color = Palette.alpha(color, float(patch["air"]))
				var mid_a: Vector2 = Iso.to_screen(at - side + far * 0.55)
				var mid_b: Vector2 = Iso.to_screen(at + side + far * 0.55)
				draw_polygon(PackedVector2Array([top[0], top[1], mid_b, mid_a]),
						PackedColorArray([air, air, none, none]))
		if rim_alpha <= 0.0:
			return
		var rim: Color = Palette.alpha(RoomScenery.RIM_COLOR, rim_alpha)
		var no_rim: Color = Palette.alpha(RoomScenery.RIM_COLOR, 0.0)
		var band: float = RoomScenery.RIM_WIDTH_U
		draw_polygon(PackedVector2Array([
				Iso.to_screen(Vector2(0.0, size.y)), Iso.to_screen(size),
				Iso.to_screen(Vector2(size.x, size.y - band)), Iso.to_screen(Vector2(0.0, size.y - band))]),
				PackedColorArray([rim, rim, no_rim, no_rim]))
		draw_polygon(PackedVector2Array([
				Iso.to_screen(size), Iso.to_screen(Vector2(size.x, 0.0)),
				Iso.to_screen(Vector2(size.x - band, 0.0)), Iso.to_screen(Vector2(size.x - band, size.y))]),
				PackedColorArray([rim, rim, no_rim, no_rim]))


var _size: Vector2 = Vector2(20.0, 12.0)
var _kit: String = "torre01"
var _kit_cfg: Dictionary = {}
var _recipe: Dictionary = {}
var _random: RandomNumberGenerator = RandomNumberGenerator.new()
var _avoid_points: Array[Vector2] = []
var _avoid_rects: Array[Rect2] = []
var _pad_rects: Array[Rect2] = []
# Luzes das paredes: {"wall": pé da parede (U), "inward": para dentro (U),
# "mirror": parede da esquerda}.
var _lanterns: Array[Dictionary] = []
var _windows: Array[Dictionary] = []
var _fires: Array[Vector2] = []
var _prop_spots: Array[Vector2] = []
var _prop_radii: Array[float] = []
var _steam_spots: Array[Vector2] = []
var _glows: Array[Sprite2D] = []
var _shines: Array[Sprite2D] = []
var _shine_alpha: float = 0.1
# Pontos de luz no chão (U): sob cada lanterna e em cada braseiro.
var _light_points: Array[Vector2] = []
var _cast_range: float = 12.0
var _cast_length: float = 1.3
var _reliefs: Array[WallRelief] = []
var _machines: Array[WallMachine] = []
# Fontes de som de parede (engrenagens e guinchos): {"kind", "wall" (pé da parede, U), "height_px"}.
var _wall_sounds: Array[Dictionary] = []
# Mecanismos ainda por montar (spread_build): um por quadro.
var _pending: Array[Dictionary] = []
var _swings: Array[Sprite2D] = []
var _swing_angle: float = 0.0
var _swing_speed: float = 0.0
var _part_count: int = 0
var _dust: CPUParticles2D = null
var _additive: CanvasItemMaterial = null
var _glow_texture: GradientTexture2D = null
var _puff_texture: GradientTexture2D = null
var _clock: float = 0.0
var _parallax: float = 0.0
var _sprite_count: int = 0
# Nome da sala nos avisos de teto.
var _room_name: String = ""
## Verdadeiro na arena do Vigia (sala de kind "mostrador"): a única que recebe o mostrador grande da arte 3D.
var _is_arena: bool = false
var _decal_count: int = 0
var _light_count: int = 0
# Sala fechada: o bloco "interior" do kit (vazio se desligado).
var _interior: Dictionary = {}
var _light_map: RoomLightMap = null
var _floor_material: ShaderMaterial = null
var _flicker_gain: float = 0.0
# Relevo de luz (mapas de normais "_n_<tamanho>" ao lado da cor; scenery_kits.json, bloco "relief"):
# null com o relevo desligado, que é o padrão.
var _relief: SceneryRelief = null
var _relief_sources: Array[Dictionary] = []
var _relief_origin: Vector2 = Vector2.ZERO
# A parede que está sendo montada é a que corre ao longo de +gx (o quadro da parede muda de uma para a outra).
var _wall_is_gx: bool = true
# Força do brilho aditivo da lanterna ("glow_alpha" da lanterna no kit; o N1 usa menos, para a chama
# não passar do marfim do herói).
var _glow_alpha: float = 0.42
# Decalques que recebem a luz do mapa quando ele fica pronto: {"node", "at"}.
var _lit_decals: Array[Dictionary] = []
# Vista de fora de cada janela: {"shape", "points" (px do mundo), "base"}.
var _views: Array[Dictionary] = []
var _view_scale: float = 1.0
var _view_parallax: float = 0.08
var _room_center: Vector2 = Vector2.ZERO
var _window_count: int = 0
# Fachos e poças da sala fechada ([2] Artista Técnico); null na sala aberta.
var _light_fx: RoomLightFx = null
var _chandeliers: Array[Vector2] = []
var _wall_top: float = 1280.0
var _mass: CanvasItem = null


## Verdadeiro se o kit tem pelo menos o piso: sem ele a sala usa o placeholder
## desenhado (RoomFloor).
static func kit_available(kit: String) -> bool:
	return not kit.is_empty() and RoomKit.texture(kit, "piso_tile") != null


## Os quatro cantos, no mundo, de um retângulo do chão (U).
static func ground_quad(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
			Iso.to_screen(area.position), Iso.to_screen(Vector2(area.end.x, area.position.y)),
			Iso.to_screen(area.end), Iso.to_screen(Vector2(area.position.x, area.end.y))])


## Monta o cenário. cfg é a sala (GameData.room); size em U; seed_value é a
## semente fixa da sala.
func setup(cfg: Dictionary, size: Vector2, seed_value: int) -> void:
	_size = size
	_room_center = Iso.to_screen(size * 0.5)
	_room_name = "%s do andar %d" % [str(cfg.get("kind", "sala")), int(GameData.num(cfg, "floor", 0.0))]
	_is_arena = str(cfg.get("kind", "")) == "mostrador"
	_kit = str(cfg.get("kit", "torre01"))
	_kit_cfg = GameData.scenery_kit(_kit)
	_relief = SceneryRelief.from_kit(_kit_cfg)
	_recipe = cfg.get("scenery", {})
	_interior = _kit_cfg.get("interior", {})
	if not bool(_interior.get("enabled", false)):
		_interior = {}
	var wall_cfg: Dictionary = _kit_cfg.get("wall", {})
	var relief_light: Dictionary = wall_cfg.get("relief_light", {})
	_parallax = GameData.num(relief_light, "parallax", 0.00016)
	WallRelief.side_steps = clampi(int(GameData.num(wall_cfg, "relief_side_steps", 8.0)), 4, 8)
	WallRelief.sides = _relief_sides(wall_cfg.get("relief_sides", {}))
	_random.seed = seed_value
	var pillar_list: Array = cfg.get("pillars", [])
	for value: Variant in pillar_list:
		_avoid_points.append(GameData.pair(value))
	for key: String in ["elevator", "arrival_pad"]:
		if cfg.has(key):
			_pad_rects.append(GameData.rect(cfg, key))
			_avoid_rects.append(GameData.rect(cfg, key).grow(0.8))
	var prop_list: Array = _recipe.get("props", [])
	for value: Variant in prop_list:
		var entry: Array = value
		var spot: Vector2 = Vector2(float(entry[1]), float(entry[2]))
		_prop_spots.append(spot)
		_avoid_points.append(spot)
		var prop_cfg: Dictionary = _prop_cfg(str(entry[0]))
		_prop_radii.append(maxf(GameData.num(prop_cfg, "solid_radius_u", 0.55), 0.45))
		if prop_cfg.has("fire_px"):
			_fires.append(spot)
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_texture = _make_round_texture(256, 0.35, 0.38, 1.0)
	_puff_texture = _make_round_texture(64, 0.86, 1.0, 0.9)
	if not _interior.is_empty():
		_build_mass()
		_light_map = RoomLightMap.new()
		_light_map.setup(_interior.get("light_map", {}), size)
		_floor_material = ShaderMaterial.new()
		_floor_material.shader = FLOOR_LIT
		_floor_material.set_shader_parameter("light_map", _light_map.texture)
		_floor_material.set_shader_parameter("room_u", size)
		_flicker_gain = GameData.num(_interior.get("light_map", {}), "flicker", 0.06) / 0.22
	_build_wall(true)
	_build_wall(false)
	if _interior.is_empty():
		_build_edges()
	_build_floor()
	_build_decals()
	if _interior.is_empty():
		_build_end_pillars()
		_build_detail()
	_build_lanterns()
	_build_floor_light()
	_build_particles()
	if not _interior.is_empty():
		_reserve_interior_pieces()
		_setup_light_fx()
		_feed_light_map(cfg)
	_feed_relief()


func _process(delta: float) -> void:
	# As lanternas tremem de leve; nada que dispute atenção com os avisos.
	_clock += delta
	if not _pending.is_empty():
		var job: Dictionary = _pending.pop_front()
		_finish_machine(job)
	if _light_map != null:
		if _light_map.step():
			_light_decals()
		_floor_param("flicker", (_flicker(0.0) - 1.0) * _flicker_gain)
	if _relief != null:
		_relief.set_flicker(_flicker(0.0) - 1.0)
		# A sala andou no mundo (a subida desloca o cenário): as luzes dos objetos em pé a seguem.
		if is_inside_tree() and global_position.distance_squared_to(_relief_origin) > 0.25:
			_relief_origin = global_position
			_relief.set_lights(_relief_sources, _relief_origin)
	for i: int in _glows.size():
		_glows[i].modulate.a = _glow_alpha * _flicker(float(i) * 1.7)
	for i: int in _shines.size():
		_shines[i].modulate.a = _shine_alpha * _flicker(float(i) * 1.7)
	for relief: WallRelief in _reliefs:
		relief.set_flicker(_flicker(relief.lamp_phase))
	for machine: WallMachine in _machines:
		machine.set_flicker(_flicker(machine.lamp_phase))
	# O corpo de cada lanterna balança de leve no braço, cada um no seu tempo.
	for i: int in _swings.size():
		_swings[i].rotation = _swing_angle * sin(_clock * _swing_speed + float(i) * 1.9)


# Tremulação de lanterna, perto de 1: duas ondas lentas e uma rápida.
func _flicker(phase: float) -> float:
	var slow: float = 0.11 * sin(_clock * 3.1 + phase) + 0.07 * sin(_clock * 7.3 + phase * 0.6)
	return 1.0 + slow + 0.04 * sin(_clock * 17.0 + phase * 2.3)


## Centro da câmera, em px do mundo: a poeira no ar acompanha a tela.
func set_view_center(center: Vector2) -> void:
	if _dust != null:
		_dust.global_position = center
	# A vista de fora anda na tela uma fração (_view_parallax) do deslocamento da
	# câmera em X (parece longe, atrás do vidro); em Y o deslocamento é leve e
	# limitado para a textura de 512 px nunca cruzar a emenda de topo/base.
	var cam_delta: Vector2 = center - _room_center
	var drift: Vector2 = Vector2(
			cam_delta.x * (1.0 - _view_parallax) / _view_scale,
			clampf(cam_delta.y * 0.12 / _view_scale, -54.0, 54.0))
	for view: Dictionary in _views:
		var shape: UvQuad = view["shape"]
		var points: PackedVector2Array = view["points"]
		var base: Vector2 = view["base"]
		var uvs: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in points:
			uvs.append(point / _view_scale + base - drift)
		shape.uv = uvs
	# Paralaxe leve das peças salientes: quanto mais longe do centro da tela, mais
	# a face se desloca em relação à parede (limitado para nunca recortar o quad).
	for relief: WallRelief in _reliefs:
		var holder: Node2D = relief.get_parent()
		var away: Vector2 = (holder.transform * relief.position - center) * _parallax
		relief.set_lean(holder.transform.affine_inverse().basis_xform(away.limit_length(0.26)))
	for machine: WallMachine in _machines:
		var wall: Node2D = machine.get_parent()
		var apart: Vector2 = (wall.transform * machine.position - center) * _parallax
		machine.set_lean(wall.transform.affine_inverse().basis_xform(apart.limit_length(0.26)))


## O que a sala usa do orçamento do TIME.md: {"pecas" (peças de cenário, com os
## objetos em pé; cada mecanismo de parede conta como uma), "machine_parts"
## (as partes soltas dos mecanismos, que são desenhos a mais), "decals" e
## "lights" (brilhos e poças aditivos da engine)}.
func budget() -> Dictionary:
	return {"pecas": _sprite_count + _prop_spots.size(), "machine_parts": _part_count,
			"decals": _decal_count, "lights": _light_count, "windows": _window_count}


## Brilho redondo e mistura aditiva das lanternas, para os lustres.
func glow_texture() -> Texture2D:
	return _glow_texture


func additive_material() -> Material:
	return _additive


## Verdadeiro se a sala é fechada (bloco "interior" do kit ligado).
func is_interior() -> bool:
	return not _interior.is_empty()


## O bloco "interior" do kit (vazio se a sala não é fechada).
func interior_cfg() -> Dictionary:
	return _interior


## Onde ficam os lustres (U), já contados no teto de peças.
func chandelier_spots() -> Array[Vector2]:
	return _chandeliers


## Luz do mapa no ponto do chão (U), como multiplicador de cor; branco se a sala
## não tem mapa.
func light_at(ground: Vector2) -> Color:
	if _light_map == null:
		return Color.WHITE
	return _light_map.light_at(ground)


## Verdadeiro quando o mapa de luz já foi todo calculado (ou não existe).
func light_ready() -> bool:
	return _light_map == null or _light_map.is_done()


## Calcula o que falta do mapa de luz de uma vez (testes e medição).
func finish_light() -> void:
	if _light_map != null and not _light_map.is_done():
		_light_map.finish()
		_light_decals()


## Fontes de luz da sala para os personagens (ActorSprite.set_lights, que acende
## o mapa de normais no actor_sprite.gdshader): lanternas, braseiros e lustres.
## Cada uma: "at" (ponto do chão, U), "height_px" (altura da chama), "radius_u",
## "power" e "color". Só leitura; acrescentada pelo [2] Artista Técnico em
## 30/11/2026, sem mudar o resto do cenário.
func light_sources() -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	var map_cfg: Dictionary = _interior.get("light_map", {})
	var warm: Color = Color(str(map_cfg.get("warm_color", "ffcf87")))
	var lantern: Dictionary = (_kit_cfg.get("wall", {}) as Dictionary).get("lantern", {})
	var lantern_height: float = GameData.num(lantern, "center_px", 168.0)
	var inward_u: float = GameData.num(_kit_cfg.get("light", {}), "pool_inward_u", 1.6)
	for spot: Dictionary in _lanterns:
		var wall_at: Vector2 = spot["wall"]
		var inward: Vector2 = spot["inward"]
		sources.append({"at": wall_at + inward * 0.4, "height_px": lantern_height,
				"radius_u": GameData.num(map_cfg, "lantern_radius_u", 4.6) + inward_u,
				"power": GameData.num(map_cfg, "lantern_power", 0.55), "color": warm})
	for fire: Vector2 in _fires:
		sources.append({"at": fire, "height_px": 70.0, "radius_u": GameData.num(map_cfg, "fire_radius_u", 3.0),
				"power": GameData.num(map_cfg, "fire_power", 0.6), "color": warm})
	var lamps: Dictionary = _interior.get("chandeliers", {})
	var lamp_height: float = GameData.num(lamps, "hang_px", 300.0) + GameData.num(lamps, "light_above_foot_px", 140.0)
	for spot: Vector2 in _chandeliers:
		sources.append({"at": spot, "height_px": lamp_height,
				"radius_u": GameData.num(map_cfg, "chandelier_radius_u", 5.5),
				"power": GameData.num(map_cfg, "chandelier_power", 0.5), "color": warm})
	return sources


## Fontes de som do cenário, para o áudio (AudioDirector): cada uma com "kind"
## (gear, winch, lantern, brazier ou steam_vent) e "at", o ponto em px no espaço
## deste nó. Só leitura.
func ambience_sources() -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	for sound: Dictionary in _wall_sounds:
		var wall_at: Vector2 = sound["wall"]
		sources.append({"kind": sound["kind"],
				"at": Iso.to_screen(wall_at) - Vector2(0.0, float(sound["height_px"]))})
	var lantern: Dictionary = (_kit_cfg.get("wall", {}) as Dictionary).get("lantern", {})
	var lantern_height: float = GameData.num(lantern, "center_px", 168.0)
	for spot: Dictionary in _lanterns:
		var foot: Vector2 = spot["wall"]
		sources.append({"kind": &"lantern", "at": Iso.to_screen(foot) - Vector2(0.0, lantern_height)})
	for fire: Vector2 in _fires:
		sources.append({"kind": &"brazier", "at": Iso.to_screen(fire) - Vector2(0.0, 40.0)})
	for vent: Vector2 in _steam_spots:
		sources.append({"kind": &"steam_vent", "at": Iso.to_screen(vent)})
	return sources


## Verdadeiro se o relevo de luz está ligado nos dados do kit (scenery_kits.json, "relief.enabled").
func relief_enabled() -> bool:
	return _relief != null


## O relevo da sala (null se desligado), para quem liga o relevo em material próprio (o dos pilares) e para os testes.
func relief() -> SceneryRelief:
	return _relief


## A luz do herói no relevo (bloco "relief.hero_light" do kit, desligado por padrão): o pé do herói, em U.
func set_hero_light(ground: Vector2) -> void:
	if _relief != null:
		_relief.set_hero_light(ground)


## Sombra projetada de quem está no ponto do chão dado (U): o deslocamento, em U,
## para o lado oposto ao da luz mais próxima; mais comprida perto da luz, nenhuma
## fora do alcance.
func light_cast(ground: Vector2) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var nearest: float = _cast_range
	for light: Vector2 in _light_points:
		var away: Vector2 = ground - light
		var distance: float = away.length()
		if distance < nearest and distance > 0.05:
			nearest = distance
			best = away / distance
	if best == Vector2.ZERO:
		return Vector2(0.2, 0.2)
	var strength: float = 1.0 - nearest / _cast_range
	return best * _cast_length * (0.25 + 0.75 * strength)


## Os objetos em pé da receita da sala, prontos para a camada ordenada por Y.
func make_props() -> Array[SceneryProp]:
	var props: Array[SceneryProp] = []
	var particles: Dictionary = _kit_cfg.get("particles", {})
	var prop_list: Array = _recipe.get("props", [])
	for value: Variant in prop_list:
		var entry: Array = value
		var prop_cfg: Dictionary = _prop_cfg(str(entry[0]))
		var art: Texture2D = RoomKit.shared(str(prop_cfg.get("file", "")), _kit)
		if art == null:
			continue
		var prop: SceneryProp = SceneryProp.new()
		prop.name = str(entry[0]).capitalize()
		prop.setup(art, Vector2(float(entry[1]), float(entry[2])),
				GameData.num(prop_cfg, "pivot_up_px", 14.0))
		if _relief != null:
			var lit_material: ShaderMaterial = _relief.upright_material(art)
			if lit_material != null:
				prop.material = lit_material
		prop.solid_radius = GameData.num(prop_cfg, "solid_radius_u", 0.0)
		if prop_cfg.has("fire_px"):
			prop.add_fire(GameData.num(prop_cfg, "fire_px", 96.0), _glow_texture, _additive,
					GLOW_COLOR, int(GameData.num(particles, "sparks_per_fire", 6.0)))
		props.append(prop)
	return props


## A arte do pilar do kit: {"texture", "pivot"}; vazio se o kit não tem.
func pillar_art() -> Dictionary:
	var pillar: Dictionary = _kit_cfg.get("pillar", {})
	var art: Texture2D = RoomKit.shared(str(pillar.get("file", "")), _kit)
	if art == null:
		return {}
	return {"texture": art, "pivot": GameData.vec2(pillar, "pivot_px", Vector2(96.0, 416.0)),
			"normal": RoomKit.normal_for(art) if _relief != null else null}


## A placa do elevador do kit, vista de cima; null se o kit não tem.
func plate_texture() -> Texture2D:
	var plate: Dictionary = _kit_cfg.get("elevator_plate", {})
	return RoomKit.texture(_kit, str(plate.get("piece", "")))


func _prop_cfg(prop_name: String) -> Dictionary:
	var all: Dictionary = _kit_cfg.get("props", {})
	return all.get(prop_name, {})


# Uma parede do fundo inteira. along_gx: a que desce para a direita (ao longo de
# +gx); senão, a que desce para a esquerda (ao longo de +gy), que é a mesma arte
# espelhada e mais escura.
func _build_wall(along_gx: bool) -> void:
	var wall: Dictionary = _kit_cfg.get("wall", {})
	var recipe: Dictionary = _recipe.get("wall_gx" if along_gx else "wall_gy", {})
	var length: float = _size.x if along_gx else _size.y
	var span_px: float = length * Iso.UNIT_PX
	# Na sala fechada a pintura da parede (textura, escurecimento, névoa) passa
	# "wall_extend_px" px da tela além da quina, só no desenho; enfeites não.
	var paint_px: float = span_px
	if not _interior.is_empty():
		paint_px += GameData.num(_interior, "wall_extend_px", 0.0) * Iso.UNIT_PX / Iso.AXIS_PX.x
	var bright: float = 1.0 if along_gx else GameData.num(wall, "left_brightness", 0.78)
	var lit: Color = Color(bright, bright, bright)
	var holder: Node2D = Node2D.new()
	holder.name = "WallGx" if along_gx else "WallGy"
	holder.transform = Iso.wall_transform(Vector2.ZERO, along_gx)
	add_child(holder)
	_wall_is_gx = along_gx
	var surface: Texture2D = RoomKit.texture(_kit, str(wall.get("surface", "")))
	var surface_alt: Texture2D = RoomKit.texture(_kit, str(wall.get("surface_alt", "")))
	var dark_from: float = GameData.num(wall, "darken_from_px", 330.0)
	var dark_to: float = GameData.num(wall, "darken_to_px", 1150.0)
	var top: float = dark_to
	# Parede: fileiras da altura da textura, cada uma deslocada para o lado. Com
	# "surface_alt", os trechos da fileira alternam as duas texturas.
	if surface != null:
		var row_px: float = float(surface.get_height())
		var rows: int = int(GameData.num(wall, "rows", 5.0))
		var shift: float = GameData.num(wall, "row_shift_px", 416.0)
		# "top_px" corta a parede numa altura (a fileira de cima fica pela metade).
		var cut: float = GameData.num(wall, "top_px", row_px * float(rows))
		for row: int in rows:
			var h0: float = row_px * float(row)
			if h0 >= cut:
				break
			var h1: float = minf(h0 + row_px, cut)
			var uv_top: float = row_px - (h1 - h0)
			if surface_alt == null:
				_wall_piece(holder, 0.0, paint_px, h0, h1, surface,
						Rect2(shift * float(row), uv_top, paint_px, h1 - h0), lit, lit, true)
				continue
			var tile: float = float(surface.get_width())
			var x: float = -fposmod(shift * float(row), tile)
			var index: int = row
			while x < paint_px:
				var x0: float = maxf(x, 0.0)
				var x1: float = minf(x + tile, paint_px)
				var art: Texture2D = surface if index % 2 == 0 else surface_alt
				_wall_piece(holder, x0, x1, h0, h1, art,
						Rect2(x0 - x, uv_top, x1 - x0, h1 - h0), lit, lit, false)
				x += tile
				index += 1
		top = maxf(top, minf(cut, row_px * float(rows)))
	else:
		_wall_piece(holder, 0.0, paint_px, 0.0, top, null, Rect2(), Palette.NAVY * lit, Palette.NAVY * lit, false)
	_wall_top = top
	# Arremates que correm a parede: frisos e cano.
	var trims: Array = wall.get("trims", [])
	for value: Variant in trims:
		var trim: Dictionary = value
		_wall_strip(holder, span_px, GameData.num(trim, "base_px", 0.0),
				RoomKit.texture(_kit, str(trim.get("piece", ""))), lit)
	# Posições da receita; sem receita, um ritmo simples.
	var step: float = GameData.num(wall, "auto_step_u", 8.0)
	var pilasters: Array = recipe.get("pilasters", _auto_spots(length, 0.0, step, true))
	var chains: Array = recipe.get("chains", [])
	var lanterns: Array = recipe.get("lanterns", _auto_spots(length, step * 0.5, step, false))
	var chain: Texture2D = RoomKit.texture(_kit, str(wall.get("chain", "")))
	if chain != null:
		for value: Variant in chains:
			_wall_column(holder, float(value), span_px, top, chain, lit)
	_wall_strip(holder, span_px, 0.0, RoomKit.texture(_kit, str(wall.get("baseboard", ""))), lit)
	var pilaster: Texture2D = RoomKit.texture(_kit, str(wall.get("pilaster", "")))
	var pilaster_scale: float = GameData.num(wall, "pilaster_scale", 0.0)
	if pilaster != null:
		for value: Variant in pilasters:
			if pilaster_scale > 0.0:
				# Pilastra inteira (base, fuste e capitel), uma vez, na escala dada.
				_wall_ornament(holder, float(value), 0.0, pilaster, lit, lit, pilaster_scale, span_px)
			else:
				_wall_column(holder, float(value), span_px, top, pilaster, lit)
	# Enfeites; as janelas ficam para depois do escurecimento.
	var kinds: Dictionary = wall.get("ornaments", {})
	var ornaments: Array = recipe.get("ornaments", [])
	var windows: Array[Dictionary] = []
	for value: Variant in ornaments:
		var entry: Array = value
		var kind: Dictionary = kinds.get(str(entry[0]), {})
		var at: float = float(entry[1])
		if kind.has("parts"):
			_wall_machine(holder, str(entry[0]), at, kind, bright, along_gx, lanterns)
			continue
		if kind.has("gears"):
			_wall_gears(holder, at, kind, bright, along_gx, lanterns)
			continue
		var art: Texture2D = MarkSheet.compose(_kit, kind["marks"]) if kind.has("marks") \
				else RoomKit.texture(_kit, str(kind.get("piece", "")))
		if art == null:
			continue
		if kind.has("glass") or kind.has("view_rect_px"):
			windows.append({"at": at, "kind": kind, "art": art})
			continue
		if kind.has("relief"):
			_wall_relief(holder, at, kind, art, bright, along_gx, lanterns)
			continue
		_wall_ornament(holder, at, GameData.num(kind, "base_px", 0.0), art, lit, lit, GameData.num(kind, "scale", 1.0))
	# A parede escurece até a tinta. Na sala fechada a tinta emenda na massa do
	# prédio e há névoa leve no alto; fora dela, a parede some no alto.
	var no_ink: Color = Palette.alpha(INK, 0.0)
	_wall_piece(holder, 0.0, paint_px, dark_from, dark_to, null, Rect2(), no_ink, INK, false)
	if top > dark_to:
		_wall_piece(holder, 0.0, paint_px, dark_to, top, null, Rect2(), INK, INK, false)
	# No alto, a tinta some (na sala fechada, sobre a massa; na cena de subida,
	# sobre a parede do poço).
	_wall_piece(holder, 0.0, paint_px, top, top + GameData.num(wall, "fade_px", 300.0),
			null, Rect2(), INK, no_ink, false)
	if not _interior.is_empty():
		var fog: Dictionary = _interior.get("fog", {})
		var mist: Color = Color(str(fog.get("color", "3b4a7a")))
		var fog_from: float = GameData.num(fog, "from_px", 380.0)
		var fog_to: float = GameData.num(fog, "to_px", 900.0)
		var thick: Color = Palette.alpha(mist, GameData.num(fog, "alpha", 0.28))
		_wall_piece(holder, 0.0, paint_px, fog_from, fog_to, null, Rect2(), Palette.alpha(mist, 0.0), thick, false)
		_wall_piece(holder, 0.0, paint_px, fog_to, dark_to, null, Rect2(), thick, Palette.alpha(mist, 0.0), false)
	# Janelas: o vão aceso (o céu da hora, ou a vista de fora na sala fechada),
	# que não escurece, e a moldura, que escurece junto com a parede.
	var light: Dictionary = _kit_cfg.get("light", {})
	var sky: Array = light.get("window_sky", ["24336e", "6f8ad6"])
	var window_cfg: Dictionary = _interior.get("windows", {})
	var max_windows: int = mini(MAX_WINDOWS, int(GameData.num(window_cfg, "max", float(MAX_WINDOWS))))
	for window: Dictionary in windows:
		var kind: Dictionary = window["kind"]
		var art: Texture2D = window["art"]
		var at: float = float(window["at"])
		var base: float = GameData.num(kind, "base_px", 0.0)
		var scale: float = GameData.num(kind, "scale", 1.0)
		if _window_count >= max_windows:
			push_warning("RoomScenery: %s no teto de %d janelas; cortada a de %.1f U" % [_room_name, max_windows, at])
			continue
		if not _piece_ok("janela em %.1f U" % at):
			continue
		var spot: Dictionary = _wall_spot(at, along_gx)
		if kind.has("view_rect_px"):
			_window_view(holder, at, base, kind, art, scale, spot)
		else:
			var glass: Texture2D = RoomKit.texture(_kit, str(kind.get("glass", "")))
			if glass != null:
				_wall_ornament(holder, at, base, glass, Color(str(sky[1])), Color(str(sky[0])))
				_sprite_count -= 1
		var height: float = float(art.get_height()) * scale
		var shade_low: float = 1.0 - _darkening(base, dark_from, dark_to)
		var shade_high: float = 1.0 - _darkening(base + height, dark_from, dark_to)
		_wall_ornament(holder, at, base, art,
				Color(bright * shade_low, bright * shade_low, bright * shade_low),
				Color(bright * shade_high, bright * shade_high, bright * shade_high), scale)
		_sprite_count -= 1
		_windows.append(spot)
		_window_count += 1
		_sprite_count += 1
	# Ponta da parede: face escura de 1 U de espessura, para fora da sala. Na sala
	# fechada a quina da parede da frente fecha a ponta.
	var cap_u: float = GameData.num(wall, "end_cap_u", 1.0)
	if cap_u > 0.0 and _interior.is_empty():
		var foot: Vector2 = Iso.to_screen(Vector2(length, 0.0) if along_gx else Vector2(0.0, length))
		var back: Vector2 = Iso.to_screen(Vector2(0.0, -cap_u) if along_gx else Vector2(-cap_u, 0.0))
		var up: Vector2 = Vector2(0.0, -top)
		var fade: Vector2 = up + Vector2(0.0, -GameData.num(wall, "fade_px", 300.0))
		_add_gradient([foot, foot + back, foot + back + up, foot + up], [CAP_COLOR, CAP_COLOR, INK, INK])
		_add_gradient([foot + up, foot + back + up, foot + back + fade, foot + fade], [INK, INK, no_ink, no_ink])
	for value: Variant in lanterns:
		_lanterns.append(_wall_spot(float(value), along_gx))


# Vista de fora atrás da moldura da janela: um polígono do tamanho da abertura
# ("view_rect_px" na arte da moldura), com a textura de vista que se repete, sem
# perspectiva (uv = px do mundo), que anda uma fração da câmera
# (set_view_center). A moldura, desenhada por cima, esconde os cantos.
func _window_view(holder: Node2D, at: float, base: float, kind: Dictionary, art: Texture2D,
		scale: float, spot: Dictionary) -> void:
	var window_cfg: Dictionary = _interior.get("windows", {})
	var view_art: Texture2D = RoomKit.texture(_kit, str(window_cfg.get("view_piece", "")))
	if view_art == null:
		view_art = RoomKit.shared(str(window_cfg.get("view_fallback", "")))
	var art_size: Vector2 = art.get_size()
	var opening: Rect2 = GameData.rect(kind, "view_rect_px", Rect2(Vector2.ZERO, art_size))
	var left: float = at * Iso.UNIT_PX - art_size.x * scale * 0.5
	var x0: float = left + opening.position.x * scale
	var x1: float = left + opening.end.x * scale
	var h_top: float = base + (art_size.y - opening.position.y) * scale
	var h_low: float = base + (art_size.y - opening.end.y) * scale
	var local: PackedVector2Array = PackedVector2Array([
			Vector2(x0, -h_top), Vector2(x1, -h_top), Vector2(x1, -h_low), Vector2(x0, -h_low)])
	var world: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in local:
		world.append(holder.transform * point)
	spot["glass_top"] = [world[0], world[1]]
	spot["glass_low"] = [world[3], world[2]]
	if view_art == null:
		return
	_view_scale = maxf(GameData.num(window_cfg, "view_scale", 1.0), 0.05)
	_view_parallax = GameData.num(window_cfg, "parallax", 0.08)
	var shape: UvQuad = UvQuad.new()
	shape.name = "WindowView"
	shape.polygon = local
	shape.texture = view_art
	shape.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	shape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shape.color = Color(str(window_cfg.get("tint", "ffffff")))
	holder.add_child(shape)
	var middle: Vector2 = (world[0] + world[2]) * 0.5
	var base_shift: Vector2 = view_art.get_size() * 0.5 - middle / _view_scale \
			+ Vector2(173.0 * float(_window_count), 0.0)
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in world:
		uvs.append(point / _view_scale + base_shift)
	shape.uv = uvs
	_views.append({"shape": shape, "points": world, "base": base_shift})


# Massa do prédio: a tinta atrás de tudo, cobrindo a caixa da sala com folga
# ("mass" do bloco "interior"): nenhuma posição da câmera mostra vazio. A
# textura de massa do kit entra por cima com no máximo 8% (TIME.md, "Massa do
# prédio"): nunca um painel de tijolo à vista.
func _build_mass() -> void:
	var mass: Dictionary = _interior.get("mass", {})
	var art: Texture2D = RoomKit.texture(_kit, str(mass.get("piece", "")))
	var wall: Dictionary = _kit_cfg.get("wall", {})
	var high: float = maxf(GameData.num(wall, "darken_to_px", 1150.0), 1280.0)
	var side: float = GameData.num(mass, "side_px", 1400.0)
	var left: float = Iso.to_screen(Vector2(0.0, _size.y)).x - side
	var right: float = Iso.to_screen(Vector2(_size.x, 0.0)).x + side
	var top: float = -(high + GameData.num(mass, "top_px", 800.0))
	var bottom: float = Iso.to_screen(_size).y + GameData.num(mass, "bottom_px", 1000.0)
	var points: PackedVector2Array = PackedVector2Array([Vector2(left, top), Vector2(right, top),
			Vector2(right, bottom), Vector2(left, bottom)])
	var holder: Node2D = Node2D.new()
	holder.name = "Mass"
	add_child(holder)
	var ink: Polygon2D = Polygon2D.new()
	ink.polygon = points
	ink.color = INK
	holder.add_child(ink)
	var amount: float = clampf(GameData.num(mass, "texture_alpha", 0.08), 0.0, 0.08)
	if art != null and amount > 0.0:
		var grain: Polygon2D = Polygon2D.new()
		grain.polygon = points
		grain.uv = points
		grain.texture = art
		grain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		grain.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		grain.color = Color(1.0, 1.0, 1.0, amount)
		holder.add_child(grain)
	_mass = holder


## Cena de subida: a massa do prédio some enquanto o poço aparece (amount é a
## opacidade, de 0 a 1), senão ela cobriria a parede do poço.
func set_mass_alpha(amount: float) -> void:
	if _mass != null:
		_mass.modulate.a = clampf(amount, 0.0, 1.0)
		_mass.visible = amount > 0.001


# Verdadeiro se ainda cabe uma peça de cenário na sala (os objetos em pé da
# receita já estão reservados). Senão avisa qual peça foi cortada.
func _piece_ok(what: String) -> bool:
	if _sprite_count + _prop_spots.size() < MAX_SPRITES:
		return true
	push_warning("RoomScenery: %s no teto de %d peças; cortada: %s" % [_room_name, MAX_SPRITES, what])
	return false


# Posições automáticas ao longo de uma parede sem receita.
func _auto_spots(length: float, first: float, step: float, with_end: bool) -> Array:
	var spots: Array = []
	var at: float = first
	while at < length - 1.0:
		spots.append(at)
		at += step
	if with_end:
		spots.append(length - 0.6)
	return spots


# Guarda a fonte de som de um mecanismo de parede, se for de engrenagem ou guincho.
func _remember_wall_sound(kind_name: String, along: float, height: float, along_gx: bool) -> void:
	var sound_kind: StringName = WALL_SOUND_KINDS.get(kind_name, &"")
	if sound_kind == &"":
		return
	_wall_sounds.append({"kind": sound_kind, "wall": _wall_spot(along, along_gx)["wall"],
			"height_px": height})


# Um ponto no pé de uma parede, com a direção para dentro da sala.
func _wall_spot(along: float, along_gx: bool) -> Dictionary:
	return {
		"wall": Vector2(along, 0.0) if along_gx else Vector2(0.0, along),
		"inward": Vector2(0.0, 1.0) if along_gx else Vector2(1.0, 0.0),
		"mirror": not along_gx,
	}


# Quanto a parede escureceu na altura dada: 0 (nada) a 1 (tinta).
func _darkening(height: float, from: float, to: float) -> float:
	return clampf((height - from) / maxf(to - from, 1.0), 0.0, 1.0)


# Um retângulo no plano da parede, em px da parede: x ao longo dela, alturas a
# partir do pé. uv é o trecho da textura (px); tiled liga a repetição.
func _wall_piece(holder: Node2D, x0: float, x1: float, h0: float, h1: float, texture: Texture2D,
		uv: Rect2, bottom: Color, top: Color, tiled: bool) -> void:
	var quad: Polygon2D = Polygon2D.new()
	quad.polygon = PackedVector2Array([
			Vector2(x0, -h0), Vector2(x1, -h0), Vector2(x1, -h1), Vector2(x0, -h1)])
	if texture != null:
		quad.texture = texture
		quad.uv = PackedVector2Array([
				Vector2(uv.position.x, uv.end.y), Vector2(uv.end.x, uv.end.y),
				Vector2(uv.end.x, uv.position.y), Vector2(uv.position.x, uv.position.y)])
		quad.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if tiled \
				else CanvasItem.TEXTURE_REPEAT_DISABLED
		quad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# Relevo de luz (desligado por padrão): só a peça que tem mapa de normais leva o material.
		if _relief != null:
			var lit_material: ShaderMaterial = _relief.wall_material(texture, _wall_is_gx)
			if lit_material != null:
				quad.material = lit_material
	quad.vertex_colors = PackedColorArray([bottom, bottom, top, top])
	holder.add_child(quad)


# Faixa que corre a parede inteira (rodapé, friso, cano), com a base na altura dada.
func _wall_strip(holder: Node2D, span_px: float, base: float, texture: Texture2D, tint: Color) -> void:
	if texture == null or not _piece_ok("faixa %s" % texture.resource_path.get_file()):
		return
	var height: float = float(texture.get_height())
	_wall_piece(holder, 0.0, span_px, base, base + height, texture,
			Rect2(0.0, 0.5, span_px, height - 1.0), tint, tint, true)
	_sprite_count += 1


# Coluna que sobe a parede inteira (pilastra, corrente), centrada na posição
# dada (U) e cortada nas pontas da parede.
func _wall_column(holder: Node2D, along: float, span_px: float, top: float, texture: Texture2D,
		tint: Color) -> void:
	var width: float = float(texture.get_width())
	var left: float = along * Iso.UNIT_PX - width * 0.5
	var x0: float = clampf(left, 0.0, span_px)
	var x1: float = clampf(left + width, 0.0, span_px)
	if x1 - x0 < 2.0 or not _piece_ok("coluna %s em %.1f U" % [texture.resource_path.get_file(), along]):
		return
	var height: float = float(texture.get_height())
	_wall_piece(holder, x0, x1, 0.0, top, texture,
			Rect2(x0 - left + 0.5, height - top, x1 - x0 - 1.0, top), tint, tint, true)
	_sprite_count += 1


# Enfeite de arte com volume: a peça afastada da parede, com espessura e sombra.
func _wall_relief(holder: Node2D, along: float, kind: Dictionary, art: Texture2D, bright: float,
		along_gx: bool, lanterns: Array) -> void:
	if not _piece_ok("enfeite %s em %.1f U" % [art.resource_path.get_file(), along]):
		return
	var cfg: Dictionary = kind.get("relief", {})
	var relief: WallRelief = WallRelief.new()
	var middle: float = GameData.num(kind, "base_px", 0.0) + float(art.get_height()) * 0.5
	relief.position = Vector2(along * Iso.UNIT_PX, -middle)
	relief.setup_art(art, GameData.num(cfg, "depth_px", 12.0), GameData.num(cfg, "thickness_px", 8.0),
			bright, not along_gx)
	relief.set_side(str(kind.get("side", "")))
	holder.add_child(relief)
	_light_relief(relief, along, middle, lanterns)
	_reliefs.append(relief)
	_sprite_count += 1
	# Relevo de luz da face (desligado por padrão): só o enfeite que tem mapa de normais.
	if _relief != null:
		_relief.attach_wall_relief(relief.relief_material(), RoomKit.normal_for(art), along_gx,
				Vector2(relief.position.x, -relief.position.y))


# Materiais da lateral do WallRelief (bloco "relief_sides" do kit), com as faixas
# já carregadas ([2] Artista Técnico, 30/11/2026).
func _relief_sides(cfg: Dictionary) -> Dictionary:
	var sides: Dictionary = {}
	for key: String in cfg:
		if key.begins_with("_") or not cfg[key] is Dictionary:
			continue
		var entry: Dictionary = cfg[key]
		var side: Dictionary = {"back_shade": GameData.num(entry, "back_shade", 1.0),
				"light": GameData.num(entry, "light", 0.0)}
		if entry.has("band"):
			side["band"] = RoomKit.texture(_kit, str(entry["band"]))
		if entry.has("color"):
			side["color"] = Color(str(entry["color"]))
		sides[key] = side
	return sides


# Conjunto de engrenagens geradas, engrenadas entre si: cada uma com flange,
# eixo, roda com espessura e cubo. A primeira gira sozinha; as outras seguem a
# que indicam em "mesh_with", na posição dada por "mesh_angle_deg".
func _wall_gears(holder: Node2D, along: float, kind: Dictionary, bright: float, along_gx: bool,
		lanterns: Array) -> void:
	var base: float = GameData.num(kind, "base_px", 0.0)
	var list: Array = kind.get("gears", [])
	var made: Array[WallRelief] = []
	for value: Variant in list:
		if not _piece_ok("engrenagem gerada em %.1f U" % along):
			return
		var cfg: Dictionary = value
		var gear: WallRelief = WallRelief.new()
		gear.setup_gear(cfg, bright, not along_gx)
		gear.set_side(str(kind.get("side", "latao")))
		var driver_index: int = int(GameData.num(cfg, "mesh_with", -1.0))
		if driver_index >= 0 and driver_index < made.size():
			var driver: WallRelief = made[driver_index]
			var mesh_angle: float = deg_to_rad(GameData.num(cfg, "mesh_angle_deg", 0.0))
			var reach: float = driver.pitch_radius + gear.pitch_radius
			gear.position = driver.position + Vector2.from_angle(mesh_angle) * reach
			gear.mesh_with(driver, mesh_angle)
		else:
			var center: Vector2 = GameData.vec2(cfg, "center_px")
			gear.position = Vector2(along * Iso.UNIT_PX + center.x, -(base + center.y))
			gear.spin(GameData.num(cfg, "turn_seconds", 36.0))
		holder.add_child(gear)
		_light_relief(gear, gear.position.x / Iso.UNIT_PX, -gear.position.y, lanterns)
		if made.is_empty():
			_remember_wall_sound("engrenagens", along, -gear.position.y, along_gx)
		made.append(gear)
		_reliefs.append(gear)
		_sprite_count += 1


# Mecanismo de partes soltas (trem de engrenagens, guincho, painel, volante): a
# origem fica na posição da receita, deslocada por "shift_px", na altura "base_px".
func _wall_machine(holder: Node2D, kind_name: String, along: float, kind: Dictionary, bright: float,
		along_gx: bool, lanterns: Array) -> void:
	var base: float = GameData.num(kind, "base_px", 0.0)
	var machine: WallMachine = WallMachine.new()
	machine.name = kind_name.to_pascal_case()
	machine.position = Vector2(along * Iso.UNIT_PX + GameData.num(kind, "shift_px", 0.0), -base)
	var parts: Array = kind.get("parts", [])
	if parts.is_empty() or not _piece_ok("mecanismo %s em %.1f U" % [kind_name, along]):
		machine.free()
		return
	if _part_count + parts.size() > MAX_MACHINE_PARTS:
		push_warning("RoomScenery: %s passaria de %d partes de mecanismo; cortado: %s em %.1f U" % [
				_room_name, MAX_MACHINE_PARTS, kind_name, along])
		machine.free()
		return
	holder.add_child(machine, true)
	var wall: Dictionary = _kit_cfg.get("wall", {})
	var lantern: Dictionary = wall.get("lantern", {})
	var nearest: float = INF
	for value: Variant in lanterns:
		if absf(float(value) - along) < absf(nearest - along):
			nearest = float(value)
	machine.lamp_phase = along * 1.7
	var job: Dictionary = {"machine": machine, "parts": parts, "bright": bright, "mirrored": not along_gx}
	if not is_inf(nearest):
		job["lamp"] = Vector2((nearest - along) * Iso.UNIT_PX,
				base - GameData.num(lantern, "center_px", 168.0))
	_machines.append(machine)
	_remember_wall_sound(kind_name, along, base, along_gx)
	_part_count += parts.size()
	_sprite_count += 1
	if spread_build:
		_pending.append(job)
	else:
		_finish_machine(job)


# Monta as partes de um mecanismo já posto na parede e acende a lanterna dele.
func _finish_machine(job: Dictionary) -> void:
	var machine: WallMachine = job["machine"]
	var parts: Array = job["parts"]
	machine.setup(_kit, parts, float(job["bright"]), bool(job["mirrored"]))
	if job.has("lamp"):
		var wall: Dictionary = _kit_cfg.get("wall", {})
		var light: Dictionary = wall.get("relief_light", {})
		var lamp: Vector2 = job["lamp"]
		machine.set_lamp(lamp, GameData.num(light, "lamp_power", 0.55),
				GameData.num(light, "lamp_radius_px", 300.0))


# Liga a peça à lanterna mais próxima da mesma parede: a luz quente dela chega na
# face e nas bordas viradas para ela.
func _light_relief(relief: WallRelief, along: float, height: float, lanterns: Array) -> void:
	var wall: Dictionary = _kit_cfg.get("wall", {})
	var light: Dictionary = wall.get("relief_light", {})
	var lantern: Dictionary = wall.get("lantern", {})
	var nearest: float = INF
	for value: Variant in lanterns:
		if absf(float(value) - along) < absf(nearest - along):
			nearest = float(value)
	relief.lamp_phase = along * 1.7
	if is_inf(nearest):
		return
	relief.set_lamp(
			Vector2((nearest - along) * Iso.UNIT_PX, height - GameData.num(lantern, "center_px", 168.0)),
			GameData.num(light, "lamp_power", 0.55), GameData.num(light, "lamp_radius_px", 300.0))


# Enfeite solto, de frente, com o pivô no centro da base, na escala dada. Com
# span_px, a parte que passa das pontas da parede é cortada.
func _wall_ornament(holder: Node2D, along: float, base: float, texture: Texture2D,
		bottom: Color, top: Color, scale: float = 1.0, span_px: float = INF) -> void:
	if not _piece_ok("enfeite %s em %.1f U" % [texture.resource_path.get_file(), along]):
		return
	var width: float = float(texture.get_width())
	var height: float = float(texture.get_height())
	var left: float = along * Iso.UNIT_PX - width * scale * 0.5
	var x0: float = clampf(left, 0.0, span_px)
	var x1: float = clampf(left + width * scale, 0.0, span_px)
	if x1 - x0 < 2.0:
		return
	_wall_piece(holder, x0, x1, base, base + height * scale, texture,
			Rect2((x0 - left) / scale, 0.0, (x1 - x0) / scale, height), bottom, top, false)
	_sprite_count += 1


# Bordas da plataforma nas duas frentes abertas: a mesma textura, a da direita
# espelhada e escurecida (a luz vem da frente-esquerda).
func _build_edges() -> void:
	var texture: Texture2D = RoomKit.texture(_kit, "borda_tile")
	var left: Vector2 = Iso.to_screen(Vector2(0.0, _size.y))
	var bottom: Vector2 = Iso.to_screen(_size)
	var right: Vector2 = Iso.to_screen(Vector2(_size.x, 0.0))
	if texture == null:
		var down_px: Vector2 = Vector2(0.0, 150.0)
		var none: Color = Palette.alpha(INK, 0.0)
		_add_gradient([left, bottom, bottom + down_px, left + down_px],
				[Palette.NAVY, Palette.NAVY, none, none])
		_add_gradient([bottom, right, right + down_px, bottom + down_px],
				[CAP_COLOR, CAP_COLOR, none, none])
		return
	var height: float = float(texture.get_height())
	var down: Vector2 = Vector2(0.0, height)
	var width: float = _size.x * Iso.UNIT_PX
	var depth: float = _size.y * Iso.UNIT_PX
	_add_quad([left, bottom, bottom + down, left + down],
			[Vector2(0.0, 0.0), Vector2(width, 0.0), Vector2(width, height), Vector2(0.0, height)],
			texture, Color.WHITE)
	_add_quad([bottom, right, right + down, bottom + down],
			[Vector2(depth, 0.0), Vector2(0.0, 0.0), Vector2(0.0, height), Vector2(depth, height)],
			texture, RIGHT_EDGE_TINT)
	# A arte termina em tinta: a engine continua com ela e some no vão da torre.
	var fade: Vector2 = Vector2(0.0, EDGE_FADE_PX)
	var no_ink: Color = Palette.alpha(INK, 0.0)
	_add_gradient([left + down, bottom + down, bottom + down + fade, left + down + fade],
			[INK, INK, no_ink, no_ink])
	_add_gradient([bottom + down, right + down, right + down + fade, bottom + down + fade],
			[INK, INK, no_ink, no_ink])


# Piso em três texturas, cada zona um polígono com uv = chão x 64: a base na
# sala toda; o gasto numa faixa irregular junto às paredes, em remendos soltos e
# no meio-fio das bordas abertas; o incrustado no miolo e em volta dos elevadores.
func _build_floor() -> void:
	var floor_cfg: Dictionary = _kit_cfg.get("floor", {})
	var base: Texture2D = RoomKit.texture(_kit, str(floor_cfg.get("base", "piso_tile")))
	var worn: Texture2D = RoomKit.texture(_kit, str(floor_cfg.get("worn", "")))
	var inlay: Texture2D = RoomKit.texture(_kit, str(floor_cfg.get("inlay", "")))
	# Remendos e o entorno dos elevadores podem ter textura própria ("patch",
	# "pad_surround"); sem ela, valem a gasta e a incrustada.
	var patch: Texture2D = RoomKit.texture(_kit, str(floor_cfg.get("patch", "")))
	var pad_floor: Texture2D = RoomKit.texture(_kit, str(floor_cfg.get("pad_surround", "")))
	var whole: Rect2 = Rect2(Vector2.ZERO, _size)
	_floor_zone(_rect_points(whole), base, Color.WHITE)
	if worn != null:
		var strip: float = GameData.num(floor_cfg, "wall_strip_u", 3.0)
		_floor_zone(_stair_points(_size.x, strip, false), worn, Color.WHITE)
		_floor_zone(_stair_points(_size.y, strip, true), worn, Color.WHITE)
		for i: int in int(GameData.num(floor_cfg, "worn_patches", 6.0)):
			var extent: Vector2 = Vector2(_random.randi_range(4, 8), _random.randi_range(3, 6))
			var corner: Vector2 = Vector2(
					snappedf(_random.randf_range(strip, _size.x - extent.x - 1.0), 0.5),
					snappedf(_random.randf_range(strip, _size.y - extent.y - 1.0), 0.5))
			_floor_zone(_notched_points(Rect2(corner, extent)), patch if patch != null else worn, Color.WHITE)
	if inlay != null:
		var core: Vector2 = GameData.vec2(floor_cfg, "core_u", Vector2(16.0, 12.0))
		var middle: Vector2 = GameData.vec2(_recipe, "medallion", _size * 0.5)
		if core.x + 6.0 <= _size.x and core.y + 6.0 <= _size.y:
			_floor_zone(_notched_points(Rect2(middle - core * 0.5, core)), inlay, Color.WHITE)
		var around: float = GameData.num(floor_cfg, "pad_surround_u", 1.5)
		for pad: Rect2 in _pad_rects:
			_floor_zone(_notched_points(pad.grow(around).intersection(whole)),
					pad_floor if pad_floor != null else inlay, Color.WHITE)
	if worn != null and _interior.is_empty():
		var curb: float = GameData.num(floor_cfg, "curb_u", 1.0)
		var dim: float = GameData.num(floor_cfg, "curb_brightness", 0.8)
		var tint: Color = Color(dim, dim, dim)
		_floor_zone(_rect_points(Rect2(0.0, _size.y - curb, _size.x, curb)), worn, tint)
		_floor_zone(_rect_points(Rect2(_size.x - curb, 0.0, curb, _size.y - curb)), worn, tint)
	_build_arena_dial()


# A peça do mostrador grande da arena, ou null (não é a arena, o kit não pede, ou a peça não existe).
func _arena_dial_piece() -> Texture2D:
	if not _is_arena:
		return null
	var piece: String = str(_kit_cfg.get("arena_dial", {}).get("piece", ""))
	return RoomKit.texture(_kit, piece) if piece != "" else null


# O mostrador IV da arena em arte 3D: um quadrado (o tamanho da textura em U) centrado em "medallion", por
# cima do piso e sem repetir. Com a peça faltando nada é desenhado.
func _build_arena_dial() -> void:
	var dial: Texture2D = _arena_dial_piece()
	if dial == null:
		return
	var side_u: float = float(dial.get_width()) / Iso.UNIT_PX
	var center_u: Vector2 = GameData.vec2(_recipe, "medallion", _size * 0.5)
	var rect_u: Rect2 = Rect2(center_u - Vector2(side_u, side_u) * 0.5, Vector2(side_u, side_u))
	var world_points: PackedVector2Array = PackedVector2Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in _rect_points(rect_u):
		world_points.append(Iso.to_screen(point))
		uvs.append((point - rect_u.position) * Iso.UNIT_PX)
	var zone: Polygon2D = Polygon2D.new()
	zone.name = "MostradorIV3D"
	zone.polygon = world_points
	zone.uv = uvs
	zone.texture = dial
	zone.color = Color.WHITE
	zone.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	zone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	zone.material = _floor_material if _relief == null else _relief.floor_material(_floor_material, dial)
	add_child(zone)


func _floor_zone(points: PackedVector2Array, texture: Texture2D, tint: Color) -> void:
	var world_points: PackedVector2Array = PackedVector2Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		world_points.append(Iso.to_screen(point))
		uvs.append(point * Iso.UNIT_PX)
	var zone: Polygon2D = Polygon2D.new()
	zone.polygon = world_points
	zone.uv = uvs
	zone.texture = texture
	zone.color = tint
	zone.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	zone.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	zone.material = _floor_material if _relief == null else _relief.floor_material(_floor_material, texture)
	add_child(zone)


func _rect_points(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
			area.end, Vector2(area.position.x, area.end.y)])


# Faixa junto a uma parede, com a borda de dentro em degraus que seguem as juntas.
# swap troca os eixos (parede ao longo de +gy).
func _stair_points(length: float, depth_max: float, swap: bool) -> PackedVector2Array:
	var ends: Array[float] = []
	var depths: Array[float] = []
	var at: float = 0.0
	var last_depth: float = 0.0
	while at < length:
		at = minf(at + float(_random.randi_range(2, 5)), length)
		var depth: float = float(_random.randi_range(2, int(depth_max * 2.0))) * 0.5
		if is_equal_approx(depth, last_depth):
			depth = depth - 0.5 if depth > 1.0 else depth + 0.5
		last_depth = depth
		ends.append(at)
		depths.append(depth)
	var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(length, 0.0)])
	for i: int in range(ends.size() - 1, -1, -1):
		var from: float = ends[i - 1] if i > 0 else 0.0
		points.append(Vector2(ends[i], depths[i]))
		points.append(Vector2(from, depths[i]))
	if swap:
		for i: int in points.size():
			points[i] = Vector2(points[i].y, points[i].x)
	return points


# Retângulo com os quatro cantos recortados em degrau, para a zona não parecer
# um tapete.
func _notched_points(area: Rect2) -> PackedVector2Array:
	var cut: Array[Vector2] = []
	for i: int in 4:
		cut.append(Vector2(float(_random.randi_range(1, 3)) * 0.5, float(_random.randi_range(1, 3)) * 0.5))
	var from: Vector2 = area.position
	var to: Vector2 = area.end
	return PackedVector2Array([
			Vector2(from.x + cut[0].x, from.y), Vector2(to.x - cut[1].x, from.y),
			Vector2(to.x - cut[1].x, from.y + cut[1].y), Vector2(to.x, from.y + cut[1].y),
			Vector2(to.x, to.y - cut[2].y), Vector2(to.x - cut[2].x, to.y - cut[2].y),
			Vector2(to.x - cut[2].x, to.y), Vector2(from.x + cut[3].x, to.y),
			Vector2(from.x + cut[3].x, to.y - cut[3].y), Vector2(from.x, to.y - cut[3].y),
			Vector2(from.x, from.y + cut[0].y), Vector2(from.x + cut[0].x, from.y + cut[0].y)])


# Passadeira: o tapete comprido da receita ("runner": from, to e width_u, em U),
# com a arte do kit ("runner"."piece") esticada ao longo dele, a franja nas
# pontas. Fica em "segments" pedaços para a luz do chão mudar ao longo dele
# (cada pedaço é tingido pela luz do seu meio). Conta como 1 decalque.
func _build_runner(holder: Node2D) -> void:
	var recipe: Dictionary = _recipe.get("runner", {})
	var cfg: Dictionary = _kit_cfg.get("runner", {})
	var art: Texture2D = RoomKit.texture(_kit, str(cfg.get("piece", "")))
	if recipe.is_empty() or art == null:
		return
	var from: Vector2 = GameData.vec2(recipe, "from", Vector2.ZERO)
	var to: Vector2 = GameData.vec2(recipe, "to", Vector2.ZERO)
	if from.distance_to(to) < 0.5:
		return
	var along: Vector2 = (to - from).normalized()
	var side: Vector2 = along.orthogonal() * GameData.num(recipe, "width_u", 3.0) * 0.5
	var pieces: int = clampi(int(GameData.num(cfg, "segments", 5.0)), 1, 8)
	var art_size: Vector2 = art.get_size()
	for i: int in pieces:
		var t0: float = float(i) / float(pieces)
		var t1: float = float(i + 1) / float(pieces)
		var a: Vector2 = from.lerp(to, t0)
		var b: Vector2 = from.lerp(to, t1)
		var shape: Polygon2D = Polygon2D.new()
		shape.name = "Runner%d" % i
		shape.polygon = PackedVector2Array([Iso.to_screen(a - side), Iso.to_screen(a + side),
				Iso.to_screen(b + side), Iso.to_screen(b - side)])
		# A arte é vertical: a largura vai em x e o comprimento em y.
		shape.uv = PackedVector2Array([Vector2(0.0, t0 * art_size.y), Vector2(art_size.x, t0 * art_size.y),
				Vector2(art_size.x, t1 * art_size.y), Vector2(0.0, t1 * art_size.y)])
		shape.texture = art
		shape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		holder.add_child(shape)
		_lit_decals.append({"node": shape, "at": (a + b) * 0.5})
	_decal_count += 1


# Medalhão no centro e decalques pequenos espalhados com a semente da sala:
# giram em passos de 90 graus, espelham, e duas da mesma família (as variantes
# a, b, c de uma peça parecem iguais de longe) nunca ficam a menos de
# "same_piece_distance_u". "weights" dá o peso de cada família no sorteio.
func _build_decals() -> void:
	var holder: Node2D = Node2D.new()
	holder.name = "Decals"
	add_child(holder)
	_build_runner(holder)
	var keep_out: float = 0.0
	var middle: Vector2 = GameData.vec2(_recipe, "medallion", _size * 0.5)
	var medallion_cfg: Dictionary = _kit_cfg.get("medallion", {})
	var medallion: Texture2D = RoomKit.texture(_kit, str(medallion_cfg.get("piece", "")))
	if _arena_dial_piece() != null:
		keep_out = GameData.num(_kit_cfg.get("arena_dial", {}), "keep_out_u", 16.0)
	elif medallion != null and _recipe.has("medallion"):
		var plate: Sprite2D = _floor_sprite(medallion, middle, 0, false)
		holder.add_child(plate)
		_lit_decals.append({"node": plate, "at": middle})
		keep_out = float(medallion.get_width()) / Iso.UNIT_PX * 0.5 + 0.4
		_decal_count += 1
	var decals: Dictionary = _kit_cfg.get("decals", {})
	var families: Array = decals.get("pieces", [])
	var steam_piece: String = str(decals.get("steam_piece", ""))
	var weights: Dictionary = decals.get("weights", {})
	var pool: Dictionary = {}
	var total_weight: float = 0.0
	for family: Variant in families:
		var arts: Array[Texture2D] = RoomKit.textures(_kit, str(family))
		if arts.is_empty():
			continue
		pool[str(family)] = arts
		total_weight += GameData.num(weights, str(family), 1.0)
	if pool.is_empty() or total_weight <= 0.0:
		return
	var particles: Dictionary = _kit_cfg.get("particles", {})
	var vents: int = int(GameData.num(particles, "steam_vents", 3.0))
	var same_gap: float = GameData.num(decals, "same_piece_distance_u", 6.0)
	var other_gap: float = GameData.num(decals, "other_piece_distance_u", 2.0)
	var wanted: int = mini(int(GameData.num(decals, "count", 30.0)), MAX_DECALS - _decal_count - _pad_rects.size())
	var placed: Array[Dictionary] = []
	for i: int in wanted:
		for attempt: int in 30:
			var family: String = _pick_family(pool, weights, total_weight)
			var arts: Array[Texture2D] = pool[family]
			var art: Texture2D = arts[_random.randi_range(0, arts.size() - 1)]
			var spot: Vector2 = _free_spot(1.2)
			var quarter: int = _random.randi_range(0, 3)
			var mirror: bool = _random.randf() < 0.5
			if keep_out > 0.0 and spot.distance_to(middle) < keep_out:
				continue
			var free: bool = true
			for other: Dictionary in placed:
				var other_at: Vector2 = other["at"]
				var gap: float = same_gap if other["key"] == family else other_gap
				if spot.distance_to(other_at) < gap:
					free = false
					break
			if not free:
				continue
			var decal: Sprite2D = _floor_sprite(art, spot, quarter, mirror)
			holder.add_child(decal)
			_lit_decals.append({"node": decal, "at": spot})
			placed.append({"at": spot, "key": family})
			if family == steam_piece and _steam_spots.size() < vents:
				_steam_spots.append(spot)
			_decal_count += 1
			break
	# As placas de elevador são decalques também, desenhados pelo ElevatorPad.
	_decal_count += _pad_rects.size()


# A ponta de cada parede, na borda da plataforma, fecha com um pilar do kit
# encostado nela ("end_pillar" da parede do kit), em vez do corte reto.
func _build_end_pillars() -> void:
	var wall: Dictionary = _kit_cfg.get("wall", {})
	if not bool(wall.get("end_pillar", false)):
		return
	var art: Dictionary = pillar_art()
	if art.is_empty():
		return
	var cap_u: float = GameData.num(wall, "end_cap_u", 1.0)
	var left: float = GameData.num(wall, "left_brightness", 0.78)
	var ends: Array[Vector2] = [Vector2(_size.x, -cap_u * 0.5), Vector2(-cap_u * 0.5, _size.y)]
	for i: int in ends.size():
		if not _piece_ok("pilar da ponta da parede %d" % i):
			return
		var pillar: Sprite2D = Sprite2D.new()
		pillar.name = "EndPillar%d" % i
		pillar.texture = art["texture"]
		pillar.centered = false
		pillar.offset = -(art["pivot"] as Vector2)
		pillar.position = Iso.to_screen(ends[i])
		var bright: float = 1.0 if i == 0 else left
		pillar.modulate = Color(bright, bright, bright)
		add_child(pillar)
		_sprite_count += 1


# Sorteia uma família de decalque pelo peso dos dados (sem peso: 1).
func _pick_family(pool: Dictionary, weights: Dictionary, total_weight: float) -> String:
	var roll: float = _random.randf() * total_weight
	var last: String = ""
	for family: Variant in pool.keys():
		last = str(family)
		roll -= GameData.num(weights, last, 1.0)
		if roll <= 0.0:
			return last
	return last


# Arte vista de cima, deitada no chão pela engine.
func _floor_sprite(art: Texture2D, at: Vector2, quarter_turns: int, mirror: bool) -> Sprite2D:
	var decal: Sprite2D = Sprite2D.new()
	decal.texture = art
	decal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	decal.transform = Iso.floor_transform(at) * Transform2D(float(quarter_turns) * PI * 0.5, Vector2.ZERO)
	decal.flip_h = mirror
	return decal


# Sombra de contato no pé das paredes e sob os objetos em pé, e o filete da borda.
func _build_detail() -> void:
	var light: Dictionary = _kit_cfg.get("light", {})
	var detail: FloorDetail = FloorDetail.new()
	detail.name = "FloorDetail"
	detail.size = _size
	var bands: Array = light.get("wall_shadow", [[0.45, 0.5], [1.0, 0.25]])
	for value: Variant in bands:
		detail.shadow_bands.append(GameData.pair(value))
	detail.prop_shadows = _prop_spots
	add_child(detail)


# Lanternas das paredes: a arte (a da parede que desce para a direita; a outra
# espelha), o brilho aditivo e a poça de luz quente no piso. Os braseiros ganham
# a poça também.
func _build_lanterns() -> void:
	var wall: Dictionary = _kit_cfg.get("wall", {})
	var lantern: Dictionary = wall.get("lantern", {})
	var light: Dictionary = _kit_cfg.get("light", {})
	var art: Texture2D = RoomKit.texture(_kit, str(lantern.get("piece", "lanterna")))
	var arm: Texture2D = RoomKit.texture(_kit, str(lantern.get("arm", "")))
	var body: Texture2D = RoomKit.texture(_kit, str(lantern.get("body", "")))
	var arm_hang: Vector2 = GameData.vec2(lantern, "arm_hang_px", Vector2(17.0, 64.0))
	var body_pivot: Vector2 = GameData.vec2(lantern, "body_pivot_px", Vector2(34.0, 3.0))
	var glass_below: float = GameData.num(lantern, "glass_below_px", 59.0)
	_swing_angle = deg_to_rad(GameData.num(lantern, "sway_deg", 2.5))
	_swing_speed = TAU / maxf(GameData.num(lantern, "sway_seconds", 3.4), 0.1)
	var center_px: float = GameData.num(lantern, "center_px", 168.0)
	var flame: Vector2 = GameData.vec2(lantern, "flame_offset_px", Vector2.ZERO)
	_glow_alpha = GameData.num(lantern, "glow_alpha", _glow_alpha)
	var pool_radius: float = GameData.num(light, "pool_radius_u", 4.2)
	_shine_alpha = GameData.num(light, "floor_shine_alpha", 0.1)
	_cast_range = GameData.num(light, "cast_range_u", 12.0)
	_cast_length = GameData.num(light, "cast_length_u", 1.3)
	var pool_alpha: float = GameData.num(light, "pool_alpha", 0.2)
	var inward_u: float = GameData.num(light, "pool_inward_u", 1.6)
	var holder: Node2D = Node2D.new()
	holder.name = "Lanterns"
	add_child(holder)
	for spot: Dictionary in _lanterns:
		var at: Vector2 = spot["wall"]
		var inward: Vector2 = spot["inward"]
		var mirror: bool = bool(spot["mirror"])
		var hang: Vector2 = Iso.to_screen(at) + Vector2(0.0, -center_px)
		if _interior.is_empty():
			holder.add_child(_light_pool(at + inward * inward_u, pool_radius, pool_alpha))
		_light_points.append(at + inward * 0.4)
		# Reflexo da lanterna no piso: um risco de luz vertical, como em pedra úmida.
		var shine: Sprite2D = Sprite2D.new()
		shine.texture = _glow_texture
		shine.material = _additive
		shine.position = Iso.to_screen(at + inward * 1.5)
		shine.scale = Vector2(0.3, 1.15)
		shine.modulate = Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, _shine_alpha)
		holder.add_child(shine)
		_shines.append(shine)
		_light_count += 1
		var glow: Sprite2D = Sprite2D.new()
		glow.texture = _glow_texture
		glow.material = _additive
		glow.modulate = Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, _glow_alpha)
		var glass: Vector2 = hang + Vector2(-flame.x if mirror else flame.x, flame.y)
		var spot_name: String = "lanterna em %s" % str(spot.get("wall", Vector2.ZERO))
		if arm != null and body != null and _piece_ok(spot_name):
			# Lanterna em duas partes: o corpo balança pendurado no braço, e o
			# braço fica na frente do elo. O brilho acompanha o vidro.
			var mount: Node2D = Node2D.new()
			mount.position = glass - Vector2(0.0, glass_below)
			mount.scale = Vector2(-1.0 if mirror else 1.0, 1.0)
			var swing: Sprite2D = Sprite2D.new()
			swing.texture = body
			swing.centered = false
			swing.offset = -body_pivot
			mount.add_child(swing)
			glow.position = Vector2(0.0, glass_below)
			swing.add_child(glow)
			var bracket: Sprite2D = Sprite2D.new()
			bracket.texture = arm
			bracket.centered = false
			bracket.position = -arm_hang
			mount.add_child(bracket)
			holder.add_child(mount)
			_swings.append(swing)
			_sprite_count += 1
		else:
			if art != null and _piece_ok(spot_name):
				var sprite: Sprite2D = Sprite2D.new()
				sprite.texture = art
				sprite.position = hang
				sprite.flip_h = mirror
				var art_scale: float = GameData.num(lantern, "scale", 1.0)
				sprite.scale = Vector2(art_scale, art_scale)
				holder.add_child(sprite)
				_sprite_count += 1
			glow.position = glass
			holder.add_child(glow)
		_glows.append(glow)
		_light_count += 1
	var fire_radius: float = GameData.num(light, "fire_pool_radius_u", 2.6)
	for fire: Vector2 in _fires:
		if _interior.is_empty():
			holder.add_child(_light_pool(fire, fire_radius, pool_alpha))
		_light_points.append(fire)


# Poça de luz quente deitada no chão, em mistura aditiva.
func _light_pool(at: Vector2, radius: float, opacity: float) -> Sprite2D:
	var pool: Sprite2D = Sprite2D.new()
	pool.texture = _glow_texture
	pool.material = _additive
	var grow: float = radius * Iso.UNIT_PX / (float(_glow_texture.width) * 0.5)
	pool.transform = Iso.floor_transform(at).scaled_local(Vector2(grow, grow))
	pool.modulate = Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, opacity)
	_light_count += 1
	return pool


func _build_floor_light() -> void:
	var light: Dictionary = _kit_cfg.get("light", {})
	var patch: Vector2 = GameData.vec2(light, "window_patch_u", Vector2(2.2, 6.5))
	var floor_light: FloorLight = FloorLight.new()
	floor_light.name = "FloorLight"
	floor_light.size = _size
	floor_light.rim_alpha = GameData.num(light, "rim_alpha", 0.14)
	floor_light.material = _additive
	var shaft: Dictionary = _interior.get("window_shaft", {})
	if not _interior.is_empty():
		floor_light.rim_alpha = 0.0
		floor_light.color = Color(str(shaft.get("color", "8fb8ff")))
	if not _interior.is_empty():
		# Sala fechada: os fachos e as poças são do RoomLightFx ([2] Artista
		# Técnico), na mesma ordem de desenho; ele é montado em _setup_light_fx,
		# depois que os lustres da receita entram.
		add_child(floor_light)
		_light_fx = RoomLightFx.new()
		_light_fx.name = "RoomLightFx"
		add_child(_light_fx)
		return
	for window: Dictionary in _windows:
		var entry: Dictionary = {
			"at": window["wall"], "inward": window["inward"], "half": patch.x * 0.5,
			"reach": patch.y, "alpha": GameData.num(light, "window_alpha", 0.16),
		}
		if not _interior.is_empty():
			entry["half"] = GameData.num(shaft, "half_u", 1.4)
			entry["reach"] = GameData.num(shaft, "reach_u", 9.0)
			entry["alpha"] = GameData.num(shaft, "floor_alpha", 0.16)
			# O facho cai para o mesmo lado nas duas paredes (a lua fica à esquerda).
			entry["slant"] = GameData.num(shaft, "slant_u", 2.5) * (1.0 if bool(window["mirror"]) else -1.0)
			entry["air"] = GameData.num(shaft, "air_alpha", 0.07)
			if window.has("glass_top"):
				entry["glass_top"] = window["glass_top"]
		floor_light.patches.append(entry)
		_light_count += 2 if entry.has("glass_top") else 1
	add_child(floor_light)


# Fachos das janelas e poças quentes da sala fechada (RoomLightFx, bloco
# "light_fx" do kit), com as luzes já completas (lanternas, braseiros, lustres).
func _setup_light_fx() -> void:
	if _light_fx == null:
		return
	_light_fx.setup(_windows, ActorLighting.collect(self), _kit_cfg.get("light_fx", {}))
	_light_count += _light_fx.light_count
	if _light_count > MAX_LIGHTS:
		push_warning("RoomScenery: %s usa %d luzes aditivas com fachos e poças (teto %d)" % [_room_name, _light_count, MAX_LIGHTS])


# Poeira parada no ar, em volta da câmera (pontos marfim de borda dura), e vapor
# em sopro chapado saindo dos ralos.
func _build_particles() -> void:
	var particles: Dictionary = _kit_cfg.get("particles", {})
	_dust = CPUParticles2D.new()
	_dust.name = "Dust"
	_dust.amount = maxi(int(GameData.num(particles, "dust", 40.0)), 1)
	_dust.lifetime = 8.0
	_dust.preprocess = 8.0
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(1200.0, 700.0)
	_dust.direction = Vector2(0.3, -1.0)
	_dust.spread = 60.0
	_dust.gravity = Vector2.ZERO
	_dust.initial_velocity_min = 5.0
	_dust.initial_velocity_max = 16.0
	_dust.scale_amount_min = 2.0
	_dust.scale_amount_max = 4.0
	_dust.color = Palette.alpha(Palette.IVORY, 0.4)
	_dust.color_ramp = _fade_ramp()
	add_child(_dust)
	var growth: Curve = Curve.new()
	growth.add_point(Vector2(0.0, 0.4))
	growth.add_point(Vector2(1.0, 1.0))
	for vent: Vector2 in _steam_spots:
		var steam: CPUParticles2D = CPUParticles2D.new()
		steam.name = "Steam"
		steam.texture = _puff_texture
		steam.position = Iso.to_screen(vent)
		steam.amount = 9
		steam.lifetime = 2.6
		steam.preprocess = 2.6
		steam.direction = Vector2(0.0, -1.0)
		steam.spread = 12.0
		steam.gravity = Vector2(0.0, -14.0)
		steam.initial_velocity_min = 28.0
		steam.initial_velocity_max = 52.0
		steam.scale_amount_min = 0.45
		steam.scale_amount_max = 0.9
		steam.scale_amount_curve = growth
		steam.color = Color(0.72, 0.8, 1.0, 0.13)
		steam.color_ramp = _fade_ramp()
		add_child(steam)


# Sala fechada: reserva no teto de peças o que CombatWorld monta com os dados
# daqui: as duas quinas da frente e os lustres da receita.
func _reserve_interior_pieces() -> void:
	for i: int in 2:
		if _piece_ok("quina da frente %d" % i):
			_sprite_count += 1
	var spots: Array = _recipe.get("chandeliers", [])
	for value: Variant in spots:
		var spot: Vector2 = GameData.pair(value)
		if not _piece_ok("lustre em %s" % str(spot)):
			break
		_chandeliers.append(spot)
		_sprite_count += 1
		_light_count += 1
	if _light_count > MAX_LIGHTS:
		push_warning("RoomScenery: %s usa %d luzes aditivas (teto %d)" % [_room_name, _light_count, MAX_LIGHTS])


# Fontes do mapa de luz: lanternas, braseiros, lustres e janelas; sombra de
# contato sob pilares e objetos em pé.
func _feed_light_map(cfg: Dictionary) -> void:
	var map_cfg: Dictionary = _interior.get("light_map", {})
	var light: Dictionary = _kit_cfg.get("light", {})
	var inward_u: float = GameData.num(light, "pool_inward_u", 1.6)
	for spot: Dictionary in _lanterns:
		var at: Vector2 = spot["wall"]
		var inward: Vector2 = spot["inward"]
		_light_map.add_light(at + inward * inward_u, GameData.num(map_cfg, "lantern_radius_u", 4.6),
				GameData.num(map_cfg, "lantern_power", 0.55))
	for fire: Vector2 in _fires:
		_light_map.add_light(fire, GameData.num(map_cfg, "fire_radius_u", 3.0), GameData.num(map_cfg, "fire_power", 0.6))
	for spot: Vector2 in _chandeliers:
		_light_map.add_light(spot, GameData.num(map_cfg, "chandelier_radius_u", 5.5),
				GameData.num(map_cfg, "chandelier_power", 0.5))
		_light_points.append(spot)
	var shaft: Dictionary = _interior.get("window_shaft", {})
	for window: Dictionary in _windows:
		var slant: float = GameData.num(shaft, "slant_u", 2.5) * (1.0 if bool(window["mirror"]) else -1.0)
		_light_map.add_window(window["wall"], window["inward"], GameData.num(shaft, "half_u", 1.4),
				GameData.num(shaft, "reach_u", 9.0), slant)
	var pillar_radius: float = GameData.num(cfg, "pillar_radius", 0.8)
	var pillar_list: Array = cfg.get("pillars", [])
	for value: Variant in pillar_list:
		_light_map.add_solid(GameData.pair(value), pillar_radius)
	for i: int in _prop_spots.size():
		var radius: float = _prop_radii[i] if i < _prop_radii.size() else 0.55
		_light_map.add_solid(_prop_spots[i], radius)


# Repassa um valor do piso (flicker, mapa de luz) ao material de base e às cópias com mapa de normais.
func _floor_param(param: StringName, value: Variant) -> void:
	_floor_material.set_shader_parameter(param, value)
	if _relief != null:
		for copy: ShaderMaterial in _relief.floor_materials():
			copy.set_shader_parameter(param, value)


# Entrega ao relevo as luzes da sala (as mesmas dos personagens, light_sources) e onde a sala está no mundo.
func _feed_relief() -> void:
	if _relief == null:
		return
	_relief_sources = light_sources()
	_relief.set_lights(_relief_sources, _relief_origin)


# Mapa de luz pronto: os decalques do chão (que não passam pelo shader do piso)
# recebem a luz do ponto onde estão.
func _light_decals() -> void:
	_floor_param("light_map", _light_map.texture)
	for entry: Dictionary in _lit_decals:
		var node: CanvasItem = entry["node"]
		if not is_instance_valid(node):
			continue
		var lit: Color = _light_map.light_at(entry["at"])
		node.modulate = Color(minf(lit.r, 1.4), minf(lit.g, 1.4), minf(lit.b, 1.4))


# Um lugar livre do piso: longe das bordas, dos pilares, dos objetos e dos
# pisos de elevador.
func _free_spot(margin: float) -> Vector2:
	var spot: Vector2 = _size * 0.5
	for attempt: int in 24:
		spot = Vector2(_random.randf_range(margin, _size.x - margin),
				_random.randf_range(margin, _size.y - margin))
		var free: bool = true
		for point: Vector2 in _avoid_points:
			if spot.distance_to(point) < 2.2:
				free = false
		for area: Rect2 in _avoid_rects:
			if area.has_point(spot):
				free = false
		if free:
			break
	return spot


func _add_quad(points: Array, uvs: Array, texture: Texture2D, tint: Color) -> void:
	var quad: Polygon2D = Polygon2D.new()
	quad.polygon = PackedVector2Array(points)
	quad.uv = PackedVector2Array(uvs)
	quad.texture = texture
	quad.color = tint
	quad.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	quad.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(quad)


func _add_gradient(points: Array, colors: Array) -> void:
	var quad: Polygon2D = Polygon2D.new()
	quad.polygon = PackedVector2Array(points)
	quad.vertex_colors = PackedColorArray(colors)
	add_child(quad)


# Mancha redonda branca: opaca no meio, com middle_alpha em middle_at do raio e
# transparente a partir de edge_at. Com edge_at perto de middle_at, a borda é dura.
func _make_round_texture(pixels: int, middle_at: float, middle_alpha: float,
		edge_at: float) -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(middle_at, Color(1.0, 1.0, 1.0, middle_alpha))
	if edge_at < 1.0:
		gradient.add_point(edge_at, Color(1.0, 1.0, 1.0, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = pixels
	texture.height = pixels
	return texture


# Partícula que aparece e some devagar.
func _fade_ramp() -> Gradient:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	ramp.add_point(0.25, Color(1.0, 1.0, 1.0, 1.0))
	ramp.add_point(0.7, Color(1.0, 1.0, 1.0, 0.8))
	return ramp
