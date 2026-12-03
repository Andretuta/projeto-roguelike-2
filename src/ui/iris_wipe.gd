class_name IrisWipe
extends Control
## A íris em forma de mostrador: um furo redondo que fecha (ou abre) em volta de um ponto da tela; a borda do furo é um
## aro de latão com as 12 marcas das horas. [2] Programador Líder, 02/12/2026 (direção de arte: "o mostrador fecha
## como íris"). Sem shader: o "fora do furo" é uma malha em anel (o raio de dentro é 1, o de fora 100) que só muda de
## ESCALA, então custa 1 chamada de desenho; o aro é um arco e 12 riscos que se redesenham só enquanto o furo anda.
##
## radius = o raio do furo em pixels. De OPEN_RADIUS para cima a íris não aparece; de MIN_RADIUS para baixo a tela
## está toda coberta (um retângulo cheio entra no lugar do furo que sobrou).

const OPEN_RADIUS: float = 1500.0
const MIN_RADIUS: float = 24.0
const RING_RATIO: float = 100.0
const SEGMENTS: int = 96

var center: Vector2 = Vector2(960.0, 540.0)
var cover_color: Color = Palette.INK

var _radius: float = OPEN_RADIUS
var _ring: MeshInstance2D = null
var _cover: ColorRect = null
var _edge: EdgeDraw = null
var _tween: Tween = null


func _init() -> void:
	name = "Iris"
	size = UiMenuData.VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	set_radius(OPEN_RADIUS)


## O furo no raio dado (pixels).
func set_radius(value: float) -> void:
	_radius = maxf(0.0, value)
	var open: bool = _radius >= OPEN_RADIUS
	var closed: bool = _radius <= MIN_RADIUS
	_ring.visible = not open and not closed
	_edge.visible = not open and not closed
	_cover.visible = closed
	if not open and not closed:
		_ring.position = center
		_ring.scale = Vector2.ONE * _radius
		_edge.position = center
		_edge.radius = _radius
		_edge.queue_redraw()


func radius() -> float:
	return _radius


func is_open() -> bool:
	return _radius >= OPEN_RADIUS


func is_closed() -> bool:
	return _radius <= MIN_RADIUS


## Fecha o furo até cobrir a tela, em seconds. A tela fica coberta no fim.
func close(seconds: float) -> Tween:
	return _animate(OPEN_RADIUS * 0.8, 0.0, seconds, Tween.EASE_IN_OUT)


## Abre o furo até sumir, em seconds.
func open(seconds: float) -> Tween:
	return _animate(0.0, OPEN_RADIUS, seconds, Tween.EASE_OUT)


func _animate(from: float, to: float, seconds: float, easing: Tween.EaseType) -> Tween:
	if _tween != null:
		_tween.kill()
	set_radius(from)
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(set_radius, from, to, maxf(0.01, seconds)).set_trans(Tween.TRANS_CUBIC).set_ease(easing)
	return _tween


func _build() -> void:
	_cover = ColorRect.new()
	_cover.name = "Cobre"
	_cover.size = size
	_cover.color = cover_color
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)
	_ring = MeshInstance2D.new()
	_ring.name = "Anel"
	_ring.mesh = _ring_mesh()
	_ring.modulate = cover_color
	add_child(_ring)
	_edge = EdgeDraw.new()
	_edge.name = "Aro"
	add_child(_edge)


# O anel: raio 1 por dentro, RING_RATIO por fora. Escalar o nó muda o raio do furo; por fora ele passa da tela.
func _ring_mesh() -> ArrayMesh:
	var vertices: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = PackedInt32Array()
	for i: int in SEGMENTS:
		var angle: float = TAU * float(i) / float(SEGMENTS)
		var direction: Vector2 = Vector2(cos(angle), sin(angle))
		vertices.append(direction)
		vertices.append(direction * RING_RATIO)
	for i: int in SEGMENTS:
		var next: int = (i + 1) % SEGMENTS
		var inner_a: int = i * 2
		var outer_a: int = i * 2 + 1
		var inner_b: int = next * 2
		var outer_b: int = next * 2 + 1
		indices.append_array([inner_a, outer_a, outer_b, inner_a, outer_b, inner_b])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## O aro de latão na borda do furo: um arco e as 12 marcas das horas.
class EdgeDraw extends Node2D:
	var radius: float = 800.0

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Palette.BRASS, 8.0, true)
		draw_arc(Vector2.ZERO, radius + 7.0, 0.0, TAU, 96, Color(Palette.GOLD, 0.7), 2.0, true)
		if radius < 120.0:
			return
		for i: int in 12:
			var angle: float = TAU * float(i) / 12.0
			var direction: Vector2 = Vector2(sin(angle), -cos(angle))
			var major: bool = i % 3 == 0
			var length: float = 34.0 if major else 20.0
			draw_line(direction * (radius - 6.0 - length), direction * (radius - 6.0), Palette.GOLD, 6.0 if major else 4.0, true)
