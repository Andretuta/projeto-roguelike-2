class_name CardFx
extends Node2D
## Efeitos das cartas no jogo ([2] Artista Técnico, 01/12/2026; direção em design/cartas-arte.md, c).
## Só desenho, sem arquivo novo, sem textura: triângulos (VfxTris), 1 chamada no chão e 1 no ar.
## Números e cores em assets/data/vfx_jam.json, bloco "cartas" ("enabled": false desliga tudo).
## Regra do naipe: muda só cor e forma, nunca tamanho nem tempo do golpe (são do Game Designer).
##   - Mão Ligeira (Pressa, ataque): fio laranja no corte, 2 cópias finas atrás, riscos de velocidade;
##   - Passo Duplo (Pressa, esquiva): faixa laranja no chão; na 2ª esquiva, faixa dupla e 2 pinos;
##   - Badalada Dupla (Eco, especial): anel roxo fino que se fecha até o eco e o contorno do eco;
##   - Lâmina Corroída (Ferrugem, ataque): pinos verdes sobre a cabeça, clarão, mancha e número a cada pulso;
##   - Badalada Muda (Pausa, especial): verniz ciano na borda e ícone de pausa num aro sobre o inimigo parado.
## Chão limpo: o que fica no chão tem alfa até "chao_alfa_max", vai para o chão ANTES dos inimigos
## (o aviso vermelho dos inimigos fica por cima) e cai à metade perto de um aviso. Nada em vermelho nem ouro.
## Lê o herói (modifiers(), sinais), o CombatFx (strike_shape) e as cartas (estado de Lâmina e Muda).

const VFX_PATH: String = "res://assets/data/vfx_jam.json"
const MOD_MAO: String = "card_mao_ligeira"
const MOD_PASSO: String = "card_passo_duplo"
const MOD_DUPLA: String = "card_badalada_dupla"
const MOD_LAMINA: String = "card_lamina_corroida"
const MOD_MUDA: String = "card_badalada_muda"

enum Kind { MAO, ECO_FECHA, ECO_BATE, PASSO, MANCHA, CLARAO, NUMERO, GOTAS }

static var _cache: Dictionary = {}
## Microssegundos gastos pelo CardFx (tick + desenho), somados; as medidas de quadro leem a diferença.
static var cost_usec: int = 0

var cfg: Dictionary = {}
var _world: CombatWorld = null
var _hero: Hero = null
var _mods: Dictionary = {}
var _items: Array[Dictionary] = []
var _air: VfxTris = VfxTris.new()
var _ground: VfxTris = VfxTris.new()
var _slash_cfg: Dictionary = {}
var _rust_seen: Dictionary = {}
var _rim_enemies: Dictionary = {}
var _trail: Dictionary = {}
var _clock: float = 0.0


## O bloco "cartas" do vfx_jam.json (guardado), ou {} se não houver.
static func load_cfg() -> Dictionary:
	if _cache.is_empty():
		var data: Dictionary = GameData.load_json(VFX_PATH)
		_cache = {"cartas": data.get("cartas", {}), "slash": data.get("combat_fx_suave", {}).get("slash", {})}
	return _cache["cartas"]


## Cor do naipe (pressa, pausa, eco, ferrugem): a de Palette.suit. O naipe que não existe volta o latão.
static func suit_color(suit: String) -> Color:
	return Palette.suit(suit)


## O CardFx, ou null se o bloco estiver desligado.
static func create() -> CardFx:
	var block: Dictionary = load_cfg()
	if block.is_empty() or not bool(block.get("enabled", true)):
		return null
	var fx: CardFx = CardFx.new()
	fx.name = "CardFx"
	fx.cfg = block
	fx._slash_cfg = _cache.get("slash", {})
	return fx


## Liga ao mundo e ao herói (o CombatFx chama no watch_hero).
func attach(world: CombatWorld, hero: Hero) -> void:
	_world = world
	_hero = hero
	if hero == null:
		return
	if not hero.dodged.is_connected(_on_dodged):
		hero.dodged.connect(_on_dodged)
	if not hero.dodge_ended.is_connected(_on_dodge_ended):
		hero.dodge_ended.connect(_on_dodge_ended)


