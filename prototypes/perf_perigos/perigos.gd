extends SceneTree
## PROVA (descartável) do [2] Diretor Técnico, 30/11/2026: quanto custam os
## perigos de sala de design/niveis-esboco.md (peso, placa de mola, vapor, anel do
## sino, esteira, pêndulo) com --vivos=N inimigos vivos. Não é usada pelo jogo e
## não muda nada do jogo: põe desenhos provisórios (texturas lisas do tamanho
## previsto) por cima da sala 1, todos perto do herói (na tela, o pior caso).
##
## --perigos=peso:6,placa:8,vapor:6,sino:1,esteira:4,pendulo:1 (padrão: nenhum)
## --lote: o que é chato no chão (sombras, placas, marcas de vapor, esteiras, faixa
##   do pêndulo, anéis) é desenhado por um nó só; o que é alto continua nó.
## Sem --lote, cada peça é um nó (o jeito simples).
## Mede como prototypes/perf_inimigos/inimigos.gd: tempo de quadro, chamadas de
## desenho e o custo da lógica dos perigos (conta de acerto contra todos).
##   python tools/run_hidden.py --timeout 240 -- --windowed --resolution 1280x720 \
##       -s res://prototypes/perf_perigos/perigos.gd -- --vivos=14 --perigos=sino:1

const WARMUP: int = 120
const BELT_SHADER: String = """
shader_type canvas_item;
void vertex() { UV.x -= TIME * 0.5; }
"""

var _wanted: int = 14
var _frames_wanted: int = 600
var _counts: Dictionary = {}
var _batch: bool = false
var _scenes: Dictionary = {}
var _cfg: Dictionary = {}
var _room: CombatRoom = null
var _frame: int = 0
var _last: int = 0
var _times: Array[float] = []
var _draw: Array[float] = []
var _logic_sum: float = 0.0
var _spawned: int = 0
var _built: bool = false
var _clock: float = 0.0

# Peças: cada uma {"kind", "at" (U), ...nós}.
var _pieces: Array[Dictionary] = []
var _floor_node: FloorBatch = null
var _tex: Dictionary = {}
var _belt_material: ShaderMaterial = null
var _additive: CanvasItemMaterial = null


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--vivos="):
			_wanted = int(arg.trim_prefix("--vivos="))
		elif arg.begins_with("--quadros="):
			_frames_wanted = int(arg.trim_prefix("--quadros="))
		elif arg == "--lote":
			_batch = true
		elif arg.begins_with("--perigos="):
			for part: String in arg.trim_prefix("--perigos=").split(","):
				var pair: PackedStringArray = part.split(":")
				if pair.size() == 2:
					_counts[pair[0]] = int(pair[1])
	_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	var enemies: Dictionary = _cfg.get("enemies", {})
	for id: String in enemies:
		_scenes[id] = load(str(enemies[id].get("scene", "")))
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	process_frame.connect(_tick)


func _tick() -> void:
	_frame += 1
	if _room == null:
		var rooms: Array[Node] = root.find_children("*", "CombatRoom", true, false)
		if rooms.is_empty():
			return
		_room = rooms[0]
	var hero: Hero = _room.hero
	if hero == null:
		return
	hero.health = hero.max_health
	_top_up(hero)
	if not _built and _frame > 10:
		_build(hero)
		_built = true
	var started: int = Time.get_ticks_usec()
	_animate(1.0 / 60.0)
	var logic_ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	var now: int = Time.get_ticks_usec()
	if _frame > WARMUP and _last > 0:
		_times.append(float(now - _last) / 1000.0)
		_draw.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_logic_sum += logic_ms
	_last = now
	if _times.size() >= _frames_wanted:
		_report()


func _top_up(hero: Hero) -> void:
	var world: CombatWorld = _room.world
	var all: Dictionary = _cfg.get("enemies", {})
	while world.enemies.size() < _wanted:
		var id: String = "atirador_ponteiros" if _spawned % 3 == 2 else "corda_curta"
		var enemy: Enemy = (_scenes[id] as PackedScene).instantiate()
		enemy.setup(StringName(id), (all[id] as Dictionary).duplicate(true), 0.1, true)
		var angle: float = TAU * float(_spawned) / 7.3
		var at: Vector2 = hero.ground_pos + Vector2.from_angle(angle) * (3.0 + float(_spawned % 4))
		world.add_enemy(enemy, world.clamp_to_floor(at, enemy.body_radius))
		_spawned += 1


# --- montagem ---------------------------------------------------------------

func _solid(size: Vector2i, color: Color) -> ImageTexture:
	var image: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(color)
	# Borda transparente: o recorte conta como numa arte de verdade.
	for x: int in size.x:
		image.set_pixel(x, 0, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)


