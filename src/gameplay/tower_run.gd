class_name TowerRun
extends Node
## Uma tentativa na torre: a sequência de andares e a cena de subida entre eles.
##
## Cena de subida (design/combate-e-cartas.md, seção 6.4; forma técnica em
## production/TIME.md, item "Cena de subida", ADR-0002): ninguém sobe de verdade.
## O piso do elevador, o herói e os efeitos ficam parados no mundo; o cenário da
## sala antiga desce acelerando, o poço passa, e o cenário da sala nova desce de
## cima freando até encaixar. Com o herói em cima do piso o tempo todo: ele anda,
## ataca e esquiva, e a vida sobe aos poucos.
##
## Troca de origem: quando a sala antiga já saiu da tela e a nova ainda não
## entrou, a sala nova é montada com a entrada dela (o piso de chegada) no lugar
## do elevador, e herói, câmera, fundo e poço passam de um mundo para o outro no
## mesmo quadro, pelo mesmo vetor. Nada pula na tela.
##
## Carregamento: os recursos da sala seguinte são pedidos em segundo plano quando
## a sala é limpa; a troca só acontece com eles prontos. Se faltar, o poço
## continua passando. Pular (segurar a esquiva, depois de a cena ter sido vista
## uma vez na sessão) também só vale com a sala pronta.
##
## Recomeço (depois da vitória no topo ou da derrota): montar a sala nova, rodar o
## primeiro quadro dela e tirar a velha num só quadro dava 30 a 38 ms. Agora a tela
## escurece (ScreenFade) e o trabalho se divide em três quadros atrás da cortina:
## montar a sala nova (parada), ligá-la (1º quadro de processo) e tirar a velha.
##
## Números em assets/data/combat_rooms.json, bloco "tower" ("ascent" e "restart").

## Uma sala nova começou: no começo da tentativa, no recomeço e na troca de
## origem da subida (ainda com a cena em andamento).
signal room_started(room: CombatRoom)
## A subida começou, do andar from_floor para o to_floor (a partir de 1).
signal ascent_started(from_floor: int, to_floor: int)
## O elevador chegou ao andar dado (a partir de 1).
signal ascent_finished(floor_number: int)

enum Stage { NONE, LEAVING, ARRIVING }
## Passos do recomeço: escurecendo; sala nova montada e parada (a velha ainda
## existe); sala nova ligada; clareando.
enum RestartStep { NONE, FADING_OUT, MOUNTED, STARTED, FADING_IN }

const ROOM_SCENE_PATH: String = "res://scenes/rooms/combat_room.tscn"
## Menor velocidade do cenário no fim da chegada, em px/s, para o encaixe terminar.
const MIN_ARRIVE_SPEED: float = 40.0
## Quanto o cenário tem de andar, em px, para estar fora da tela: a troca de
## origem só acontece depois disso. Vale para o zoom mínimo (0,85).
const CLEAR_DISTANCE_PX: float = 1500.0

## A sala atual.
var room: CombatRoom = null
## Andar atual, a partir de 0 (índice em "floors").
var floor_index: int = 0
var stage: Stage = Stage.NONE
## Fonte de comandos do herói para as salas novas (testes). Sem ela, o jogador.
var hero_input_source: HeroInputSource = null
## Quanto custou montar a última sala na árvore, em ms (orçamento: 8 ms).
var last_mount_ms: float = 0.0

## A cena de subida já foi vista inteira nesta sessão (vale entre tentativas).
static var seen_ascent: bool = false

var _floors: Array = []
var _ascent: Dictionary = {}
var _restart_cfg: Dictionary = {}
var _ride_time: float = 0.0
var _height_start: float = 0.0
var _height: float = 0.0
var _speed: float = 0.0
var _remaining: float = 0.0
var _healed: float = 0.0
var _skip_hold: float = 0.0
var _requested: Array[String] = []
var _loaded: Array[Resource] = []
var _fade: ScreenFade = null
var _restart_step: RestartStep = RestartStep.NONE
# Sala velha de um recomeço, esperando o quadro seguinte para sair.
var _leaving_room: CombatRoom = null


func _ready() -> void:
	var tower: Dictionary = GameData.tower()
	_floors = tower.get("floors", [])
	_ascent = tower.get("ascent", {})
	_restart_cfg = tower.get("restart", {})
	_fade = ScreenFade.new()
	_fade.name = "Fade"
	add_child(_fade)


