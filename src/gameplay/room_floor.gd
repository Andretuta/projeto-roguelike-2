class_name RoomFloor
extends Node2D
## Placeholder do cenário da sala: piso retangular em projeção 2:1, grade, borda de
## latão, as duas paredes do fundo (a fileira da base e a parede que sobe e
## escurece) e a borda da plataforma nas duas frentes abertas
## (design/direcao-de-arte.md, seções 3 e 5; production/TIME.md, "Cenário modular").
## O tamanho vem dos dados e pode ser maior que a tela; o fundo é o TowerBackdrop.
##
## Quando o kit do andar existir, este nó dá lugar a polígonos com textura
## repetida, com as transformações de Iso.floor_transform e Iso.wall_transform.

const WALL_LIT: Color = Color("2a3764")
const WALL_DARK: Color = Color("141c3e")
## Quanto a parede lisa sobe acima da fileira da base, em px, até virar tinta.
const WALL_RISE_PX: float = 420.0
## Altura da borda da plataforma nas frentes abertas, em px.
const SKIRT_PX: float = 150.0

var _size: Vector2 = Vector2(20.0, 12.0)
var _grid_step: float = 2.0
var _wall_height: float = 256.0


## size em U; grid_step em U; wall_height em px.
func setup(size: Vector2, grid_step: float, wall_height: float) -> void:
	_size = size
	_grid_step = maxf(0.25, grid_step)
	_wall_height = wall_height
	queue_redraw()


func _draw() -> void:
	var top: Vector2 = Iso.to_screen(Vector2.ZERO)
	var right: Vector2 = Iso.to_screen(Vector2(_size.x, 0.0))
	var bottom: Vector2 = Iso.to_screen(_size)
	var left: Vector2 = Iso.to_screen(Vector2(0.0, _size.y))
	var up: Vector2 = Vector2(0.0, -_wall_height)
	var rise: Vector2 = Vector2(0.0, -_wall_height - WALL_RISE_PX)
	var gone: Color = Palette.alpha(Palette.INK, 0.0)
	# Parede lisa que sobe e escurece até sumir no vão.
	draw_polygon(PackedVector2Array([left + up, top + up, top + rise, left + rise]),
			PackedColorArray([WALL_DARK, WALL_DARK, gone, gone]))
	draw_polygon(PackedVector2Array([top + up, right + up, right + rise, top + rise]),
			PackedColorArray([WALL_LIT.darkened(0.25), WALL_LIT.darkened(0.25), gone, gone]))
	# Fileira da base: a parede da direita recebe a luz (vem da frente-esquerda).
	draw_colored_polygon(PackedVector2Array([left, top, top + up, left + up]), WALL_DARK)
	draw_colored_polygon(PackedVector2Array([top, right, right + up, top + up]), WALL_LIT)
	_draw_wall_panels(top, left, up)
	_draw_wall_panels(top, right, up)
	draw_polyline(PackedVector2Array([left + up, top + up, right + up]), Palette.BRASS_DARK, 4.0)
	draw_line(top, top + rise * 0.6, Palette.INK, 3.0)
	# Borda da plataforma nas duas frentes abertas: some para baixo.
	var down: Vector2 = Vector2(0.0, SKIRT_PX)
	draw_polygon(PackedVector2Array([left, bottom, bottom + down, left + down]),
			PackedColorArray([WALL_LIT, WALL_LIT, gone, gone]))
	draw_polygon(PackedVector2Array([bottom, right, right + down, bottom + down]),
			PackedColorArray([WALL_DARK, WALL_DARK, gone, gone]))
	# Piso.
	draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), Palette.NIGHT)
	var grid: Color = Palette.alpha(Palette.SLATE, 0.55)
	var x: float = _grid_step
	while x < _size.x - 0.001:
		draw_line(Iso.to_screen(Vector2(x, 0.0)), Iso.to_screen(Vector2(x, _size.y)), grid, 2.0)
		x += _grid_step
	var y: float = _grid_step
	while y < _size.y - 0.001:
		draw_line(Iso.to_screen(Vector2(0.0, y)), Iso.to_screen(Vector2(_size.x, y)), grid, 2.0)
		y += _grid_step
	draw_polyline(PackedVector2Array([top, right, bottom, left, top]), Palette.BRASS, 5.0)


# Juntas dos painéis da parede, uma a cada 4 U (painel de 256 px do kit).
func _draw_wall_panels(from: Vector2, to: Vector2, up: Vector2) -> void:
	var length: float = from.distance_to(to) / Iso.AXIS_PX.length()
	var joint: Color = Palette.alpha(Palette.INK, 0.5)
	var at: float = 4.0
	while at < length - 0.001:
		var foot: Vector2 = from.lerp(to, at / length)
		draw_line(foot, foot + up, joint, 3.0)
		at += 4.0
