class_name Iso
extends RefCounted
## Conversão única entre o plano do chão (em U) e a tela (em px).
##
## Regra em production/TIME.md, item "Chão e tela": projeção 2:1, o chão gira
## 45° e a altura é achatada pela metade. Nenhum outro arquivo refaz esta conta.
## As posições na tela são relativas à origem da sala (o canto do topo).

## Pixels por U no chão, antes da projeção.
const UNIT_PX: float = 64.0
## Pixels de tela por U ao longo de cada eixo do chão: (64 × cos 45°, metade).
const AXIS_PX: Vector2 = Vector2(45.2548, 22.6274)

const _INV_SQRT2: float = 0.70710678


## Ponto do chão (U) para a tela (px, relativo à origem da sala).
static func to_screen(ground: Vector2) -> Vector2:
	return Vector2((ground.x - ground.y) * AXIS_PX.x, (ground.x + ground.y) * AXIS_PX.y)


## Ponto da tela (px, relativo à origem da sala) para o chão (U).
static func to_ground(screen: Vector2) -> Vector2:
	var a: float = screen.x / AXIS_PX.x
	var b: float = screen.y / AXIS_PX.y
	return Vector2((a + b) * 0.5, (b - a) * 0.5)


## Direção da tela (por exemplo herói -> mouse) para direção unitária no chão.
static func screen_dir_to_ground(direction: Vector2) -> Vector2:
	var ground: Vector2 = to_ground(direction)
	return ground.normalized() if ground.length_squared() > 0.0 else Vector2.ZERO


## Direção do chão para direção unitária na tela (para girar efeitos e olhos).
static func ground_dir_to_screen(direction: Vector2) -> Vector2:
	var screen: Vector2 = to_screen(direction)
	return screen.normalized() if screen.length_squared() > 0.0 else Vector2.ZERO


## Vetor de comando (direita = +x, baixo = +y, como o jogador vê) para o chão.
## Só gira 45°, sem desfazer o achatamento: o tamanho do vetor é mantido, então a
## velocidade no chão é a mesma em todas as direções.
static func input_to_ground(input: Vector2) -> Vector2:
	return Vector2(input.x + input.y, input.y - input.x) * _INV_SQRT2


## O contrário de input_to_ground: direção do chão para o vetor de comando.
static func ground_to_input(ground: Vector2) -> Vector2:
	return Vector2(ground.x - ground.y, ground.x + ground.y) * _INV_SQRT2


## Pontos na tela de um círculo do chão.
static func circle_points(center: Vector2, radius: float, segments: int = 40) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in segments:
		var angle: float = TAU * float(i) / float(segments)
		points.append(to_screen(center + Vector2.from_angle(angle) * radius))
	return points


## Pontos na tela de um setor (fatia) do chão, do raio inner até reach.
## Com inner 0 o setor começa no centro.
static func sector_points(center: Vector2, direction: Vector2, reach: float,
		arc_degrees: float, inner: float = 0.0, segments: int = 20) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var base: float = direction.angle()
	var half: float = deg_to_rad(arc_degrees) * 0.5
	for i: int in segments + 1:
		var angle: float = base - half + (2.0 * half) * float(i) / float(segments)
		points.append(to_screen(center + Vector2.from_angle(angle) * reach))
	if inner <= 0.0:
		points.append(to_screen(center))
	else:
		for i: int in segments + 1:
			var angle: float = base + half - (2.0 * half) * float(i) / float(segments)
			points.append(to_screen(center + Vector2.from_angle(angle) * inner))
	return points


## Pontos na tela de uma faixa reta do chão (linha de tiro, investida).
static func strip_points(origin: Vector2, direction: Vector2, length: float,
		half_width: float) -> PackedVector2Array:
	var side: Vector2 = direction.orthogonal() * half_width
	var tip: Vector2 = origin + direction * length
	return PackedVector2Array([
		to_screen(origin + side), to_screen(tip + side),
		to_screen(tip - side), to_screen(origin - side),
	])


## Meio-tamanho na tela (px) da elipse de um círculo do chão de raio dado (U).
static func radius_to_screen(radius: float) -> Vector2:
	return Vector2(radius * UNIT_PX, radius * UNIT_PX * 0.5)


## Transformação de uma textura de piso ou decalque, vista de cima a 64 px por U,
## para o mundo. origin é o ponto do chão (U) onde fica o pixel (0, 0) da textura.
## Regra do kit em production/TIME.md, item "Cenário modular".
static func floor_transform(origin: Vector2 = Vector2.ZERO) -> Transform2D:
	var per_px: Vector2 = AXIS_PX / UNIT_PX
	return Transform2D(per_px, Vector2(-per_px.x, per_px.y), to_screen(origin))


## Transformação de uma textura de parede ou enfeite de parede, vista de frente,
## para o mundo. base é o ponto do chão (U) do pixel (0, 0) da textura; along_gx
## verdadeiro = parede ao longo de +gx (desce para a direita), falso = ao longo
## de +gy (desce para a esquerda). A altura não é achatada.
static func wall_transform(base: Vector2, along_gx: bool) -> Transform2D:
	var per_px: Vector2 = AXIS_PX / UNIT_PX
	var across: Vector2 = per_px if along_gx else Vector2(-per_px.x, per_px.y)
	return Transform2D(across, Vector2(0.0, 1.0), to_screen(base))


## Para onde uma peça de parede anda, em px da textura da parede, quando se afasta
## 1 px da parede para dentro da sala (a normal da parede vista no plano dela).
## É a mesma nas duas paredes, porque a da esquerda é a da direita espelhada.
static func wall_out_dir() -> Vector2:
	var inward: Vector2 = floor_transform().basis_xform(Vector2(0.0, 1.0))
	return wall_transform(Vector2.ZERO, true).affine_inverse().basis_xform(inward)