func _process(delta: float) -> void:
	if _restart_step != RestartStep.NONE:
		_tick_restart()
		return
	if stage == Stage.NONE:
		return
	_ride_time += delta
	_heal(GameData.num(_ascent, "heal", 25.0) * delta / maxf(duration(), 0.001))
	if _wants_skip(delta):
		_skip()
		return
	if stage == Stage.LEAVING:
		_tick_leaving(delta)
	else:
		_tick_arriving(delta)


## Começa (ou recomeça) a tentativa no andar dado, com um herói novo.
func start(index: int = 0) -> void:
	_cancel_restart()
	_drop_requested()
	if room != null:
		room.queue_free()
		room = null
	stage = Stage.NONE
	floor_index = clampi(index, 0, maxi(0, _floors.size() - 1))
	room = _make_room(floor_index, null, {}, Vector2.INF)
	room_started.emit(room)


## Verdadeiro enquanto um recomeço está em andamento (cortina descendo, sala nova
## montada esperando a velha sair, cortina subindo).
func is_restarting() -> bool:
	return _restart_step != RestartStep.NONE


## Opacidade da cortina de agora, de 0 a 1 (para os testes).
func fade_alpha() -> float:
	return _fade.alpha() if _fade != null else 0.0


## Quantos andares a torre tem.
func floor_count() -> int:
	return _floors.size()


## Duração da subida com a sala seguinte já carregada, em segundos.
func duration() -> float:
	return GameData.num(_ascent, "leave_time", 1.2) + GameData.num(_ascent, "cruise_time", 2.6) \
			+ GameData.num(_ascent, "arrive_time", 1.2)


## Quanto da subida já passou, de 0 a 1 (0 fora da subida).
func ascent_ratio() -> float:
	if stage == Stage.NONE:
		return 0.0
	return clampf(_ride_time / maxf(duration(), 0.001), 0.0, 1.0)


## Verdadeiro se segurar a esquiva agora pula a cena.
func can_skip() -> bool:
	return stage != Stage.NONE and seen_ascent and (stage == Stage.ARRIVING or _next_ready())


## Começa a subida para o andar seguinte. Chamado quando a sala pede.
func begin_ascent() -> void:
	if stage != Stage.NONE or room == null or floor_index + 1 >= _floors.size():
		return
	_request_next()
	stage = Stage.LEAVING
	_ride_time = 0.0
	_speed = 0.0
	_healed = 0.0
	_skip_hold = 0.0
	_height_start = room.world.tower_height()
	_height = _height_start
	room.world.begin_ride(room.world.elevator)
	# O portão fecha (a grade sobe), a sala de agora vira um andar lá embaixo e a
	# placa do andar seguinte passa na parede do vão no meio da subida, na altura
	# da troca de sala.
	var shaft_cfg: Dictionary = GameData.shaft()
	var grate: Dictionary = shaft_cfg.get("grate", {})
	room.world.elevator.move_grate(true, GameData.num(grate, "rise_seconds", 0.6))
	room.world.backdrop.add_floor_below(_height_start)
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	var climb_to_swap: float = 0.5 * cruise * GameData.num(_ascent, "leave_time", 1.2) 			+ cruise * GameData.num(_ascent, "cruise_time", 2.6) * 0.5
	room.world.shaft.set_plaque(TowerShaft.roman(floor_index + 2), _height_start + climb_to_swap)
	ascent_started.emit(floor_index + 1, floor_index + 2)


# A sala antiga desce acelerando até a velocidade de cruzeiro e some. A troca de
# origem acontece no meio do cruzeiro, com a sala seguinte carregada.
func _tick_leaving(delta: float) -> void:
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	var leave_time: float = maxf(GameData.num(_ascent, "leave_time", 1.2), 0.001)
	_speed = minf(cruise, _speed + cruise / leave_time * delta)
	_height += _speed * delta
	var dropped: float = _height - _height_start
	room.world.set_ride(dropped, _height, clampf(_ride_time / leave_time, 0.0, 1.0))
	var swap_at: float = leave_time + GameData.num(_ascent, "cruise_time", 2.6) * 0.5
	if _ride_time >= swap_at and dropped >= CLEAR_DISTANCE_PX and _next_ready():
		_swap_rooms()


# A sala nova desce de cima, em cruzeiro e depois freando, até encaixar.
func _tick_arriving(delta: float) -> void:
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	var arrive_time: float = maxf(GameData.num(_ascent, "arrive_time", 1.2), 0.001)
	var brake_distance: float = 0.5 * cruise * arrive_time
	if _remaining > brake_distance:
		_speed = cruise
	else:
		_speed = maxf(MIN_ARRIVE_SPEED, sqrt(2.0 * (cruise / arrive_time) * _remaining))
	var moved: float = minf(_remaining, _speed * delta)
	_remaining -= moved
	_height += moved
	room.world.set_ride(-_remaining, _height, clampf(_remaining / brake_distance, 0.0, 1.0))
	if _remaining <= 0.0:
		_arrive()


