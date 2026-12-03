class_name ElevatorPad
extends Node2D
## Piso do elevador: plataforma de 8 x 8 U no chão da sala (design/combate-e-cartas.md,
## seção 6.4). Cada sala tem duas: a de chegada, na entrada, e a de saída, encostada
## na parede do fundo. A de saída acende quando a sala é limpa; o herói sobe nela
## e aperta a ação interact.
##
## Na cena de subida este piso fica parado no mundo enquanto o cenário da sala
## desce (production/TIME.md, item "Cena de subida"). Com o kit, o piso é a placa
## vista de cima ("decal_elevador"), deitada pela engine; sem ela, o placeholder
## desenhado pelo código.
##
## Grade do elevador (direção de arte, seção 7): painéis de frente que a engine
## projeta como parede baixa nos quatro lados da placa, com postes nos cantos.
## Ela sobe do chão no engate (o portão fecha) e desce na chegada (o portão
## abre). Os lados do fundo ficam atrás do herói e os da frente na frente dele.

## O elevador acendeu (sala limpa): o portão abriu. Quem escuta: o áudio.
signal gate_opened
## O elevador apagou (o herói engatou ou a sala recomeçou): o portão fechou.
signal gate_closed

const SKIRT_PX: float = 28.0
const PLATE_COLOR: Color = Color("2c3566")
const PLATE_INNER: Color = Color("222a55")

## Área do piso no chão, em U.
var rect: Rect2 = Rect2(0.0, 0.0, 8.0, 8.0)
## Aceso: pronto para o herói subir.
var active: bool = false:
	set(value):
		var changed: bool = value != active
		active = value
		queue_redraw()
		if changed:
			if value:
				gate_opened.emit()
			else:
				gate_closed.emit()

var _clock: float = 0.0
var _plate: Texture2D = null
var _plate_turn: float = 0.0
var _grate_back: Grate = null
var _grate_front: Grate = null
var _grate: float = 0.0
var _grate_target: float = 0.0
var _grate_speed: float = 1.0


## Um conjunto de lados da grade e de postes, desenhado de uma vez. amount (0 a 1)
## é quanto da grade já saiu do chão: aparece primeiro o alto dela.
class Grate extends Node2D:
	var tile: Texture2D = null
	var post: Texture2D = null
	var sides: Array[Transform2D] = []
	var lengths: Array[float] = []
	var shades: Array[float] = []
	var posts: Array[Vector2] = []
	var amount: float = 0.0

	func _draw() -> void:
		var tall: float = float(tile.get_height()) * amount
		if tall < 0.5:
			return
		var width: float = float(tile.get_width())
		var v: float = tall / float(tile.get_height())
		for i: int in sides.size():
			var length: float = lengths[i]
			var shade: float = shades[i]
			draw_set_transform_matrix(sides[i])
			draw_polygon(PackedVector2Array([
					Vector2(0.0, -tall), Vector2(length, -tall), Vector2(length, 0.0), Vector2(0.0, 0.0)]),
					PackedColorArray([Color(shade, shade, shade)]),
					PackedVector2Array([Vector2(0.0, 0.0), Vector2(length / width, 0.0),
							Vector2(length / width, v), Vector2(0.0, v)]), tile)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if post == null:
			return
		var post_tall: float = float(post.get_height()) * amount
		var post_width: float = float(post.get_width())
		for at: Vector2 in posts:
			draw_texture_rect_region(post, Rect2(at - Vector2(post_width * 0.5, post_tall),
					Vector2(post_width, post_tall)), Rect2(0.0, 0.0, post_width, post_tall))


## area é o retângulo do piso no chão, em U.
func setup(area: Rect2) -> void:
	rect = area
	queue_redraw()


## Usa a placa do kit, vista de cima. A seta da arte aponta para -gy (a parede que
## desce para a direita); turn gira a placa, em radianos.
func set_plate(plate: Texture2D, turn: float) -> void:
	_plate = plate
	_plate_turn = turn
	queue_redraw()


## Arma a grade com a arte dada (painel que emenda nos lados e poste de canto),
## recuada inset_u da borda da placa. Começa abaixada.
func set_grate_art(tile: Texture2D, post: Texture2D, inset_u: float) -> void:
	if tile == null:
		return
	var area: Rect2 = rect.grow(-inset_u)
	var a: Vector2 = area.position
	var b: Vector2 = Vector2(area.end.x, area.position.y)
	var c: Vector2 = area.end
	var d: Vector2 = Vector2(area.position.x, area.end.y)
	var along_x: float = area.size.x * Iso.UNIT_PX
	var along_y: float = area.size.y * Iso.UNIT_PX
	_grate_back = _make_grate("GrateBack", tile, post, 0)
	_grate_back.sides = [Iso.wall_transform(a, true), Iso.wall_transform(a, false)]
	_grate_back.lengths = [along_x, along_y]
	_grate_back.shades = [1.0, 0.78]
	_grate_back.posts = [Iso.to_screen(a), Iso.to_screen(b), Iso.to_screen(d)]
	# Os lados da frente desenham por cima dos personagens (z 1): a grade só fica
	# de pé na subida, quando não há inimigo perto do elevador.
	_grate_front = _make_grate("GrateFront", tile, post, 1)
	_grate_front.sides = [Iso.wall_transform(d, true), Iso.wall_transform(b, false)]
	_grate_front.lengths = [along_x, along_y]
	_grate_front.shades = [0.92, 0.72]
	_grate_front.posts = [Iso.to_screen(c)]
	_apply_grate()


