extends GutTest
## Golpe Arrastado (pausa_ataque, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.1):
##   1. Golpe 1 N1/N2/N3 em inimigo comum deixa time_factor 0,70 / 0,60 / 0,50 por 2,0 s e volta a 1,0 depois.
##   2. Golpe 3 N1 deixa o comum Parado por 0,6 s, o elite por 0,24 s, e imune a novo Parado por 2,0 s.
##   3. Golpe dentro da Hora Parada não aplica Lento nem Parado; eco de ataque não aplica.
## O estado mora no EnemyStatus (src/ai/enemy_status.gd); a carta só diz o fator e os segundos (cards.json).
## Tempo no relógio da simulação (world.sim_time), tolerância de 2 passos. A parte de tempo roda a 60 e a 144 qps.
## Sem janela: só --headless.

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
const FACTOR_BY_LEVEL: Array[float] = [0.70, 0.60, 0.50]
const SLOW_SECONDS: float = 2.0
const STOP_COMMON: float = 0.6
const STOP_ELITE: float = 0.24
const IMMUNE: float = 2.0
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
	_hero.attack_started.connect(_on_attack_started)


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _on_attack_started(index: int) -> void:
	_started[index] = _clock
	if index == 2:
		_input.next.attack_held = false


func _spawn(at: Vector2, elite: bool = false) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	if elite:
		enemy.apply_group(1.0, "corda_dupla", {"elite": true, "no_shake": true, "no_knockback": true})
	else:
		enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Um golpe de ataque (botão apertado uma vez). Segue 3,0 s anotando quando o inimigo muda de fator.
# Devolve o fator no 1º passo com efeito, o instante em que começou e em que acabou.
func _single_hit_watch(rate: int, level: int) -> Dictionary:
	_room_with([["pausa_ataque", level]], rate)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
	_advance()
	_input.next.attack_pressed = true
	var begin: float = -1.0
	var finish: float = -1.0
	var factor: float = 1.0
	var end: float = _clock + 3.0
	while _clock < end:
		_advance()
		var tf: float = dummy.time_factor
		if begin < 0.0 and tf < 0.999:
			begin = _clock
			factor = tf
		elif begin >= 0.0 and finish < 0.0 and tf > 0.999:
			finish = _clock
	return {"begin": begin, "end": finish, "factor": factor}


# Combo de 3 golpes (botão segurado até o 3º começar). Anota quando o Parado nasce e acaba.
func _combo_watch(rate: int, elite: bool) -> Dictionary:
	_room_with([["pausa_ataque", 1]], rate)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0), elite)
	_advance()
	_input.next.attack_held = true
	var stop_begin: float = -1.0
	var stop_end: float = -1.0
	var immune_left: float = -1.0
	var can_stop_again: bool = true
	var guard: int = 0
	var end: float = INF
	while _clock < end and guard < 3000:
		guard += 1
		_advance()
		if _started.has(2) and end == INF:
			end = float(_started[2]) + 3.0
		if stop_begin < 0.0 and dummy.status.is_stopped():
			stop_begin = _clock
		elif stop_begin >= 0.0 and stop_end < 0.0 and not dummy.status.is_stopped():
			stop_end = _clock
			# Logo que o Parado acaba (a imunidade de 2,0 s começa agora).
			immune_left = dummy.status.immune_left()
			can_stop_again = dummy.status.apply_stop(1.0)
	return {
		"begin": stop_begin,
		"end": stop_end,
		"immune_left": immune_left,
		"can_stop_again": can_stop_again,
	}


func _hit(mod: CombatModifier, kind: StringName, combo_index: int, is_echo: bool, victims: Array[Actor]) -> void:
	var strike: Strike = Strike.new()
	strike.kind = kind
	strike.source = _hero
	strike.origin = _hero.ground_pos
	strike.direction = Vector2.RIGHT
	strike.damage = 20.0
	strike.combo_index = combo_index
	strike.is_echo = is_echo
	mod.on_strike_hit(_hero, strike, victims)


# ------------------------------------------------------------ Aceite 1

func test_golpe_1_deixa_lento_070_060_050_por_2_s() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			var run: Dictionary = _single_hit_watch(rate, level)
			assert_gt(float(run["begin"]), 0.0, "Pré-condição: o golpe deixou o inimigo Lento (N%d, %d qps)." % [level, rate])
			assert_almost_eq(float(run["factor"]), FACTOR_BY_LEVEL[level - 1], EXACT, "Golpe Arrastado N%d: time_factor %.2f (%d qps)." % [level, FACTOR_BY_LEVEL[level - 1], rate])
			assert_gt(float(run["end"]), 0.0, "Golpe Arrastado: o Lento acaba (N%d, %d qps)." % [level, rate])
			assert_almost_eq(float(run["end"]) - float(run["begin"]), SLOW_SECONDS, 2.0 * _step + 0.001, "Golpe Arrastado: o Lento dura 2,0 s e o fator volta a 1,0 (N%d, %d qps)." % [level, rate])