func _build(hero: Hero) -> void:
	var world: CombatWorld = _room.world
	_tex = {
		"weight": _solid(Vector2i(192, 256), Color(0.35, 0.3, 0.25)),
		"plate": _solid(Vector2i(128, 128), Color(0.6, 0.5, 0.2)),
		"vent": _solid(Vector2i(128, 128), Color(0.3, 0.3, 0.3)),
		"puff": _solid(Vector2i(32, 32), Color(1, 1, 1, 0.3)),
		"bell": _solid(Vector2i(384, 384), Color(0.7, 0.55, 0.2)),
		"belt": _solid(Vector2i(64, 64), Color(0.4, 0.35, 0.3)),
		"bob": _solid(Vector2i(512, 512), Color(0.5, 0.45, 0.35)),
	}
	_belt_material = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = BELT_SHADER
	_belt_material.shader = shader
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var decals: Node2D = world._decals
	var actors: Node2D = world._actors
	if _batch:
		_floor_node = FloorBatch.new()
		_floor_node.owner_script = self
		decals.add_child(_floor_node)
	var center: Vector2 = hero.ground_pos
	var n: int = 0
	for kind: String in ["peso", "placa", "vapor", "sino", "esteira", "pendulo"]:
		for i: int in int(_counts.get(kind, 0)):
			var angle: float = TAU * float(n) / 9.7
			var at: Vector2 = world.clamp_to_floor(center + Vector2.from_angle(angle) * (2.0 + float(n % 5)), 1.0)
			var piece: Dictionary = {"kind": kind, "at": at, "phase": float(n) * 0.37}
			_make_piece(piece, decals, actors)
			_pieces.append(piece)
			n += 1


func _make_piece(piece: Dictionary, decals: Node2D, actors: Node2D) -> void:
	var at: Vector2 = piece["at"]
	match str(piece["kind"]):
		"peso":
			if not _batch:
				var shadow: Polygon2D = Polygon2D.new()
				shadow.polygon = Iso.circle_points(at, 1.6, 24)
				shadow.color = Color(0, 0, 0, 0.35)
				decals.add_child(shadow)
			var holder: Node2D = Node2D.new()
			holder.position = Iso.to_screen(at)
			var sprite: Sprite2D = Sprite2D.new()
			sprite.texture = _tex["weight"]
			sprite.offset = Vector2(0, -128)
			holder.add_child(sprite)
			var chain: Line2D = Line2D.new()
			chain.width = 10.0
			chain.default_color = Color(0.25, 0.22, 0.2)
			holder.add_child(chain)
			actors.add_child(holder)
			piece["sprite"] = sprite
			piece["chain"] = chain
		"placa", "vapor":
			if not _batch:
				var mark: Sprite2D = Sprite2D.new()
				mark.texture = _tex["plate" if piece["kind"] == "placa" else "vent"]
				mark.centered = false
				mark.transform = Iso.floor_transform(at - Vector2(1.0, 1.0))
				decals.add_child(mark)
			if piece["kind"] == "vapor":
				var puffs: CPUParticles2D = CPUParticles2D.new()
				puffs.amount = 16
				puffs.lifetime = 1.2
				puffs.texture = _tex["puff"]
				puffs.direction = Vector2(0, -1)
				puffs.spread = 20.0
				puffs.initial_velocity_min = 80.0
				puffs.initial_velocity_max = 140.0
				puffs.gravity = Vector2.ZERO
				puffs.scale_amount_min = 1.0
				puffs.scale_amount_max = 3.0
				puffs.position = Iso.to_screen(at)
				actors.add_child(puffs)
		"sino":
			var bell: Sprite2D = Sprite2D.new()
			bell.texture = _tex["bell"]
			bell.position = Iso.to_screen(at) + Vector2(0, -420)
			actors.add_child(bell)
			if not _batch:
				var ring: RingNode = RingNode.new()
				ring.center = at
				ring.material = _additive
				decals.add_child(ring)
				piece["ring"] = ring
		"esteira":
			if not _batch:
				var belt: Polygon2D = Polygon2D.new()
				var area: Rect2 = Rect2(at - Vector2(3.0, 1.0), Vector2(6.0, 2.0))
				belt.polygon = RoomScenery.ground_quad(area)
				belt.uv = PackedVector2Array([Vector2(0, 0), Vector2(384, 0), Vector2(384, 128), Vector2(0, 128)])
				belt.texture = _tex["belt"]
				belt.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
				belt.material = _belt_material
				decals.add_child(belt)
		"pendulo":
			if not _batch:
				var band: Polygon2D = Polygon2D.new()
				band.polygon = Iso.strip_points(at - Vector2(15.0, 0.0), Vector2(1.0, 0.0), 30.0, 1.5)
				band.color = Color(0, 0, 0, 0.3)
				decals.add_child(band)
			var holder_p: Node2D = Node2D.new()
			holder_p.position = Iso.to_screen(at)
			var rod: Line2D = Line2D.new()
			rod.width = 40.0
			rod.default_color = Color(0.3, 0.28, 0.25)
			holder_p.add_child(rod)
			var bob: Sprite2D = Sprite2D.new()
			bob.texture = _tex["bob"]
			holder_p.add_child(bob)
			actors.add_child(holder_p)
			piece["rod"] = rod
			piece["bob"] = bob


