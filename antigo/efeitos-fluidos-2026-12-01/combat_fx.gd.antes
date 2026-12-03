class_name CombatFx
extends Node2D
## Efeitos placeholder do combate, desenhados acima dos personagens: corte do
## herói, anel da Badalada, faísca do acerto e estouro (morte, projétil).
## Formas em marfim com borda ciano (direção de arte, seção 5). Quando a arte
## existir, cada efeito vira uma tira animada no mesmo lugar e tamanho.

enum Kind { SLASH, RING, SPARK, BURST }

const SLASH_TIME: float = 0.16
const RING_TIME: float = 0.28
const SPARK_TIME: float = 0.14
const BURST_TIME: float = 0.3
const SLASH_INNER_RATIO: float = 0.55

var _items: Array[Dictionary] = []


## Corte em arco no chão.
func slash(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float,
		heavy: bool) -> void:
	_items.append({"kind": Kind.SLASH, "age": 0.0, "time": SLASH_TIME, "origin": origin,
			"direction": direction, "reach": reach, "arc": arc_degrees, "heavy": heavy})


## Anel que cresce até o raio dado.
func ring(origin: Vector2, radius: float) -> void:
	_items.append({"kind": Kind.RING, "age": 0.0, "time": RING_TIME, "origin": origin,
			"radius": radius})


## Faísca do acerto, a height_px acima do ponto do chão.
func spark(ground: Vector2, height_px: float, heavy: bool) -> void:
	_items.append({"kind": Kind.SPARK, "age": 0.0, "time": SPARK_TIME, "origin": ground,
			"height": height_px, "heavy": heavy, "angle": randf() * TAU})


## Estouro simples na cor dada (morte de inimigo, projétil que some).
func burst(ground: Vector2, height_px: float, color: Color, size_px: float) -> void:
	_items.append({"kind": Kind.BURST, "age": 0.0, "time": BURST_TIME, "origin": ground,
			"height": height_px, "color": color, "size": size_px})


## Desenha a forma de um golpe (usado nos golpes repetidos pelas cartas de Eco).
func strike_shape(strike: Strike) -> void:
	if strike.shape == Strike.Shape.CIRCLE:
		ring(strike.origin, strike.reach)
	else:
		slash(strike.origin, strike.direction, strike.reach, strike.arc_degrees, strike.heavy)


## Envelhece os efeitos. Usa o tempo real: a pausa no acerto não congela efeitos.
func tick(delta: float) -> void:
	if _items.is_empty():
		return
	for item: Dictionary in _items:
		item["age"] = float(item["age"]) + delta
	_items = _items.filter(func(item: Dictionary) -> bool:
		return float(item["age"]) < float(item["time"]))
	queue_redraw()


func _draw() -> void:
	for item: Dictionary in _items:
		var progress: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
		match int(item["kind"]):
			Kind.SLASH:
				_draw_slash(item, progress)
			Kind.RING:
				_draw_ring(item, progress)
			Kind.SPARK:
				_draw_spark(item, progress)
			Kind.BURST:
				_draw_burst(item, progress)


func _draw_slash(item: Dictionary, progress: float) -> void:
	var origin: Vector2 = item["origin"]
	var direction: Vector2 = item["direction"]
	var reach: float = item["reach"]
	var arc: float = item["arc"]
	var fade: float = 1.0 - progress
	var inner: float = reach * lerpf(SLASH_INNER_RATIO, 0.9, progress)
	var points: PackedVector2Array = Iso.sector_points(origin, direction, reach, arc, inner)
	draw_colored_polygon(points, Palette.alpha(Palette.IVORY, 0.85 * fade))
	points.append(points[0])
	draw_polyline(points, Palette.alpha(Palette.TIME_CYAN, fade), 5.0 if bool(item["heavy"]) else 3.0)


func _draw_ring(item: Dictionary, progress: float) -> void:
	var origin: Vector2 = item["origin"]
	var radius: float = float(item["radius"])
	var fade: float = 1.0 - progress
	var eased: float = 1.0 - pow(1.0 - progress, 3.0)
	var outer: float = radius * lerpf(0.35, 1.0, eased)
	var inner: float = outer * lerpf(0.5, 0.92, progress)
	var outer_points: PackedVector2Array = Iso.circle_points(origin, outer, 48)
	var inner_points: PackedVector2Array = Iso.circle_points(origin, inner, 48)
	var fill: Color = Palette.alpha(Palette.IVORY, 0.8 * fade)
	for i: int in 48:
		var next: int = (i + 1) % 48
		draw_colored_polygon(PackedVector2Array([
				outer_points[i], outer_points[next], inner_points[next], inner_points[i]]), fill)
	GroundDraw.outline_circle(self, origin, outer, Palette.alpha(Palette.TIME_CYAN, fade), 5.0)


func _draw_spark(item: Dictionary, progress: float) -> void:
	var ground: Vector2 = item["origin"]
	var center: Vector2 = Iso.to_screen(ground) - Vector2(0.0, float(item["height"]))
	var heavy: bool = item["heavy"]
	var length: float = (46.0 if heavy else 30.0) * lerpf(0.5, 1.0, progress)
	var color: Color = Palette.alpha(Palette.WHITE, 1.0 - progress)
	var base: float = float(item["angle"])
	for i: int in 4:
		var ray: Vector2 = Vector2.from_angle(base + float(i) * TAU / 8.0) * length
		draw_line(center - ray, center + ray, color, 6.0 if heavy else 4.0)


func _draw_burst(item: Dictionary, progress: float) -> void:
	var ground: Vector2 = item["origin"]
	var center: Vector2 = Iso.to_screen(ground) - Vector2(0.0, float(item["height"]))
	var color: Color = item["color"]
	var radius: float = float(item["size"]) * lerpf(0.4, 1.0, progress)
	draw_circle(center, radius, Palette.alpha(color, 0.7 * (1.0 - progress)))
	draw_arc(center, radius, 0.0, TAU, 24, Palette.alpha(Palette.INK, 1.0 - progress), 3.0)