## O CombatFx chama quando um golpe do herói (ou o eco dele) ganha forma. Verdadeiro se o CardFx
## desenhou o golpe no lugar do desenho de sempre (só o eco da Badalada Dupla).
func on_strike(strike: Strike) -> bool:
	if _hero == null:
		return false
	_find_mods()
	if strike.kind == Strike.KIND_ATTACK and not strike.is_echo and _mods.has(MOD_MAO):
		_items.append({"kind": Kind.MAO, "age": 0.0, "time": _slash_time() + 0.14, "origin": strike.origin,
				"direction": strike.direction, "reach": strike.reach, "arc": strike.arc_degrees,
				"seed": randi()})
	if strike.kind == Strike.KIND_SPECIAL and _mods.has(MOD_DUPLA):
		if not strike.is_echo:
			var delay: float = _echo_delay()
			if delay > 0.0:
				_limit_ghosts()
				_items.append({"kind": Kind.ECO_FECHA, "age": 0.0, "time": delay, "origin": strike.origin,
						"reach": strike.reach})
		else:
			_items.append({"kind": Kind.ECO_BATE, "age": 0.0, "time": 0.45, "origin": strike.origin,
					"reach": strike.reach, "seed": randi()})
			return true
	return false


## Envelhece os efeitos, olha as marcas de Lâmina e Muda e se redesenha. Tempo real, como o CombatFx.
func tick(delta: float) -> void:
	var t0: int = Time.get_ticks_usec()
	_tick(delta)
	cost_usec += Time.get_ticks_usec() - t0


func _tick(delta: float) -> void:
	_clock += delta
	if _hero == null or not is_instance_valid(_hero):
		return
	_find_mods()
	for item: Dictionary in _items:
		item["age"] = float(item["age"]) + delta
	_items = _items.filter(func(item: Dictionary) -> bool: return float(item["age"]) < float(item["time"]))
	if not _trail.is_empty():
		_trail_step(delta)
	_watch_rust()
	_watch_muda()
	# cor por vaga: as poças da esquiva do herói ganham a cor do naipe da carta da esquiva
	if "trail_color" in _hero:
		_hero.set(&"trail_color", _c("pressa") if _mods.has(MOD_PASSO) else Palette.TIME_CYAN)
	queue_redraw()


## O chão, chamado pelo GroundLayer ANTES dos inimigos: o aviso vermelho desenha por cima.
func draw_ground(canvas: CanvasItem) -> void:
	var t0: int = Time.get_ticks_usec()
	_ground.clear()
	for item: Dictionary in _items:
		match int(item["kind"]):
			Kind.ECO_FECHA:
				_g_eco_fecha(item)
			Kind.ECO_BATE:
				_g_eco_bate(item)
			Kind.PASSO:
				_g_passo(item)
			Kind.MANCHA:
				_g_mancha(item)
	if not _trail.is_empty():
		_g_passo(_trail)
	_ground.commit(canvas)
	cost_usec += Time.get_ticks_usec() - t0


func _draw() -> void:
	var t0: int = Time.get_ticks_usec()
	_air.clear()
	for item: Dictionary in _items:
		match int(item["kind"]):
			Kind.MAO:
				_a_mao(item)
			Kind.CLARAO:
				_a_clarao(item)
			Kind.GOTAS:
				_a_gotas(item)
			Kind.ECO_BATE:
				_a_eco_estilhacos(item)
	_a_marks()
	_air.commit(self)
	for item: Dictionary in _items:
		if int(item["kind"]) == Kind.NUMERO:
			_a_numero(item)
	cost_usec += Time.get_ticks_usec() - t0


# --- achados -------------------------------------------------------------------------

func _find_mods() -> void:
	_mods.clear()
	if _hero == null:
		return
	for modifier: CombatModifier in _hero.modifiers():
		var script: Script = modifier.get_script() as Script
		if script != null:
			_mods[script.resource_path.get_file().get_basename()] = modifier


