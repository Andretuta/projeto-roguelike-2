class_name TowerShaft
extends Node
## O poço da torre que passa durante a cena de subida (production/TIME.md, item
## "Cena de subida"; design/direcao-de-arte.md, seção 7). Ninguém sobe de
## verdade: o que anda é este desenho, pela "altura na torre" que o CombatWorld
## informa.
##
## Duas camadas, cada uma numa CanvasLayer própria (não sofrem a câmera):
##   - parede do vão, atrás do piso (fator 1,0): a parede lisa do kit escurecida,
##     trilhos e correntes de cima a baixo, engrenagens grandes girando, as
##     paredes laterais do poço fechado ("side_px") e, perto do meio da subida,
##     a placa com o número do andar seguinte;
##   - vigas da frente, por cima do jogo e abaixo do HUD (fator 1,6): silhuetas
##     de tinta (direção de arte: "E", formas chapadas).
## A arte e os números vêm do bloco "shaft" de assets/data/scenery_kits.json;
## peça que falta não é desenhada. strength (0 a 1) é a opacidade: 0 fora da
## subida. Na troca de sala o mesmo nó passa de um mundo para o outro.

const WALL_LAYER: int = -5
const BEAM_LAYER: int = 5
const WALL_FACTOR: float = 1.0
const BEAM_FACTOR: float = 1.6
const WALL_COLOR: Color = Color("0d1330")
const BEAM_PERIOD: float = 1900.0
const BEAM_HEIGHT: float = 96.0