# Troca de origem: sala antiga -> sala nova, com a entrada da nova no lugar do
# elevador. Herói, câmera, fundo e poço passam juntos, no mesmo quadro.
func _swap_rooms() -> void:
	var old_room: CombatRoom = room
	var old_world: CombatWorld = old_room.world
	var old_camera: RoomCamera = old_world.camera
	var hero: Hero = old_room.hero
	var old_feet: Vector2 = hero.position
	var on_pad: Vector2 = hero.ground_pos - old_world.elevator.rect.position
	var next_cfg: Dictionary = GameData.room(str(_floors[floor_index + 1]))
	var arrival: Rect2 = GameData.rect(next_cfg, "arrival_pad", Rect2(Vector2.ZERO, old_world.elevator.rect.size))
	var height: float = _height
	old_room.release_hero()
	var inherited: Dictionary = old_world.release_backdrops()
	floor_index += 1
	hero.move_origin(arrival.position + on_pad)
	var started: int = Time.get_ticks_usec()
	room = _make_room(floor_index, hero, inherited, hero.ground_pos)
	last_mount_ms = float(Time.get_ticks_usec() - started) / 1000.0
	_loaded.clear()
	room.world.camera.adopt(old_camera, old_feet, hero.position)
	room.world.adopt_tower_height(height)
	room.world.hold_enemies(INF)
	if room.world.arrival_pad != null:
		room.world.arrival_pad.move_grate(true, 0.0)
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	_remaining = cruise * GameData.num(_ascent, "cruise_time", 2.6) * 0.5 \
			+ 0.5 * cruise * GameData.num(_ascent, "arrive_time", 1.2)
	_remaining = maxf(_remaining, CLEAR_DISTANCE_PX)
	stage = Stage.ARRIVING
	room.world.set_ride(-_remaining, _height, 1.0)
	old_room.queue_free()
	room_started.emit(room)


func _arrive() -> void:
	stage = Stage.NONE
	seen_ascent = true
	_heal(GameData.num(_ascent, "heal", 25.0) - _healed)
	room.world.end_ride()
	room.world.hold_enemies(GameData.num(_ascent, "arrival_hold", 1.5))
	# O portão abre: a grade desce enquanto os inimigos ainda esperam.
	if room.world.arrival_pad != null:
		var grate: Dictionary = GameData.shaft().get("grate", {})
		room.world.arrival_pad.move_grate(false, GameData.num(grate, "lower_seconds", 0.8))
	ascent_finished.emit(floor_index + 1)


# Pular: segurar a esquiva pelo tempo de "skip_hold", depois de a cena ter sido
# vista uma vez na sessão e só com a sala seguinte pronta.
func _wants_skip(delta: float) -> bool:
	if not seen_ascent or not Input.is_action_pressed(&"dodge"):
		_skip_hold = 0.0
		return false
	_skip_hold += delta
	return _skip_hold >= GameData.num(_ascent, "skip_hold", 0.5) and can_skip()


func _skip() -> void:
	if stage == Stage.LEAVING:
		_swap_rooms()
	_height += _remaining
	_remaining = 0.0
	_arrive()


# A cura da subida vem aos poucos e vale inteira mesmo se a cena for pulada.
func _heal(amount: float) -> void:
	var total: float = GameData.num(_ascent, "heal", 25.0)
	var given: float = clampf(amount, 0.0, total - _healed)
	if given <= 0.0 or room == null or room.hero == null:
		return
	_healed += given
	room.hero.heal(given)


func _make_room(index: int, hero: Hero, inherited: Dictionary, hero_start: Vector2) -> CombatRoom:
	var scene: PackedScene = load(ROOM_SCENE_PATH)
	var new_room: CombatRoom = scene.instantiate()
	new_room.room_id = str(_floors[index]) if index < _floors.size() else new_room.room_id
	new_room.floor_number = index + 1
	new_room.has_next_floor = index + 1 < _floors.size()
	new_room.hero_input_source = hero_input_source
	new_room.carried_hero = hero
	new_room.inherited = inherited
	new_room.hero_start_override = hero_start
	new_room.arriving = hero != null
	add_child(new_room)
	new_room.restart_requested.connect(_on_restart_requested, CONNECT_DEFERRED)
	new_room.ascent_requested.connect(begin_ascent)
	new_room.room_cleared.connect(_on_room_cleared)
	return new_room


