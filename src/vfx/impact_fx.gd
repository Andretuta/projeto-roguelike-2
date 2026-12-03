class_name ImpactFx
extends Node2D
## Peso do golpe ao bater e ao apanhar ([2] Artista Técnico, 02/12/2026, pedido do usuário pelo chefe 4c506df4;
## regras do Diretor de Arte em design/direcao-de-arte.md, seção 9, "Impacto").
## Só imagem e câmera: não muda dano, alcance, tempos do golpe nem invulnerabilidade. Escuta os sinais
## que já existem (Actor.damaged, CombatWorld.enemy_added/enemy_died); o mundo só chama tick, time_scale e draw_ground.
##   - ao bater: soco de zoom e empurrão da câmera na direção do golpe, inimigo achata e inclina 2 quadros,
##     lascas marfim e latão, onda de choque no chão (golpe forte e morte), fundo escurece (golpe forte e morte),
##     pausa maior no golpe 3 e na morte e câmera lenta curta quando cai o último inimigo da onda;
##   - ao apanhar: soco de zoom, empurrão, tranco do herói e vinheta vermelha fina nas bordas.
## Números em assets/data/vfx_jam.json, bloco "impacto"; cada parte tem "enabled", e "escala_movimento"
## (0 a 1) multiplica zoom, empurrão e tremor, para uma futura opção "reduzir tremor".
## A pausa, o tremor e o piscar de antes ficam no combat_hero.json ("hit_feedback").

const VFX_PATH: String = "res://assets/data/vfx_jam.json"
const MAX_CHIPS: int = 120
const MAX_RINGS: int = 12
const GRAVITY_PX: float = 900.0
const IVORY: Color = Color("f4ead5")
const CYAN: Color = Color("3fe0e8")

## Testes e capturas "antes": true desliga o ImpactFx inteiro (create devolve null).
static var force_off: bool = false
## Custo do último tick + desenho, em microssegundos (capturas de custo).
static var cost_usec: int = 0
static var _cache: Dictionary = {}

var cfg: Dictionary = {}
var _world: CombatWorld = null
var _hero: Hero = null
## Sorteios num fluxo próprio: efeito visual nunca gasta o randf() global, que é o da luta.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _chips: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _bodies: Dictionary = {}  # id do nó -> {node, age, hold, back, squash, lean}
var _dark_age: float = -1.0
var _dark_alpha: float = 0.0
var _vignette_age: float = -1.0
var _slow_left: float = 0.0
var _kill_by_hero: bool = false
var _vignette_layer: CanvasLayer = null
var _vignette: _Vignette = null
var _drawn_chips: bool = false


## Vinheta vermelha da tela (CanvasLayer acima do mundo, abaixo do HUD).
class _Vignette:
	extends Node2D
	var owner_fx: ImpactFx = null

	func _draw() -> void:
		if owner_fx != null:
			owner_fx._draw_vignette(self)


## O bloco "impacto" do vfx_jam.json (guardado), ou {} se não houver.
static func load_cfg() -> Dictionary:
	if _cache.is_empty():
		_cache = {"impacto": GameData.load_json(VFX_PATH).get("impacto", {})}
	return _cache["impacto"]


static func create() -> ImpactFx:
	if force_off:
		return null
	var block: Dictionary = load_cfg()
	if block.is_empty() or not bool(block.get("enabled", true)):
		return null
	var fx: ImpactFx = ImpactFx.new()
	fx.name = "ImpactFx"
	fx.cfg = block
	fx._rng.seed = 4242
	if fx._on("vinheta"):
		fx._vignette_layer = CanvasLayer.new()
		fx._vignette_layer.name = "Vinheta"
		fx._vignette_layer.layer = int(GameData.num(fx._part("vinheta"), "camada", 10.0))
		fx._vignette = _Vignette.new()
		fx._vignette.owner_fx = fx
		fx._vignette.visible = false
		fx._vignette_layer.add_child(fx._vignette)
		fx.add_child(fx._vignette_layer)
	return fx


func _part(key: String) -> Dictionary:
	return cfg.get(key, {})


func _on(key: String) -> bool:
	return bool(_part(key).get("enabled", false))


func _motion() -> float:
	return clampf(GameData.num(cfg, "escala_movimento", 1.0), 0.0, 1.0)


