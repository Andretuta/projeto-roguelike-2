extends GutTest
## Golpe em Eco (eco_ataque, Pacote 2 Lote 1, 03/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.2):
##   1. Golpe 1 N1/N2/N3 acerta o boneco parado de novo após 0,6 s com 7 / 10 / 13 de dano; golpe 3
##      N1 com 12 (N2 18, N3 23); nunca sai 3º acerto (eco não gera eco).
##   2. Se o herói andar depois do golpe 1, o eco ainda acerta o ponto original (origin).
##   3. Golpe na Hora Parada agenda 0 ecos; eco agendado 0,3 s antes da Hora Parada dispara 0,3 s depois
##      que ela termina (schedule_strike com espera_hora_parada, do Programador Líder, 02/12/2026).
## Números em cards.json. Tempo no relógio da simulação (world.sim_time), tolerância de 2 passos.
## Cada aceite roda a 60 e a 144 qps. Sem janela: só --headless.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const HERO_HEALTH: float = 100000.0
const ENEMY_HEALTH: float = 100000.0
const RATES: Array[int] = [60, 144]
const ECHO_DELAY: float = 0.6
const HIT_1_2: Array[int] = [20, 20]
const HIT_3: int = 35
const ECHO_1_2_BY_LEVEL: Array[int] = [7, 10, 13]
const ECHO_3_BY_LEVEL: Array[int] = [12, 18, 23]
const EXACT: float = 0.001


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}
var _started: Dictionary = {}
var _drops: Array[Dictionary] = []


# Sala de teste com as cartas (lista de [id, nível]) equipadas, num herói que não morre.
func _room_with(cards: Array, rate: int) -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_room.world.hold_enemies(9999.0)
	_hero = _room.hero
	_hero.max_health = HERO_HEALTH
	_hero.health = HERO_HEALTH
	var deck: CardDeck = CardDeck.new()
	for pair: Array in cards:
		deck.take(StringName(pair[0]), int(pair[1]) - 1)
	deck.bind(_hero)
	_input.next.aim = Vector2.RIGHT
	_step = 1.0 / float(rate)
	_clock = 0.0
	_started.clear()
	_drops.clear()
	_hero.attack_started.connect(_on_attack_started)


# Relógio da simulação (world.sim_time): a pausa de acerto (hitstop) não conta, como no jogo.
func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


# Um passo, e guarda cada queda de vida do boneco com o instante (relógio da simulação) e o dano.
func _advance_watch(dummy: Enemy) -> void:
	var before: float = dummy.health
	_advance()
	if dummy.health < before - 0.001:
		_drops.append({"t": _clock, "dano": roundi(before - dummy.health)})


func _on_attack_started(index: int) -> void:
	_started[index] = _clock
	if index == 2:
		_input.next.attack_held = false


func _spawn_dummy(at: Vector2) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	# Sem empurrão: o alvo fica no centro do golpe, para o eco acertar o mesmo ponto.
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Um golpe de ataque (botão apertado uma vez) no boneco. Depois segue 1,0 s; se andar, o herói anda para cima.
func _single_hit(rate: int, level: int, walk_after: bool) -> Dictionary:
	_room_with([["eco_ataque", level]], rate)
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
	_advance()
	_drops.clear()
	var start_pos: Vector2 = _hero.ground_pos
	_input.next.attack_pressed = true
	var guard: int = 0
	while _drops.is_empty() and guard < 600:
		_advance_watch(dummy)
		guard += 1
	var hit_clock: float = float(_drops[0]["t"]) if not _drops.is_empty() else -1.0
	var end: float = hit_clock + 1.0
	var walk_end: float = hit_clock + 0.5
	while _clock < end:
		if walk_after and _clock < walk_end:
			_input.next.move = Vector2.UP
		_advance_watch(dummy)
	return {
		"hit": hit_clock,
		"drops": _drops.duplicate(true),
		"andou": _hero.ground_pos.distance_to(start_pos),
	}


# Combo de 3 golpes com o botão segurado; o boneco fica a 1,2 U à frente. Devolve as quedas de vida.
func _combo_drops(rate: int, level: int) -> Array:
	_room_with([["eco_ataque", level]], rate)
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
	_advance()
	_drops.clear()
	_input.next.attack_held = true
	var guard: int = 0
	while not _started.has(2) and guard < 600:
		_advance_watch(dummy)
		guard += 1
	var end: float = float(_started[2]) + 1.0
	while _clock < end:
		_advance_watch(dummy)
	return _drops.duplicate(true)


# ------------------------------------------------------------ Aceites 1 e 2

func test_eco_do_golpe_1_depois_de_06_s_com_7_10_13() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			var run: Dictionary = _single_hit(rate, level, false)
			var drops: Array = run["drops"]
			assert_eq(drops.size(), 2, "Eco: 1 golpe dá 2 acertos (o golpe e o eco), nunca um 3º (N%d, %d qps)." % [level, rate])
			if drops.size() < 2:
				continue
			assert_eq(int(drops[0]["dano"]), HIT_1_2[0], "Eco: o golpe 1 dá 20 (N%d, %d qps)." % [level, rate])
			assert_eq(int(drops[1]["dano"]), ECHO_1_2_BY_LEVEL[level - 1], "Eco: o golpe 1 N%d deixa %d de dano no eco (%d qps)." % [level, ECHO_1_2_BY_LEVEL[level - 1], rate])
			var gap: float = float(drops[1]["t"]) - float(drops[0]["t"])
			assert_almost_eq(gap, ECHO_DELAY, 2.0 * _step + 0.001, "Eco: o eco cai 0,6 s depois do golpe (N%d, %d qps)." % [level, rate])


