class_name FrontWalls
extends Node2D
## As duas paredes da frente da sala fechada (ADR-0002 revisão 1; TIME.md, "Sala
## fechada"): cortadas numa altura baixa, como num corte de arquitetura. De cima
## para baixo, na tela: o tampo (o corte visto de cima, na altura "cut_px", com
## "cap_u" U de espessura, 1,5 U = 96 px da arte, e a arte de tampo do kit
## projetada no chão), a face de fora (a arte "face_piece", com o topo na linha do
## corte e o tampo por cima dela; o degradê até a tinta vem na própria arte) e,
## abaixo, só tinta. Sem a arte da face, vale a textura lisa da parede, que escurece
## até a tinta em "face_fade_px". A câmera só mostra "face_view_px" da face abaixo
## do tampo (limite da frente); o resto aparece nos lados da tela, onde a borda
## sobe em diagonal. Tampo e face se prolongam "extend_px"
## além das quinas (só desenho), para a tela mostrar parede, e não massa, quando
## a regra "herói primeiro" da câmera passa do limite.
##
## Ficam por cima dos personagens e abaixo dos efeitos de combate. Onde cobrem o
## herói, um aviso de golpe, um inimigo ou um projétil, abrem um buraco suave
## (shader front_wall_fade, até 8 buracos, por prioridade, cada um abre e fecha
## em "open_seconds"). Só quem cruza a faixa da parede na tela ganha buraco.
## Números no bloco "interior" do kit (assets/data/scenery_kits.json).
##
## Na cena de subida o nó desce com o cenário (position); na sala que chega ele
## fica invisível até o piso encaixar e aparece em "appear_seconds".

const SHADER: Shader = preload("res://src/shaders/front_wall_fade.gdshader")
const MAX_HOLES: int = 8

var _material: ShaderMaterial = null
var _size: Vector2 = Vector2.ZERO
var _cut: float = 160.0
var _max: int = MAX_HOLES
var _pad: float = 24.0
var _open_speed: float = 1.0 / 0.12
var _appear_speed: float = 4.0
var _cap_drop: float = 68.0
# Quanto da face a câmera pode mostrar abaixo do tampo (limite da frente) e
# altura total da face desenhada (a arte inteira).
var _face_view: float = 100.0
var _face_h: float = 448.0
# Buracos vivos: id -> {"center", "radii", "open" (0 a 1), "seen" (este quadro)}.
var _holes: Dictionary = {}