## Liga aos sinais do mundo e do herói. Chamado pelo CombatFx.watch_hero (o fx é novo a cada sala).
func attach(world: CombatWorld, hero: Hero) -> void:
	_world = world
	_hero = hero
	if world != null:
		if not world.enemy_added.is_connected(_watch_enemy):
			world.enemy_added.connect(_watch_enemy)
		if not world.enemy_died.is_connected(_on_enemy_died):
			world.enemy_died.connect(_on_enemy_died)
		for enemy: Enemy in world.enemies:
			_watch_enemy(enemy)
		if world.camera != null:
			world.camera.set_impact_limits(_motion(), GameData.num(cfg, "teto_tremor_px", 8.0))
	if hero != null and not hero.damaged.is_connected(_on_hero_damaged):
		hero.damaged.connect(_on_hero_damaged)


func _watch_enemy(enemy: Enemy) -> void:
	if enemy != null and not enemy.damaged.is_connected(_on_enemy_damaged):
		enemy.damaged.connect(_on_enemy_damaged)


func _stopped() -> bool:
	return _world != null and _world.time_stop != null and _world.time_stop.is_stopped()


func _camera() -> RoomCamera:
	return _world.camera if _world != null else null


# Rumo na tela de um rumo no chão (unitário; zero se não houver).
static func _screen_dir(ground_dir: Vector2) -> Vector2:
	if ground_dir.length_squared() < 0.0001:
		return Vector2.ZERO
	return Iso.ground_dir_to_screen(ground_dir).normalized()


func _on_enemy_damaged(actor: Actor, strike: Strike) -> void:
	if strike == null or not (strike.kind == Strike.KIND_ATTACK or strike.kind == Strike.KIND_SPECIAL):
		return  # ferrugem, projéteis e o resto não sacodem a tela
	var kill: bool = actor.health <= 0.0
	var heavy: bool = strike.heavy
	var push: Vector2 = _screen_dir(strike.push_direction(actor.ground_pos))
	var aim: Vector2 = _screen_dir(strike.direction) if strike.shape == Strike.Shape.ARC else push
	if _on("inimigo"):
		var body: Dictionary = _part("inimigo")
		_squash(actor, push, GameData.num(body, "achata_forte" if heavy or kill else "achata", 0.08), body)
	if _on("lascas"):
		_add_chips(actor.position - Vector2(0.0, actor.center_height_px()), push, heavy or kill)
	if _on("onda") and (heavy or kill or not bool(_part("onda").get("so_forte", true))):
		_add_ring(actor.ground_pos, heavy or kill)
	if _on("poeira") and (heavy or kill) and _world != null and _world.fx != null and _world.fx.sprites != null:
		_world.fx.sprites.add_dust(actor.ground_pos, strike.push_direction(actor.ground_pos),
				GameData.num(_part("poeira"), "forca", 0.8))
	if _stopped():
		return
	var cam: Dictionary = _part("camera")
	var camera: RoomCamera = _camera()
	if _on("camera") and camera != null:
		var zoom_key: String = "zoom_morte" if kill else ("zoom_forte" if heavy else "zoom_leve")
		camera.punch(GameData.num(cam, zoom_key), GameData.num(cam, "zoom_entra_s", 0.03), GameData.num(cam, "zoom_sai_s", 0.14))
		var kick_px: float = GameData.num(cam, "empurrao_forte_px" if heavy or kill else "empurrao_leve_px")
		camera.kick(aim * kick_px, GameData.num(cam, "empurrao_s", 0.12))
	if _on("fundo_escuro") and (heavy or kill):
		_dark_age = 0.0
		_dark_alpha = GameData.num(_part("fundo_escuro"), "alfa_morte" if kill else "alfa", 0.22)
	if heavy and strike.kind == Strike.KIND_ATTACK and not strike.is_echo and _on("parada_golpe3") and _world != null:
		_world.request_hitstop(GameData.num(_part("parada_golpe3"), "s", 0.1))
	if kill:
		_kill_by_hero = true
		if _on("parada_morte") and _world != null:
			_world.request_hitstop(GameData.num(_part("parada_morte"), "s", 0.11))


