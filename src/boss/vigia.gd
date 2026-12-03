class_name Vigia
extends Enemy
## O Vigia, chefe da sala 4 do jam (design/versao-jam-dados.md, seção 4;
## production/hora-parada-e-vigia-espec.md, seção 2). Vida 2400, corpo de raio 1,5, fica a até 9 U
## do centro da arena, não é cancelado nem empurrado. Duas fases (a virada é em 50% de vida):
## na primeira sorteia entre A (Varredura), B (Pêndulo) e C (Badalada); na segunda também D
## (Estocada de Ponteiros). Entre um golpe e outro anda até o herói na pausa de 2,0 s (1,5 s).
##
## O tempo dele é todo em delta × time_factor: a Hora Parada o congela como aos outros, sem código
## especial, e freeze_one também. Cada golpe é uma linha do tempo num relógio só (_attack_clock):
## o aviso, o golpe e a brecha saem dele, então a sobra de tempo de um quadro passa adiante e a
## duração não muda com a taxa de quadros (regra do Diretor Técnico para código novo).
## Os números estão em assets/data/boss_vigia.json (cópia da seção 4); o aviso mínimo de 0,7 s é
## conferido ao carregar. O sorteio usa um RNG próprio (semente "seed" do dado, ou reseed()), nunca
## o global: o teste repete.
##
## Usa os estados do Enemy para a arte e o áudio (TELEGRAPH, STRIKING, RECOVERING, STUNNED na
## virada), mas o relógio de estados é este. Corpo provisório: as tiras do Corda-Curta a 1,8x
## (boss_vigia.json, "body"); trocar é só dado: "art": "vigia" (+ o bloco "vigia" de actor_sprites.json
## e o atlas char_vigia_atlas_unico.*), com "fallback" de volta ao provisório se o atlas faltar.
## Com a arte própria cada golpe toca o seu par aviso_x/ataque_x (anim_suffix do Enemy; B e D por
## intervalo, "span"), o despertar e a virada têm animação, e a fase 2 põe a cabeça trincada por cima.

## Um golpe começou a ser avisado (letra A a D). Quem escuta: o áudio.
signal attack_started(letter: String)
## O Vigia entrou na fase de índice dado (1 = a virada).
signal phase_changed(index: int)
## O vidro do mostrador mudou de estado ("inteiro", "trincado", "quebrado").
signal glass_changed(glass: StringName)
## O Vigia foi derrotado (a tela final da torre espera este sinal).
signal boss_defeated
## O Vigia acordou: a barra de vida e o letreiro aparecem (o som de entrada toca).
signal entered
## O anel da Badalada (C) saiu do corpo.
signal ring_spawned
## O círculo i da Estocada (D) começou a ser avisado, e quando bateu (o som de cada um).
signal circle_started(index: int)
signal circle_struck(index: int)
## A lâmina do círculo i começa a cair (1 por círculo, stab_fall_s de boss_vigia.json antes do circle_struck): o som do pouso.
signal circle_stab_falling(index: int)

const DATA_PATH: String = "res://assets/data/boss_vigia.json"
## A arte própria do Vigia em actor_sprites.json, e a camada de cabeça trincada da fase 2 (só com o atlas dela).
const FINAL_ART: String = "vigia"
const HEAD_LAYER: String = "vigia_cabeca_f2"
## Folga das comparações de tempo (a mesma do hero.gd e da Hora Parada).
const TIME_EPS: float = 1e-6
## Período do pisca do contorno que fica no chão entre as batidas do Pêndulo (só visual, sem efeito no jogo).
const HOLD_BLINK_PERIOD: float = 0.2

## Fase de agora: 0 ou 1.
var phase_index: int = 0
var glass: StringName = &"inteiro"
## O golpe em curso (null fora de um golpe).
var current_attack: VigiaAttack = null
## A letra do último golpe escolhido ("" antes do primeiro): nunca se repete em seguida.
var last_attack: String = ""

var _data: Dictionary = {}
var _attacks: Dictionary = {}
var _phases: Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _attack_clock: float = 0.0
var _pause_left: float = 0.0
var _turn_left: float = 0.0
var _turn_pending: bool = false
var _hits_done: Array[bool] = []
var _ring_hit: bool = false
var _ring_started: bool = false
var _ring_prev_radius: float = 0.0
var _circles: Array[Dictionary] = []
var _leash_center: Vector2 = Vector2.INF
var _walk_stop_distance: float = 3.0
var _bar: BossBar = null
# Altura do corpo em px na tela (efeitos e barra): 112 x 1,8 no provisório; a arte própria põe a dela.
var _body_px: float = 112.0
# Verdadeiro com a arte própria no corpo (a cabeça trincada só vale por cima dela).
var _own_art: bool = false


