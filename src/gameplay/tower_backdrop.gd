class_name TowerBackdrop
extends CanvasLayer
## O vão da torre, atrás da sala: a pintura do fundo distante e engrenagens
## gigantes girando devagar, em duas profundidades com paralaxe (direção de arte,
## seções 1 e 5; production/TIME.md, item "Cenário modular", linha Paralaxe).
##
## Fica numa CanvasLayer própria: não anda nem sofre o zoom da câmera. O
## CombatWorld informa o centro da câmera e a "altura na torre" (cena de subida);
## cada profundidade se desloca só uma fração deles: longe 0,1 e meio 0,3. A
## pintura se repete espelhada nos dois eixos e as engrenagens dão a volta na
## vertical, então a sala pode ter o tamanho que for e a subida durar o que for.
## Na troca de sala o mesmo nó passa de um mundo para o outro: nada pula.
##
## A pintura ("env_fundo_torre_longe") e a engrenagem ("env_engrenagem_grande")
## vêm de RoomKit; sem elas, valem as silhuetas desenhadas pela engine.
##
## Andares de baixo (direção de arte, seção 6: "o vão sempre à vista"): cada
## subida deixa um andar a mais lá embaixo, cada vez menor e mais azul, numa
## profundidade própria (bloco "shaft"."floors_below" de scenery_kits.json).
##
## Na frente de tudo (fator 1,3), duas correntes em silhueta de tinta, só nas
## bordas da tela, nunca sobre o miolo do combate: ficam numa CanvasLayer acima do
## mundo e abaixo do HUD, e só correm na vertical.

const LAYER_INDEX: int = -10
const FRONT_LAYER_INDEX: int = 6
const PENDULUM_FACTOR: float = 0.2
## O pêndulo vai e volta em PENDULUM_PERIOD segundos, até PENDULUM_SWING radianos.
const PENDULUM_PERIOD: float = 7.0
const PENDULUM_SWING: float = 0.2
const MIST_COLOR: Color = Color("3b4a7a")
const FAR_COLOR: Color = Color("121a3a")
const NEAR_COLOR: Color = Color("18214a")
const FAR_FACTOR: float = 0.1
const NEAR_FACTOR: float = 0.3
## A pintura distante entra ampliada e escurecida, para o piso se destacar.
const PAINT_SCALE: float = 1.2
const PAINT_TINT: Color = Color(0.7, 0.72, 0.86)
## Faixa horizontal das engrenagens, em px, relativa ao centro da tela.
const FIELD_X: Vector2 = Vector2(-1500.0, 1700.0)
## Faixa vertical em que as engrenagens dão a volta: começo e tamanho, em px.
const WRAP_TOP: float = -1700.0
const WRAP_SPAN: float = 4200.0
const FAR_COUNT: int = 6
const NEAR_COUNT: int = 8
const SEED: int = 4430


## Uma engrenagem: a arte do kit ou, sem ela, uma silhueta desenhada uma vez.
## Quem gira é o nó.
class Gear extends Node2D:
	var radius: float = 200.0
	var teeth: int = 14
	var color: Color = Color.WHITE
	var turn_speed: float = 0.1
	var texture: Texture2D = null
	## Posição sem a altura na torre, em px.
	var base: Vector2 = Vector2.ZERO

	func _process(delta: float) -> void:
		rotation += turn_speed * delta

	func _draw() -> void:
		if texture != null:
			draw_texture_rect(texture, Rect2(-radius, -radius, radius * 2.0, radius * 2.0),
					false, color)
			return
		var tooth: float = radius * 0.16
		draw_circle(Vector2.ZERO, radius, color)
		for i: int in teeth:
			var angle: float = TAU * float(i) / float(teeth)
			var half: float = TAU / float(teeth) * 0.22
			draw_colored_polygon(PackedVector2Array([
					Vector2.from_angle(angle - half) * (radius - 2.0),
					Vector2.from_angle(angle - half * 0.7) * (radius + tooth),
					Vector2.from_angle(angle + half * 0.7) * (radius + tooth),
					Vector2.from_angle(angle + half) * (radius - 2.0)]), color)
		draw_circle(Vector2.ZERO, radius * 0.62, Palette.NIGHT_DEEP)
		draw_circle(Vector2.ZERO, radius * 0.2, color)
		for i: int in 4:
			var spoke: Vector2 = Vector2.from_angle(TAU * float(i) / 4.0) * radius * 0.66
			draw_line(-spoke, spoke, color, radius * 0.1)