func _on_enemy_died(_enemy: Enemy) -> void:
	var by_hero: bool = _kill_by_hero
	_kill_by_hero = false
	if not by_hero or not _on("camera_lenta") or _world == null or _stopped():
		return
	if _world.enemies.is_empty():
		_slow_left = GameData.num(_part("camera_lenta"), "s", 0.35)


func _on_hero_damaged(actor: Actor, strike: Strike) -> void:
	var push: Vector2 = Vector2.ZERO
	if strike != null:
		push = _screen_dir(strike.push_direction(actor.ground_pos))
	if _on("heroi"):
		var body: Dictionary = _part("heroi")
		_squash(actor, push, GameData.num(body, "achata", 0.06), body)
	if _on("vinheta"):
		_vignette_age = 0.0
		if _vignette != null:
			_vignette.visible = true
	var cam: Dictionary = _part("camera")
	var camera: RoomCamera = _camera()
	if _on("camera") and camera != null:
		camera.punch(GameData.num(cam, "zoom_apanha"), GameData.num(cam, "zoom_entra_s", 0.03), GameData.num(cam, "zoom_sai_s", 0.14))
		camera.kick(push * GameData.num(cam, "empurrao_apanha_px"), GameData.num(cam, "empurrao_s", 0.12))


# Achata (mais largo, mais baixo, preso no pé) e inclina para longe do golpe; volta sozinho.
func _squash(actor: Node2D, push: Vector2, amount: float, body: Dictionary) -> void:
	_bodies[actor.get_instance_id()] = {"node": actor, "age": 0.0, "squash": amount,
			"lean": deg_to_rad(GameData.num(body, "inclina_graus", 6.0)) * push.x,
			"hold": GameData.num(body, "segura_s", 0.035), "back": GameData.num(body, "volta_s", 0.07)}


func _add_chips(at: Vector2, push: Vector2, strong: bool) -> void:
	var part: Dictionary = _part("lascas")
	var count: int = int(GameData.num(part, "n_forte" if strong else "n_leve", 6.0))
	var speed: Vector2 = GameData.vec2(part, "velocidade_px", Vector2(260.0, 420.0))
	var length: Vector2 = GameData.vec2(part, "comprimento_px", Vector2(8.0, 16.0))
	var spread: float = deg_to_rad(GameData.num(part, "abertura_graus", 70.0))
	var colors: Array = part.get("cores", ["f4ead5", "f2c94c"])
	var base: Vector2 = push if push != Vector2.ZERO else Vector2.UP
	for i: int in count:
		var dir: Vector2 = base.rotated(_rng.randf_range(-spread, spread))
		dir = (dir + Vector2(0.0, -0.45)).normalized()  # sobem um pouco antes de cair
		_chips.append({"from": at, "vel": dir * _rng.randf_range(speed.x, speed.y), "age": 0.0,
				"time": GameData.num(part, "s", 0.25), "len": _rng.randf_range(length.x, length.y),
				"color": Color(String(colors[i % colors.size()]))})
	if _chips.size() > MAX_CHIPS:
		_chips = _chips.slice(_chips.size() - MAX_CHIPS)


func _add_ring(ground: Vector2, strong: bool) -> void:
	var part: Dictionary = _part("onda")
	var radius: Vector2 = GameData.vec2(part, "raio_u", Vector2(0.3, 1.1))
	_rings.append({"origin": ground, "age": 0.0, "time": GameData.num(part, "s", 0.24),
			"from": radius.x, "to": radius.y * (1.0 if strong else 0.7)})
	if _rings.size() > MAX_RINGS:
		_rings.remove_at(0)


## Escala do tempo da simulação (1 = normal). Menor que 1 só na câmera lenta do último inimigo da onda.
func time_scale() -> float:
	if _slow_left <= 0.0 or _in_hitstop():
		return 1.0  # a pausa do acerto corre no tempo de verdade; a câmera lenta começa depois dela
	var part: Dictionary = _part("camera_lenta")
	var slow: float = clampf(GameData.num(part, "escala", 0.3), 0.05, 1.0)
	var out: float = maxf(GameData.num(part, "sai_s", 0.15), 0.001)
	if _slow_left >= out:
		return slow
	return lerpf(1.0, slow, _slow_left / out)