## Parede do vão: tudo se repete na vertical conforme a altura na torre.
class Wall extends Node2D:
	var scroll: float = 0.0
	var view: Vector2 = Vector2(1920.0, 1080.0)
	var clock: float = 0.0
	var cfg: Dictionary = {}
	var surface: Texture2D = null
	var rail: Texture2D = null
	var chain: Texture2D = null
	var gear: Texture2D = null
	var plaque: Texture2D = null
	var plaque_text: String = ""
	var plaque_height: float = INF

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, view), TowerShaft.WALL_COLOR)
		if surface != null:
			var shade: float = GameData.num(cfg, "wall_brightness", 0.42)
			_draw_column(surface, view.x * 0.5, view.x, Color(shade, shade, shade))
		_draw_gears()
		if rail != null:
			var lit: float = GameData.num(cfg, "rail_brightness", 0.85)
			var xs: Array = cfg.get("rails_x_px", [])
			for value: Variant in xs:
				_draw_column(rail, float(value), float(rail.get_width()), Color(lit, lit, lit))
		if chain != null:
			var dim: float = GameData.num(cfg, "chain_brightness", 0.6)
			var chain_xs: Array = cfg.get("chains_x_px", [])
			for value: Variant in chain_xs:
				_draw_column(chain, float(value), float(chain.get_width()), Color(dim, dim, dim))
		_draw_plaque()
		_draw_sides()

	# Poço fechado: as duas paredes laterais, mais escuras, nas bordas da tela,
	# com a quina de latão onde encontram a parede do fundo ("side_px").
	func _draw_sides() -> void:
		var side: float = GameData.num(cfg, "side_px", 0.0)
		if side <= 0.0:
			return
		var shade: float = GameData.num(cfg, "side_brightness", 0.25)
		var lit: Color = Color(shade, shade, shade * 1.1)
		var deep: Color = Color(shade * 0.45, shade * 0.45, shade * 0.55)
		var shift: float = fposmod(scroll, 256.0)
		for left: bool in [true, false]:
			var outer: float = 0.0 if left else view.x
			var inner: float = side if left else view.x - side
			var tilt: float = side * 0.35
			var points: PackedVector2Array = PackedVector2Array([
					Vector2(outer, -tilt), Vector2(inner, 0.0), Vector2(inner, view.y), Vector2(outer, view.y + tilt)])
			var uvs: PackedVector2Array = PackedVector2Array()
			for point: Vector2 in points:
				uvs.append(Vector2(point.x, point.y - shift))
			var colors: PackedColorArray = PackedColorArray([deep, lit, lit, deep])
			if surface != null:
				draw_polygon(points, colors, uvs, surface)
			else:
				draw_polygon(points, colors)
			draw_line(Vector2(inner, 0.0), Vector2(inner, view.y), Palette.alpha(Palette.BRASS, 0.7), 4.0)

	# Uma faixa vertical de textura repetida, centrada em x, que corre com a altura.
	func _draw_column(art: Texture2D, x: float, width: float, tint: Color) -> void:
		var tall: float = float(art.get_height())
		var shift: float = fposmod(scroll, tall)
		draw_texture_rect(art, Rect2(x - width * 0.5, shift - tall, width, view.y + tall), true, tint)

	# Engrenagens grandes, uma por trecho, alternando os lados; vizinhas giram ao
	# contrário.
	func _draw_gears() -> void:
		if gear == null:
			return
		var period: float = GameData.num(cfg, "gear_period_px", 1024.0)
		var size: float = GameData.num(cfg, "gear_size_px", 640.0)
		var turn: float = TAU / maxf(GameData.num(cfg, "gear_turn_seconds", 24.0), 0.1)
		var shade: float = GameData.num(cfg, "gear_brightness", 0.5)
		var scale: float = size / float(gear.get_width())
		var top: float = fposmod(scroll, period) - period
		var index: int = int(floor(scroll / period))
		while top < view.y + period:
			var left_side: bool = posmod(index, 2) == 0
			var at: Vector2 = Vector2(size * 0.28 if left_side else view.x - size * 0.28, top + period * 0.4)
			var angle: float = clock * turn * (1.0 if left_side else -1.0)
			draw_set_transform(at, angle, Vector2(scale, scale))
			draw_texture(gear, -gear.get_size() * 0.5, Color(shade, shade, shade))
			top += period
			index -= 1
		draw_set_transform_matrix(Transform2D.IDENTITY)

	# A placa do andar, presa na parede na altura dada: passa pelo meio da tela
	# quando a altura na torre chega nela. O número é texto da engine, em ouro, em
	# Cinzel Bold (design/hud-letras.md).
	func _draw_plaque() -> void:
		if plaque == null or is_inf(plaque_height):
			return
		var scale: float = GameData.num(cfg, "plaque_scale", 1.6)
		var size: Vector2 = plaque.get_size() * scale
		var middle: Vector2 = Vector2(GameData.num(cfg, "plaque_x_px", view.x * 0.5),
				view.y * 0.5 + (scroll - plaque_height))
		if middle.y < -size.y or middle.y > view.y + size.y:
			return
		draw_texture_rect(plaque, Rect2(middle - size * 0.5, size), false)
		var font: Font = UiFonts.title()
		var font_px: int = int(GameData.num(cfg, "plaque_text_px", 46.0))
		var ascent: float = font.get_ascent(font_px)
		var descent: float = font.get_descent(font_px)
		var baseline: float = middle.y + (ascent - descent) * 0.5
		var color: Color = Color(str(cfg.get("plaque_text_color", "f2c94c")))
		draw_string_outline(font, Vector2(middle.x - size.x * 0.5, baseline), plaque_text,
				HORIZONTAL_ALIGNMENT_CENTER, size.x, font_px, 6, Palette.INK)
		draw_string(font, Vector2(middle.x - size.x * 0.5, baseline), plaque_text,
				HORIZONTAL_ALIGNMENT_CENTER, size.x, font_px, color)