## Prepara o Vigia: junta a entrada dele em combat_enemies.json (cfg) com boss_vigia.json. A espera
## de surgir é pelo menos a "wake_delay" do dado (2,0 s); o corpo vai com a arte provisória.
func setup(id: StringName, cfg: Dictionary, spawn_delay: float, _start_alerted: bool = true) -> void:
	var file: Dictionary = GameData.load_json(DATA_PATH)
	_data = file.get("vigia", {})
	var merged: Dictionary = GameData.merged(cfg, _data)
	var body: Dictionary = resolve_body(cfg.get("body", file.get("body", {})))
	merged["art"] = str(body["art"])
	merged["art_scale"] = float(body["scale"])
	_body_px = float(body["height_px"])
	_own_art = str(body["art"]) == FINAL_ART
	merged["guardian"] = true
	_walk_stop_distance = GameData.num(file.get("walk", {}), "stop_distance_u", 3.0)
	_phases = _data.get("phases", [])
	_attacks.clear()
	var minimum: float = GameData.num(file, "min_telegraph", 0.7)
	for letter: Variant in (_data.get("attacks", {}) as Dictionary):
		var attack: VigiaAttack = VigiaAttack.from_data(str(letter), (_data["attacks"] as Dictionary)[letter])
		if attack.telegraph < minimum:
			push_error("Vigia: o aviso do golpe %s (%.2f s) é menor que o mínimo de %.2f s" % [letter, attack.telegraph, minimum])
			assert(false, "aviso mínimo do Vigia: 0,7 s")
		_attacks[str(letter)] = attack
	_rng.seed = int(GameData.num(merged, "seed", 1.0))
	super.setup(id, merged, maxf(spawn_delay, GameData.num(_data, "wake_delay", 2.0)), true)
	pushable = bool(_data.get("pushable", false))
	enter_phase(0)


func _ready() -> void:
	_leash_center = world.size * 0.5 if world != null else ground_pos
	_bar = BossBar.new()
	_bar.name = "BossBar"
	add_child(_bar)
	_bar.bind(self)


## O corpo a desenhar a partir do bloco "body" do dado: {"art", "scale", "height_px"}. Se a arte pedida
## não está no jogo (falta o atlas, ou ele foi recusado) e o bloco tem "fallback", vale o fallback (o corpo
## provisório); sem "fallback", vale o pedido (o Enemy cai no placeholder se não há arte).
static func resolve_body(body: Dictionary) -> Dictionary:
	var art: String = str(body.get("art", "corda_curta"))
	var chosen: Dictionary = body
	var fallback: Dictionary = body.get("fallback", {})
	if not ActorSprite.art_available(art) and not fallback.is_empty():
		chosen = fallback
		art = str(fallback.get("art", "corda_curta"))
	return {
		"art": art,
		"scale": GameData.num(chosen, "scale", 1.0),
		"height_px": GameData.num(chosen, "height_px", 300.0 if art == FINAL_ART else 112.0),
	}


## Troca a semente do sorteio (a sala passa a dela).
func reseed(value: int) -> void:
	_rng.seed = value


## Entra numa fase (0 ou 1): a lista de golpes, a pausa e o vidro mudam.
func enter_phase(index: int) -> void:
	phase_index = clampi(index, 0, maxi(_phases.size() - 1, 0))
	var next_glass: StringName = StringName(str((_phases[phase_index] as Dictionary).get("glass", "inteiro"))) if not _phases.is_empty() else &"inteiro"
	if next_glass != glass:
		glass = next_glass
		glass_changed.emit(glass)
	# A cabeça trincada por cima do corpo na fase 2: só com a arte própria e o arquivo dela.
	if _own_art:
		set_art_layer(HEAD_LAYER, phase_index > 0)
	if phase_index > 0:
		phase_changed.emit(phase_index)


