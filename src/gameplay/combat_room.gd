class_name CombatRoom
extends Node2D
## Uma sala de combate: monta o mundo, o herói e as ondas de inimigos, e decide
## vitória (as ondas acabaram) e derrota (vida do herói em zero).
##
## Implementa os encontros de design/combate-e-cartas.md, seção 6.2: a onda 1 já
## está na sala, de sentinela; a onda seguinte surge quando sobra
## "next_wave_at_remaining" inimigo ou menos; cada inimigo novo usa um ponto de
## surgimento a uma distância certa do herói, com aviso no chão; no máximo
## "max_alive" vivos. A sala vem de assets/data/combat_rooms.json, pela chave
## room_id. A sala não conhece o HUD: quem quiser mostrar algo escuta os sinais.
##
## Fases: FIGHT -> CLEARED -> LEAVING (subiu no elevador); qualquer -> DEFEATED.

## Uma onda começou (index a partir de 0).
signal wave_started(index: int, total: int)
## Todas as ondas foram vencidas. stats: "time" (s), "health_lost", "wave", "floor".
signal room_cleared(stats: Dictionary)
## O herói morreu. stats: os mesmos campos.
signal hero_defeated(stats: Dictionary)
## A sala pede para a tentativa recomeçar (depois da derrota, ou a pedido no topo).
signal restart_requested
## Sala limpa, herói em cima do elevador e ação interact: começa a subida.
signal ascent_requested
## Um aviso de surgimento abriu no chão, no ponto dado (o inimigo aparece daqui a "warning" s).
signal spawn_warning_started(point: Vector2)

enum Phase { FIGHT, CLEARED, DEFEATED, LEAVING }

const HERO_SCENE: PackedScene = preload("res://scenes/actors/hero.tscn")

## Chave da sala em combat_rooms.json.
@export var room_id: String = "salao_andar_1"

var world: CombatWorld = null
var hero: Hero = null
var phase: Phase = Phase.FIGHT
## Onda atual, a partir de 0.
var wave_index: int = -1
## Tempo de combate decorrido, em segundos (não conta a chegada do elevador).
var elapsed: float = 0.0
## Fonte de comandos do herói. Os testes trocam antes de a sala entrar na árvore.
var hero_input_source: HeroInputSource = null
## Sala montada à mão, no lugar da de room_id (testes). Os valores de "defaults"
## entram por baixo.
var room_override: Dictionary = {}
## Herói que chega de outra sala (cena de subida). Sem ele, a sala cria um novo.
var carried_hero: Hero = null
## Onde o herói começa; Vector2.INF = "hero_start" dos dados.
var hero_start_override: Vector2 = Vector2.INF
## Fundo e poço herdados da sala anterior (CombatWorld.release_backdrops).
var inherited: Dictionary = {}
## Verdadeiro se a sala nasce no meio da cena de subida: o herói fica no piso de
## chegada até o TowerRun avisar a chegada.
var arriving: bool = false
## Verdadeiro se há um andar acima: o elevador de saída liga quando a sala é limpa.
var has_next_floor: bool = false
## Sala do topo limpa: a ação interact recomeça a tentativa. Falso quando há tela
## final (no jam, quem recomeça é o botão de "Continua."; TowerRun.final_screen).
var restart_at_top: bool = true
## Número do andar, a partir de 1 (para o HUD e as estatísticas).
var floor_number: int = 1
## Multiplicador do dano que um herói NOVO desta sala leva (a misericórdia do jam;
## o TowerRun preenche). O herói que chega de outra sala já traz o dele.
var hero_damage_scale: float = 1.0
## Número do andar que o TowerRun manda (a posição da sala na torre sorteada: a sala 3
## trocada com a 2 é o andar 2). 0 = vale o "floor" dos dados.
var floor_override: int = 0
## Verdadeiro enquanto algo precisa acontecer antes da subida (a escolha de carta, L3): o elevador
## não parte, mesmo com E e o herói em cima dele. O TowerRun liga e desliga.
var ascent_blocked: bool = false
## Qual composição de ondas a sala usa: 0 = a A ("waves"); 1 em diante = "wave_variants"
## (RunPlan.waves_for). O TowerRun preenche com o sorteio da tentativa.
var wave_variant: int = 0
## Fluxo de acaso dos pontos de surgimento (RunPlan.spawn_rng). Sem ele, o acaso do motor.
var spawn_rng: RandomNumberGenerator = null
## [L] A Hora da Sala (design/roguelike-variedade-jam.md, item 1): o id (&"" = sem Hora) e os dados dela ("tower.hours.list"
## de combat_rooms.json). O TowerRun preenche com o sorteio da tentativa; a sala aplica a regra (vida, velocidade,
## contagem, recarga da Badalada e a meta do relógio). Sala montada à mão (testes) preenche os dois.
var hour_id: StringName = &""
var hour_cfg: Dictionary = {}