## Vigas da frente: silhuetas de tinta com correntes, por cima do jogo.
class Beams extends Node2D:
	var scroll: float = 0.0
	var view: Vector2 = Vector2(1920.0, 1080.0)

	func _draw() -> void:
		var top: float = fposmod(scroll, TowerShaft.BEAM_PERIOD) - TowerShaft.BEAM_HEIGHT - 320.0
		var index: int = int(floor(scroll / TowerShaft.BEAM_PERIOD))
		while top < view.y:
			_draw_beam(top, index)
			top += TowerShaft.BEAM_PERIOD
			index -= 1

	func _draw_beam(top: float, index: int) -> void:
		var tilt: float = 36.0 if posmod(index, 2) == 0 else -36.0
		draw_colored_polygon(PackedVector2Array([
				Vector2(0.0, top + tilt), Vector2(view.x, top - tilt),
				Vector2(view.x, top - tilt + TowerShaft.BEAM_HEIGHT),
				Vector2(0.0, top + tilt + TowerShaft.BEAM_HEIGHT)]), Palette.INK)
		for x: float in [140.0, view.x - 140.0]:
			var from: Vector2 = Vector2(x, top + TowerShaft.BEAM_HEIGHT)
			for link: int in 7:
				draw_circle(from + Vector2(0.0, 22.0 + 38.0 * float(link)), 13.0, Palette.INK)


var _wall_layer: CanvasLayer = null
var _beam_layer: CanvasLayer = null
var _wall: Wall = null
var _beams: Beams = null
var _strength: float = 0.0


## Monta as duas camadas. view_size é o tamanho da tela base; kit é o kit do
## andar, de onde vêm a parede lisa e a corrente.
func setup(view_size: Vector2, kit: String = "") -> void:
	var cfg: Dictionary = GameData.shaft()
	_wall_layer = CanvasLayer.new()
	_wall_layer.name = "WallLayer"
	_wall_layer.layer = WALL_LAYER
	add_child(_wall_layer)
	_wall = Wall.new()
	_wall.name = "Wall"
	_wall.view = view_size
	_wall.cfg = cfg
	_wall.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_wall.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not kit.is_empty():
		_wall.surface = RoomKit.texture(kit, str(cfg.get("wall_piece", "")))
		_wall.chain = RoomKit.texture(kit, str(cfg.get("chain_piece", "")))
	_wall.rail = _shared(cfg, "rail")
	_wall.gear = _shared(cfg, "gear")
	_wall.plaque = _shared(cfg, "plaque")
	_wall_layer.add_child(_wall)
	_beam_layer = CanvasLayer.new()
	_beam_layer.name = "BeamLayer"
	_beam_layer.layer = BEAM_LAYER
	add_child(_beam_layer)
	_beams = Beams.new()
	_beams.name = "Beams"
	_beams.view = view_size
	_beam_layer.add_child(_beams)
	set_ride(0.0, 0.0)


func _process(delta: float) -> void:
	if _strength > 0.0:
		_wall.clock += delta


## tower_height em px (cresce durante a subida); strength de 0 a 1 é a opacidade.
func set_ride(tower_height: float, strength: float) -> void:
	_strength = clampf(strength, 0.0, 1.0)
	var shown: bool = _strength > 0.001
	_wall_layer.visible = shown
	_beam_layer.visible = shown
	if not shown:
		return
	_wall.modulate.a = _strength
	_beams.modulate.a = _strength
	_wall.scroll = tower_height * WALL_FACTOR
	_beams.scroll = tower_height * BEAM_FACTOR
	_wall.queue_redraw()
	_beams.queue_redraw()


## Põe a placa do andar na parede do vão, na altura na torre dada (px): ela passa
## pelo meio da tela quando a subida chega lá. text é o número do andar.
func set_plaque(text: String, at_height: float) -> void:
	_wall.plaque_text = text
	_wall.plaque_height = at_height


## Opacidade atual, de 0 a 1.
func strength() -> float:
	return _strength


## Algarismo romano do número dado (1 a 39), para a placa do andar.
static func roman(number: int) -> String:
	var values: Array[int] = [10, 9, 5, 4, 1]
	var marks: Array[String] = ["X", "IX", "V", "IV", "I"]
	var left: int = clampi(number, 1, 39)
	var text: String = ""
	for i: int in values.size():
		while left >= values[i]:
			text += marks[i]
			left -= values[i]
	return text


func _shared(cfg: Dictionary, key: String) -> Texture2D:
	var prefix: String = str(cfg.get(key, ""))
	return RoomKit.shared(prefix) if not prefix.is_empty() else null