func _in_hitstop() -> bool:
	return _world != null and _world._hitstop_left > 0.0


## Envelhece tudo no tempo real (a pausa do acerto não congela o efeito; a câmera lenta também não).
func tick(delta: float) -> void:
	var t0: int = Time.get_ticks_usec()
	if not _in_hitstop():
		_slow_left = maxf(0.0, _slow_left - delta)
	_tick_bodies(delta)
	for chip: Dictionary in _chips:
		chip["age"] = float(chip["age"]) + delta
	_chips = _chips.filter(func(c: Dictionary) -> bool: return float(c["age"]) < float(c["time"]))
	for ring: Dictionary in _rings:
		ring["age"] = float(ring["age"]) + delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return float(r["age"]) < float(r["time"]))
	if _dark_age >= 0.0:
		_dark_age += delta
		if _dark_age > _dark_total():
			_dark_age = -1.0
	if _vignette_age >= 0.0:
		_vignette_age += delta
		if _vignette_age > _vignette_total():
			_vignette_age = -1.0
			if _vignette != null:
				_vignette.visible = false
		if _vignette != null:
			_vignette.queue_redraw()
	if not _chips.is_empty() or _drawn_chips:
		queue_redraw()
	cost_usec = Time.get_ticks_usec() - t0


func _tick_bodies(delta: float) -> void:
	for key: int in _bodies.keys():
		var item: Dictionary = _bodies[key]
		var node: Node2D = item["node"]
		if not is_instance_valid(node):
			_bodies.erase(key)
			continue
		item["age"] = float(item["age"]) + delta
		var age: float = float(item["age"])
		var hold: float = float(item["hold"])
		var back: float = maxf(float(item["back"]), 0.001)
		var k: float = 1.0 if age < hold else 1.0 - ease(clampf((age - hold) / back, 0.0, 1.0), 0.5)
		if age >= hold + back:
			node.scale = Vector2.ONE
			node.skew = 0.0
			_bodies.erase(key)
			continue
		var amount: float = float(item["squash"]) * k
		node.scale = Vector2(1.0 + amount, 1.0 - amount)
		node.skew = float(item["lean"]) * k


## Verdadeiro se há algo vivo (testes).
func has_items() -> bool:
	return not _chips.is_empty() or not _rings.is_empty() or not _bodies.is_empty() or _dark_age >= 0.0 \
			or _vignette_age >= 0.0 or _slow_left > 0.0


func _dark_total() -> float:
	var part: Dictionary = _part("fundo_escuro")
	return GameData.num(part, "entra_s", 0.03) + GameData.num(part, "s", 0.22)


func _vignette_total() -> float:
	var part: Dictionary = _part("vinheta")
	return GameData.num(part, "entra_s", 0.04) + GameData.num(part, "sai_s", 0.25)


# Sobe em "entra" e cai suave em "sai": 0 a 1.
static func _envelope(age: float, rise: float, fall: float) -> float:
	if age < rise:
		return age / maxf(rise, 0.001)
	return pow(1.0 - clampf((age - rise) / maxf(fall, 0.001), 0.0, 1.0), 2.0)


## Lascas: por cima dos bonecos, numa chamada só.
func _draw() -> void:
	_drawn_chips = not _chips.is_empty()
	if _chips.is_empty():
		return
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	for chip: Dictionary in _chips:
		var age: float = float(chip["age"])
		var life: float = age / float(chip["time"])
		var vel: Vector2 = chip["vel"]
		var tip: Vector2 = Vector2(chip["from"]) + vel * age + Vector2(0.0, 0.5 * GRAVITY_PX * age * age)
		var now_vel: Vector2 = vel + Vector2(0.0, GRAVITY_PX * age)
		var tail: Vector2 = tip - now_vel.normalized() * float(chip["len"]) * (1.0 - 0.5 * life)
		var color: Color = chip["color"]
		color.a = 1.0 - life * life
		points.append(tail)
		points.append(tip)
		colors.append(color)
	draw_multiline_colors(points, colors, GameData.num(_part("lascas"), "px", 2.0))