var _room_cfg: Dictionary = {}
var _enemies_cfg: Dictionary = {}
# Cenas dos inimigos de todas as ondas, carregadas uma vez na montagem da sala
# (id -> PackedScene). Carregar na hora do surgimento custava 26 a 29 ms de um
# quadro da luta na 2ª onda (production/qa/evidence/picos-luz).
var _enemy_scenes: Dictionary = {}
var _waves: Array = []
# Fila de quem ainda vai surgir nesta onda. Cada item: {"enemy": id, "count": n,
# "mark": "", "health_scale": 1.0}. Inimigo de bando ("band_spacing" > 0 em
# combat_enemies.json, o Tique) entra como um item só com o bando inteiro; os
# outros, um item por inimigo.
var _queue: Array[Dictionary] = []
var _wave_points: Array[Vector2] = []
var _timer: float = 0.0
var _health_lost: float = 0.0
var _last_health: float = 0.0


func _ready() -> void:
	var hero_cfg: Dictionary = GameData.load_json(GameData.HERO_PATH)
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	if room_override.is_empty():
		_room_cfg = GameData.room(room_id)
	else:
		_room_cfg = GameData.with_room_defaults(room_override)
	_waves = RunPlan.waves_for(_room_cfg, wave_variant)
	_load_enemy_scenes()
	if floor_override > 0:
		floor_number = floor_override
	else:
		floor_number = int(GameData.num(_room_cfg, "floor", float(floor_number)))
	world = CombatWorld.new()
	world.name = "World"
	world.spread_scenery = arriving
	add_child(world)
	world.setup(_room_cfg, hero_cfg.get("hit_feedback", {}), _enemies_cfg.get("attack_tokens", {}),
			inherited)
	inherited = {}
	world.debug_ai = "--debug-ai" in OS.get_cmdline_user_args()
	if carried_hero != null:
		hero = carried_hero
		carried_hero = null
	else:
		hero = HERO_SCENE.instantiate()
		hero.setup(hero_cfg)
		hero.damage_taken_scale = hero_damage_scale
		hero.input_source = hero_input_source if hero_input_source != null else PlayerInputSource.new()
	# [L] Hora da Sala: a recarga da Badalada desta sala (o herói que chega leva a de cada sala; 1,0 sem Hora)
	hero.special_cooldown_scale = hour_number("hero_special_cooldown_scale", 1.0)
	hero.health_floor = 0.0  # o piso de 1 de vida da sala vencida (_clear_room) não passa para a sala seguinte
	# [/L]
	var start: Vector2 = GameData.vec2(_room_cfg, "hero_start", world.size * 0.5)
	if hero_start_override.is_finite():
		start = hero_start_override
	world.add_hero(hero, start)
	_last_health = hero.health
	hero.died.connect(_on_hero_died)
	hero.health_changed.connect(_on_hero_health_changed)
	# Rede de segurança (a morte sempre tem saída): um herói que já chega morto nunca emitiria died de novo; a sala o dá por caído.
	if not hero.is_alive():
		_on_hero_died.call_deferred(hero)
	if arriving and world.arrival_pad != null:
		world.begin_ride(world.arrival_pad)
	_start_wave(0)


func _process(delta: float) -> void:
	match phase:
		Phase.FIGHT:
			if world.is_riding():
				return
			elapsed += delta
			_tick_spawns(delta)
			_check_waves()
		Phase.DEFEATED:
			_timer -= delta
			if _timer <= 0.0:
				_request_restart()
		Phase.CLEARED:
			# Só a ação interact: ui_accept inclui o espaço, que é a esquiva.
			if not Input.is_action_just_pressed(&"interact"):
				return
			if not has_next_floor:
				if restart_at_top:
					_request_restart()
			elif is_hero_on_elevator() and not ascent_blocked:
				phase = Phase.LEAVING
				ascent_requested.emit()


# [L] Relógio "Na hora" (design/versao-jam-dados.md 2.1). A conta é do mundo (CombatWorld.clock_seconds); a meta é da sala.
## Segundos de luta da sala, só com os inimigos soltos e sem contar a Hora Parada (0 antes de começar).
func clock_seconds() -> float:
	return world.clock_seconds() if world != null else 0.0


