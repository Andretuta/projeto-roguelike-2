class_name VfxTris
extends RefCounted
## Monta formas simples (disco, anel, traço) como triângulos soltos, para
## desenhar muitas de uma vez com uma só chamada de desenho
## (RenderingServer.canvas_item_add_triangle_array). Usado pela Marca e pelo
## Estalo da Hora Parada ([2] Artista Técnico, 01/12/2026): com draw_circle,
## draw_arc e draw_line cada forma era uma chamada (12 Marcas = 92 chamadas).

var points: PackedVector2Array = PackedVector2Array()
var colors: PackedColorArray = PackedColorArray()


func clear() -> void:
	points.clear()
	colors.clear()


func is_empty() -> bool:
	return points.is_empty()


## Desenha tudo no item com uma chamada (chame dentro do _draw do item).
func commit(item: CanvasItem) -> void:
	if points.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), PackedInt32Array(), points, colors)


func tri(a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	points.append_array([a, b, c])
	colors.append_array([color, color, color])


## Triângulo com uma cor por canto (degradê; alfa 0 na beira = borda macia).
func tri3(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color) -> void:
	points.append_array([a, b, c])
	colors.append_array([ca, cb, cc])


## Quadrilátero a-b-c-d (em ordem) com uma cor por canto.
func quad4(a: Vector2, b: Vector2, c: Vector2, d: Vector2,
		ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	tri3(a, b, c, ca, cb, cc)
	tri3(a, c, d, ca, cc, cd)


## Disco macio: miolo na cor dada, beira com alfa 0.
func soft_disc(center: Vector2, radius: float, color: Color, segments: int = 16, squash: float = 1.0) -> void:
	var edge: Color = Color(color, 0.0)
	var prev: Vector2 = center + Vector2(radius, 0.0)
	for i: int in range(1, segments + 1):
		var a: float = float(i) * TAU / float(segments)
		var next: Vector2 = center + Vector2(cos(a) * radius, sin(a) * radius * squash)
		tri3(center, prev, next, color, edge, edge)
		prev = next


func disc(center: Vector2, radius: float, color: Color, segments: int = 16, squash: float = 1.0) -> void:
	var prev: Vector2 = center + Vector2(radius, 0.0)
	for i: int in range(1, segments + 1):
		var a: float = float(i) * TAU / float(segments)
		var next: Vector2 = center + Vector2(cos(a) * radius, sin(a) * radius * squash)
		tri(center, prev, next, color)
		prev = next


func ring(center: Vector2, radius: float, width: float, color: Color, segments: int = 24, squash: float = 1.0) -> void:
	var inner: float = maxf(radius - width * 0.5, 0.0)
	var outer: float = radius + width * 0.5
	for i: int in segments:
		var a0: float = float(i) * TAU / float(segments)
		var a1: float = float(i + 1) * TAU / float(segments)
		var d0: Vector2 = Vector2(cos(a0), sin(a0) * squash)
		var d1: Vector2 = Vector2(cos(a1), sin(a1) * squash)
		var p0: Vector2 = center + d0 * inner
		var p1: Vector2 = center + d0 * outer
		var p2: Vector2 = center + d1 * outer
		var p3: Vector2 = center + d1 * inner
		tri(p0, p1, p2, color)
		tri(p0, p2, p3, color)


func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var dir: Vector2 = b - a
	if dir.length_squared() < 0.0001:
		return
	var side: Vector2 = dir.normalized().orthogonal() * width * 0.5
	tri(a - side, a + side, b + side, color)
	tri(a - side, b + side, b - side, color)


## Faixa contínua de largura fixa: 2 triângulos por trecho, juntas em esquadria pela normal média
## (limitada a 2x a meia largura nas curvas fechadas, para não virar espinho). Bem mais barata que
## polyline (que põe um disco de 8 triângulos em cada ponto): use esta nos arcos e rastros.
func strip(path: PackedVector2Array, width: float, color: Color) -> void:
	var count: int = path.size()
	if count < 2:
		return
	var half: float = width * 0.5
	var sides: PackedVector2Array = PackedVector2Array()
	sides.resize(count)
	for i: int in count:
		var normal_in: Vector2 = Vector2.ZERO
		var normal_out: Vector2 = Vector2.ZERO
		if i > 0 and path[i].distance_squared_to(path[i - 1]) > 0.000001:
			normal_in = (path[i] - path[i - 1]).normalized().orthogonal()
		if i < count - 1 and path[i + 1].distance_squared_to(path[i]) > 0.000001:
			normal_out = (path[i + 1] - path[i]).normalized().orthogonal()
		var normal: Vector2 = normal_in + normal_out
		if normal.length_squared() < 0.000001:
			sides[i] = (normal_in if normal_in != Vector2.ZERO else normal_out) * half
			continue
		normal = normal.normalized()
		var reference: Vector2 = normal_out if normal_out != Vector2.ZERO else normal_in
		var cos_half: float = maxf(normal.dot(reference), 0.5)
		sides[i] = normal * (half / cos_half)
	var start: int = points.size()
	points.resize(start + (count - 1) * 6)
	var k: int = start
	for i: int in count - 1:
		var a0: Vector2 = path[i] - sides[i]
		var a1: Vector2 = path[i] + sides[i]
		var b0: Vector2 = path[i + 1] - sides[i + 1]
		var b1: Vector2 = path[i + 1] + sides[i + 1]
		points[k] = a0
		points[k + 1] = a1
		points[k + 2] = b1
		points[k + 3] = a0
		points[k + 4] = b1
		points[k + 5] = b0
		k += 6
	var color_start: int = colors.size()
	colors.resize(points.size())
	for j: int in range(color_start, colors.size()):
		colors[j] = color


## Traço com junta redonda (um disco de 8 triângulos por ponto). Caro: prefira strip.
func polyline(path: PackedVector2Array, width: float, color: Color) -> void:
	for i: int in range(1, path.size()):
		line(path[i - 1], path[i], width, color)
		disc(path[i], width * 0.5, color, 8)
