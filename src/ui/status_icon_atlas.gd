class_name StatusIconAtlas
extends RefCounted
## Atlas único dos ícones de estado (aceite de custo do Diretor Técnico, production/ordem-de-edicao-mecanica.md:
## uma textura e um material só; cada ícone é UM retângulo). Feito uma vez, em código, na primeira vez que alguém
## pede (o HUD pede ao montar, para não travar na 1ª aparição).
## Cada célula (64 x 64) já traz tudo de um ícone: o disco escuro de fundo, o símbolo do estado na cor dele (Parado =
## pausa, Lento = ampulheta e 12 marcas, Ferrugem = engrenagem) e o arco do tempo que falta (1/16 a 16/16 do círculo,
## no sentido do relógio a partir do alto; passo 0 = sem arco). 3 estados x 17 passos = 51 células.
## Os símbolos de Parado e Ferrugem vêm dos ícones de naipe que já existem (assets/art/ui); se a imagem não puder ser
## lida (compressão), desenha um símbolo simples no lugar.
## O dono é o [2] Programador de UI e HUD.

const CELL: int = 64
const COLUMNS: int = 8
const ARC_STEPS: int = 16
const STEPS: int = ARC_STEPS + 1
## Os estados, na ordem das células.
const KINDS: Array[StringName] = [&"parado", &"lento", &"ferrugem"]
## Raio do disco, do arco (externo) e a espessura do arco, em px da célula (o arco passa 1,5 px do UI do disco).
const DISC_RADIUS: float = 29.0
const ARC_OUTER: float = 31.4
const ARC_THICK: float = 5.4
## O símbolo cabe num quadrado deste lado, no meio da célula.
const GLYPH_PX: int = 46

static var _texture: ImageTexture = null
static var _rects: Array[Rect2] = []


## A textura do atlas (criada na primeira chamada).
static func texture() -> ImageTexture:
	if _texture == null:
		_texture = _build()
	return _texture


static func clear() -> void:
	_texture = null
	_rects = []


## O retângulo, em px da textura, da célula de índice cell.
static func cell_rect(cell: int) -> Rect2:
	if _rects.is_empty():
		for index: int in KINDS.size() * STEPS:
			_rects.append(Rect2(float((index % COLUMNS) * CELL), float((index / COLUMNS) * CELL), float(CELL), float(CELL)))
	return _rects[cell]


## O passo do arco para a fração fraction (0 a 1) do tempo que falta: 0 = sem arco, 1 a 16 = os pedaços.
static func step_for(fraction: float) -> int:
	if fraction <= 0.0:
		return 0
	return clampi(ceili(fraction * float(ARC_STEPS)), 1, ARC_STEPS)


## O índice da célula do estado kind com a fração fraction do tempo que falta; -1 se o estado não existe.
static func icon_cell(kind: StringName, fraction: float) -> int:
	var index: int = KINDS.find(kind)
	if index < 0:
		return -1
	return index * STEPS + step_for(fraction)


## Metade do lado, em px do UI, do retângulo que o ícone ocupa, para o corpo icon_px do ícone.
static func half_size(icon_px: float) -> float:
	return icon_px * 0.5 + 2.0 + 1.5


static func _color_of(kind: StringName) -> Color:
	if kind == &"parado":
		return Palette.suit("pausa")
	if kind == &"ferrugem":
		return Palette.suit("ferrugem")
	return EnemyStatusIcons.lento_color()


