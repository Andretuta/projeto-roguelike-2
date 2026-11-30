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
## Número do andar, a partir de 1 (para o HUD e as estatísticas).
var floor_number: int = 1

var _room_cfg: Dictionary = {}
var _enemies_cfg: Dictionary = {}
# Cenas dos inimigos de todas as ondas, carregadas uma vez na montagem da sala
# (id -> PackedScene). Carregar na hora do surgimento custava 26 a 29 ms de um
# quadro da luta na 2ª onda (production/qa/evidence/picos-luz).
var _enemy_scenes: Dictionary = {}
var _waves: Array = []
var _queue: Array[StringName] = []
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
	_waves = _room_cfg.get("waves", [])
	_load_enemy_scenes()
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
		hero.input_source = hero_input_source if hero_input_source != null else PlayerInputSource.new()
	var start: Vector2 = GameData.vec2(_room_cfg, "hero_start", world.size * 0.5)
	if hero_start_override.is_finite():
		start = hero_start_override
	world.add_hero(hero, start)
	_last_health = hero.health
	hero.died.connect(_on_hero_died)
	hero.health_changed.connect(_on_hero_health_changed)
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
				_request_restart()
			elif is_hero_on_elevator():
				phase = Phase.LEAVING
				ascent_requested.emit()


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
		if group.has("positions"):
			var positions: Array = group["positions"]
			for point: Variant in positions:
				_spawn_enemy(id, GameData.pair(point), not sentinel)
		else:
			for i: int in int(group.get("count", 1)):
				_queue.append(id)
	wave_started.emit(index, _waves.size())


# Avança os avisos de surgimento e abre avisos novos enquanto couber gente.
func _tick_spawns(delta: float) -> void:
	for mark: Dictionary in world.spawn_marks.duplicate():
		mark["left"] = float(mark["left"]) - delta
		if float(mark["left"]) > 0.0:
			continue
		world.spawn_marks.erase(mark)
		var id: StringName = mark["enemy"]
		var at: Vector2 = mark["at"]
		_spawn_enemy(id, at, true)
	var limit: int = int(GameData.num(_room_cfg, "max_alive", 8.0))
	var warning: float = GameData.num(_spawn_cfg(), "warning", 0.8)
	while not _queue.is_empty() and world.enemies.size() + world.spawn_marks.size() < limit:
		var id: StringName = _queue.pop_front()
		world.spawn_marks.append({
			"enemy": id,
			"at": _pick_spawn_point(),
			"left": warning,
			"total": warning,
			"radius": GameData.num(_enemy_cfg(id), "body_radius", 0.45),
		})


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


func _spawn_enemy(id: StringName, at: Vector2, alerted: bool) -> void:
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
	var chosen: Vector2 = pool[randi() % pool.size()]
	_wave_points.append(chosen)
	var jitter: float = GameData.num(spawn, "jitter", 0.0)
	return chosen + Vector2(randf_range(-jitter, jitter), randf_range(-jitter, jitter))


func _clear_room() -> void:
	phase = Phase.CLEARED
	if has_next_floor and world.elevator != null:
		world.elevator.active = true
	room_cleared.emit(_stats())


func _on_hero_died(_actor: Actor) -> void:
	phase = Phase.DEFEATED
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
	}