## Pêndulo gigante em silhueta, na cor da névoa: haste e peso chapados. A
## engine balança. Dá lugar à arte ("env_poco_pendulo") quando ela existir.
class Pendulum extends Node2D:
	var length: float = 1500.0
	var bob: float = 150.0
	var color: Color = Color.WHITE
	## A arte ("env_poco_pendulo", de frente, pivô no alto da haste, no meio da
	## largura), tingida com a cor da névoa. Sem ela, vale a forma chapada.
	var art: Texture2D = null

	func _draw() -> void:
		if art != null:
			draw_texture(art, Vector2(-float(art.get_width()) * 0.5, 0.0), color)
			return
		draw_line(Vector2.ZERO, Vector2(0.0, length), color, 26.0)
		draw_circle(Vector2(0.0, length), bob, color)
		draw_circle(Vector2(0.0, length), bob * 0.62, color.darkened(0.25))
		draw_circle(Vector2(0.0, length), bob * 0.2, color)


var _pendulum: Pendulum = null
var _below: FloorsBelow = null


## Os andares já subidos, lá embaixo no vão: placas isométricas chapadas, do
## tamanho da sala reduzido pela profundidade, mais azuis quanto mais fundo.
class FloorsBelow extends Node2D:
	var cfg: Dictionary = {}
	var heights: Array[float] = []
	var room_size: Vector2 = Vector2(44.0, 30.0)
	var room_center: Vector2 = Vector2.ZERO
	var center: Vector2 = Vector2.ZERO
	var tower_height: float = 0.0
	var view: Vector2 = Vector2(1920.0, 1080.0)

	func _draw() -> void:
		var count: int = mini(heights.size(), int(GameData.num(cfg, "max", 6.0)))
		var near_factor: float = GameData.num(cfg, "factor", 0.14)
		var step: float = GameData.num(cfg, "step", 0.62)
		var top: Color = Color(str(cfg.get("top", "2c3566")))
		var side: Color = Color(str(cfg.get("side", "141a3c")))
		var mist: Color = Color(str(cfg.get("mist", "3b4a7a")))
		var alpha: float = GameData.num(cfg, "alpha", 0.9)
		var thick: float = GameData.num(cfg, "thickness_u", 2.2) * Iso.UNIT_PX
		# Do mais fundo para o mais perto: o de cima cobre o de baixo.
		for depth: int in range(count, 0, -1):
			var height: float = heights[heights.size() - depth]
			var factor: float = near_factor * pow(step, float(depth - 1))
			var middle: Vector2 = view * 0.5 + (room_center - center) * factor 					+ Vector2(0.0, (tower_height - height) * factor)
			var fade: float = float(depth) / float(count + 1)
			var corners: PackedVector2Array = PackedVector2Array()
			for corner: Vector2 in [Vector2.ZERO, Vector2(room_size.x, 0.0), room_size, Vector2(0.0, room_size.y)]:
				corners.append(middle + Iso.to_screen(corner - room_size * 0.5) * factor)
			var drop: Vector2 = Vector2(0.0, thick * factor)
			var face: Color = side.lerp(mist, fade * 0.6)
			face.a = alpha * (1.0 - fade * 0.5)
			draw_colored_polygon(PackedVector2Array([corners[3], corners[2], corners[2] + drop, corners[3] + drop]),
					face.darkened(0.25))
			draw_colored_polygon(PackedVector2Array([corners[2], corners[1], corners[1] + drop, corners[2] + drop]),
					face)
			var floor_color: Color = top.lerp(mist, fade)
			floor_color.a = alpha * (1.0 - fade * 0.5)
			draw_colored_polygon(corners, floor_color)
			var rim: Color = Palette.alpha(Palette.BRASS_DARK, floor_color.a * 0.6)
			draw_polyline(PackedVector2Array([corners[0], corners[1], corners[2], corners[3], corners[0]]),
					rim, maxf(1.0, 3.0 * factor * 4.0))