## Escolhe o golpe da vez: sorteio igual entre os da fase que servem à distância do herói ao corpo,
## nunca o mesmo golpe duas vezes seguidas. "" se nenhum serve (o Vigia segue andando).
func pick_attack(distance: float) -> String:
	var allowed: Array = (_phases[phase_index] as Dictionary).get("attacks", [])
	var pool: Array[String] = []
	for letter: Variant in allowed:
		var attack: VigiaAttack = _attacks.get(str(letter), null)
		if attack != null and attack.is_eligible(distance) and str(letter) != last_attack:
			pool.append(str(letter))
	if pool.is_empty():
		return ""
	var choice: String = pool[_rng.randi() % pool.size()]
	last_attack = choice
	return choice


## Começa o golpe da letra dada agora, no começo do aviso. leftover é a sobra de tempo do passo que
## o chamou, já gasta dentro dele. Também serve a testes e ferramentas de desenvolvimento.
func begin_attack(letter: String, leftover: float = 0.0) -> void:
	var attack: VigiaAttack = _attacks[letter]
	current_attack = attack
	last_attack = letter
	anim_suffix = "_" + letter.to_lower()
	_attack_clock = 0.0
	_ring_hit = false
	_ring_started = false
	_ring_prev_radius = 0.0
	_hits_done.clear()
	for _i: int in attack.hits.size():
		_hits_done.append(false)
	_circles.clear()
	for _i: int in attack.count if attack.shape == "circles" else 0:
		_circles.append({"pos": ground_pos, "locked": false, "hit": false, "flash": 0.0, "started": false, "falling": false})
	# Os números que o Enemy lê para o desenho e o som (aviso, trava, golpe, brecha).
	config["telegraph"] = attack.telegraph
	config["aim_lock"] = attack.aim_lock
	config["strike_time"] = attack.strike_total()
	config["recovery"] = attack.recovery
	if world != null and world.hero != null:
		var offset: Vector2 = to_hero()
		if offset.length_squared() > 0.0001:
			aim_dir = offset.normalized()
			facing = aim_dir
	_lock_announced = false
	_set_state(State.TELEGRAPH)
	attack_started.emit(letter)
	if leftover > TIME_EPS:
		_tick_attack(leftover)


## Verdadeiro durante a virada de fase (2,0 s parado, sem golpe).
func is_turning() -> bool:
	return state == State.STUNNED


## Segundos desde o começo do golpe em curso.
func attack_clock() -> float:
	return _attack_clock


func warning_points() -> PackedVector2Array:
	if current_attack == null or (state != State.TELEGRAPH and not _has_pending_hit()):
		return PackedVector2Array()
	return current_attack.warning_points(ground_pos, aim_dir)


# Verdadeiro entre as batidas de um golpe em setor (o Pêndulo: depois da ida, antes da volta): a área
# continua no chão até a última batida (design/inimigos-tiros.md, seção 2.4).
func _has_pending_hit() -> bool:
	if current_attack == null or current_attack.shape != "sector":
		return false
	return _hits_done.has(false)


# ------------------------------------------------------------------ o relógio

func _tick_state(delta: float) -> void:
	_tick_feedback(delta)
	queue_redraw()
	if state == State.DYING:
		_state_time += delta
		return
	_alert_mark_left = maxf(0.0, _alert_mark_left - delta)
	if world.enemies_held() and state != State.SPAWNING:
		return
	var scaled: float = delta * time_factor
	match state:
		State.SPAWNING:
			_tick_spawning(scaled)
		State.MOVING:
			_tick_walking(scaled)
		State.TELEGRAPH, State.STRIKING, State.RECOVERING:
			_tick_attack(scaled)
		State.STUNNED:
			_tick_turn(scaled)


func _tick_spawning(dt: float) -> void:
	_state_time += dt
	if _state_time < _spawn_delay - TIME_EPS:
		return
	var leftover: float = maxf(0.0, _state_time - _spawn_delay)
	entered.emit()
	_enter_moving(leftover)


# Volta a andar e a esperar a pausa; a sobra de tempo já conta para a pausa.
func _enter_moving(leftover: float) -> void:
	anim_suffix = ""
	state_span = 0.0
	_set_state(State.MOVING)
	_pause_left = GameData.num(_phases[phase_index], "pause", 2.0)
	if leftover > TIME_EPS:
		_tick_walking(leftover)