# Cores: os naipes vêm de Palette.suit (fonte única); as outras (lento, números, tinta) do bloco "cores".
func _c(key: String) -> Color:
	if Palette.SUIT_IDS.has(key):
		return Palette.suit(key)
	return Color(str(cfg.get("cores", {}).get(key, "ffffff")))


func _n(section: String, key: String, fallback: float) -> float:
	return GameData.num(cfg.get(section, {}), key, fallback)


func _lim(key: String, fallback: float) -> float:
	return GameData.num(cfg.get("limites", {}), key, fallback)


func _slash_time() -> float:
	return GameData.num(_slash_cfg, "time_s", 0.22)


func _echo_delay() -> float:
	var card: Dictionary = CardFactory.card_cfg(&"eco_especial")
	return float(card.get("repeat_delay", 0.8))


func _limit_ghosts() -> void:
	var ghosts: Array[Dictionary] = _items.filter(func(item: Dictionary) -> bool:
		return int(item["kind"]) == Kind.ECO_FECHA)
	var most: int = int(_lim("fantasmas_eco_max", 2))
	while ghosts.size() >= most and not ghosts.is_empty():
		_items.erase(ghosts.pop_front())


# Metade do alfa onde um aviso vermelho está perto (o aviso fica legível por cima de tudo).
func _warning_scale(ground: Vector2) -> float:
	if _world == null:
		return 1.0
	var radius: float = _lim("aviso_raio_u", 3.2)
	for enemy: Enemy in _world.enemies:
		if enemy.state == Enemy.State.TELEGRAPH and enemy.ground_pos.distance_to(ground) < radius:
			return _lim("aviso_alfa", 0.5)
	return 1.0


func _ground_alpha(alpha: float, ground: Vector2) -> float:
	return minf(alpha, _lim("chao_alfa_max", 0.45)) * _warning_scale(ground)


func _head_top(enemy: Actor) -> Vector2:
	return Iso.to_screen(enemy.ground_pos) - Vector2(0.0, enemy.center_height_px() * 2.0)


# --- Mão Ligeira ---------------------------------------------------------------------

func _a_mao(item: Dictionary) -> void:
	var age: float = float(item["age"])
	var origin: Vector2 = item["origin"]
	var direction: Vector2 = item["direction"]
	var reach: float = float(item["reach"])
	var color: Color = _c("pressa")
	var width: float = _n("mao_ligeira", "fio_px", 3.0)
	_edge(origin, direction, reach, float(item["arc"]), age, color, width, _n("mao_ligeira", "fio_alfa", 0.95))
	for copy: Dictionary in cfg.get("mao_ligeira", {}).get("copias", []):
		_edge(origin, direction, reach, float(item["arc"]), age - float(copy.get("atraso_s", 0.06)), color,
				width * 0.55, float(copy.get("alfa", 0.3)))
	# riscos de velocidade: atrás do herói, contra a direção do golpe
	var streaks: int = int(_n("mao_ligeira", "riscos", 4))
	var life: float = _n("mao_ligeira", "risco_s", 0.16)
	if age < life:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = int(item["seed"])
		var side: Vector2 = direction.orthogonal()
		var length: float = _n("mao_ligeira", "risco_comp_u", 0.9)
		var fade: float = 1.0 - age / life
		for i: int in streaks:
			var lateral: float = (float(i) - float(streaks - 1) * 0.5) * 0.28 + rng.randf_range(-0.06, 0.06)
			var start: Vector2 = origin - direction * rng.randf_range(0.1, 0.4) + side * lateral
			var shift: float = age / life * 0.5
			var a: Vector2 = Iso.to_screen(start - direction * shift * length)
			var b: Vector2 = Iso.to_screen(start - direction * (shift * length + length * rng.randf_range(0.5, 0.9)))
			var col: Color = Color(color, _n("mao_ligeira", "risco_alfa", 0.8) * fade)
			_air.line(a, b, _n("mao_ligeira", "risco_larg_px", 2.5), col)