## A meta da sala em segundos ("par_seconds" em combat_rooms.json); 0 = sala sem relógio (o mostrador do Vigia).
func par_seconds() -> float:
	var base: float = maxf(0.0, GameData.num(_room_cfg, "par_seconds", 0.0))
	if base <= 0.0:
		return 0.0
	# Hora da Sala: a Pesada e a Cheia somam segundos à meta ("par_add_seconds")
	return maxf(0.0, base + hour_number("par_add_seconds", 0.0))


## Verdadeiro se a sala tem relógio (par_seconds > 0). A tela só mostra o relógio nelas.
func has_clock() -> bool:
	return par_seconds() > 0.0


## "Na hora": o relógio está dentro da meta (tempo <= par_seconds). Sala sem relógio nunca está na hora.
func is_on_time() -> bool:
	return has_clock() and clock_seconds() <= par_seconds() + 1e-6
# [/L]


# [L] Hora da Sala
## O naipe da Hora da sala (&"" sem Hora).
func hour_suit() -> StringName:
	return StringName(str(hour_cfg.get("suit", ""))) if hour_id != &"" else &""


## Um número da Hora da sala (fallback sem Hora ou sem a chave): vida, velocidade, contagem, recarga ou segundos.
func hour_number(key: String, fallback: float) -> float:
	return GameData.num(hour_cfg, key, fallback) if hour_id != &"" else fallback


## A contagem de um grupo com "count" depois da Hora Cheia (group_count_scale): meio arredonda para cima, nunca abaixo
## de 1 para um grupo que existia. Sem Hora Cheia, a contagem dos dados.
func scaled_count(count: int) -> int:
	var scale: float = hour_number("group_count_scale", 1.0)
	if count <= 0 or is_equal_approx(scale, 1.0):
		return count
	return maxi(1, floori(float(count) * scale + 0.5 + 1e-6))
# [/L]


## Quantas ondas a sala tem.
func wave_count() -> int:
	return _waves.size()


## Verdadeiro se o herói está em cima do piso do elevador de saída.
func is_hero_on_elevator() -> bool:
	return world.elevator != null and world.elevator.contains(hero.ground_pos)


## Os dados desta sala, já com os valores de "defaults".
func config() -> Dictionary:
	return _room_cfg


## Troca de origem (cena de subida): solta o herói desta sala, sem apagá-lo.
func release_hero() -> Hero:
	var leaving: Hero = hero
	leaving.died.disconnect(_on_hero_died)
	leaving.health_changed.disconnect(_on_hero_health_changed)
	world.release_hero()
	return leaving


func _request_restart() -> void:
	set_process(false)
	restart_requested.emit()


# Começa uma onda: quem tem posição marcada nos dados já aparece (sentinelas);
# os outros entram na fila e ganham um ponto de surgimento com aviso.
func _start_wave(index: int) -> void:
	if index >= _waves.size():
		return
	wave_index = index
	_wave_points.clear()
	var wave: Dictionary = _waves[index]
	var sentinel: bool = bool(wave.get("sentinel", false))
	var groups: Array = wave.get("groups", [])
	for value: Variant in groups:
		var group: Dictionary = value
		var id: StringName = StringName(str(group.get("enemy", "")))
		var extra: Dictionary = {
			"mark": str(group.get("mark", "")),
			# [L] Hora da Sala: a Pesada multiplica a vida de todos (o elite 75 x 2,5 x 1,3 = 244)
			"health_scale": GameData.num(group, "health_scale", 1.0) * hour_number("enemy_health_scale", 1.0),
		}
		if group.has("positions"):
			var positions: Array = group["positions"]
			for point: Variant in positions:
				_spawn_enemy(id, GameData.pair(point), not sentinel, extra)
			continue
		var count: int = scaled_count(int(group.get("count", 1)))  # [L] Hora Cheia
		if _band_spacing(id) > 0.0:
			_queue.append(_queue_item(id, count, extra))
		else:
			for i: int in count:
				_queue.append(_queue_item(id, 1, extra))
	wave_started.emit(index, _waves.size())


func _queue_item(id: StringName, count: int, extra: Dictionary) -> Dictionary:
	return {"enemy": id, "count": count, "mark": extra["mark"], "health_scale": extra["health_scale"]}


# Distância entre vizinhos de um bando, em U (0 = não anda em bando).
func _band_spacing(id: StringName) -> float:
	return GameData.num(_enemy_cfg(id), "band_spacing", 0.0)


