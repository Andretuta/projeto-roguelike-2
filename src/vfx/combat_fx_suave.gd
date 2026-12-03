class_name CombatFxSuave
extends RefCounted
## Efeitos fluidos do combate, só código ([2] Artista Técnico, 01/12/2026;
## plano em production/qa/tripo-heroi/rodada1/efeitos_fluidos.md, aprovado pelo
## chefe). Desenha as mesmas coisas do CombatFx de antes, sem estalar:
##   - corte: a ponta varre o arco e a cauda afina e apaga atrás dela;
##   - faísca: abre em 2 quadros, riscos que afinam, miolo marfim que passa a ouro;
##   - Badalada: anel macio (miolo transparente, beira ciano) e um eco fino;
##   - morte: lascas na cor do inimigo que saltam e caem no chão, mais um anel de tinta;
##   - poeira: puffs deitados (elipse 2:1) nos passos, na esquiva e na Badalada.
## Tudo em triângulos com borda macia (alfa 0 na beira), numa malha só:
## 1 chamada de desenho para todos os efeitos no ar e 1 para a poeira no chão.
## Números em assets/data/vfx_jam.json, bloco "combat_fx_suave";
## "enabled": false volta ao desenho de antes do CombatFx.

const VFX_PATH: String = "res://assets/data/vfx_jam.json"

## Os mesmos valores de CombatFx.Kind (SLASH, RING, SPARK, BURST) mais a poeira.
const SLASH: int = 0
const RING: int = 1
const SPARK: int = 2
const BURST: int = 3
const DUST: int = 4

var _slash: Dictionary = {}
var _spark: Dictionary = {}
var _ring: Dictionary = {}
var _burst: Dictionary = {}
var _dust: Dictionary = {}
var _air: VfxTris = VfxTris.new()
## Sementes dos desenhos num fluxo próprio: efeito visual nunca gasta o randi()/randf() global, que é o da luta.
var _seeds: RandomNumberGenerator = _new_seeds()
var _ground: VfxTris = VfxTris.new()


## O suave, ou null se o bloco estiver desligado.
static func _new_seeds() -> RandomNumberGenerator:
	var stream: RandomNumberGenerator = RandomNumberGenerator.new()
	stream.seed = 1
	return stream


static func create() -> CombatFxSuave:
	var data: Dictionary = GameData.load_json(VFX_PATH)
	var cfg: Dictionary = data.get("combat_fx_suave", {})
	if not bool(cfg.get("enabled", true)):
		return null
	var fx: CombatFxSuave = CombatFxSuave.new()
	fx._slash = cfg.get("slash", {})
	fx._spark = cfg.get("spark", {})
	fx._ring = cfg.get("ring", {})
	fx._burst = cfg.get("burst", {})
	fx._dust = cfg.get("dust", {})
	return fx


## Duração de cada tipo de efeito, em segundos.
func time_of(kind: int) -> float:
	match kind:
		SLASH:
			return _n(_slash, "time_s", 0.22)
		RING:
			return _n(_ring, "time_s", 0.36)
		SPARK:
			return _n(_spark, "time_s", 0.18)
		BURST:
			return _n(_burst, "time_s", 0.6)
		DUST:
			return _n(_dust, "time_s", 0.4)
	return 0.2


## Força da poeira por tipo (step, dodge_start, dodge_end, heavy, special).
func dust_strength(kind: StringName) -> float:
	return _n(_dust, String(kind) + "_strength", 1.0)


## Efeitos no ar (acima dos bonecos): 1 chamada de desenho.
func draw_air(canvas: CanvasItem, items: Array[Dictionary]) -> void:
	_air.clear()
	for item: Dictionary in items:
		var age: float = float(item["age"])
		var time: float = float(item["time"])
		match int(item["kind"]):
			SLASH:
				_add_slash(item, age, time)
			RING:
				_add_ring(item, age, time)
			SPARK:
				_add_spark(item, age, time)
			BURST:
				_add_burst(item, age, time)
	_air.commit(canvas)


## Poeira no chão (abaixo dos bonecos): 1 chamada de desenho.
func draw_ground(canvas: CanvasItem, items: Array[Dictionary]) -> void:
	_ground.clear()
	for item: Dictionary in items:
		if int(item["kind"]) == DUST:
			_add_dust(item, float(item["age"]), float(item["time"]))
	_ground.commit(canvas)


# --- corte ----------------------------------------------------------------------