func _tick_walking(dt: float) -> void:
	if world.hero == null or not world.hero.is_alive():
		return
	if _turn_pending:
		_start_turn(dt)
		return
	var offset: Vector2 = to_hero()
	var distance: float = offset.length()
	var direction: Vector2 = offset / distance if distance > 0.001 else aim_dir
	aim_dir = direction
	facing = direction
	if distance > _walk_stop_distance:
		_walk_leashed(direction, _num("move_speed"), dt)
	var carry: float = 0.0
	if _pause_left > 0.0:
		_pause_left -= dt
		if _pause_left > TIME_EPS:
			return
		carry = maxf(0.0, -_pause_left)
		_pause_left = 0.0
	var letter: String = pick_attack(to_hero().length())
	if letter != "":
		begin_attack(letter, carry)


# Anda rumo a direction sem passar de leash_radius do centro da arena.
func _walk_leashed(direction: Vector2, speed: float, dt: float) -> void:
	_walk(direction, speed, dt)
	var leash: float = _num("leash_radius", 9.0)
	var from_center: Vector2 = ground_pos - _leash_center
	if from_center.length() > leash:
		ground_pos = _leash_center + from_center.normalized() * leash


func _tick_attack(dt: float) -> void:
	if world.hero == null or not world.hero.is_alive():
		_abort_attack()
		return
	var attack: VigiaAttack = current_attack
	if attack == null:
		_enter_moving(0.0)
		return
	_attack_clock += dt
	_track_aim(attack)
	_run_events(attack, dt)
	_sync_state(attack)


# A direção do golpe segue o herói até travar, aim_lock segundos antes de ele sair.
func _track_aim(attack: VigiaAttack) -> void:
	var lock_at: float = attack.telegraph - attack.aim_lock
	if attack.shape == "ring":
		return
	if _attack_clock < lock_at - TIME_EPS:
		var offset: Vector2 = to_hero()
		if offset.length_squared() > 0.0001:
			aim_dir = offset.normalized()
			facing = aim_dir
	elif not _lock_announced:
		_lock_announced = true
		aim_locked.emit()


# Os acertos que o relógio já alcançou: sai cada um uma vez, no passo em que o relógio os cruza.
func _run_events(attack: VigiaAttack, dt: float) -> void:
	match attack.shape:
		"sector":
			for k: int in attack.hits.size():
				if not _hits_done[k] and _attack_clock >= attack.telegraph + float(attack.hits[k]["at"]) - TIME_EPS:
					_hits_done[k] = true
					world.strike_hero(attack.arc_strike(self, ground_pos, aim_dir, k))
		"ring":
			if not _ring_started and _attack_clock >= attack.telegraph - TIME_EPS:
				_ring_started = true
				ring_spawned.emit()
			if _attack_clock >= attack.telegraph - TIME_EPS \
					and (_attack_clock <= attack.telegraph + attack.strike_total() + TIME_EPS \
					or _ring_prev_radius < attack.ring_max_radius - TIME_EPS):
				var radius_now: float = attack.ring_radius_at(_attack_clock - attack.telegraph)
				if not _ring_hit and world.strike_hero(attack.ring_strike(self, ground_pos, radius_now, _ring_prev_radius)):
					_ring_hit = true
				_ring_prev_radius = radius_now
		"circles":
			for i: int in _circles.size():
				_run_circle(attack, i, dt)


# Um círculo de D: segue o herói até travar (aim_lock antes de bater), bate onde o herói estava.
func _run_circle(attack: VigiaAttack, index: int, dt: float) -> void:
	var circle: Dictionary = _circles[index]
	if bool(circle["hit"]):
		circle["flash"] = maxf(0.0, float(circle["flash"]) - dt)
		return
	if _attack_clock < attack.circle_start(index) - TIME_EPS:
		return
	if not bool(circle["started"]):
		circle["started"] = true
		circle_started.emit(index)
	if not bool(circle["locked"]):
		circle["pos"] = world.hero.ground_pos
		if _attack_clock >= attack.circle_lock(index) - TIME_EPS:
			circle["locked"] = true
	if not bool(circle["falling"]) and _attack_clock >= attack.circle_fall(index) - TIME_EPS:
		circle["falling"] = true
		circle_stab_falling.emit(index)
	if bool(circle["locked"]) and _attack_clock >= attack.circle_hit(index) - TIME_EPS:
		circle["hit"] = true
		circle["flash"] = attack.strike_time
		world.strike_hero(attack.circle_strike(self, circle["pos"]))
		circle_struck.emit(index)


