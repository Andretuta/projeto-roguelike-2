extends GutTest
## Estilhaço (combo_estilhaco, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §2):
##   Inimigo com 4 pilhas de Ferrugem + Lento (ou atingido pela Badalada Muda com 4 pilhas) toma +60 de dano imediato e cai
##   para 0 pilhas; inimigo sem Lento/Parado não estilhaça; na Hora Parada não estilhaça. 15 de dano por pilha (até 75).
## A ferrugem e o Parado moram no EnemyStatus. Números em cards.json. Cada aceite roda a 60 e a 144 qps.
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
const EXACT: float = 0.001
# Pausa (Badalada Muda) + Ferrugem (Lâmina Corroída) + o combo.
const FULL_DECK: Array = [["pausa_especial", 1], ["ferrugem_ataque", 1], ["combo_estilhaco", 1]]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


class Log extends RefCounted:
	var effects: Array = []

	func on_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
		effects.append({"card": card_id, "kind": kind, "at": at, "data": data})


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}
var _log: Log = null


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
	_log = Log.new()
	_hero.card_effect.connect(_log.on_effect)


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _advance_for(seconds: float) -> void:
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		_advance()


func _spawn(at: Vector2) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


func _combo() -> CombatModifier:
	for modifier: CombatModifier in _hero.modifiers():
		if CardFactory.is_combo(modifier.card_id):
			return modifier
	return null


func _hit_with(kind: StringName, is_echo: bool, victims: Array[Actor]) -> void:
	var strike: Strike = Strike.new()
	strike.kind = kind
	strike.source = _hero
	strike.origin = _hero.ground_pos
	strike.direction = Vector2.RIGHT
	strike.damage = 20.0
	strike.is_echo = is_echo
	_combo().on_strike_hit(_hero, strike, victims)


# ------------------------------------------------------------ Aceite: 4 pilhas e Lento = +60

func test_4_pilhas_e_lento_estilhacam_60_e_zeram_as_pilhas() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		assert_not_null(_combo(), "Pré-condição: o combo está ativo (Pausa e Ferrugem nas vagas) (%d qps)." % rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		dummy.status.apply_rust(4, _hero, 4.0)
		dummy.status.apply_slow(0.5, 2.0)
		var before: float = dummy.health
		var victims: Array[Actor] = [dummy]
		_hit_with(Strike.KIND_ATTACK, false, victims)
		assert_almost_eq(before - dummy.health, 60.0, EXACT, "Estilhaço: 4 pilhas = 15 x 4 = 60 de dano na hora (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Estilhaço: a ferrugem acaba (0 pilhas) (%d qps)." % rate)


func test_5_pilhas_dao_75() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		dummy.status.apply_rust(5, _hero, 4.0)
		dummy.status.apply_stop(1.0)
		var before: float = dummy.health
		var victims: Array[Actor] = [dummy]
		_hit_with(Strike.KIND_SPECIAL, false, victims)
		assert_almost_eq(before - dummy.health, 75.0, EXACT, "Estilhaço: 5 pilhas em alvo Parado = 75 (%d qps)." % rate)


func test_a_badalada_muda_em_alvo_enferrujado_estilhaca_no_mesmo_golpe() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
		_advance()
		dummy.status.apply_rust(4, _hero, 4.0)
		var before: float = dummy.health
		_input.next.special_pressed = true
		_advance_for(0.4)
		assert_true(dummy.status.is_stopped(), "Pré-condição: a Badalada Muda parou o alvo (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Estilhaço: a Badalada Muda em alvo com 4 pilhas as consome no mesmo golpe (%d qps)." % rate)
		var dealt: float = before - dummy.health
		assert_gte(dealt, 60.0 + 1.0, "Estilhaço: o alvo levou o golpe e mais os 60 do estilhaço (%d qps)." % rate)
		var combos: Array = _log.effects.filter(func(e: Dictionary) -> bool: return e["kind"] == Hero.EFFECT_COMBO)
		assert_eq(combos.size(), 1, "Estilhaço: 1 efeito de combo por estilhaço (%d qps)." % rate)
		if not combos.is_empty():
			assert_eq(int(combos[0]["data"]["stacks"]), 4, "Efeito: stacks é 4 (%d qps)." % rate)
			assert_almost_eq(float(combos[0]["data"]["damage"]), 60.0, EXACT, "Efeito: damage é 60 (%d qps)." % rate)


# ------------------------------------------------------------ Aceite: sem Lento/Parado, na Hora Parada, eco

func test_sem_lento_ou_parado_nao_estilhaca() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		dummy.status.apply_rust(4, _hero, 4.0)
		var before: float = dummy.health
		var victims: Array[Actor] = [dummy]
		_hit_with(Strike.KIND_ATTACK, false, victims)
		assert_almost_eq(dummy.health, before, EXACT, "Estilhaço: sem Lento nem Parado não causa dano (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 4, "Estilhaço: a ferrugem fica onde está (%d qps)." % rate)


func test_sem_pilhas_nao_faz_nada() -> void:
	_room_with(FULL_DECK, 60)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
	dummy.status.apply_slow(0.5, 2.0)
	var before: float = dummy.health
	var victims: Array[Actor] = [dummy]
	_hit_with(Strike.KIND_ATTACK, false, victims)
	assert_almost_eq(dummy.health, before, EXACT, "Estilhaço: alvo Lento sem ferrugem não leva nada.")
	assert_eq(_log.effects.size(), 0, "Estilhaço: sem estilhaço, sem efeito.")


func test_na_hora_parada_nao_estilhaca() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		dummy.status.apply_rust(4, _hero, 4.0)
		dummy.status.apply_slow(0.5, 2.0)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var before: float = dummy.health
		var victims: Array[Actor] = [dummy]
		_hit_with(Strike.KIND_ATTACK, false, victims)
		assert_almost_eq(dummy.health, before, EXACT, "Regra: na Hora Parada não estilhaça (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 4, "Regra: na Hora Parada as pilhas ficam (%d qps)." % rate)


func test_eco_dano_de_ferrugem_e_esquiva_nao_estilhacam() -> void:
	for rate: int in RATES:
		_room_with(FULL_DECK, rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		dummy.status.apply_rust(4, _hero, 4.0)
		dummy.status.apply_slow(0.5, 2.0)
		var before: float = dummy.health
		var victims: Array[Actor] = [dummy]
		_hit_with(Strike.KIND_ATTACK, true, victims)
		_hit_with(Strike.KIND_DOT, false, victims)
		_hit_with(Strike.KIND_DODGE, false, victims)
		assert_almost_eq(dummy.health, before, EXACT, "Regra: eco, dano de ferrugem e golpe de esquiva não estilhaçam (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 4, "Regra: as pilhas ficam (%d qps)." % rate)


# ------------------------------------------------------------ O combo apagado

func test_combo_apagado_sem_o_naipe_nao_estilhaca() -> void:
	for rate: int in RATES:
		# Pausa + combo, sem nenhuma carta de Ferrugem: o combo fica na vaga mas não chega ao herói.
		_room_with([["pausa_especial", 1], ["combo_estilhaco", 1]], rate)
		assert_null(_combo(), "Pré-condição: o combo está apagado (falta Ferrugem) (%d qps)." % rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
		_advance()
		dummy.status.apply_rust(4, _hero, 4.0)
		_input.next.special_pressed = true
		_advance_for(0.4)
		assert_true(dummy.status.is_stopped(), "Pré-condição: a Badalada Muda parou o alvo (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 4, "Estilhaço apagado: as pilhas ficam (%d qps)." % rate)