## Monta tampo, face e tinta da frente para uma sala de size U. cfg é o bloco
## "interior" do kit; surface é a textura de reserva (a parede lisa do kit).
func setup(cfg: Dictionary, size: Vector2, kit: String, surface: Texture2D) -> void:
	_size = size
	var front: Dictionary = cfg.get("front_wall", {})
	var holes: Dictionary = cfg.get("holes", {})
	_cut = clampf(GameData.num(front, "cut_px", 160.0), 128.0, 192.0)
	_max = clampi(int(GameData.num(holes, "max", 8.0)), 0, MAX_HOLES)
	_pad = GameData.num(holes, "pad_px", 24.0)
	_open_speed = 1.0 / maxf(GameData.num(holes, "open_seconds", 0.12), 0.01)
	_appear_speed = 1.0 / maxf(GameData.num(front, "appear_seconds", 0.25), 0.01)
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("min_alpha", GameData.num(holes, "min_alpha", 0.22))
	_material.set_shader_parameter("softness", GameData.num(holes, "softness", 0.35))
	_send([])
	# Espessura do tampo em U de parede (cap_u, padrão 1,5 = os 96 px da arte de
	# tampo a 64 px por U). Uma faixa de T U ao longo da borda tem T * 2 * AXIS_PX.y
	# px na vertical e T * 2 * AXIS_PX.y * cos(26,6°) na perpendicular.
	var thick: float = clampf(GameData.num(front, "cap_u", 1.5), 1.0, 2.0)
	_cap_drop = thick * 2.0 * Iso.AXIS_PX.y
	_face_view = GameData.num(front, "face_view_px", 100.0)
	var extend: float = GameData.num(front, "extend_px", 800.0) / Iso.AXIS_PX.x
	var lift: Vector2 = Vector2(0.0, -_cut)
	var w: float = size.x
	var d: float = size.y
	var i0: Vector2 = Iso.to_screen(Vector2(-extend, d)) + lift
	var i1: Vector2 = Iso.to_screen(size) + lift
	var j1: Vector2 = Iso.to_screen(Vector2(w, -extend)) + lift
	var o0: Vector2 = Iso.to_screen(Vector2(-extend, d + thick)) + lift
	var o1: Vector2 = Iso.to_screen(size + Vector2(thick, thick)) + lift
	var p1: Vector2 = Iso.to_screen(Vector2(w + thick, -extend)) + lift
	var right_factor: float = GameData.num(front, "right_factor", 0.78)
	var bottom: float = Iso.to_screen(size).y + GameData.num(cfg.get("mass", {}), "bottom_px", 1000.0)
	# Face de fora. Com a arte da face (o degradê até a tinta já vem nela), o topo
	# fica na linha do corte (face_top_px abaixo dela, padrão 0) e o tampo cobre
	# o começo; sem a arte, vale a textura lisa da parede, que a engine escurece
	# até a tinta em face_fade_px.
	var art: Texture2D = RoomKit.texture(kit, str(front.get("face_piece", "")))
	var plain: bool = art == null
	var face: Texture2D = surface if plain else art
	_face_h = GameData.num(front, "face_fade_px", 100.0) if plain or face == null else float(face.get_height())
	var lit: float = GameData.num(front, "face_brightness", 1.0) * (0.5 if plain else 1.0)
	var face_top: Color = Color(lit, lit, minf(lit * 1.05, 1.0))
	var face_right: Color = face_top * right_factor
	face_right.a = 1.0
	var foot: Color = Palette.INK if plain else face_top
	var foot_right: Color = Palette.INK if plain else face_right
	var top: Vector2 = Vector2(0.0, -_cap_drop + GameData.num(front, "face_top_px", 0.0))
	var t0: Vector2 = o0 + top
	var t1: Vector2 = o1 + top
	var t2: Vector2 = p1 + top
	var fall: Vector2 = Vector2(0.0, _face_h)
	# Tinta abaixo da face, até o fim da massa.
	var ink_left: Polygon2D = _polygon([t0 + fall - Vector2(0.0, 1.0), t1 + fall - Vector2(0.0, 1.0),
			Vector2(t1.x, bottom), Vector2(t0.x, bottom)], null, [], [Palette.INK, Palette.INK, Palette.INK, Palette.INK])
	ink_left.name = "InkLeft"
	var ink_right: Polygon2D = _polygon([t1 + fall - Vector2(0.0, 1.0), t2 + fall - Vector2(0.0, 1.0),
			Vector2(t2.x, bottom), Vector2(t1.x, bottom)], null, [], [Palette.INK, Palette.INK, Palette.INK, Palette.INK])
	ink_right.name = "InkRight"
	var to_art: float = Iso.UNIT_PX / Iso.AXIS_PX.x
	var left_face: Array = [t0, t1, t1 + fall, t0 + fall]
	var right_face: Array = [t1, t2, t2 + fall, t1 + fall]
	_polygon(left_face, face, _wall_uv(left_face, t1, 0.5, to_art), [face_top, face_top, foot, foot]).name = "FaceLeft"
	_polygon(right_face, face, _wall_uv(right_face, t1, -0.5, to_art),
			[face_right, face_right, foot_right, foot_right]).name = "FaceRight"
	# Tampo: o topo da parede visto de cima, com a arte projetada no chão (64 px da
	# arte por U nos dois sentidos) e o friso de latão na beira de dentro (v = 0).
	var cap: Texture2D = RoomKit.texture(kit, str(front.get("cap_piece", "")))
	var tone: float = GameData.num(front, "cap_tone", 1.0)
	var cap_tone: Color = Color(tone, tone, tone)
	var cap_h: float = 96.0
	if cap == null:
		cap = surface
		var shade: float = GameData.num(front, "cap_brightness", 0.62)
		cap_tone = Color(shade, shade, shade).lerp(Color(str(front.get("cap_color", "3a4478"))), 0.5)
	if cap != null:
		cap_h = float(cap.get_height())
	var along: float = cap_h / thick
	var cap_right: Color = cap_tone * right_factor
	cap_right.a = 1.0
	_polygon([i0, i1, o1, o0], cap, [Vector2(-extend * along, 0.0), Vector2(w * along, 0.0),
			Vector2((w + thick) * along, cap_h), Vector2(-extend * along, cap_h)],
			[cap_tone, cap_tone, cap_tone, cap_tone]).name = "CapLeft"
	_polygon([i1, j1, p1, o1], cap, [Vector2(0.0, 0.0), Vector2((d + extend) * along, 0.0),
			Vector2((d + extend) * along, cap_h), Vector2(-thick * along, cap_h)],
			[cap_right, cap_right, cap_right, cap_right]).name = "CapRight"
	_line([o0, o1, p1], Palette.INK, 2.0)
	_line([o1, o1 + Vector2(0.0, _face_view * 0.6)], Palette.alpha(Palette.INK, 0.8), 2.0)
	# Quinas em pé nos cantos da esquerda e da direita, onde a parede do fundo
	# encontra a da frente (cada uma conta como peça no cenário).
	var corner: Texture2D = RoomKit.texture(kit, str(front.get("corner_piece", "")))
	if corner != null:
		var pivot: Vector2 = GameData.vec2(front, "corner_pivot_px", Vector2(64.0, 476.0))
		var ends: Array[Vector2] = [Vector2(-thick * 0.5, size.y + thick * 0.5),
				Vector2(size.x + thick * 0.5, -thick * 0.5)]
		for i: int in ends.size():
			var post: Sprite2D = Sprite2D.new()
			post.name = "Quina%d" % i
			post.texture = corner
			post.centered = false
			post.offset = -pivot
			post.position = Iso.to_screen(ends[i])
			post.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if i == 1:
				post.self_modulate = Color(right_factor, right_factor, right_factor)
			post.material = _material
			add_child(post)