func test_golpe_3_gera_eco_de_12_18_23() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			var drops: Array = _combo_drops(rate, level)
			var values: Array = []
			for drop: Dictionary in drops:
				values.append(int(drop["dano"]))
			values.sort()
			var expected: Array = [HIT_1_2[0], HIT_1_2[1], HIT_3, ECHO_1_2_BY_LEVEL[level - 1], ECHO_1_2_BY_LEVEL[level - 1], ECHO_3_BY_LEVEL[level - 1]]
			expected.sort()
			assert_eq(values, expected, "Eco: combo de 3 golpes dá 20, 20, 35 e os 3 ecos (7/7/12 em N1, 10/10/18 em N2, 13/13/23 em N3) e nada mais (N%d, %d qps)." % [level, rate])


func test_eco_agendado_tem_0_6_s_sem_cancelar_aviso() -> void:
	for rate: int in RATES:
		_room_with([["eco_ataque", 1]], rate)
		var mod: CombatModifier = _hero.modifiers()[0]
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.source = _hero
		strike.origin = _hero.ground_pos
		strike.direction = Vector2.RIGHT
		strike.damage = 20.0
		mod.on_strike_started(_hero, strike)
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 1, "Eco: um golpe agenda 1 eco (%d qps)." % rate)
		if scheduled.size() != 1:
			continue
		var entry: Dictionary = scheduled[0]
		var echo: Strike = entry["strike"]
		assert_almost_eq(float(entry["left"]), ECHO_DELAY, EXACT, "Eco: o eco é agendado para 0,6 s (%d qps)." % rate)
		assert_true(echo.is_echo, "Eco: o golpe agendado é marcado como eco (is_echo) (%d qps)." % rate)
		assert_false(echo.cancels_telegraph, "Eco: o eco não cancela o aviso do inimigo (%d qps)." % rate)
		assert_eq(echo.origin, strike.origin, "Eco: o eco nasce no mesmo ponto do golpe (%d qps)." % rate)
		assert_eq(echo.direction, strike.direction, "Eco: o eco tem a mesma direção do golpe (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 2: o herói anda depois do golpe

func test_eco_acerta_o_ponto_original_se_o_heroi_andar() -> void:
	for rate: int in RATES:
		var run: Dictionary = _single_hit(rate, 1, true)
		var drops: Array = run["drops"]
		assert_gt(float(run["andou"]), 0.3, "Pré-condição: o herói andou pelo menos 0,3 U depois do golpe (%d qps)." % rate)
		assert_eq(drops.size(), 2, "Eco: com o herói andando, o eco ainda acerta o boneco no ponto original (%d qps)." % rate)
		if drops.size() < 2:
			continue
		assert_eq(int(drops[1]["dano"]), ECHO_1_2_BY_LEVEL[0], "Eco: o eco que acerta o ponto original dá 7 em N1 (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 3: Hora Parada

func test_golpe_na_hora_parada_nao_agenda_eco() -> void:
	for rate: int in RATES:
		_room_with([["eco_ataque", 1]], rate)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var mod: CombatModifier = _hero.modifiers()[0]
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.source = _hero
		strike.origin = _hero.ground_pos
		strike.direction = Vector2.RIGHT
		strike.damage = 20.0
		mod.on_strike_started(_hero, strike)
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 0, "Regra: golpe na Hora Parada agenda 0 ecos (%d qps)." % rate)


func test_eco_agendado_antes_da_hora_parada_pausa_durante_ela() -> void:
	for rate: int in RATES:
		_room_with([["eco_ataque", 1]], rate)
		var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
		_advance()
		var mod: CombatModifier = _hero.modifiers()[0]
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.source = _hero
		strike.origin = _hero.ground_pos
		strike.direction = Vector2.RIGHT
		strike.reach = 2.0
		strike.damage = 20.0
		var scheduled_at: float = _clock
		mod.on_strike_started(_hero, strike)
		while _clock < scheduled_at + 0.3 - EXACT:
			_advance()
		assert_eq(dummy.health, ENEMY_HEALTH, "Pré-condição: 0,3 s depois de agendado o eco ainda não caiu (%d qps)." % rate)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var stop_at: float = _clock
		var end_clock: float = -1.0
		var drop_clock: float = -1.0
		var guard: int = 0
		while drop_clock < 0.0 and guard < 3000:
			var before: float = dummy.health
			_advance()
			guard += 1
			if end_clock < 0.0 and not stop.is_stopped():
				end_clock = _clock
			if dummy.health < before - 0.001:
				drop_clock = _clock
		assert_gt(end_clock, 0.0, "Pré-condição: a Hora Parada acabou (%d qps)." % rate)
		assert_gt(drop_clock, 0.0, "Regra: o eco agendado antes da parada cai depois dela (%d qps)." % rate)
		assert_almost_eq(end_clock - stop_at, 3.0, 2.0 * _step + 0.001, "Pré-condição: a parada dura 3,0 s (%d qps)." % rate)
		assert_gt(drop_clock, end_clock - _step - EXACT, "Regra: o eco não cai durante a Hora Parada (%d qps)." % rate)
		assert_almost_eq(drop_clock - end_clock, 0.3, 2.0 * _step + 0.001, "Regra: o eco cai 0,3 s depois que a parada termina (o que faltava dos 0,6 s) (%d qps)." % rate)
		assert_eq(roundi(ENEMY_HEALTH - dummy.health), ECHO_1_2_BY_LEVEL[0], "O eco dá o mesmo dano de antes da parada: 7 em N1 (%d qps)." % rate)