var _mist: Array[Sprite2D] = []
var _clock: float = 0.0
var _paint: Node2D = null
var _paint_tile: Vector2 = Vector2.ZERO
var _far: Node2D = null
var _near: Node2D = null
var _view_size: Vector2 = Vector2(1920.0, 1080.0)
var _front_chains: Array[UvQuad] = []
var _front_layer: CanvasLayer = null
var _front_factor: float = 1.3
var _front_scale: float = 2.8
var _front_width: float = 30.0


func _init() -> void:
	layer = LAYER_INDEX
	visibility_changed.connect(_sync_front_visibility)


func _sync_front_visibility() -> void:
	if _front_layer != null:
		_front_layer.visible = visible


## Monta o fundo. view_size é o tamanho da tela base; kit é o kit do andar, de
## onde vem a corrente da frente.
func setup(view_size: Vector2, kit: String = "") -> void:
	_view_size = view_size
	var sky: ColorRect = ColorRect.new()
	sky.name = "Sky"
	sky.color = Palette.NIGHT_DEEP
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	var painting: Texture2D = RoomKit.shared("env_fundo_torre_longe")
	if painting != null:
		_build_paint(painting)
	else:
		_far = _make_depth("Far", FAR_COUNT, FAR_COLOR, Vector2(260.0, 420.0), null, random)
	_below = FloorsBelow.new()
	_below.name = "FloorsBelow"
	_below.view = view_size
	_below.cfg = GameData.shaft().get("floors_below", {})
	add_child(_below)
	_near = _make_depth("Near", NEAR_COUNT, NEAR_COLOR, Vector2(300.0, 660.0),
			RoomKit.shared("env_engrenagem_grande"), random)
	_pendulum = Pendulum.new()
	_pendulum.name = "Pendulum"
	_pendulum.art = RoomKit.shared("env_poco_pendulo")
	_pendulum.color = Color(0.17, 0.23, 0.48, 0.5) if _pendulum.art == null 			else Color(0.36, 0.44, 0.78, 0.55)
	add_child(_pendulum)
	_build_shade()
	_build_mist()
	_build_front(kit)


## Um andar ficou lá embaixo: a subida começou na altura na torre dada (px).
func add_floor_below(at_height: float) -> void:
	_below.heights.append(at_height)
	_below.queue_redraw()


## A sala do andar atual: tamanho em U e centro no mundo (px), para os andares de
## baixo ficarem embaixo dela.
func set_room(size_u: Vector2, center_px: Vector2) -> void:
	_below.room_size = size_u
	_below.room_center = center_px