# O fio varre o arco como o corte de CombatFxSuave (mesma cabeça e mesma cauda), só na borda de fora.
func _edge(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float, age: float, color: Color,
		width: float, alpha: float) -> void:
	if age <= 0.0:
		return
	var time: float = _slash_time()
	var sweep: float = GameData.num(_slash_cfg, "sweep_s", 0.09)
	var lag: float = GameData.num(_slash_cfg, "tail_lag_s", 0.04)
	var head: float = 1.0 - pow(1.0 - clampf(age / sweep, 0.0, 1.0), 3.0)
	var tail_x: float = clampf((age - lag) / maxf(time - lag, 0.001), 0.0, 1.0)
	var tail: float = tail_x * tail_x * (3.0 - 2.0 * tail_x)
	if head - tail < 0.002:
		return
	var half: float = deg_to_rad(arc_degrees) * 0.5
	var base: float = direction.angle()
	var fade: float = 1.0 - clampf((age - time * 0.7) / (time * 0.3), 0.0, 1.0)
	var path: PackedVector2Array = PackedVector2Array()
	var segments: int = 16
	for j: int in segments + 1:
		var u: float = lerpf(tail, head, float(j) / float(segments))
		var angle: float = lerpf(base - half, base + half, u)
		path.append(Iso.to_screen(origin + Vector2.from_angle(angle) * reach))
	_strip(_air, path, width, Color(color, alpha * fade))


# --- Passo Duplo ---------------------------------------------------------------------

func _on_dodged(origin: Vector2, _direction: Vector2) -> void:
	_find_mods()
	if not _mods.has(MOD_PASSO):
		return
	var used: int = maxi(_hero.max_dodge_charges() - _hero.dodge_charges(), 1)
	_trail = {"kind": Kind.PASSO, "age": 0.0, "time": 99.0, "points": PackedVector2Array([origin]),
			"second": used >= 2, "used": used, "open": true}


func _on_dodge_ended(_origin: Vector2, _direction: Vector2) -> void:
	if _trail.is_empty():
		return
	_trail["open"] = false
	if OS.has_feature("debug") and OS.get_cmdline_user_args().has("--cardfx-debug"):
		print("[CardFx] rastro fechado: %d pontos, segunda=%s" % [(_trail["points"] as PackedVector2Array).size(), _trail["second"]])
	_trail["age"] = 0.0
	_trail["time"] = _n("passo_duplo", "faixa_s", 0.32)
	_items.append(_trail)
	_trail = {}


func _trail_step(delta: float) -> void:
	var points: PackedVector2Array = _trail["points"]
	if points.is_empty() or points[points.size() - 1].distance_to(_hero.ground_pos) > 0.08:
		points.append(_hero.ground_pos)
		_trail["points"] = points
	if _hero.state != Hero.State.DODGE:
		_on_dodge_ended(_hero.ground_pos, Vector2.ZERO)
	else:
		_trail["age"] = float(_trail["age"]) + delta