func _on_room_cleared(_stats: Dictionary) -> void:
	_request_next()


# A sala pediu o recomeço: escurece a tela; a sala nova só é montada com ela escura.
# Com "fade_out" 0 nos dados, recomeça direto como antes.
func _on_restart_requested() -> void:
	if _restart_step != RestartStep.NONE:
		return
	var fade_out: float = GameData.num(_restart_cfg, "fade_out", 0.25)
	if fade_out <= 0.0 or _fade == null:
		start(0)
		return
	_restart_step = RestartStep.FADING_OUT
	_fade.fade_to(1.0, fade_out)


func _tick_restart() -> void:
	match _restart_step:
		RestartStep.FADING_OUT:
			if _fade.is_settled():
				_mount_restart()
		RestartStep.MOUNTED:
			# Quadro seguinte à montagem: a sala nova passa a rodar (o 1º processo dela
			# custa uns 10 ms, que não podem cair junto com os da montagem).
			room.process_mode = Node.PROCESS_MODE_INHERIT
			_restart_step = RestartStep.STARTED
		RestartStep.STARTED:
			# Mais um quadro: a sala velha sai e a cortina abre.
			_release_leaving_room()
			_fade.fade_to(0.0, GameData.num(_restart_cfg, "fade_in", 0.3))
			_restart_step = RestartStep.FADING_IN
		RestartStep.FADING_IN:
			if _fade.is_settled():
				_restart_step = RestartStep.NONE


# Tela escura: monta a sala nova, parada, e avisa que ela começou. A velha fica
# parada até o quadro de sair, para os custos não caírem todos num quadro só.
func _mount_restart() -> void:
	_drop_requested()
	_leaving_room = room
	if _leaving_room != null:
		_leaving_room.process_mode = Node.PROCESS_MODE_DISABLED
	stage = Stage.NONE
	floor_index = 0
	var started: int = Time.get_ticks_usec()
	room = _make_room(floor_index, null, {}, Vector2.INF)
	room.process_mode = Node.PROCESS_MODE_DISABLED
	last_mount_ms = float(Time.get_ticks_usec() - started) / 1000.0
	_restart_step = RestartStep.MOUNTED
	room_started.emit(room)


func _release_leaving_room() -> void:
	if _leaving_room != null and is_instance_valid(_leaving_room):
		_leaving_room.queue_free()
	_leaving_room = null


# Um start() no meio de um recomeço (testes, robô) cancela o que estava em curso.
func _cancel_restart() -> void:
	if _restart_step == RestartStep.NONE and _leaving_room == null:
		return
	_restart_step = RestartStep.NONE
	_release_leaving_room()
	if _fade != null:
		_fade.set_alpha(0.0)


# Pede em segundo plano o que a sala seguinte usa: a cena da sala e as cenas dos
# inimigos das ondas dela.
func _request_next() -> void:
	if floor_index + 1 >= _floors.size() or not _requested.is_empty():
		return
	var paths: Array[String] = [ROOM_SCENE_PATH]
	var next_cfg: Dictionary = GameData.room(str(_floors[floor_index + 1]))
	var enemies: Dictionary = GameData.load_json(GameData.ENEMIES_PATH).get("enemies", {})
	var waves: Array = next_cfg.get("waves", [])
	for wave: Variant in waves:
		var groups: Array = (wave as Dictionary).get("groups", [])
		for group: Variant in groups:
			var entry: Dictionary = enemies.get(str((group as Dictionary).get("enemy", "")), {})
			var path: String = str(entry.get("scene", ""))
			if path != "" and not path in paths:
				paths.append(path)
	for path: String in paths:
		if ResourceLoader.load_threaded_request(path) == OK:
			_requested.append(path)


# Solta o que foi pedido em segundo plano e não chegou a ser usado (recomeço sem
# subida, ou saída do jogo). Sem isso a carga pendente fica presa no carregador e
# vaza na saída (eram os 3 "ObjectDB instances leaked" do robô com --no-ascent:
# a cena da sala e as dos 2 inimigos). load_threaded_get espera a carga acabar.
func _drop_requested() -> void:
	for path: String in _requested:
		ResourceLoader.load_threaded_get(path)
	_requested.clear()
	_loaded.clear()


func _exit_tree() -> void:
	_drop_requested()


# Verdadeiro quando tudo o que foi pedido para a sala seguinte está carregado.
func _next_ready() -> bool:
	for path: String in _requested.duplicate():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_loaded.append(ResourceLoader.load_threaded_get(path))
		_requested.erase(path)
	return true