## Sobe (up verdadeiro) ou desce a grade em seconds segundos; 0 = na hora.
func move_grate(up: bool, seconds: float) -> void:
	_grate_target = 1.0 if up else 0.0
	if seconds <= 0.0:
		_grate = _grate_target
		_apply_grate()
		return
	_grate_speed = 1.0 / seconds


## Quanto da grade está de pé, de 0 a 1.
func grate_amount() -> float:
	return _grate


## Avança o brilho do piso aceso e a grade.
func tick(delta: float) -> void:
	if active:
		_clock += delta
		queue_redraw()
	if not is_equal_approx(_grate, _grate_target):
		_grate = move_toward(_grate, _grate_target, _grate_speed * delta)
		_apply_grate()


func _make_grate(node_name: String, tile: Texture2D, post: Texture2D, z: int) -> Grate:
	var grate: Grate = Grate.new()
	grate.name = node_name
	grate.tile = tile
	grate.post = post
	grate.z_index = z
	grate.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	grate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(grate)
	return grate


func _apply_grate() -> void:
	if _grate_back == null:
		return
	# Sobe rápido e assenta devagar.
	var shown: float = 1.0 - pow(1.0 - _grate, 2.0)
	for grate: Grate in [_grate_back, _grate_front]:
		grate.amount = shown
		grate.visible = shown > 0.001
		grate.queue_redraw()


## Verdadeiro se o ponto do chão (U) está em cima do piso.
func contains(ground: Vector2) -> bool:
	return rect.has_point(ground)


## Centro do piso no chão, em U.
func center() -> Vector2:
	return rect.get_center()


func _draw() -> void:
	if _plate != null:
		_draw_plate()
		return
	var top: Vector2 = Iso.to_screen(rect.position)
	var right: Vector2 = Iso.to_screen(Vector2(rect.end.x, rect.position.y))
	var bottom: Vector2 = Iso.to_screen(rect.end)
	var left: Vector2 = Iso.to_screen(Vector2(rect.position.x, rect.end.y))
	var down: Vector2 = Vector2(0.0, SKIRT_PX)
	# Borda da frente: dá espessura ao piso.
	draw_colored_polygon(PackedVector2Array([left, bottom, bottom + down, left + down]), Palette.INK)
	draw_colored_polygon(PackedVector2Array([bottom, right, right + down, bottom + down]),
			Palette.BRASS_DARK.darkened(0.45))
	draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), PLATE_COLOR)
	var inset: Rect2 = rect.grow(-0.7)
	draw_colored_polygon(PackedVector2Array([
			Iso.to_screen(inset.position), Iso.to_screen(Vector2(inset.end.x, inset.position.y)),
			Iso.to_screen(inset.end), Iso.to_screen(Vector2(inset.position.x, inset.end.y))]),
			PLATE_INNER)
	# Engrenagem embutida no meio e os quatro trilhos.
	var middle: Vector2 = rect.get_center()
	var radius: float = minf(rect.size.x, rect.size.y) * 0.3
	GroundDraw.outline_circle(self, middle, radius, Palette.BRASS_DARK, 6.0)
	GroundDraw.outline_circle(self, middle, radius * 0.45, Palette.BRASS_DARK, 4.0)
	for i: int in 8:
		var spoke: Vector2 = Vector2.from_angle(TAU * float(i) / 8.0)
		draw_line(Iso.to_screen(middle + spoke * radius * 0.45),
				Iso.to_screen(middle + spoke * radius), Palette.BRASS_DARK, 4.0)
	var rim: Color = Palette.BRASS_DARK
	var width: float = 5.0
	if active:
		var pulse: float = 0.5 + 0.5 * sin(_clock * 5.0)
		rim = Palette.BRASS.lerp(Palette.GOLD, pulse)
		width = 7.0
		GroundDraw.fill_circle(self, middle, radius * 0.45, Palette.alpha(Palette.GOLD, 0.25 + 0.3 * pulse))
	draw_polyline(PackedVector2Array([top, right, bottom, left, top]), rim, width)


# A placa do kit deitada no chão; acesa, o aro do meio e a moldura pulsam em ouro
# (ouro, não ciano: ciano é poder de tempo).
func _draw_plate() -> void:
	var half: Vector2 = rect.size * Iso.UNIT_PX * 0.5
	draw_set_transform_matrix(Iso.floor_transform(rect.get_center())
			* Transform2D(_plate_turn, Vector2.ZERO))
	draw_texture_rect(_plate, Rect2(-half, half * 2.0), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if not active:
		return
	var pulse: float = 0.5 + 0.5 * sin(_clock * 5.0)
	var middle: Vector2 = rect.get_center()
	var ring: float = minf(rect.size.x, rect.size.y) * 0.19
	GroundDraw.fill_circle(self, middle, ring, Palette.alpha(Palette.GOLD, 0.12 + 0.2 * pulse))
	GroundDraw.outline_circle(self, middle, ring, Palette.BRASS.lerp(Palette.GOLD, pulse), 6.0)
	var inset: Rect2 = rect.grow(-0.2)
	draw_polyline(PackedVector2Array([
			Iso.to_screen(inset.position), Iso.to_screen(Vector2(inset.end.x, inset.position.y)),
			Iso.to_screen(inset.end), Iso.to_screen(Vector2(inset.position.x, inset.end.y)),
			Iso.to_screen(inset.position)]), Palette.alpha(Palette.GOLD, 0.35 + 0.45 * pulse), 5.0)