## Onde acaba a faixa da parede da frente (tampo + face escura), em px abaixo da
## linha do chão da borda (negativo = acima dela). A câmera não desce além disso.
func band_end_px() -> float:
	return -_cut + _cap_drop + _face_view


## Quem a parede deve deixar ver neste quadro, já em ordem de prioridade:
## cada item {"id", "rect"} com o retângulo da figura ou do aviso em px do mundo.
func watch(items: Array[Dictionary], delta: float) -> void:
	for key: Variant in _holes:
		var hole: Dictionary = _holes[key]
		hole["seen"] = false
	var taken: int = 0
	for item: Dictionary in items:
		if taken >= _max:
			break
		var area: Rect2 = item["rect"]
		if not crosses(area):
			continue
		taken += 1
		var hole: Dictionary = _holes.get(item["id"], {"open": 0.0})
		hole["center"] = area.get_center()
		hole["radii"] = area.size * 0.5 + Vector2(_pad, _pad)
		hole["seen"] = true
		_holes[item["id"]] = hole
	var list: Array[Vector4] = []
	for key: Variant in _holes.keys():
		var hole: Dictionary = _holes[key]
		var opening: float = float(hole["open"])
		opening = move_toward(opening, 1.0 if bool(hole["seen"]) else 0.0, _open_speed * delta)
		hole["open"] = opening
		if opening <= 0.0 and not bool(hole["seen"]):
			_holes.erase(key)
			continue
		if list.size() < MAX_HOLES:
			var center: Vector2 = hole["center"]
			var radii: Vector2 = hole["radii"]
			list.append(Vector4(center.x, center.y, radii.x * opening, radii.y * opening))
	_send(list)


## Buracos abertos agora (para os testes e a conta do orçamento).
func hole_count() -> int:
	return int(_material.get_shader_parameter("hole_count"))


## Verdadeiro se o retângulo (px do mundo) cruza a faixa das paredes da frente
## na tela: algum canto de baixo dele fica abaixo da beira de dentro do tampo.
func crosses(area: Rect2) -> bool:
	var shift: Vector2 = global_position
	for corner: Vector2 in [area.end, Vector2(area.position.x, area.end.y)]:
		if corner.y > _inner_edge_y(corner.x - shift.x) + shift.y:
			return true
	return false


## Na chegada da cena de subida: some e volta (shown) com "appear_seconds".
func fade_towards(shown: bool, delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if shown else 0.0, _appear_speed * delta)
	visible = modulate.a > 0.001


# Altura (y, px local) da beira de dentro do tampo na coluna x da tela: a menor
# das duas retas (ao longo de gx em gy = fundo; ao longo de gy em gx = largura).
func _inner_edge_y(x: float) -> float:
	var half: float = Iso.AXIS_PX.y / Iso.AXIS_PX.x
	var along_gx: float = x * half + 2.0 * _size.y * Iso.AXIS_PX.y
	var along_gy: float = 2.0 * _size.x * Iso.AXIS_PX.y - x * half
	return minf(along_gx, along_gy) - _cut


func _send(list: Array[Vector4]) -> void:
	var count: int = list.size()
	var packed: Array[Vector4] = list.duplicate()
	while packed.size() < MAX_HOLES:
		packed.append(Vector4.ZERO)
	_material.set_shader_parameter("holes", packed)
	_material.set_shader_parameter("hole_count", count)


# Polígono com cor por vértice e, se houver arte, uv em px da textura (uvs
# vazio = uv igual aos px do mundo). Devolve o nó, já filho deste.
func _polygon(points: Array, art: Texture2D, uvs: Array, colors: Array) -> Polygon2D:
	var shape: Polygon2D = Polygon2D.new()
	shape.polygon = PackedVector2Array(points)
	shape.vertex_colors = PackedColorArray(colors)
	if art != null:
		shape.texture = art
		shape.uv = PackedVector2Array(uvs if not uvs.is_empty() else points)
		shape.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		shape.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shape.material = _material
	add_child(shape)
	return shape


# uv de uma face em pé, inclinada como a parede: a arte anda na horizontal com
# x (to_art px da arte por px da tela) e a vertical segue a inclinação da borda
# (slope px de y por px de x). origin é o ponto do topo da face onde u = v = 0
# (a quina); a borda de cima fica sempre em v = 0.
func _wall_uv(points: Array, origin: Vector2, slope: float, to_art: float) -> Array:
	var uvs: Array = []
	for value: Variant in points:
		var point: Vector2 = value - origin
		uvs.append(Vector2(point.x * to_art, point.y - point.x * slope))
	return uvs


func _line(points: Array, color: Color, width: float) -> void:
	var line: Line2D = Line2D.new()
	line.points = PackedVector2Array(points)
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_SHARP
	line.material = _material
	add_child(line)