## Desloca cada profundidade conforme o centro da câmera (px do mundo) e a
## altura na torre (px; cresce durante a subida).
func set_view(center: Vector2, tower_height: float) -> void:
	if _near == null:
		return
	if not _below.heights.is_empty():
		_below.center = center
		_below.tower_height = tower_height
		_below.queue_redraw()
	if _paint != null:
		var period: Vector2 = _paint_tile * 2.0
		var shift: Vector2 = Vector2(-center.x, tower_height - center.y) * FAR_FACTOR
		_paint.position = Vector2(fposmod(shift.x, period.x), fposmod(shift.y, period.y))
	if _far != null:
		_place(_far, center, tower_height, FAR_FACTOR)
	_place(_near, center, tower_height, NEAR_FACTOR)
	# O pêndulo fica entre a pintura e as engrenagens do meio (fator 0,2) e, na
	# subida, dá a volta na vertical como elas.
	_pendulum.position = Vector2(_view_size.x * 0.7 - center.x * PENDULUM_FACTOR,
			fposmod(-600.0 - center.y * PENDULUM_FACTOR + tower_height * PENDULUM_FACTOR - WRAP_TOP,
			WRAP_SPAN) + WRAP_TOP)
	# Corrente da frente: a textura corre na vertical, mais depressa que o mundo.
	var run: float = (center.y - tower_height) * _front_factor / _front_scale
	var tall: float = (_view_size.y + 200.0) / _front_scale
	for chain: UvQuad in _front_chains:
		chain.uv = PackedVector2Array([
				Vector2(0.5, run), Vector2(_front_width - 0.5, run),
				Vector2(_front_width - 0.5, run + tall), Vector2(0.5, run + tall)])


func _place(depth: Node2D, center: Vector2, tower_height: float, factor: float) -> void:
	depth.position = _view_size * 0.5 - center * factor
	for child: Node in depth.get_children():
		var gear: Gear = child
		gear.position = Vector2(gear.base.x,
				fposmod(gear.base.y + tower_height * factor - WRAP_TOP, WRAP_SPAN) + WRAP_TOP)


# A pintura distante, repetida espelhada nos dois eixos (a emenda não aparece).
# Três por eixo cobrem a tela em qualquer deslocamento.
func _build_paint(painting: Texture2D) -> void:
	_paint = Node2D.new()
	_paint.name = "Paint"
	add_child(_paint)
	_paint_tile = painting.get_size() * PAINT_SCALE
	for row: int in range(-2, 1):
		for column: int in range(-2, 1):
			var tile: Sprite2D = Sprite2D.new()
			tile.texture = painting
			tile.centered = false
			tile.scale = Vector2(PAINT_SCALE, PAINT_SCALE)
			tile.position = Vector2(float(column) * _paint_tile.x, float(row) * _paint_tile.y)
			tile.flip_h = column % 2 != 0
			tile.flip_v = row % 2 != 0
			tile.modulate = PAINT_TINT
			_paint.add_child(tile)


# A metade de cima escurece até a tinta: o vão some no escuro lá em cima.
func _build_shade() -> void:
	var shade: Polygon2D = Polygon2D.new()
	shade.name = "Shade"
	shade.polygon = PackedVector2Array([
			Vector2(-200.0, -200.0), Vector2(_view_size.x + 200.0, -200.0),
			Vector2(_view_size.x + 200.0, _view_size.y * 0.6), Vector2(-200.0, _view_size.y * 0.6)])
	var dark: Color = Palette.alpha(Palette.INK, 0.8)
	var none: Color = Palette.alpha(Palette.INK, 0.0)
	shade.vertex_colors = PackedColorArray([dark, dark, none, none])
	add_child(shade)


# Engrenagens de uma profundidade. Com textura: opacidade de 20 a 35% e uma
# volta a cada 40 a 90 s; vizinhas giram ao contrário.
func _make_depth(depth_name: String, count: int, color: Color, radius_range: Vector2,
		texture: Texture2D, random: RandomNumberGenerator) -> Node2D:
	var depth: Node2D = Node2D.new()
	depth.name = depth_name
	add_child(depth)
	for i: int in count:
		var gear: Gear = Gear.new()
		gear.radius = random.randf_range(radius_range.x, radius_range.y)
		gear.teeth = int(gear.radius / 16.0)
		gear.texture = texture
		gear.color = Color(0.62, 0.68, 0.95, random.randf_range(0.2, 0.35)) if texture != null else color
		gear.turn_speed = TAU / random.randf_range(40.0, 90.0) * (1.0 if i % 2 == 0 else -1.0)
		gear.rotation = random.randf_range(0.0, TAU)
		gear.base = Vector2(
				random.randf_range(FIELD_X.x, FIELD_X.y),
				WRAP_TOP + WRAP_SPAN * (float(i) + random.randf_range(0.1, 0.9)) / float(count))
		gear.position = gear.base
		depth.add_child(gear)
	return depth