## No chão, chamado pelo GroundLayer antes de tudo (o aviso vermelho dos inimigos fica por cima):
## o fundo escurecido em volta do herói e a onda de choque.
func draw_ground(canvas: CanvasItem) -> void:
	if _dark_age >= 0.0:
		_draw_dark(canvas)
	var part: Dictionary = _part("onda")
	var width: float = GameData.num(part, "px", 2.0)
	var alpha: float = GameData.num(part, "alfa", 0.8)
	for ring: Dictionary in _rings:
		var life: float = float(ring["age"]) / float(ring["time"])
		var radius: float = lerpf(float(ring["from"]), float(ring["to"]), 1.0 - pow(1.0 - life, 3.0))
		var fade: float = alpha * (1.0 - life * life)
		var outer: PackedVector2Array = _ellipse(ring["origin"], radius)
		var inner: PackedVector2Array = _ellipse(ring["origin"], radius * 0.93)
		canvas.draw_polyline(outer, Color(IVORY, fade), width)
		canvas.draw_polyline(inner, Color(CYAN, fade * 0.8), maxf(width * 0.5, 1.0))


static func _ellipse(ground: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 33:
		var a: float = TAU * float(i) / 32.0
		points.append(Iso.to_screen(ground + Vector2(cos(a), sin(a)) * radius))
	return points


# Fundo mais escuro longe do herói: anel de quadros com cor por vértice (limpo no meio, escuro na borda).
func _draw_dark(canvas: CanvasItem) -> void:
	var part: Dictionary = _part("fundo_escuro")
	var level: float = _dark_alpha * _envelope(_dark_age, GameData.num(part, "entra_s", 0.03), GameData.num(part, "s", 0.22))
	if level <= 0.001:
		return
	var zoom: float = 1.0
	var center: Vector2 = Vector2.ZERO
	var camera: RoomCamera = _camera()
	if camera != null:
		zoom = maxf(camera.zoom_level(), 0.1)
		center = camera.center
	if _hero != null:
		center = _hero.position - Vector2(0.0, 70.0)
	var clear: Vector2 = GameData.vec2(part, "limpo_px", Vector2(260.0, 170.0)) / zoom
	var full: Vector2 = GameData.vec2(part, "escuro_px", Vector2(900.0, 560.0)) / zoom
	var tint: Color = Color(String(part.get("cor", "0e1430")))
	var none: Color = Color(tint, 0.0)
	var dark: Color = Color(tint, level)
	# 3 anéis de 24 pontos (limpo, escuro, longe) numa malha só: 1 comando de desenho, não 48
	var steps: int = 24
	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	for ring: int in 3:
		var size: Vector2 = clear if ring == 0 else (full if ring == 1 else full * 4.0)
		for i: int in steps:
			var a: float = TAU * float(i) / float(steps)
			points.append(center + Vector2(cos(a), sin(a)) * size)
			colors.append(none if ring == 0 else dark)
	var indices: PackedInt32Array = PackedInt32Array()
	for ring: int in 2:
		for i: int in steps:
			var p0: int = ring * steps + i
			var p1: int = ring * steps + (i + 1) % steps
			var q0: int = p0 + steps
			var q1: int = p1 + steps
			indices.append_array([p0, p1, q1, p0, q1, q0])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


## Vinheta vermelha: faixa fina nas 4 bordas da tela, do vermelho à transparência.
func _draw_vignette(canvas: Node2D) -> void:
	if _vignette_age < 0.0:
		return
	var part: Dictionary = _part("vinheta")
	var level: float = GameData.num(part, "alfa", 0.25) * _envelope(_vignette_age, GameData.num(part, "entra_s", 0.04), GameData.num(part, "sai_s", 0.25))
	if level <= 0.001:
		return
	var size: Vector2 = canvas.get_viewport_rect().size
	var band: float = GameData.num(part, "largura", 0.12) * minf(size.x, size.y)
	var red: Color = Color(Color(String(part.get("cor", "e5383b"))), level)
	var none: Color = Color(red, 0.0)
	var o: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	var i: Array[Vector2] = [Vector2(band, band), Vector2(size.x - band, band), size - Vector2(band, band), Vector2(band, size.y - band)]
	for k: int in 4:
		var n: int = (k + 1) % 4
		canvas.draw_polygon(PackedVector2Array([o[k], o[n], i[n], i[k]]), PackedColorArray([red, red, none, none]))