func _g_passo(item: Dictionary) -> void:
	var points: PackedVector2Array = item["points"]
	if points.size() < 2:
		return
	var open: bool = bool(item.get("open", false))
	var fade: float = 1.0 if open else 1.0 - float(item["age"]) / float(item["time"])
	var color: Color = _c("pressa")
	var width: float = _n("passo_duplo", "faixa_px", 3.0)
	var sep: float = _n("passo_duplo", "faixa_sep_px", 9.0) * 0.5
	var lines: int = 2 if bool(item["second"]) else 1
	var alpha: float = _ground_alpha(_n("passo_duplo", "faixa_alfa", 0.45), points[points.size() - 1]) * fade
	for line_index: int in lines:
		var offset: float = 0.0 if lines == 1 else (-sep if line_index == 0 else sep)
		var path: PackedVector2Array = PackedVector2Array()
		for i: int in points.size():
			var here: Vector2 = Iso.to_screen(points[i])
			var ahead: Vector2 = Iso.to_screen(points[mini(i + 1, points.size() - 1)]) - Iso.to_screen(points[maxi(i - 1, 0)])
			var normal: Vector2 = ahead.orthogonal().normalized() if ahead.length() > 0.001 else Vector2.ZERO
			path.append(here + normal * offset)
		# afina para trás: o começo do rastro é o mais velho
		var count: int = path.size()
		# tinta por baixo (contraste no piso escuro), depois o risco laranja
		var ink: Color = _c("tinta")
		for i: int in count - 1:
			var t: float = float(i + 1) / float(count - 1)
			_ground.line(path[i], path[i + 1], width * (0.5 + 0.5 * t) + 2.0, Color(ink, alpha * 0.8 * (0.5 + 0.5 * t)))
		for i: int in count - 1:
			var t: float = float(i + 1) / float(count - 1)
			_ground.line(path[i], path[i + 1], width * (0.5 + 0.5 * t), Color(color, alpha * (0.5 + 0.5 * t)))
	if lines == 2:
		var pip: float = _n("passo_duplo", "pips_px", 6.0)
		var start: Vector2 = Iso.to_screen(points[0])
		for k: int in int(item["used"]):
			var at: Vector2 = start + Vector2((float(k) - float(int(item["used"]) - 1) * 0.5) * (pip + 4.0), 0.0)
			var h: float = pip * 0.5
			var col: Color = Color(color, alpha)
			_ground.quad4(at + Vector2(-h, 0.0), at + Vector2(0.0, -h * 0.5), at + Vector2(h, 0.0),
					at + Vector2(0.0, h * 0.5), col, col, col, col)


# --- Badalada Dupla ------------------------------------------------------------------

