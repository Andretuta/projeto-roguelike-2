class_name Pillar
extends Node2D
## Pilar da sala: obstáculo redondo que para movimento, esquiva e projéteis, mas
## não para golpes em área nem a visão dos inimigos (design/combate-e-cartas.md,
## seção 6.3). Fica na camada ordenada por Y, com o pivô na base.
##
## Com o kit, a arte é o pilar em isométrico ("env_pilar_torre01", pivô na base);
## sem ela, o placeholder desenhado: coluna de pedra com três faces e anéis de
## latão. Quando cobre o herói ou um inimigo (seção 6.5 do design, item 6), o pilar
## continua opaco e abre um buraco macio só em volta de quem está atrás (HoleSet):
## pilar inteiro translúcido parecia um tubo de vidro (revisto em 30/11/2026).

const HEIGHT_PX: float = 256.0
const FACE_LIGHT: Color = Color("46568a")
const FACE_MID: Color = Color("34427a")
const FACE_DARK: Color = Color("1b2550")

## Raio da colisão no chão, em U.
var radius: float = 0.8
## Posição no chão, em U.
var ground_pos: Vector2 = Vector2.ZERO:
	set(value):
		ground_pos = value
		position = Iso.to_screen(value)

## Sombra projetada, em U: para o lado oposto ao da luz mais próxima.
var cast: Vector2 = Vector2(0.25, 0.25)

var _tint: Color = Color.WHITE
var _art: Texture2D = null
var _pivot: Vector2 = Vector2.ZERO
var _height_px: float = HEIGHT_PX


## Coloca o pilar. at e pillar_radius em U.
func setup(at: Vector2, pillar_radius: float) -> void:
	radius = pillar_radius
	ground_pos = at


## Usa a arte do kit. pivot é o ponto da imagem (px) que fica no chão.
func set_art(art: Texture2D, pivot: Vector2) -> void:
	_art = art
	_pivot = pivot
	_height_px = pivot.y - 24.0
	queue_redraw()


## Liga os buracos: o material compartilhado do HoleSet da sala (um só para todos
## os pilares; os centros dos buracos são no mundo).
func set_hole_material(hole_material: ShaderMaterial) -> void:
	material = hole_material


## Cor de luz do andar (production/TIME.md, kit: modulate nos objetos em pé).
func set_tint(color: Color) -> void:
	_tint = color
	modulate = _tint


## Verdadeiro se um personagem com os pés no ponto dado (px da sala) e a altura
## dada fica atrás do pilar na tela.
func covers(feet: Vector2, height_px: float) -> bool:
	var half_width: float = Iso.radius_to_screen(radius).x
	if feet.y >= position.y or absf(feet.x - position.x) > half_width + 24.0:
		return false
	return feet.y > position.y - _height_px - Iso.radius_to_screen(radius).y \
			and feet.y - height_px < position.y


func draw_ground(canvas: CanvasItem) -> void:
	GroundDraw.contact_shadow(canvas, ground_pos + cast * 0.15, radius * 1.15, 0.45)
	GroundDraw.cast_shadow(canvas, ground_pos, radius * 1.1, cast, 0.32)


func _draw() -> void:
	if _art != null:
		draw_texture(_art, -_pivot)
		return
	var half: Vector2 = Iso.radius_to_screen(radius)
	var up: Vector2 = Vector2(0.0, -HEIGHT_PX)
	var top: PackedVector2Array = _ellipse(up, half)
	# Corpo: metade esquerda média, metade direita escura (regra das três faces).
	draw_colored_polygon(PackedVector2Array([
			Vector2(-half.x, 0.0), Vector2(0.0, half.y), Vector2(0.0, half.y) + up,
			Vector2(-half.x, 0.0) + up]), FACE_MID)
	draw_colored_polygon(PackedVector2Array([
			Vector2(0.0, half.y), Vector2(half.x, 0.0), Vector2(half.x, 0.0) + up,
			Vector2(0.0, half.y) + up]), FACE_DARK)
	_draw_front_arc(FACE_MID, FACE_DARK)
	draw_colored_polygon(top, FACE_LIGHT)
	top.append(top[0])
	draw_polyline(top, Palette.INK, 3.0)
	draw_line(Vector2(-half.x, 0.0), Vector2(-half.x, 0.0) + up, Palette.INK, 3.0)
	draw_line(Vector2(half.x, 0.0), Vector2(half.x, 0.0) + up, Palette.INK, 3.0)
	for ring: float in [0.12, 0.88]:
		var at: Vector2 = up * ring
		draw_polyline(_front_half(at, half), Palette.BRASS, 6.0)


func _ellipse(center: Vector2, half: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 24:
		var angle: float = TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * half.x, sin(angle) * half.y))
	return points


# A metade da elipse virada para a câmera (de 0 a 180 graus, y para baixo).
func _front_half(center: Vector2, half: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 13:
		var angle: float = PI * float(i) / 12.0
		points.append(center + Vector2(cos(angle) * half.x, sin(angle) * half.y))
	return points


# Fecha a base redonda do corpo e traça o contorno de baixo.
func _draw_front_arc(left: Color, right: Color) -> void:
	var half: Vector2 = Iso.radius_to_screen(radius)
	var arc: PackedVector2Array = _front_half(Vector2.ZERO, half)
	var right_part: PackedVector2Array = arc.slice(0, 7)
	right_part.append(Vector2(0.0, 0.0))
	var left_part: PackedVector2Array = arc.slice(6, 13)
	left_part.append(Vector2(0.0, 0.0))
	draw_colored_polygon(right_part, right)
	draw_colored_polygon(left_part, left)
	draw_polyline(arc, Palette.INK, 3.0)
