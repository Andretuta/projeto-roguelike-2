extends GutTest
## Lâmina Corroída (T3, 01/12/2026). Aceite (design/fase-2-mecanicas-e-roguelike.md §3.2):
##   N1: 1 golpe num boneco de teste dá 16 de dano de ferrugem em 4 s (2 a cada 0,5 s).
## Números de cards.json. O total tem de ser EXATO (tolerância 0,001) em 30, 60, 120, 144 e 240 qps,
## para N1 (16), N2 (20) e N3 (24). Também: teto de 5 pilhas com renovação, o eco não põe pilha, a
## ferrugem não empurra, não é golpe de som, não empilha nem para na Hora Parada.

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
const HIT_DAMAGE: float = 20.0
const WINDOW_S: float = 4.4
const EXACT: float = 0.001
const RATES: Array[int] = [30, 60, 120, 144, 240]
const TOTAL_BY_LEVEL: Array[float] = [16.0, 20.0, 24.0]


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


# Relógio da simulação (world.sim_time): a pausa de acerto não conta, como no jogo.
func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _spawn_dummy(at: Vector2, push: bool) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste", {"no_knockback": not push})
	_room.world.add_enemy(enemy, at)
	return enemy


# Um golpe de ataque no boneco; depois segue o tempo até WINDOW_S depois do acerto.
# Devolve {dano_golpe, dano_ferrugem, empurrao_depois}.
func _one_hit_run(rate: int, cards: Array) -> Dictionary:
	_room_with(cards, rate)
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	_advance()
	var before: float = dummy.health
	_input.next.attack_pressed = true
	var hit_clock: float = -1.0
	var guard: int = 0
	while hit_clock < 0.0 and guard < 600:
		_advance()
		guard += 1
		if dummy.health < before - 0.001:
			hit_clock = _clock
	var after_hit: float = dummy.health
	var settle_end: float = hit_clock + 0.3
	while _clock < settle_end:
		_advance()
	var position_settled: Vector2 = dummy.ground_pos
	var end: float = hit_clock + WINDOW_S
	while _clock < end:
		_advance()
	return {
		"dano_golpe": before - after_hit,
		"dano_ferrugem": after_hit - dummy.health,
		"empurrao_depois": dummy.ground_pos.distance_to(position_settled),
	}


func test_lamina_total_exato_16_20_24_em_30_a_240_qps() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			var run: Dictionary = _one_hit_run(rate, [["ferrugem_ataque", level]])
			var expected: float = TOTAL_BY_LEVEL[level - 1]
			assert_almost_eq(float(run["dano_ferrugem"]), expected, EXACT, "Lâmina N%d: 1 golpe dá %d de ferrugem em 4 s, total exato (%d qps)." % [level, roundi(expected), rate])


func test_lamina_golpe_continua_dando_20() -> void:
	var run: Dictionary = _one_hit_run(60, [["ferrugem_ataque", 1]])
	assert_almost_eq(float(run["dano_golpe"]), HIT_DAMAGE, 0.5, "Lâmina: o golpe de ataque ainda dá 20 (60 qps).")


func test_lamina_ferrugem_nao_empurra() -> void:
	var run: Dictionary = _one_hit_run(60, [["ferrugem_ataque", 1]])
	assert_almost_eq(float(run["empurrao_depois"]), 0.0, EXACT, "Regra: o dano de ferrugem não empurra o inimigo (60 qps).")


func test_lamina_pulso_nao_toca_som_de_acerto() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var kinds: Array[StringName] = []
	dummy.damaged.connect(func(_actor: Actor, strike: Strike) -> void: kinds.append(strike.kind))
	var victims: Array[Actor] = [dummy]
	var strike: Strike = Strike.new()
	strike.source = _hero
	mod.on_strike_hit(_hero, strike, victims)
	var end: float = _clock + 2.0
	while _clock < end:
		_advance()
	assert_gt(kinds.size(), 0, "Pré-condição: o pulso de ferrugem chegou ao inimigo.")
	for kind: StringName in kinds:
		assert_eq(kind, Strike.KIND_DOT, "Regra: o pulso de ferrugem é do tipo DOT (60 qps).")
		var toca_som: bool = kind == Strike.KIND_ATTACK or kind == Strike.KIND_SPECIAL
		assert_false(toca_som, "Regra: o pulso de ferrugem não toca o som de acerto (o AudioDirector só toca ATTACK e SPECIAL) (60 qps).")


