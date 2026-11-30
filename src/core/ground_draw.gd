class_name GroundDraw
extends RefCounted
## Formas do chão desenhadas já projetadas na tela (avisos, sombras, efeitos).
## Recebe medidas em U e desenha no CanvasItem dado, que fica na origem da sala.

const _MIN_SIZE: float = 0.02


## Círculo cheio no chão.
static func fill_circle(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius < _MIN_SIZE:
		return
	canvas.draw_colored_polygon(Iso.circle_points(center, radius), color)


## Contorno de círculo no chão.
static func outline_circle(canvas: CanvasItem, center: Vector2, radius: float,
		color: Color, width: float = 3.0) -> void:
	if radius < _MIN_SIZE:
		return
	var points: PackedVector2Array = Iso.circle_points(center, radius)
	points.append(points[0])
	canvas.draw_polyline(points, color, width)


## Setor (fatia) cheio no chão.
static func fill_sector(canvas: CanvasItem, center: Vector2, direction: Vector2,
		reach: float, arc_degrees: float, color: Color, inner: float = 0.0) -> void:
	if reach < _MIN_SIZE or reach - inner < _MIN_SIZE:
		return
	canvas.draw_colored_polygon(Iso.sector_points(center, direction, reach, arc_degrees, inner), color)


## Contorno de setor no chão.
static func outline_sector(canvas: CanvasItem, center: Vector2, direction: Vector2,
		reach: float, arc_degrees: float, color: Color, width: float = 3.0) -> void:
	if reach < _MIN_SIZE:
		return
	var points: PackedVector2Array = Iso.sector_points(center, direction, reach, arc_degrees)
	points.append(points[0])
	canvas.draw_polyline(points, color, width)


## Faixa reta cheia no chão.
static func fill_strip(canvas: CanvasItem, origin: Vector2, direction: Vector2,
		length: float, half_width: float, color: Color) -> void:
	if length < _MIN_SIZE or half_width < _MIN_SIZE:
		return
	canvas.draw_colored_polygon(Iso.strip_points(origin, direction, length, half_width), color)


## Contorno de faixa reta no chão.
static func outline_strip(canvas: CanvasItem, origin: Vector2, direction: Vector2,
		length: float, half_width: float, color: Color, width: float = 3.0) -> void:
	if length < _MIN_SIZE or half_width < _MIN_SIZE:
		return
	var points: PackedVector2Array = Iso.strip_points(origin, direction, length, half_width)
	points.append(points[0])
	canvas.draw_polyline(points, color, width)


## Sombra de contato: elipse 2:1 de tinta a 50% (direção de arte, seção 1).
static func contact_shadow(canvas: CanvasItem, center: Vector2, radius: float,
		opacity: float = 0.5) -> void:
	fill_circle(canvas, center, radius, Palette.alpha(Palette.INK, opacity))


## Sombra projetada curta, para o lado oposto ao da luz: cast é o deslocamento
## no chão, em U. Duas manchas que somem com a distância.
static func cast_shadow(canvas: CanvasItem, center: Vector2, radius: float, cast: Vector2,
		opacity: float = 0.3) -> void:
	if cast.length_squared() < 0.0004:
		return
	fill_circle(canvas, center + cast * 0.5, radius * 0.95, Palette.alpha(Palette.INK, opacity))
	fill_circle(canvas, center + cast, radius * 0.75, Palette.alpha(Palette.INK, opacity * 0.6))