# Avança os avisos de surgimento e abre avisos novos enquanto couber gente.
func _tick_spawns(delta: float) -> void:
	# Hora Parada: os avisos de surgimento e a fila de ondas esperam o tempo parado.
	if world.time_stop != null and world.time_stop.is_stopped():
		return
	for mark: Dictionary in world.spawn_marks.duplicate():
		mark["left"] = float(mark["left"]) - delta
		if float(mark["left"]) > 0.0:
			continue
		world.spawn_marks.erase(mark)
		var id: StringName = mark["enemy"]
		var at: Vector2 = mark["at"]
		_spawn_enemy(id, at, true, mark)
	var limit: int = int(GameData.num(_room_cfg, "max_alive", 8.0))
	var warning: float = GameData.num(_spawn_cfg(), "warning", 0.8)
	while not _queue.is_empty():
		var free: int = limit - world.enemies.size() - world.spawn_marks.size()
		if free <= 0:
			break
		# Um bando que não cabe inteiro surge em partes (nunca trava a onda).
		var item: Dictionary = _queue[0]
		var id: StringName = item["enemy"]
		var take: int = mini(int(item["count"]), free)
		item["count"] = int(item["count"]) - take
		if int(item["count"]) <= 0:
			_queue.pop_front()
		var point: Vector2 = _pick_spawn_point()
		var spacing: float = _band_spacing(id)
		for i: int in take:
			world.spawn_marks.append({
				"enemy": id,
				"mark": item["mark"],
				"health_scale": item["health_scale"],
				"at": point + band_offset(i, take, spacing),
				"left": warning,
				"total": warning,
				"radius": GameData.num(_enemy_cfg(id), "body_radius", 0.45),
			})
		# Um aviso com som por ponto, mesmo para o bando inteiro.
		spawn_warning_started.emit(point)


# A onda seguinte surge quando sobra pouca gente; a sala acaba quando a última
# onda inteira surgiu e não sobrou ninguém. Sala sem ondas (testes) não acaba.
func _check_waves() -> void:
	if _waves.is_empty() or not _queue.is_empty() or not world.spawn_marks.is_empty():
		return
	var alive: int = world.enemies.size()
	if wave_index + 1 < _waves.size():
		if alive <= int(GameData.num(_room_cfg, "next_wave_at_remaining", 1.0)):
			_start_wave(wave_index + 1)
	elif alive == 0:
		_clear_room()


## Onde fica o membro i de um bando de n em volta do ponto de surgimento: num
## círculo em que vizinhos ficam a "spacing" U um do outro (6 Tiques a 1,0 U: raio
## 1,0). Sozinho, ou sem espaçamento, fica no ponto.
static func band_offset(i: int, n: int, spacing: float) -> Vector2:
	if n <= 1 or spacing <= 0.0:
		return Vector2.ZERO
	var radius: float = spacing / (2.0 * sin(PI / float(n)))
	return Vector2.from_angle(TAU * float(i) / float(n)) * radius


## extra: "mark" e "health_scale" do grupo da onda (o elite da sala 4).
func _spawn_enemy(id: StringName, at: Vector2, alerted: bool, extra: Dictionary = {}) -> void:
	var cfg: Dictionary = _enemy_cfg(id)
	if cfg.is_empty():
		push_error("CombatRoom: inimigo desconhecido: %s" % id)
		return
	var scene: PackedScene = _enemy_scene(id)
	if scene == null:
		push_error("CombatRoom: cena do inimigo %s não encontrada" % id)
		return
	var enemy: Enemy = scene.instantiate()
	enemy.setup(id, cfg, GameData.num(_enemies_cfg, "spawn_delay", 1.0), alerted)
	# O sorteio de golpes do Vigia vem do fluxo da tentativa: a mesma semente repete a luta.
	if enemy is Vigia and spawn_rng != null:
		(enemy as Vigia).reseed(spawn_rng.randi())
	var mark_id: String = str(extra.get("mark", ""))
	var marks: Dictionary = _enemies_cfg.get("marks", {})
	enemy.apply_group(GameData.num(extra, "health_scale", 1.0), mark_id, marks.get(mark_id, {}))
	enemy.move_speed_scale = hour_number("enemy_move_speed_scale", 1.0)  # [L] Hora Ligeira
	world.add_enemy(enemy, world.clamp_to_floor(at, enemy.body_radius))


# Carrega, uma vez, a cena de cada inimigo de todas as ondas.
func _load_enemy_scenes() -> void:
	for wave: Variant in _waves:
		var groups: Array = (wave as Dictionary).get("groups", [])
		for group: Variant in groups:
			_enemy_scene(StringName(str((group as Dictionary).get("enemy", ""))))


# A cena do inimigo: do dicionário, ou carregada agora se ainda não estava nele.
func _enemy_scene(id: StringName) -> PackedScene:
	if _enemy_scenes.has(id):
		return _enemy_scenes[id]
	var path: String = str(_enemy_cfg(id).get("scene", ""))
	if path == "":
		return null
	var scene: PackedScene = load(path) as PackedScene
	if scene != null:
		_enemy_scenes[id] = scene
	return scene


