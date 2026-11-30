class_name Chandeliers
extends Node2D
## Lustres pendurados no teto da sala fechada (bloco "interior"."chandeliers"
## do kit; posições na chave "chandeliers" da receita da sala). Ficam na frente
## de tudo do mundo, menos dos efeitos: estão no alto, perto da câmera.
##
## Cada lustre pende do gancho (pivô no alto da arte) a "hang_px" do chão,
## balança de leve e anda uma fração da câmera a mais ("parallax"), porque está
## mais perto dela que o chão. Brilho quente aditivo no corpo; a poça de luz no
## chão é do mapa de luz da sala. Fica meio transparente quando cobre o herói ou
## um inimigo. Sem a arte, a engine desenha um aro de latão com velas.

const CHAIN_PX: float = 1600.0

## Um lustre: o nó anda e balança; o corpo é a arte ou o desenho da engine.
class Lamp extends Node2D:
	var art: Texture2D = null
	var pivot: Vector2 = Vector2.ZERO
	var brass: Color = Palette.BRASS

	func _draw() -> void:
		var ink: Color = Palette.INK
		# Corrente até o teto (sai do alto da tela).
		draw_line(Vector2(0.0, -Chandeliers.CHAIN_PX), Vector2.ZERO, ink, 5.0)
		draw_line(Vector2(0.0, -Chandeliers.CHAIN_PX), Vector2.ZERO, brass.darkened(0.45), 2.0)
		if art != null:
			draw_texture(art, -pivot)
			return
		var ring: Vector2 = Vector2(0.0, 170.0)
		for i: int in 3:
			var angle: float = TAU * float(i) / 3.0
			draw_line(Vector2.ZERO, ring + Vector2(cos(angle) * 100.0, sin(angle) * 30.0), brass.darkened(0.3), 2.0)
		var rim: PackedVector2Array = PackedVector2Array()
		for i: int in 33:
			var angle: float = TAU * float(i) / 32.0
			rim.append(ring + Vector2(cos(angle) * 110.0, sin(angle) * 32.0))
		draw_polyline(rim, ink, 12.0)
		draw_polyline(rim, brass, 7.0)
		for i: int in 6:
			var angle: float = TAU * float(i) / 6.0 + 0.3
			var cup: Vector2 = ring + Vector2(cos(angle) * 110.0, sin(angle) * 32.0)
			draw_rect(Rect2(cup + Vector2(-9.0, -26.0), Vector2(18.0, 26.0)), brass.darkened(0.2))
			draw_circle(cup + Vector2(0.0, -32.0), 6.0, Color("ffe2a8"))


var _lamps: Array[Lamp] = []
var _bases: Array[Vector2] = []
var _glows: Array[Sprite2D] = []
var _sway: float = 0.03
var _sway_speed: float = 1.2
var _parallax: float = 0.05
var _cover_alpha: float = 0.15
var _cover_speed: float = 0.85 / 0.12
var _clock: float = 0.0
var _box: Rect2 = Rect2(-142.0, 0.0, 284.0, 320.0)


## Monta os lustres. cfg é o bloco "chandeliers"; spots, os pontos do chão (U);
## glow_texture e additive vêm do cenário (o mesmo brilho das lanternas).
func setup(cfg: Dictionary, spots: Array[Vector2], art: Texture2D, glow_texture: Texture2D,
		additive: Material) -> void:
	var hang: float = GameData.num(cfg, "hang_px", 560.0)
	var pivot: Vector2 = GameData.vec2(cfg, "pivot_px", Vector2(141.0, 0.0))
	var height: float = float(art.get_height()) if art != null else 220.0
	_box = Rect2(-pivot.x, 0.0, float(art.get_width()) if art != null else 240.0, height)
	_sway = deg_to_rad(GameData.num(cfg, "sway_deg", 1.6))
	_sway_speed = TAU / maxf(GameData.num(cfg, "sway_seconds", 5.2), 0.1)
	_parallax = GameData.num(cfg, "parallax", 0.05)
	_cover_alpha = GameData.num(cfg, "cover_alpha", 0.15)
	_cover_speed = (1.0 - _cover_alpha) / maxf(GameData.num(cfg, "cover_seconds", 0.12), 0.01)
	var glow_alpha: float = GameData.num(cfg, "glow_alpha", 0.5)
	for spot: Vector2 in spots:
		var lamp: Lamp = Lamp.new()
		lamp.name = "Lustre"
		lamp.art = art
		lamp.pivot = pivot
		var base: Vector2 = Iso.to_screen(spot) + Vector2(0.0, -(hang + height))
		lamp.position = base
		var glow: Sprite2D = Sprite2D.new()
		glow.texture = glow_texture
		glow.material = additive
		glow.position = Vector2(0.0, height * 0.55)
		glow.scale = Vector2(1.5, 0.9)
		glow.modulate = Color(1.0, 0.86, 0.6, glow_alpha)
		lamp.add_child(glow)
		add_child(lamp)
		_lamps.append(lamp)
		_bases.append(base)
		_glows.append(glow)


## A cada quadro: center é o centro da câmera (px do mundo); bodies, os
## retângulos (px do mundo) do herói e dos inimigos, para o lustre que os cobre
## ficar meio transparente.
func tick(delta: float, center: Vector2, bodies: Array[Rect2]) -> void:
	_clock += delta
	for i: int in _lamps.size():
		var lamp: Lamp = _lamps[i]
		var base: Vector2 = _bases[i]
		lamp.position = base + (base - center) * _parallax
		lamp.rotation = _sway * sin(_clock * _sway_speed + float(i) * 1.7)
		_glows[i].modulate.a = clampf(_glows[i].modulate.a, 0.0, 1.0)
		var area: Rect2 = Rect2(global_position + lamp.position + _box.position, _box.size)
		var covering: bool = false
		for body: Rect2 in bodies:
			if area.intersects(body):
				covering = true
				break
		lamp.modulate.a = move_toward(lamp.modulate.a, _cover_alpha if covering else 1.0, delta * _cover_speed)


## Quantos lustres a sala tem.
func count() -> int:
	return _lamps.size()
