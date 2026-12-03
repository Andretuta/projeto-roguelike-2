class_name UvQuad
extends Node2D
## Polígono com textura cujas uv (ou pontos) mudam a cada quadro: vista da janela,
## correntes da frente, faixas das máquinas de parede. Troca o Polygon2D nesses
## casos. Na Web (Godot 4.7, Compatibility), o Polygon2D redesenhado com o mesmo
## número de pontos atualiza o buffer de índices no alvo errado e enche o console
## de avisos de WebGL (godotengine/godot#124726, corrigido só na 4.8). Aqui o
## desenho é montado do zero com draw_polygon, que usa o alvo certo.
## Mesmos nomes do Polygon2D: polygon, uv (em px da textura), texture, color.

var polygon: PackedVector2Array = PackedVector2Array():
	set(value):
		polygon = value
		queue_redraw()
var uv: PackedVector2Array = PackedVector2Array():
	set(value):
		uv = value
		queue_redraw()
var texture: Texture2D = null:
	set(value):
		texture = value
		queue_redraw()
var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	if polygon.size() < 3:
		return
	var colors: PackedColorArray = PackedColorArray([color])
	if texture == null or uv.size() != polygon.size():
		draw_polygon(polygon, colors)
		return
	# O Polygon2D recebe uv em px da textura; draw_polygon, de 0 a 1.
	var size: Vector2 = texture.get_size()
	var unit: PackedVector2Array = PackedVector2Array()
	unit.resize(uv.size())
	for i: int in uv.size():
		unit[i] = uv[i] / size
	draw_polygon(polygon, colors, unit, texture)