# --- animação e lógica (no jogo: relógio `cenario`) ----------------------------

func _animate(delta: float) -> void:
	_clock += delta
	if _pieces.is_empty():
		return
	var world: CombatWorld = _room.world
	var bodies: Array[Vector2] = [_room.hero.ground_pos]
	for enemy: Enemy in world.enemies:
		bodies.append(enemy.ground_pos)
	var touched: int = 0
	for piece: Dictionary in _pieces:
		var t: float = _clock + float(piece["phase"])
		var at: Vector2 = piece["at"]
		var reach: float = 1.6
		match str(piece["kind"]):
			"peso":
				var height: float = 300.0 * absf(sin(t * 0.8))
				(piece["sprite"] as Sprite2D).position = Vector2(0, -height)
				(piece["chain"] as Line2D).points = PackedVector2Array([Vector2(0, -height - 250), Vector2(0, -height - 1100)])
			"sino":
				var radius: float = fmod(t * 15.0, 30.0)
				piece["radius"] = radius
				if piece.has("ring"):
					(piece["ring"] as RingNode).radius = radius
					(piece["ring"] as RingNode).queue_redraw()
				reach = radius
			"pendulo":
				var swing: float = sin(t * PI / 3.0)
				var tip: Vector2 = Iso.to_screen(Vector2(swing * 14.0, 0.0)) + Vector2(0, -250)
				(piece["rod"] as Line2D).points = PackedVector2Array([Vector2(0, -1600), tip])
				(piece["bob"] as Sprite2D).position = tip
				piece["swing"] = swing
		# Conta de acerto contra todos os corpos (o que a lógica de verdade faz).
		for body: Vector2 in bodies:
			if body.distance_squared_to(at) <= reach * reach:
				touched += 1
	if _floor_node != null:
		_floor_node.queue_redraw()


func _draw_floor(canvas: Node2D) -> void:
	for piece: Dictionary in _pieces:
		var at: Vector2 = piece["at"]
		match str(piece["kind"]):
			"peso":
				canvas.draw_colored_polygon(Iso.circle_points(at, 1.6, 24), Color(0, 0, 0, 0.35))
			"placa", "vapor":
				canvas.draw_set_transform_matrix(Iso.floor_transform(at - Vector2(1.0, 1.0)))
				canvas.draw_texture(_tex["plate" if piece["kind"] == "placa" else "vent"], Vector2.ZERO)
				canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
			"esteira":
				var area: Rect2 = Rect2(at - Vector2(3.0, 1.0), Vector2(6.0, 2.0))
				var shift: float = fmod(_clock * 32.0, 64.0)
				var uvs: PackedVector2Array = PackedVector2Array([Vector2(shift, 0), Vector2(384 + shift, 0),
						Vector2(384 + shift, 128), Vector2(shift, 128)])
				for i: int in uvs.size():
					uvs[i] = uvs[i] / 64.0
				canvas.draw_polygon(RoomScenery.ground_quad(area), PackedColorArray([Color.WHITE]), uvs, _tex["belt"])
			"pendulo":
				canvas.draw_colored_polygon(Iso.strip_points(at - Vector2(15.0, 0.0), Vector2(1.0, 0.0), 30.0, 1.5), Color(0, 0, 0, 0.3))
			"sino":
				canvas.draw_polyline(Iso.circle_points(at, float(piece.get("radius", 0.0)), 64), Color(1.0, 0.85, 0.5, 0.8), 12.0, true)


class FloorBatch:
	extends Node2D
	var owner_script: Object = null

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _draw() -> void:
		owner_script._draw_floor(self)


class RingNode:
	extends Node2D
	var center: Vector2 = Vector2.ZERO
	var radius: float = 0.0

	func _draw() -> void:
		if radius > 0.1:
			draw_polyline(Iso.circle_points(center, radius, 64), Color(1.0, 0.85, 0.5, 0.8), 12.0, true)


func _report() -> void:
	var sorted: Array[float] = _times.duplicate()
	sorted.sort()
	var n: float = float(_times.size())
	var total: float = 0.0
	for t: float in _times:
		total += t
	var draw_total: float = 0.0
	var draw_max: float = 0.0
	for d: float in _draw:
		draw_total += d
		draw_max = maxf(draw_max, d)
	print("[perigos] vivos=%d perigos=%s lote=%s driver=%s quadros=%d: média %.2f ms, 99%% %.2f ms, pior %.2f ms; chamadas média %.0f, máximo %.0f; lógica %.3f ms/quadro" % [
			_wanted, str(_counts), str(_batch), RenderingServer.get_current_rendering_driver_name(), _times.size(),
			total / n, sorted[int(n * 0.99) - 1], sorted[-1], draw_total / n, draw_max, _logic_sum / n])
	quit(0)