func _add_slash(item: Dictionary, age: float, time: float) -> void:
	var origin: Vector2 = item["origin"]
	var direction: Vector2 = item["direction"]
	var reach: float = float(item["reach"])
	var heavy: bool = bool(item["heavy"])
	var half: float = deg_to_rad(float(item["arc"])) * 0.5
	var base: float = direction.angle()
	# o golpe forte varre ao contrário, para os dois não lerem iguais
	var a0: float = base - half if not heavy else base + half
	var a1: float = base + half if not heavy else base - half
	var sweep: float = _n(_slash, "sweep_s", 0.09)
	var lag: float = _n(_slash, "tail_lag_s", 0.04)
	var head: float = _ease_out(clampf(age / sweep, 0.0, 1.0), 3.0)
	var tail: float = _smooth(clampf((age - lag) / maxf(time - lag, 0.001), 0.0, 1.0))
	if head - tail < 0.002:
		return
	var alpha: float = _n(_slash, "alpha", 0.9) * (1.0 - _smooth(clampf((age - time * 0.7) / (time * 0.3), 0.0, 1.0)))
	var band: float = reach * _n(_slash, "heavy_band" if heavy else "band", 0.5 if heavy else 0.4)
	var feather: float = _n(_slash, "feather_u", 0.07) * (1.6 if heavy else 1.0)
	var core: Color = _c(_slash, "core", "f4ead5")
	var rim: Color = _c(_slash, "rim", "3fe0e8")
	var edge_color: Color = rim if heavy else core
	var segments: int = int(_n(_slash, "segments", 20))
	var prev: Array = []
	for j: int in segments + 1:
		var u: float = float(j) / float(segments)
		var angle: float = lerpf(a0, a1, lerpf(tail, head, u))
		var dir: Vector2 = Vector2.from_angle(angle)
		var width: float = pow(u, 0.6)
		var a: float = alpha * (0.2 + 0.8 * u)
		var r_out: float = reach
		var r_in: float = reach - band * width
		var r_mid: float = reach - band * width * 0.55
		var row: Array = [
			Iso.to_screen(origin + dir * r_in),
			Iso.to_screen(origin + dir * r_mid),
			Iso.to_screen(origin + dir * r_out),
			Iso.to_screen(origin + dir * (r_out + feather)),
			Color(rim, 0.0), Color(core, a * 0.85), Color(core, a), Color(edge_color, 0.0),
		]
		if not prev.is_empty():
			for k: int in 3:
				_air.quad4(prev[k], row[k], row[k + 1], prev[k + 1],
						prev[k + 4], row[k + 4], row[k + 5], prev[k + 5])
		prev = row
	if heavy:
		# risco ciano por fora, só no trecho perto da ponta
		var rim_prev: Array = []
		for j: int in 9:
			var u: float = 0.5 + 0.5 * float(j) / 8.0
			var angle: float = lerpf(a0, a1, lerpf(tail, head, u))
			var dir: Vector2 = Vector2.from_angle(angle)
			var a: float = alpha * u
			var row: Array = [Iso.to_screen(origin + dir * (reach + feather * 0.3)),
					Iso.to_screen(origin + dir * (reach + feather * 1.4)), Color(rim, a), Color(rim, 0.0)]
			if not rim_prev.is_empty():
				_air.quad4(rim_prev[0], row[0], row[1], rim_prev[1], rim_prev[2], row[2], row[3], rim_prev[3])
			rim_prev = row


# --- faísca ---------------------------------------------------------------------

func _add_spark(item: Dictionary, age: float, time: float) -> void:
	var ground: Vector2 = item["origin"]
	var center: Vector2 = Iso.to_screen(ground) - Vector2(0.0, float(item["height"]))
	var heavy: bool = bool(item["heavy"])
	var p: float = clampf(age / time, 0.0, 1.0)
	var open: float = _ease_out(clampf(age / _n(_spark, "open_s", 0.035), 0.0, 1.0), 2.0)
	var length: float = _n(_spark, "heavy_ray_px" if heavy else "ray_px", 52.0 if heavy else 36.0)
	var width: float = _n(_spark, "heavy_width_px" if heavy else "width_px", 8.0 if heavy else 6.0)
	var rays: int = int(_n(_spark, "heavy_rays" if heavy else "rays", 6 if heavy else 4))
	var core: Color = _c(_spark, "core", "fffaf0")
	var hot: Color = _c(_spark, "hot", "f2c94c")
	var color: Color = core.lerp(hot, _smooth(p))
	var a: float = 1.0 - p * p
	var rot: float = float(item["angle"]) + _n(_spark, "spin", 0.5) * p
	for i: int in rays:
		var ang: float = rot + float(i) * TAU / float(rays)
		var dir: Vector2 = Vector2.from_angle(ang)
		var side: Vector2 = dir.orthogonal()
		var ray_len: float = length * (1.0 if i % 2 == 0 else 0.62)
		var tip_r: float = ray_len * open * (0.8 + 0.2 * p)
		var base_r: float = ray_len * 0.5 * p * p
		var mid_r: float = lerpf(base_r, tip_r, 0.3)
		var w: float = width * 0.5 * sqrt(1.0 - p) * open
		var b: Vector2 = center + dir * base_r
		var m: Vector2 = center + dir * mid_r
		var t: Vector2 = center + dir * tip_r
		var cb: Color = Color(core, a)
		var cm: Color = Color(color, a)
		var ct: Color = Color(color, a * 0.25)
		_air.tri3(b, m + side * w, t, cb, cm, ct)
		_air.tri3(b, t, m - side * w, cb, ct, cm)
	_air.soft_disc(center, length * 0.42 * open * (1.0 - p * 0.7), Color(core, 0.95 * (1.0 - p) * (1.0 - p)), 14)
	var ring_r: float = _n(_spark, "ring_px", 26.0) * (1.3 if heavy else 1.0) * _ease_out(p, 2.0)
	_air.ring(center, ring_r, 3.0 * (1.0 - p) + 0.5, Color(color, 0.6 * (1.0 - p)), 20)