## Verdadeiro se a cena desse inimigo já foi carregada (para os testes).
func has_enemy_scene(id: StringName) -> bool:
	return _enemy_scenes.has(id)


## Quantas cenas de inimigo estão carregadas (para os testes).
func enemy_scene_count() -> int:
	return _enemy_scenes.size()


func _enemy_cfg(id: StringName) -> Dictionary:
	var all: Dictionary = _enemies_cfg.get("enemies", {})
	return all.get(String(id), {})


func _spawn_cfg() -> Dictionary:
	return _room_cfg.get("spawn", {})


# Escolhe o ponto de surgimento de um inimigo: entre "min_distance" e
# "max_distance" do herói, de preferência dentro da tela, e de preferência um
# ponto que esta onda ainda não usou (a onda se divide em 2 ou mais pontos).
# Se nenhum ponto está na faixa, vale o que mais se aproxima dela.
func _pick_spawn_point() -> Vector2:
	var spawn: Dictionary = _spawn_cfg()
	var nearest: float = GameData.num(spawn, "min_distance", 8.0)
	var farthest: float = GameData.num(spawn, "max_distance", 14.0)
	var points: Array[Vector2] = []
	var raw: Array = _room_cfg.get("spawn_points", [])
	for value: Variant in raw:
		points.append(GameData.pair(value))
	if points.is_empty():
		return world.size * 0.5
	var from: Vector2 = hero.ground_pos
	var in_range: Array[Vector2] = points.filter(func(point: Vector2) -> bool:
		var distance: float = point.distance_to(from)
		return distance >= nearest and distance <= farthest)
	var pool: Array[Vector2] = in_range.filter(func(point: Vector2) -> bool:
		return world.is_on_screen(point))
	if pool.is_empty():
		pool = in_range
	if pool.is_empty():
		var middle: float = (nearest + farthest) * 0.5
		points.sort_custom(func(a: Vector2, b: Vector2) -> bool:
			return absf(a.distance_to(from) - middle) < absf(b.distance_to(from) - middle))
		pool = points.slice(0, 3)
	var fresh: Array[Vector2] = pool.filter(func(point: Vector2) -> bool:
		return not point in _wave_points)
	if not fresh.is_empty():
		pool = fresh
	var chosen: Vector2 = pool[_roll_index(pool.size())]
	_wave_points.append(chosen)
	var jitter: float = GameData.num(spawn, "jitter", 0.0)
	return chosen + Vector2(_roll_range(-jitter, jitter), _roll_range(-jitter, jitter))


# O acaso do surgimento: do fluxo da tentativa (a semente repete a partida) ou, sem ele,
# o global do motor.
func _roll_index(count: int) -> int:
	return spawn_rng.randi_range(0, count - 1) if spawn_rng != null else randi() % count


func _roll_range(low: float, high: float) -> float:
	return spawn_rng.randf_range(low, high) if spawn_rng != null else randf_range(low, high)


func _clear_room() -> void:
	phase = Phase.CLEARED
	# Sala vencida: dano residual (tiro em voo, dano contínuo, golpe junto do último inimigo) não mata mais o herói; a vida
	# não desce de 1. A sala seguinte volta ao normal (_ready).
	if hero != null:
		hero.health_floor = 1.0
	world.stop_clock()  # [L]
	if has_next_floor and world.elevator != null:
		world.elevator.active = true
	room_cleared.emit(_stats())


func _on_hero_died(_actor: Actor) -> void:
	phase = Phase.DEFEATED
	world.stop_clock()  # [L]
	_timer = GameData.num(_room_cfg, "restart_delay", 1.8)
	hero_defeated.emit(_stats())


# Só o dano conta: a cura do elevador não diminui a vida perdida da sala.
func _on_hero_health_changed(current: float, _maximum: float) -> void:
	if current < _last_health:
		_health_lost += _last_health - current
	_last_health = current


func _stats() -> Dictionary:
	return {
		"time": elapsed,
		"health_lost": _health_lost,
		"wave": wave_index + 1,
		"floor": floor_number,
		"boss": str(_room_cfg.get("kind", "")) == "mostrador",
		# [L] relógio "Na hora": segundos de luta, a meta (0 = sem relógio) e se está dentro dela
		"clock": clock_seconds(),
		"par_seconds": par_seconds(),
		"on_time": phase == Phase.CLEARED and is_on_time(),
		# [L] Hora da Sala: o id ("" sem Hora)
		"hour": String(hour_id),
	}
