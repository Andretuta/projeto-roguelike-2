class_name DigitAtlas
extends RefCounted
## Atlas dos dígitos 0 a 9 com contorno escuro (aceite de custo do Diretor Técnico): feito uma vez num SubViewport
## transparente, e todos os números do HUD (dano flutuante, pilhas da Ferrugem) saem como retângulos desta textura única,
## tingidos pela cor do estilo (o preenchimento é branco; o contorno escuro continua escuro). Sem janela (--headless)
## não há o que desenhar: is_baked() é falso e quem desenha cai no texto de sempre.
## Pedir a montagem com ensure(host) com um nó da árvore (o HUD, o nó de números). Pronto 2 quadros depois.
## O dono é o [2] Programador de UI e HUD.

const BASE_PX: int = 40
const BASE_OUTLINE: int = 6
const PAD: float = 7.0
const CELL_W: float = 52.0
const DIGITS: String = "0123456789"

static var _viewport: SubViewport = null
static var _baked: bool = false
static var _advances: PackedFloat32Array = PackedFloat32Array()
static var _ascent: float = 0.0
static var _cell_h: float = 0.0


## Quem desenha os dígitos no SubViewport.
class _Painter extends Node2D:
	func _draw() -> void:
		var font: Font = UiFonts.numbers_bold()
		var baseline: float = font.get_ascent(DigitAtlas.BASE_PX) + DigitAtlas.PAD
		for i: int in DigitAtlas.DIGITS.length():
			var at: Vector2 = Vector2(float(i) * DigitAtlas.CELL_W + DigitAtlas.PAD, baseline)
			var glyph: String = DigitAtlas.DIGITS[i]
			draw_string_outline(font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, DigitAtlas.BASE_PX, DigitAtlas.BASE_OUTLINE, Palette.INK)
			draw_string(font, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, DigitAtlas.BASE_PX, Color.WHITE)


## Garante que o atlas existe (ou está sendo montado). host é um nó que já está na árvore.
static func ensure(host: Node) -> void:
	if _viewport != null and is_instance_valid(_viewport):
		return
	_baked = false
	if DisplayServer.get_name() == "headless" or host == null or not host.is_inside_tree():
		return
	var font: Font = UiFonts.numbers_bold()
	_ascent = font.get_ascent(BASE_PX)
	_cell_h = float(int(_ascent + font.get_descent(BASE_PX) + PAD * 2.0) + 2)
	_advances = PackedFloat32Array()
	for glyph: String in DIGITS:
		_advances.append(font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1.0, BASE_PX).x)
	_viewport = SubViewport.new()
	_viewport.name = "DigitAtlas"
	_viewport.size = Vector2i(int(CELL_W) * DIGITS.length(), int(_cell_h))
	_viewport.transparent_bg = true
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_viewport.add_child(_Painter.new())
	host.add_child(_viewport)
	_wait_and_mark(host.get_tree(), _viewport)


static func _wait_and_mark(tree: SceneTree, viewport: SubViewport) -> void:
	await tree.process_frame
	await tree.process_frame
	_baked = is_instance_valid(viewport) and viewport == _viewport


## Verdadeiro quando os dígitos já podem ser desenhados como retângulos.
static func is_baked() -> bool:
	return _baked and _viewport != null and is_instance_valid(_viewport)


## Esquece o atlas (testes).
static func clear() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		_viewport.queue_free()
	_viewport = null
	_baked = false


## Largura do texto (só dígitos), em px, com o corpo px.
static func text_width(text: String, px: int) -> float:
	var total: float = 0.0
	var factor: float = float(px) / float(BASE_PX)
	for i: int in text.length():
		var index: int = DIGITS.find(text[i])
		if index >= 0 and index < _advances.size():
			total += _advances[index] * factor
	return total


## Desenha os dígitos de text com a linha de base começando em at (canto esquerdo), corpo px, tingidos de color
## (alternando com color2 a cada dígito, se color2 não for transparente). Devolve a largura desenhada.
static func draw_text(canvas: CanvasItem, text: String, at: Vector2, px: int, color: Color, color2: Color = Color(0.0, 0.0, 0.0, -1.0)) -> float:
	var texture: Texture2D = _viewport.get_texture()
	var factor: float = float(px) / float(BASE_PX)
	var cursor: float = at.x
	for i: int in text.length():
		var index: int = DIGITS.find(text[i])
		if index < 0 or index >= _advances.size():
			continue
		var tint: Color = color2 if (i % 2 == 1 and color2.a >= 0.0) else color
		var dest: Rect2 = Rect2(cursor - PAD * factor, at.y - (_ascent + PAD) * factor, CELL_W * factor, _cell_h * factor)
		canvas.draw_texture_rect_region(texture, dest, Rect2(float(index) * CELL_W, 0.0, CELL_W, _cell_h), tint)
		cursor += _advances[index] * factor
	return cursor - at.x