# --- Badalada -------------------------------------------------------------------

func _add_ring(item: Dictionary, age: float, time: float) -> void:
	var origin: Vector2 = item["origin"]
	var radius: float = float(item["radius"])
	var p: float = clampf(age / time, 0.0, 1.0)
	var segments: int = int(_n(_ring, "segments", 48))
	var color: Color = _c(_ring, "color", "3fe0e8")
	var core: Color = _c(_ring, "core", "f4ead5")
	var alpha: float = _n(_ring, "alpha", 0.85)
	var eased: float = 1.0 - pow(1.0 - p, 3.0)
	var outer: float = radius * lerpf(0.3, 1.0, eased)
	var band: float = radius * _n(_ring, "band", 0.26) * (1.0 - 0.55 * p)
	var feather: float = _n(_ring, "feather_u", 0.12)
	var a: float = alpha * pow(1.0 - p, 1.3) * minf(1.0, age / 0.03)
	_ground_ring(origin, segments, [outer - band, outer - band * 0.3, outer, outer + feather],
			[Color(core, 0.0), Color(core, a * 0.7), Color(color, a), Color(color, 0.0)])
	var delay: float = _n(_ring, "echo_delay_s", 0.06)
	if age > delay:
		var q: float = clampf((age - delay) / maxf(time - delay, 0.001), 0.0, 1.0)
		var r2: float = radius * lerpf(0.25, 0.92, 1.0 - pow(1.0 - q, 3.0))
		var w2: float = radius * 0.05
		var a2: float = alpha * 0.6 * pow(1.0 - q, 1.5)
		_ground_ring(origin, segments, [r2 - w2, r2, r2 + w2],
				[Color(color, 0.0), Color(color, a2), Color(color, 0.0)])


## Anel deitado no chão, com uma cor por raio (de dentro para fora).
func _ground_ring(origin: Vector2, segments: int, radii: Array, cols: Array) -> void:
	var prev: Array = []
	for i: int in segments + 1:
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / float(segments))
		var row: Array = []
		for r: float in radii:
			row.append(Iso.to_screen(origin + dir * r))
		if not prev.is_empty():
			for k: int in radii.size() - 1:
				_air.quad4(prev[k], row[k], row[k + 1], prev[k + 1], cols[k], cols[k], cols[k + 1], cols[k + 1])
		prev = row


# --- morte de inimigo (e projétil que some) -------------------------------------