# O estado do Enemy (para a arte e o áudio) vem do relógio do golpe; a sobra de tempo passa à pausa.
func _sync_state(attack: VigiaAttack) -> void:
	var strike_end: float = attack.telegraph + attack.strike_total()
	var total: float = strike_end + attack.recovery
	if _attack_clock >= total - TIME_EPS:
		var leftover: float = maxf(0.0, _attack_clock - total)
		current_attack = null
		_circles.clear()
		_enter_moving(leftover)
		return
	var target: State = State.TELEGRAPH
	var started_at: float = 0.0
	if _attack_clock >= strike_end - TIME_EPS:
		target = State.RECOVERING
		started_at = strike_end
	elif _attack_clock >= attack.telegraph - TIME_EPS:
		target = State.STRIKING
		started_at = attack.telegraph
	if state != target:
		if target == State.RECOVERING and state == State.TELEGRAPH:
			_set_state(State.STRIKING)
			struck.emit()
		_set_state(target)
		if target == State.STRIKING:
			struck.emit()
	_state_time = _attack_clock - started_at


# O herói caiu: o golpe some e o Vigia espera.
func _abort_attack() -> void:
	current_attack = null
	_circles.clear()
	_enter_moving(0.0)


# ------------------------------------------------------------------ a virada de fase

func _start_turn(dt: float) -> void:
	_turn_pending = false
	enter_phase(1)
	var on_enter: Dictionary = (_phases[phase_index] as Dictionary).get("on_enter", {})
	_turn_left = GameData.num(on_enter, "idle_time", 2.0)
	state_span = _turn_left
	_set_state(State.STUNNED)
	_tick_turn(dt)


func _tick_turn(dt: float) -> void:
	_turn_left -= dt
	_state_time += dt
	if _turn_left > TIME_EPS:
		return
	var leftover: float = maxf(0.0, -_turn_left)
	_turn_left = 0.0
	_enter_moving(leftover)


# ------------------------------------------------------------------ dano e morte

# Não é cancelado, empurrado nem treme: só pisca. Cruzar 50% de vida marca a virada, que começa
# quando o golpe em curso (se houver) acaba.
func _on_damaged(_strike: Strike) -> void:
	_shake_left = 0.0
	if phase_index == 0 and _phases.size() > 1 and health > 0.0 \
			and health <= max_health * GameData.num(_phases[0], "to_health", 0.5):
		_turn_pending = true


func _on_died(strike: Strike) -> void:
	current_attack = null
	_circles.clear()
	super._on_died(strike)
	glass = &"quebrado"
	glass_changed.emit(glass)
	boss_defeated.emit()


# ------------------------------------------------------------------ desenho

# Entre a ida e a volta do Pêndulo o contorno da área fica no chão, piscando em vermelho.
func draw_ground(canvas: CanvasItem) -> void:
	super.draw_ground(canvas)
	if state == State.TELEGRAPH or state == State.DYING or not _has_pending_hit():
		return
	var on: bool = fmod(_attack_clock, HOLD_BLINK_PERIOD) < HOLD_BLINK_PERIOD * 0.5
	GroundDraw.outline_sector(canvas, ground_pos, aim_dir, current_attack.radius, current_attack.arc_degrees,
			Palette.DANGER if on else Palette.alpha(Palette.DANGER, 0.45), 3.0)


func _draw_telegraph(canvas: CanvasItem) -> void:
	if current_attack != null:
		current_attack.draw_warning(canvas, ground_pos, aim_dir, _attack_clock, is_aim_locked(),
				_telegraph_blink_on(), _circles)


func _draw_strike_flash(canvas: CanvasItem) -> void:
	if current_attack == null:
		return
	var fade: float = 1.0 - clampf(_state_time / maxf(GameData.num(config, "strike_time", 0.2), 0.001), 0.0, 1.0)
	current_attack.draw_strike(canvas, ground_pos, aim_dir, _attack_clock, fade, _circles)


# A barra de vida do chefe é a BossBar; a pequena do inimigo comum não aparece.
func _draw_health_bar() -> void:
	pass


func _draw_body(color: Color, opacity: float) -> void:
	# Sem a arte: um sino de cobre grande, só para a sala jogar.
	var radius_px: float = 96.0
	draw_circle(Vector2(0.0, -radius_px), radius_px, color)
	draw_arc(Vector2(0.0, -radius_px), radius_px, 0.0, TAU, 40, Palette.alpha(Palette.INK, opacity), 5.0)


func _base_color() -> Color:
	return Palette.COPPER


func _body_height_px() -> float:
	return _body_px
