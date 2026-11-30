extends Node2D
## Prova: sala fechada (paredes do fundo altas, paredes da frente cortadas com
## massa escura embaixo) e buracos na parede da frente sobre os personagens.

const W: float = 44.0
const D: float = 30.0
const CUT_PX: float = 160.0
const THICK_U: float = 1.5
const WALL_PX: float = 1280.0
var holes_on: bool = true
var frame: int = 0
var chars: Array[Vector2] = [Vector2(14.0, 28.6), Vector2(20.0, 28.2), Vector2(9.0, 25.5), Vector2(30.0, 27.0), Vector2(42.8, 20.0)]
var front_mat: ShaderMaterial

func iso(g: Vector2) -> Vector2:
	return Vector2((g.x - g.y) * 45.2548, (g.x + g.y) * 22.6274)

func poly(points: PackedVector2Array, tex: Texture2D, uvs: PackedVector2Array, color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = points
	p.color = color
	if tex != null:
		p.texture = tex
		p.uv = uvs
		p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(p)
	return p

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--no-holes":
			holes_on = false
	var parede: Texture2D = load("res://parede.png")
	var piso: Texture2D = load("res://piso.png")
	# 1. massa do prédio (poché): um retângulo grande atrás de tudo.
	var box := Rect2(iso(Vector2(0, D)).x - 1400, -WALL_PX - 600, iso(Vector2(W, 0)).x - iso(Vector2(0, D)).x + 2800, iso(Vector2(W, D)).y + WALL_PX + 1400)
	var bp := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	poly(bp, parede, bp, Color(0.16, 0.16, 0.22))
	# 2. paredes do fundo, altas.
	for along_gx in [true, false]:
		var L: float = W if along_gx else D
		var a: Vector2 = iso(Vector2.ZERO)
		var b: Vector2 = iso(Vector2(L, 0) if along_gx else Vector2(0, L))
		var up := Vector2(0, -WALL_PX)
		var shade: float = 1.0 if along_gx else 0.75
		poly(PackedVector2Array([a, b, b + up, a + up]), parede,
			PackedVector2Array([Vector2(0, WALL_PX), Vector2(L * 64, WALL_PX), Vector2(L * 64, 0), Vector2(0, 0)]), Color(shade, shade, shade))
		# escurece até a tinta no alto
		var g := Polygon2D.new()
		g.polygon = PackedVector2Array([a + Vector2(0, -330), b + Vector2(0, -330), b + up, a + up])
		g.vertex_colors = PackedColorArray([Color(0.04, 0.05, 0.09, 0), Color(0.04, 0.05, 0.09, 0), Color(0.04, 0.05, 0.09, 1), Color(0.04, 0.05, 0.09, 1)])
		add_child(g)
	# 3. piso
	var fp := PackedVector2Array([iso(Vector2(0, 0)), iso(Vector2(W, 0)), iso(Vector2(W, D)), iso(Vector2(0, D))])
	poly(fp, piso, PackedVector2Array([Vector2(0, 0), Vector2(W * 64, 0), Vector2(W * 64, D * 64), Vector2(0, D * 64)]), Color(0.86, 0.9, 1.0))
	# 4. personagens (placeholders): corpo 70×150 px, pivô nos pés.
	for i in chars.size():
		var f: Vector2 = iso(chars[i])
		var c := Color(0.95, 0.85, 0.3) if i == 0 else Color(0.85, 0.25, 0.25)
		poly(PackedVector2Array([f + Vector2(-35, 0), f + Vector2(35, 0), f + Vector2(35, -150), f + Vector2(-35, -150)]), null, PackedVector2Array(), c)
	# 5. paredes da frente cortadas: tampo (corte) e massa descendo, com o shader.
	var shader: Shader = load("res://front_wall_fade.gdshader")
	front_mat = ShaderMaterial.new()
	front_mat.shader = shader
	var cut := Vector2(0, -CUT_PX)
	var low := Vector2(0, box.end.y)
	# parede ao longo de gx em gy = D (desce para a direita, embaixo à esquerda)
	var i0: Vector2 = iso(Vector2(0, D)) + cut
	var i1: Vector2 = iso(Vector2(W, D)) + cut
	var o0: Vector2 = iso(Vector2(-THICK_U, D + THICK_U)) + cut
	var o1: Vector2 = iso(Vector2(W + THICK_U, D + THICK_U)) + cut
	var j1: Vector2 = iso(Vector2(W, 0)) + cut
	var p1: Vector2 = iso(Vector2(W + THICK_U, -THICK_U)) + cut
	var cap := poly(PackedVector2Array([i0, i1, j1, p1, o1, o0]), parede, PackedVector2Array([Vector2(0, 0), Vector2(1400, 0), Vector2(2800, 0), Vector2(2800, 60), Vector2(1400, 60), Vector2(0, 60)]), Color(0.55, 0.45, 0.3))
	cap.material = front_mat
	var mass := poly(PackedVector2Array([o0, o1, p1, Vector2(p1.x + 1400, p1.y), Vector2(p1.x + 1400, box.end.y), Vector2(o0.x - 1400, box.end.y), Vector2(o0.x - 1400, o0.y)]), parede,
		PackedVector2Array([o0, o1, p1, Vector2(p1.x + 1400, p1.y), Vector2(p1.x + 1400, box.end.y), Vector2(o0.x - 1400, box.end.y), Vector2(o0.x - 1400, o0.y)]), Color(0.12, 0.12, 0.17))
	mass.material = front_mat
	var cam := Camera2D.new()
	cam.position = iso(Vector2(14, 23)) - Vector2(0, 72)
	add_child(cam)
	cam.make_current()

func _process(_d: float) -> void:
	frame += 1
	var list: Array = []
	if holes_on:
		for g in chars:
			var f: Vector2 = iso(g)
			list.append(Vector4(f.x, f.y - 75.0, 110.0, 130.0))
	while list.size() < 8:
		list.append(Vector4.ZERO)
	front_mat.set_shader_parameter("holes", list)
	front_mat.set_shader_parameter("hole_count", chars.size() if holes_on else 0)
	if frame == 60:
		print("draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" objects=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			" driver=", RenderingServer.get_current_rendering_driver_name(), " holes=", holes_on)