func test_lamina_pilhas_tem_teto_5_e_renovam() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var victims: Array[Actor] = [dummy]
	var strike: Strike = Strike.new()
	strike.source = _hero
	for _i: int in 6:
		mod.on_strike_hit(_hero, strike, victims)
	var status: EnemyStatus = dummy.status
	assert_eq(status.stacks(EnemyStatus.FERRUGEM), 5, "Regra: o teto de pilhas é 5 (6 golpes dão 5 pilhas).")
	status.tick(3.0)
	assert_almost_eq(status.seconds_left(EnemyStatus.FERRUGEM), 1.0, EXACT, "Pré-condição: 3 s depois, falta 1 s da ferrugem.")
	mod.on_strike_hit(_hero, strike, victims)
	assert_almost_eq(status.seconds_left(EnemyStatus.FERRUGEM), 4.0, EXACT, "Regra: cada pilha nova renova a duração para 4 s.")
	assert_eq(status.stacks(EnemyStatus.FERRUGEM), 5, "e o teto continua em 5.")


func test_lamina_eco_nao_poe_pilha() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var victims: Array[Actor] = [dummy]
	var echo: Strike = Strike.new()
	echo.source = _hero
	echo.is_echo = true
	mod.on_strike_hit(_hero, echo, victims)
	assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra: o eco não põe pilha de ferrugem.")


func test_lamina_so_o_ataque_poe_pilha_a_badalada_nao() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var victims: Array[Actor] = [dummy]
	var special: Strike = Strike.new()
	special.kind = Strike.KIND_SPECIAL
	special.source = _hero
	mod.on_strike_hit(_hero, special, victims)
	assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra (Game Designer, 02/12): a Badalada não põe pilha; só o golpe de Ataque.")
	var attack: Strike = Strike.new()
	attack.kind = Strike.KIND_ATTACK
	attack.source = _hero
	mod.on_strike_hit(_hero, attack, victims)
	assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 1, "e o golpe de Ataque põe 1.")


func test_lamina_avisa_o_card_effect_da_pilha() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var seen: Array = []
	_hero.card_effect.connect(func(id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void: seen.append([id, kind, at, data]))
	var victims: Array[Actor] = [dummy]
	var strike: Strike = Strike.new()
	strike.source = _hero
	mod.on_strike_hit(_hero, strike, victims)
	mod.on_strike_hit(_hero, strike, victims)
	assert_eq(seen.size(), 2, "Regra: cada pilha que entra avisa o card_effect uma vez.")
	assert_eq(seen[0][0], &"ferrugem_ataque")
	assert_eq(seen[0][1], Hero.EFFECT_STACK)
	assert_eq(seen[0][2], dummy.ground_pos)
	assert_eq(int(seen[1][3]["stacks"]), 2, "e leva o total de pilhas.")


func test_lamina_golpe_na_hora_parada_nao_empilha() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var victims: Array[Actor] = [dummy]
	var stop: HoraParada = _room.world.time_stop
	stop.set_corda(stop.corda_max())
	stop.toggle()
	assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada.")
	var strike: Strike = Strike.new()
	strike.source = _hero
	mod.on_strike_hit(_hero, strike, victims)
	assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra: golpe dentro da Hora Parada não põe pilha de ferrugem.")
	assert_eq(dummy.status.apply_rust(1), 0, "e o status também não soma pilha na Hora Parada, venha de onde vier.")


func test_lamina_para_na_hora_parada() -> void:
	_room_with([["ferrugem_ataque", 1]], 60)
	var mod: CombatModifier = _hero.modifiers()[0]
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0), true)
	var victims: Array[Actor] = [dummy]
	var strike: Strike = Strike.new()
	strike.source = _hero
	mod.on_strike_hit(_hero, strike, victims)
	var status: EnemyStatus = dummy.status
	var stop: HoraParada = _room.world.time_stop
	stop.set_corda(stop.corda_max())
	stop.toggle()
	assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada.")
	var time_before: float = status.seconds_left(EnemyStatus.FERRUGEM)
	var health_before: float = dummy.health
	var end: float = _clock + 1.0
	while _clock < end:
		_advance()
	assert_almost_eq(status.seconds_left(EnemyStatus.FERRUGEM), time_before, EXACT, "Regra: a ferrugem não anda na Hora Parada (o relógio para).")
	assert_true(status.is_paused(), "O status diz que está pausado.")
	assert_almost_eq(dummy.health, health_before, EXACT, "Regra: a ferrugem não dá dano na Hora Parada.")