# Duas correntes em silhueta nas bordas da tela, na frente do mundo.
func _build_front(kit: String) -> void:
	var cfg: Dictionary = GameData.scenery_kit(kit).get("front_chain", {})
	var art: Texture2D = RoomKit.texture(kit, str(cfg.get("piece", ""))) if not kit.is_empty() else null
	if art == null:
		return
	_front_factor = GameData.num(cfg, "factor", 1.3)
	_front_scale = GameData.num(cfg, "scale", 2.8)
	_front_width = float(art.get_width())
	var edge: float = GameData.num(cfg, "edge_px", 52.0)
	var half: float = _front_width * _front_scale * 0.5
	var front: CanvasLayer = CanvasLayer.new()
	front.name = "Front"
	front.layer = FRONT_LAYER_INDEX
	front.visible = visible
	add_child(front)
	_front_layer = front
	for x: float in [edge, _view_size.x - edge]:
		var chain: UvQuad = UvQuad.new()
		chain.polygon = PackedVector2Array([
				Vector2(x - half, -100.0), Vector2(x + half, -100.0),
				Vector2(x + half, _view_size.y + 100.0), Vector2(x - half, _view_size.y + 100.0)])
		chain.texture = art
		chain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		chain.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var ink: Color = Palette.INK
		chain.color = Color(ink.r * 1.6, ink.g * 1.6, ink.b * 2.2, GameData.num(cfg, "opacity", 0.85))
		front.add_child(chain)
		_front_chains.append(chain)


func _process(delta: float) -> void:
	_clock += delta
	if _pendulum != null:
		_pendulum.rotation = PENDULUM_SWING * sin(_clock * TAU / PENDULUM_PERIOD)
	# Névoa: manchas largas que andam devagar para o lado e dão a volta.
	for i: int in _mist.size():
		var blob: Sprite2D = _mist[i]
		blob.position.x = fposmod(blob.position.x + delta * (9.0 + 5.0 * float(i)) + 700.0,
				_view_size.x + 1400.0) - 700.0
	# As correntes da frente balançam de leve, cada uma no seu tempo.
	for i: int in _front_chains.size():
		_front_chains[i].rotation = 0.012 * sin(_clock * 0.7 + float(i) * 2.1)


# Névoa clara no fundo do vão: um degradê embaixo e manchas suaves à deriva.
func _build_mist() -> void:
	var haze: Polygon2D = Polygon2D.new()
	haze.name = "Haze"
	haze.polygon = PackedVector2Array([
			Vector2(-200.0, _view_size.y * 0.5), Vector2(_view_size.x + 200.0, _view_size.y * 0.5),
			Vector2(_view_size.x + 200.0, _view_size.y + 200.0), Vector2(-200.0, _view_size.y + 200.0)])
	var none: Color = Palette.alpha(MIST_COLOR, 0.0)
	var full: Color = Palette.alpha(MIST_COLOR, 0.34)
	haze.vertex_colors = PackedColorArray([none, none, full, full])
	add_child(haze)
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var soft: GradientTexture2D = GradientTexture2D.new()
	soft.gradient = gradient
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 128
	soft.height = 128
	for i: int in 4:
		var blob: Sprite2D = Sprite2D.new()
		blob.texture = soft
		blob.position = Vector2(_view_size.x * (0.1 + 0.3 * float(i)), _view_size.y * (0.72 + 0.07 * float(i % 3)))
		blob.scale = Vector2(11.0 + 2.0 * float(i), 3.2)
		blob.modulate = Palette.alpha(MIST_COLOR, 0.13)
		add_child(blob)
		_mist.append(blob)
