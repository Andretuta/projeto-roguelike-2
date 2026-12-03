extends CombatModifier
## Rastro de Ferrugem (ferrugem_esquiva, Ferrugem · Esquiva): a esquiva deixa uma faixa no chão (length x width U)
## do ponto de partida até onde o herói chegou (no máximo length), por duration segundos (por nível). Cada
## inimigo que pisa na faixa (distância ao segmento <= width/2 + raio do corpo dele) ganha stacks_on_enter pilha
## ao entrar e mais uma a cada stack_interval_per_enemy segundos enquanto continuar pisando: o relógio é POR
## INIMIGO (duas faixas sobrepostas não estouram pilhas, e sair e entrar de novo não dá pilha de graça). No máximo
## max_active_trails faixas ao mesmo tempo (a nova apaga a mais antiga).
## A ferrugem mora no EnemyStatus (teto, duração, pulso e pausa na Hora Parada são dele); o dano por pilha é o
## maior entre as cartas de Ferrugem equipadas (Hero.rust_damage_per_stack). Na Hora Parada não nasce faixa, e as
## que existem não vencem nem aplicam pilha. Em Parado de carta a faixa segue aplicando.
## Emite Hero.card_effect: faixa_nasce (no ponto de partida) e pilha (em cada inimigo).
## strips() devolve as faixas vivas para quem desenha (CardFx). Números em cards.json.

const TIME_EPS: float = 1e-6

var _length: float = 0.0
var _width: float = 0.0
var _duration: float = 0.0
var _interval: float = 0.0
var _stacks_on_enter: int = 1
var _max_trails: int = 3
var _damage_per_stack: float = 0.0
# Faixas vivas, a mais antiga primeiro: {origin, direction, length, seconds_left, following}
var _strips: Array[Dictionary] = []
# id do inimigo -> segundos até poder levar a próxima pilha (nunca negativo)
var _timers: Dictionary = {}
var _world: CombatWorld = null


func setup(level: int, cfg: Dictionary) -> void:
	var index: int = clampi(level, 1, 3) - 1
	var durations: Array = cfg.get("duration", [0.0])
	_length = float(cfg.get("length", 0.0))
	_width = float(cfg.get("width", 0.0))
	_duration = float(durations[mini(index, durations.size() - 1)])
	_interval = float(cfg.get("stack_interval_per_enemy", 0.5))
	_stacks_on_enter = int(cfg.get("stacks_on_enter", 1))
	_max_trails = int(cfg.get("max_active_trails", 3))
	_damage_per_stack = float(cfg.get("base_damage_per_stack_per_second", 0.0))
	_strips.clear()
	_timers.clear()


func rust_dps() -> float:
	return _damage_per_stack


## As faixas vivas, a mais antiga primeiro: {origin, end, width, seconds_left, total}. Só leitura (CardFx).
func strips() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for strip: Dictionary in _strips:
		list.append({
			"origin": strip["origin"],
			"end": _end_of(strip),
			"width": _width,
			"seconds_left": float(strip["seconds_left"]),
			"total": _duration,
		})
	return list


func on_dodge_started(hero: Hero, origin: Vector2, direction: Vector2) -> void:
	if hero.world == null or _stopped(hero.world):
		return
	_sync_world(hero.world)
	_strips.append({
		"origin": origin,
		"direction": direction,
		"length": 0.0,
		"seconds_left": _duration,
		"following": true,
	})
	while _strips.size() > _max_trails:
		_strips.pop_front()
	hero.card_effect.emit(card_id, Hero.EFFECT_STRIP_BORN, origin, {
		"direction": direction,
		"length": _length,
		"width": _width,
		"seconds": _duration,
	})


func tick(hero: Hero, delta: float) -> void:
	var world: CombatWorld = hero.world
	if world == null:
		return
	_sync_world(world)
	if _strips.is_empty() or _stopped(world):
		return
	# A faixa cresce junto com a esquiva: vai até onde o herói chegou (no máximo length).
	var sliding: bool = hero.state == Hero.State.DODGE
	for strip: Dictionary in _strips:
		if bool(strip["following"]):
			var origin: Vector2 = strip["origin"]
			strip["length"] = minf(_length, hero.ground_pos.distance_to(origin))
			if not sliding:
				strip["following"] = false
		strip["seconds_left"] = float(strip["seconds_left"]) - delta
	var alive_strips: Array[Dictionary] = []
	for strip: Dictionary in _strips:
		if float(strip["seconds_left"]) > 0.0:
			alive_strips.append(strip)
	_strips = alive_strips
	_tick_enemies(hero, world, delta)


func _tick_enemies(hero: Hero, world: CombatWorld, delta: float) -> void:
	var dps: float = hero.rust_damage_per_stack()
	var alive: Dictionary = {}
	for enemy: Enemy in world.enemies:
		if not enemy.is_alive():
			continue
		var key: int = enemy.get_instance_id()
		alive[key] = true
		var timer: float = maxf(0.0, float(_timers.get(key, 0.0)) - delta)
		if _on_a_strip(enemy) and timer <= TIME_EPS:
			var stacks: int = enemy.status.apply_rust(_stacks_on_enter, hero, dps)
			hero.card_effect.emit(card_id, Hero.EFFECT_STACK, enemy.ground_pos, {"stacks": stacks})
			timer = _interval
		_timers[key] = timer
	for key: Variant in _timers.keys():
		if not alive.has(key):
			_timers.erase(key)


func _on_a_strip(enemy: Enemy) -> bool:
	var reach: float = _width * 0.5 + enemy.body_radius
	for strip: Dictionary in _strips:
		var origin: Vector2 = strip["origin"]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.ground_pos, origin, _end_of(strip))
		if closest.distance_to(enemy.ground_pos) <= reach:
			return true
	return false


func _end_of(strip: Dictionary) -> Vector2:
	var origin: Vector2 = strip["origin"]
	var direction: Vector2 = strip["direction"]
	return origin + direction * float(strip["length"])


# Sala nova (outro mundo): faixas e relógios da sala anterior não valem.
func _sync_world(world: CombatWorld) -> void:
	if world != _world:
		_world = world
		_strips.clear()
		_timers.clear()


static func _stopped(world: CombatWorld) -> bool:
	return world.time_stop != null and world.time_stop.is_stopped()