func _add_burst(item: Dictionary, age: float, time: float) -> void:
	var ground: Vector2 = item["origin"]
	var height: float = float(item["height"])
	var color: Color = item["color"]
	var size: float = float(item["size"])
	var p: float = clampf(age / time, 0.0, 1.0)
	if not item.has("seed"):
		item["seed"] = _seeds.randi()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(item["seed"])
	var scale: float = clampf(size / 40.0, 0.55, 1.5)
	var ink: Color = _c(_burst, "ink", "0b0c16")
	var end_fade: float = 1.0 - _smooth(clampf((p - 0.75) / 0.25, 0.0, 1.0))
	# clarão curto no miolo
	if p < 0.3:
		var f: float = 1.0 - p / 0.3
		var center: Vector2 = Iso.to_screen(ground) - Vector2(0.0, height)
		_air.soft_disc(center, size * (0.8 + 0.6 * p), Color(color.lerp(Color.WHITE, 0.45), 0.9 * f), 18)
	# anel de tinta deitado que abre no chão
	var ring_px: float = _n(_burst, "ring_u", 0.9) * Iso.UNIT_PX * scale * _ease_out(p, 2.5)
	_air.ring(Iso.to_screen(ground), ring_px, 4.0 * (1.0 - p) + 1.0, Color(ink, 0.55 * (1.0 - p)), 28, 0.5)
	# lascas
	var count: int = clampi(int(size / 7.0), int(_n(_burst, "shards_min", 4)), int(_n(_burst, "shards_max", 8)))
	var gravity: float = _n(_burst, "gravity_px", 900.0)
	for k: int in count:
		var ang: float = TAU * float(k) / float(count) + rng.randf_range(-0.45, 0.45)
		var speed: float = _n(_burst, "speed_u", 1.5) * rng.randf_range(0.6, 1.2) * scale
		var vz: float = _n(_burst, "lift_px", 170.0) * rng.randf_range(0.6, 1.15)
		var shard: float = _n(_burst, "shard_px", 7.0) * rng.randf_range(0.7, 1.3) * scale
		var spin: float = rng.randf_range(-14.0, 14.0)
		var spin0: float = rng.randf() * TAU
		var h0: float = height * rng.randf_range(0.6, 1.1)
		var t_land: float = (vz + sqrt(vz * vz + 2.0 * gravity * h0)) / gravity
		var t: float = minf(age, t_land)
		var z: float = maxf(h0 + vz * t - 0.5 * gravity * t * t, 0.0)
		var at: Vector2 = Iso.to_screen(ground + Vector2.from_angle(ang) * speed * t) - Vector2(0.0, z)
		var a: float = end_fade
		if age > t_land:
			a *= 1.0 - clampf((age - t_land) / 0.18, 0.0, 1.0)
		if a <= 0.0:
			continue
		var rot: float = spin0 + spin * t
		var squash: float = 1.0 if age < t_land else 0.55  # deitada no chão
		var p0: Vector2 = Vector2.from_angle(rot) * shard
		var p1: Vector2 = Vector2.from_angle(rot + 2.3) * shard * 0.6
		var p2: Vector2 = Vector2.from_angle(rot + 4.0) * shard * 0.85
		p0.y *= squash
		p1.y *= squash
		p2.y *= squash
		var ci: Color = Color(ink, 0.9 * a)
		_air.tri3(at + p0 * 1.5, at + p1 * 1.5, at + p2 * 1.5, ci, ci, ci)
		var cc: Color = Color(color, a)
		_air.tri3(at + p0, at + p1, at + p2, Color(color.lerp(Color.WHITE, 0.35), a), cc, cc)


# --- poeira ---------------------------------------------------------------------

func _add_dust(item: Dictionary, age: float, time: float) -> void:
	var origin: Vector2 = item["origin"]
	var direction: Vector2 = item["direction"]
	var strength: float = float(item["strength"])
	var p: float = clampf(age / time, 0.0, 1.0)
	if not item.has("seed"):
		item["seed"] = _seeds.randi()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(item["seed"])
	if direction.length_squared() < 0.0001:
		direction = Vector2.from_angle(rng.randf() * TAU)
	direction = direction.normalized()
	var side: Vector2 = direction.orthogonal()
	var color: Color = _c(_dust, "color", "a9b3d1")
	var alpha: float = _n(_dust, "alpha", 0.3) * minf(1.0, sqrt(strength))
	var radius: float = _n(_dust, "radius_u", 0.16) * sqrt(strength)
	var grow: float = _n(_dust, "grow", 1.8)
	var drift: float = _n(_dust, "drift_u", 0.3) * sqrt(strength)
	var puffs: int = int(_n(_dust, "puffs", 3)) + (2 if strength > 1.5 else 0)
	var ease: float = _ease_out(p, 2.0)
	var a: float = alpha * pow(1.0 - p, 1.5) * minf(1.0, age / 0.04)
	for k: int in puffs:
		var spread: float = rng.randf_range(-1.0, 1.0)
		var back: float = rng.randf_range(0.0, 1.0)
		var start: Vector2 = origin - direction * 0.08 * back + side * 0.1 * spread
		var move: Vector2 = (-direction * (0.6 + 0.4 * back) + side * 0.7 * spread) * drift * ease
		var r: float = radius * rng.randf_range(0.7, 1.15) * (1.0 + grow * ease)
		var at: Vector2 = Iso.to_screen(start + move) - Vector2(0.0, 6.0 * ease * rng.randf())
		_ground.soft_disc(at, r * Iso.UNIT_PX, Color(color, a), 14, 0.5)


# --- ajuda ----------------------------------------------------------------------

static func _ease_out(x: float, power: float) -> float:
	return 1.0 - pow(1.0 - x, power)


static func _smooth(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


static func _n(cfg: Dictionary, key: String, fallback: float) -> float:
	return GameData.num(cfg, key, fallback)


static func _c(cfg: Dictionary, key: String, fallback: String) -> Color:
	return Color(str(cfg.get(key, fallback)))