# O anel roxo que se fecha: um arco de 2 px que completa a volta até a hora do eco, no raio do golpe.
func _g_eco_fecha(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var reach: float = float(item["reach"])
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var color: Color = _c("eco")
	var width: float = _n("badalada_dupla", "fio_px", 2.0)
	var alpha: float = _ground_alpha(_n("badalada_dupla", "alfa", 0.45), origin)
	_ring_path(origin, reach, 0.0, 1.0, width, Color(color, alpha * 0.35), 48)
	_ring_path(origin, reach, 0.0, p, width * 1.4, Color(color, alpha * _n("badalada_dupla", "fecha_alfa", 0.7) / 0.45), 48)


func _g_eco_bate(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var reach: float = float(item["reach"])
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var color: Color = _c("eco")
	var fade: float = pow(1.0 - p, 1.5)
	var alpha: float = _ground_alpha(_n("badalada_dupla", "alfa", 0.45) * 1.4 * fade, origin)
	_ring_path(origin, reach * (0.9 + 0.1 * p), 0.0, 1.0, _n("badalada_dupla", "fio_px", 2.0), Color(color, alpha), 48)


func _a_eco_estilhacos(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var reach: float = float(item["reach"])
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var count: int = int(_n("badalada_dupla", "estilhacos", 6))
	var size: float = _n("badalada_dupla", "estilhaco_px", 6.0)
	var color: Color = _c("eco")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(item["seed"])
	for i: int in count:
		var angle: float = TAU * float(i) / float(count) + rng.randf_range(-0.3, 0.3)
		var dir: Vector2 = Vector2.from_angle(angle)
		var at: Vector2 = Iso.to_screen(origin + dir * reach * (0.95 + 0.25 * p))
		var rise: float = 14.0 * p
		var a: float = (1.0 - p) * 0.9
		var tip: Vector2 = at - Vector2(0.0, rise)
		_air.tri(tip + Vector2(-size * 0.4, 0.0), tip + Vector2(0.0, -size), tip + Vector2(size * 0.4, 0.0), Color(color, a))


# Anel no chão (elipse 2:1 pela projeção): de from a to voltas, começando em cima.
func _ring_path(origin: Vector2, reach: float, from: float, to: float, width: float, color: Color, segments: int) -> void:
	var path: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(int(float(segments) * (to - from)), 2)
	for i: int in steps + 1:
		var u: float = lerpf(from, to, float(i) / float(steps))
		path.append(Iso.to_screen(origin + Vector2.from_angle(-PI * 0.5 + TAU * u) * reach))
	_strip(_ground, path, width, color)


# Faixa contínua de largura fixa: 2 triângulos por trecho, juntas pela normal média (sem discos nas juntas;
# o VfxTris.polyline põe um disco de 8 triângulos em cada ponto e custava ~5x mais nos arcos de 16 a 48 trechos).
func _strip(tris: VfxTris, path: PackedVector2Array, width: float, color: Color) -> void:
	var count: int = path.size()
	if count < 2:
		return
	var half: float = width * 0.5
	var sides: PackedVector2Array = PackedVector2Array()
	sides.resize(count)
	for i: int in count:
		var ahead: Vector2 = path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]
		sides[i] = ahead.normalized().orthogonal() * half if ahead.length_squared() > 0.000001 else Vector2.ZERO
	var points: PackedVector2Array = PackedVector2Array()
	points.resize((count - 1) * 6)
	var k: int = 0
	for i: int in count - 1:
		var a0: Vector2 = path[i] - sides[i]
		var a1: Vector2 = path[i] + sides[i]
		var b0: Vector2 = path[i + 1] - sides[i + 1]
		var b1: Vector2 = path[i + 1] + sides[i + 1]
		points[k] = a0; points[k + 1] = a1; points[k + 2] = b1
		points[k + 3] = a0; points[k + 4] = b1; points[k + 5] = b0
		k += 6
	var colors: PackedColorArray = PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	tris.points.append_array(points)
	tris.colors.append_array(colors)


# --- Lâmina Corroída -----------------------------------------------------------------

func _watch_rust() -> void:
	var mod: CombatModifier = _mods.get(MOD_LAMINA)
	if mod == null:
		_rust_seen.clear()
		return
	var rust: Dictionary = mod.get("_rust")
	var pulse: float = float(mod.get("_pulse"))
	var per_stack: float = float(mod.get("_damage_per_stack"))
	for key: Variant in rust.keys():
		var entry: Dictionary = rust[key]
		var enemy: Actor = entry["enemy"]
		if not is_instance_valid(enemy):
			continue
		var left: float = float(entry["pulse_left"])
		var seen: Variant = _rust_seen.get(key)
		# pulse_left só sobe quando um pulso acontece (volta a somar o intervalo)
		if seen != null and left > float(seen) + pulse * 0.5:
			_rust_pulse(enemy, int(entry["stacks"]), per_stack * float(entry["stacks"]) * pulse)
		_rust_seen[key] = left
	for key: Variant in _rust_seen.keys():
		if not rust.has(key):
			_rust_seen.erase(key)


func _rust_pulse(enemy: Actor, stacks: int, damage: float) -> void:
	var gap: float = _n("lamina_corroida", "clarao_s", 0.12)
	_items.append({"kind": Kind.CLARAO, "age": 0.0, "time": gap, "enemy": enemy})
	_items.append({"kind": Kind.MANCHA, "age": 0.0, "time": 0.5, "origin": enemy.ground_pos, "stacks": stacks})
	_items.append({"kind": Kind.GOTAS, "age": 0.0, "time": 0.4, "enemy": enemy, "seed": randi(),
			"from": Iso.to_screen(enemy.ground_pos) - Vector2(0.0, enemy.center_height_px())})
	if bool(cfg.get("lamina_corroida", {}).get("numero", true)):
		_items.append({"kind": Kind.NUMERO, "age": 0.0, "time": _n("lamina_corroida", "numero_s", 0.7),
				"at": _head_top(enemy), "text": str(maxi(roundi(damage), 1)), "color": _c("ferrugem_numero"),
				"size": int(_n("lamina_corroida", "numero_px", 18.0))})


func _a_clarao(item: Dictionary) -> void:
	var enemy: Actor = item["enemy"]
	if not is_instance_valid(enemy):
		return
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var center: Vector2 = Iso.to_screen(enemy.ground_pos) - Vector2(0.0, enemy.center_height_px())
	var a: float = _n("lamina_corroida", "clarao_alfa", 0.55) * (1.0 - p)
	_air.soft_disc(center, enemy.center_height_px() * (0.9 + 0.3 * p), Color(_c("ferrugem"), a), 18)


func _a_gotas(item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var from: Vector2 = item["from"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(item["seed"])
	for i: int in int(_n("lamina_corroida", "gotas", 2)):
		var dx: float = rng.randf_range(-14.0, 14.0)
		var drop: Vector2 = from + Vector2(dx, 34.0 * p * p + 4.0 * p)
		var a: float = (1.0 - p) * 0.9
		_air.disc(drop, 2.6, Color(_c("ferrugem"), a), 8)


func _g_mancha(item: Dictionary) -> void:
	var origin: Vector2 = item["origin"]
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var alpha: float = _ground_alpha(_n("lamina_corroida", "mancha_alfa", 0.4) * (1.0 - p), origin)
	var radius: float = _n("lamina_corroida", "mancha_u", 0.5) * Iso.UNIT_PX * (0.7 + 0.3 * p)
	# borda dura: miolo cheio e um anel mais escuro por fora
	_ground.disc(Iso.to_screen(origin), radius, Color(_c("ferrugem"), alpha), 18, 0.5)
	_ground.ring(Iso.to_screen(origin), radius, 2.5, Color(_c("ferrugem").darkened(0.3), alpha), 18, 0.5)


func _a_numero(item: Dictionary) -> void:
	var p: float = clampf(float(item["age"]) / float(item["time"]), 0.0, 1.0)
	var rise: float = _n("lamina_corroida", "numero_sobe_px", 26.0) * (1.0 - pow(1.0 - p, 2.0))
	var at: Vector2 = Vector2(item["at"]) - Vector2(0.0, rise + 10.0)
	var font: Font = UiFonts.text_bold()
	var size: int = int(item["size"])
	var color: Color = item["color"]
	var fade: float = 1.0 - clampf((p - 0.6) / 0.4, 0.0, 1.0)
	var text: String = str(item["text"])
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var ink: Color = Color(_c("tinta"), fade)
	draw_string_outline(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, ink)
	draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, fade))


# --- marcas de estado sobre o inimigo ------------------------------------------------

# Pinos de ferrugem (até 5, quadrados de 6 px em arco sobre a cabeça) e o ícone de pausa do Parado.
# Ficam acima da cabeça, nunca no corpo nem no chão: o aviso vermelho do inimigo não é coberto.
func _a_marks() -> void:
	# "marca.enabled": false desliga os pinos e o ícone de pausa (a UI do Programador Líder fica com os ícones de estado).
	if not bool(cfg.get("marca", {}).get("enabled", true)):
		return
	var mod: CombatModifier = _mods.get(MOD_LAMINA)
	if mod != null:
		var rust: Dictionary = mod.get("_rust")
		for key: Variant in rust.keys():
			var entry: Dictionary = rust[key]
			var enemy: Actor = entry["enemy"]
			if is_instance_valid(enemy) and enemy.is_alive():
				var lift: float = _n("lamina_corroida", "acima_cabeca_px", 44.0)
				if _is_parado(enemy):
					lift += _n("badalada_muda", "icone_px", 18.0) + 10.0
				_pins(_head_top(enemy) - Vector2(0.0, lift), int(entry["stacks"]), float(entry["time_left"]))
	var muda: CombatModifier = _mods.get(MOD_MUDA)
	if muda != null:
		var parados: Dictionary = muda.get("_parados")
		for key: Variant in parados.keys():
			var enemy: Enemy = parados[key]
			if is_instance_valid(enemy) and enemy.is_alive():
				_pause_icon(_head_top(enemy) - Vector2(0.0, _n("badalada_muda", "acima_barra_px", 14.0) + 16.0))


func _is_parado(enemy: Actor) -> bool:
	var muda: CombatModifier = _mods.get(MOD_MUDA)
	if muda == null:
		return false
	var parados: Dictionary = muda.get("_parados")
	return parados.has(enemy.get_instance_id())


# Rebites quadrados verdes em arco; o último pisca quando a pilha está para acabar.
func _pins(center: Vector2, stacks: int, time_left: float) -> void:
	var size: float = _n("lamina_corroida", "pino_px", 6.0)
	var radius: float = _n("lamina_corroida", "pino_raio_px", 24.0)
	var arc: float = deg_to_rad(_n("lamina_corroida", "pino_arco_graus", 110.0))
	var color: Color = _c("ferrugem")
	var ink: Color = _c("tinta")
	var blink: float = 1.0 if time_left > 0.8 or fmod(_clock, 0.2) < 0.1 else 0.35
	for i: int in clampi(stacks, 0, 5):
		var u: float = 0.5 if stacks == 1 else float(i) / float(stacks - 1)
		var angle: float = -PI * 0.5 + (u - 0.5) * arc
		var at: Vector2 = center + Vector2(cos(angle), sin(angle) * 0.55) * radius + Vector2(0.0, radius * 0.5)
		var half: float = size * 0.5
		_air.quad4(at + Vector2(-half - 1.5, -half - 1.5), at + Vector2(half + 1.5, -half - 1.5),
				at + Vector2(half + 1.5, half + 1.5), at + Vector2(-half - 1.5, half + 1.5),
				Color(ink, 0.9), Color(ink, 0.9), Color(ink, 0.9), Color(ink, 0.9))
		var fill: Color = Color(color, blink if i == stacks - 1 else 1.0)
		_air.quad4(at + Vector2(-half, -half), at + Vector2(half, -half), at + Vector2(half, half),
				at + Vector2(-half, half), fill, fill, fill, fill)


# Ícone de pausa num aro, 18 px: o ponteiro parou. Sem anel no chão.
func _pause_icon(center: Vector2) -> void:
	var size: float = _n("badalada_muda", "icone_px", 18.0)
	var color: Color = _c("pausa")
	var ink: Color = _c("tinta")
	_air.disc(center, size * 0.5 + 2.0, Color(ink, 0.85), 20)
	_air.ring(center, size * 0.5, _n("badalada_muda", "aro_px", 2.0), color, 20)
	var bar: float = size * 0.13
	var tall: float = size * 0.5
	for dx: float in [-size * 0.14, size * 0.14]:
		_air.quad4(center + Vector2(dx - bar, -tall * 0.5), center + Vector2(dx + bar, -tall * 0.5),
				center + Vector2(dx + bar, tall * 0.5), center + Vector2(dx - bar, tall * 0.5),
				color, color, color, color)


# Verniz ciano na borda do corpo parado: o mesmo parâmetro do actor_sprite.gdshader da Hora Parada.
func _watch_muda() -> void:
	var muda: CombatModifier = _mods.get(MOD_MUDA)
	var now: Dictionary = {}
	if muda != null:
		var parados: Dictionary = muda.get("_parados")
		for key: Variant in parados.keys():
			var enemy: Enemy = parados[key]
			if is_instance_valid(enemy) and enemy.is_alive():
				now[key] = enemy
	for key: Variant in now.keys():
		if not _rim_enemies.has(key):
			_set_rim(now[key], true)
	for key: Variant in _rim_enemies.keys():
		if not now.has(key):
			var enemy: Enemy = _rim_enemies[key]
			if is_instance_valid(enemy):
				_set_rim(enemy, false)
	_rim_enemies = now


func _set_rim(enemy: Node2D, on: bool) -> void:
	var sprite: ActorSprite = enemy.get_node_or_null("Sprite") as ActorSprite
	if sprite == null:
		return
	var material: ShaderMaterial = sprite.material as ShaderMaterial
	if material == null:
		return
	var color: Color = _c("pausa")
	color.a = _n("badalada_muda", "borda_alfa", 0.9) if on else 0.0
	material.set_shader_parameter("mark_color", color)
	material.set_shader_parameter("mark_glaze", _n("badalada_muda", "vernizamento", 0.12) if on else 0.0)