static func _build() -> ImageTexture:
	var rows: int = int(ceil(float(KINDS.size() * STEPS) / float(COLUMNS)))
	var image: Image = Image.create(COLUMNS * CELL, rows * CELL, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var ring: Array[Dictionary] = _ring_pixels()
	for kind_index: int in KINDS.size():
		var kind: StringName = KINDS[kind_index]
		var color: Color = _color_of(kind)
		var running: Image = _base_icon(kind, color)
		image.blit_rect(running, Rect2i(0, 0, CELL, CELL), Vector2i(Rect2i(cell_rect(kind_index * STEPS)).position))
		for step: int in range(1, STEPS):
			_add_arc_piece(running, ring, step, color)
			image.blit_rect(running, Rect2i(0, 0, CELL, CELL), Vector2i(Rect2i(cell_rect(kind_index * STEPS + step)).position))
	return ImageTexture.create_from_image(image)


# O disco escuro (tinta, a 80%) com o símbolo do estado por cima, na cor dele.
static func _base_icon(kind: StringName, color: Color) -> Image:
	var base: Image = Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
	base.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center: Vector2 = Vector2(CELL, CELL) * 0.5
	for y: int in CELL:
		for x: int in CELL:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(center)
			var cover: float = clampf(DISC_RADIUS - d, 0.0, 1.0)
			if cover > 0.0:
				base.set_pixel(x, y, Color(0.04, 0.05, 0.09, 0.8 * cover))
	var glyph: Image = _glyph(kind)
	for y: int in glyph.get_height():
		for x: int in glyph.get_width():
			var c: Color = glyph.get_pixel(x, y)
			if c.a > 0.0:
				glyph.set_pixel(x, y, Color(c.r * color.r, c.g * color.g, c.b * color.b, c.a))
	var offset: int = (CELL - GLYPH_PX) / 2
	base.blend_rect(glyph, Rect2i(0, 0, GLYPH_PX, GLYPH_PX), Vector2i(offset, offset))
	return base


# O símbolo (branco com contorno), GLYPH_PX de lado.
static func _glyph(kind: StringName) -> Image:
	if kind == &"lento":
		return _lento_glyph()
	var suit: String = "pausa" if kind == &"parado" else "ferrugem"
	var icon: Texture2D = CardArt.suit_icon(suit)
	var source: Image = icon.get_image() if icon != null else null
	if source != null and not source.is_empty():
		if source.is_compressed():
			source.decompress()
		source.convert(Image.FORMAT_RGBA8)
		source.resize(GLYPH_PX, GLYPH_PX, Image.INTERPOLATE_LANCZOS)
		return source
	return _simple_glyph(suit)


static func _simple_glyph(suit: String) -> Image:
	var image: Image = Image.create(GLYPH_PX, GLYPH_PX, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center: Vector2 = Vector2(GLYPH_PX, GLYPH_PX) * 0.5
	for y: int in GLYPH_PX:
		for x: int in GLYPH_PX:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) - center
			var on: bool = false
			if suit == "pausa":
				on = (absf(absf(p.x) - 6.0) < 3.0 and absf(p.y) < 11.0) or absf(p.length() - 19.0) < 2.0
			else:
				var angle: float = atan2(p.y, p.x)
				var teeth: float = 17.0 + 4.0 * (1.0 if sin(angle * 8.0) > 0.0 else 0.0)
				on = p.length() < teeth and p.length() > 7.0
			if on:
				image.set_pixel(x, y, Color.WHITE)
	return image


# Lento: ampulheta (dois triângulos com tampas) e um aro tracejado de 12 marcas de relógio.
static func _lento_glyph() -> Image:
	var image: Image = Image.create(GLYPH_PX, GLYPH_PX, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center: Vector2 = Vector2(GLYPH_PX, GLYPH_PX) * 0.5
	var unit: float = float(GLYPH_PX) / 48.0
	for y: int in GLYPH_PX:
		for x: int in GLYPH_PX:
			var p: Vector2 = (Vector2(x + 0.5, y + 0.5) - center) / unit
			var on: bool = false
			var r: float = p.length()
			if r > 15.5 and r < 18.8:
				var angle: float = fposmod(atan2(p.y, p.x), TAU)
				var mark: float = fposmod(angle, TAU / 12.0)
				on = mark < 0.2 or mark > TAU / 12.0 - 0.2
			elif absf(p.y) < 12.5 and absf(p.y) > 0.5:
				on = absf(p.x) <= 9.0 * absf(p.y) / 12.5 or absf(p.y) > 10.5
			if on:
				image.set_pixel(x, y, Color.WHITE)
	return image


# Os pixels do anel do arco: {x, y, angle (0 a 1, do alto, no sentido do relógio), shadow, line}.
static func _ring_pixels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var center: Vector2 = Vector2(CELL, CELL) * 0.5
	var inner: float = ARC_OUTER - ARC_THICK
	for y: int in CELL:
		for x: int in CELL:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5) - center
			var r: float = p.length()
			var shadow: float = clampf(minf(r - (inner - 1.6), (ARC_OUTER + 0.8) - r) + 0.5, 0.0, 1.0)
			if shadow <= 0.0:
				continue
			var line: float = clampf(minf(r - inner, ARC_OUTER - r) + 0.5, 0.0, 1.0)
			out.append({"x": x, "y": y, "turn": fposmod(atan2(p.y, p.x) + PI * 0.5, TAU) / TAU, "shadow": shadow, "line": line})
	return out


# Acrescenta ao ícone o pedaço do arco do passo step (de (step-1)/16 até step/16 da volta).
static func _add_arc_piece(image: Image, ring: Array[Dictionary], step: int, color: Color) -> void:
	var from_turn: float = float(step - 1) / float(ARC_STEPS)
	var to_turn: float = float(step) / float(ARC_STEPS)
	for pixel: Dictionary in ring:
		var turn: float = pixel["turn"]
		if turn <= from_turn and not (step == 1 and turn == 0.0):
			continue
		if turn > to_turn:
			continue
		var x: int = pixel["x"]
		var y: int = pixel["y"]
		var top: Color = Color(0.0, 0.0, 0.0, 0.6 * float(pixel["shadow"]))
		if float(pixel["line"]) > 0.0:
			top = Color(color, maxf(float(pixel["line"]), top.a))
		var below: Color = image.get_pixel(x, y)
		var out_alpha: float = top.a + below.a * (1.0 - top.a)
		if out_alpha <= 0.0:
			continue
		var rgb: Color = (Color(top.r, top.g, top.b) * top.a + Color(below.r, below.g, below.b) * below.a * (1.0 - top.a)) / out_alpha
		image.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, out_alpha))