# ------------------------------------------------------------ Aceite 2

func test_golpe_3_deixa_parado_06_s_no_comum() -> void:
	for rate: int in RATES:
		var run: Dictionary = _combo_watch(rate, false)
		assert_gt(float(run["begin"]), 0.0, "Pré-condição: o golpe 3 deixou o inimigo Parado (%d qps)." % rate)
		assert_gt(float(run["end"]), 0.0, "Golpe Arrastado: o Parado acaba (%d qps)." % rate)
		assert_almost_eq(float(run["end"]) - float(run["begin"]), STOP_COMMON, 2.0 * _step + 0.001, "Golpe Arrastado: o golpe 3 deixa o comum Parado por 0,6 s (%d qps)." % rate)


func test_golpe_3_deixa_parado_024_s_no_elite() -> void:
	for rate: int in RATES:
		var run: Dictionary = _combo_watch(rate, true)
		assert_gt(float(run["begin"]), 0.0, "Pré-condição: o golpe 3 deixou o elite Parado (%d qps)." % rate)
		assert_almost_eq(float(run["end"]) - float(run["begin"]), STOP_ELITE, 2.0 * _step + 0.001, "Golpe Arrastado: o golpe 3 deixa o elite Parado por 0,24 s (%d qps)." % rate)


func test_depois_do_parado_vem_2_s_de_imunidade() -> void:
	for rate: int in RATES:
		var run: Dictionary = _combo_watch(rate, false)
		assert_false(bool(run["can_stop_again"]), "Golpe Arrastado: depois do Parado o inimigo fica imune a novo Parado (%d qps)." % rate)
		assert_gt(float(run["immune_left"]), 0.0, "Golpe Arrastado: ainda há imunidade depois do Parado (%d qps)." % rate)
		assert_almost_eq(float(run["immune_left"]), IMMUNE, 2.0 * _step + 0.001, "Golpe Arrastado: a imunidade é de 2,0 s (%d qps)." % rate)


func test_golpes_1_e_2_nao_param_o_inimigo() -> void:
	_room_with([["pausa_ataque", 3]], 60)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
	var mod: CombatModifier = _hero.modifiers()[0]
	var victims: Array[Actor] = [dummy]
	_hit(mod, Strike.KIND_ATTACK, 0, false, victims)
	_hit(mod, Strike.KIND_ATTACK, 1, false, victims)
	assert_false(dummy.status.is_stopped(), "Golpe Arrastado: só o golpe 3 deixa Parado.")
	assert_true(dummy.status.is_active(EnemyStatus.LENTO), "Golpe Arrastado: os golpes 1 e 2 deixam Lento.")


# ------------------------------------------------------------ Aceite 3: Hora Parada e eco

func test_golpe_na_hora_parada_nao_aplica_nada() -> void:
	for rate: int in RATES:
		_room_with([["pausa_ataque", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var mod: CombatModifier = _hero.modifiers()[0]
		var victims: Array[Actor] = [dummy]
		_hit(mod, Strike.KIND_ATTACK, 2, false, victims)
		assert_false(dummy.status.is_active(EnemyStatus.LENTO), "Regra: golpe na Hora Parada não aplica Lento (%d qps)." % rate)
		assert_false(dummy.status.is_active(EnemyStatus.PARADO), "Regra: golpe 3 na Hora Parada não aplica Parado (%d qps)." % rate)


func test_eco_e_outros_golpes_nao_aplicam() -> void:
	for rate: int in RATES:
		_room_with([["pausa_ataque", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
		var mod: CombatModifier = _hero.modifiers()[0]
		var victims: Array[Actor] = [dummy]
		_hit(mod, Strike.KIND_ATTACK, 2, true, victims)
		assert_false(dummy.status.is_active(EnemyStatus.LENTO), "Regra: eco de ataque não aplica Lento (%d qps)." % rate)
		assert_false(dummy.status.is_active(EnemyStatus.PARADO), "Regra: eco de ataque não aplica Parado (%d qps)." % rate)
		_hit(mod, Strike.KIND_SPECIAL, 2, false, victims)
		assert_false(dummy.status.is_active(EnemyStatus.LENTO), "Regra: a Badalada não aplica o Lento do Golpe Arrastado (%d qps)." % rate)
