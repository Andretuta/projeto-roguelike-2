extends GutTest
## Badalada Oxidante (ferrugem_especial, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.4):
##   1. Badalada N1/N2/N3 em inimigo sem ferrugem aplica 3 / 4 / 5 pilhas e causa 48 / 64 / 80 de dano total de
##      KIND_DOT em 4,0 s.
##   2. Com Lâmina Corroída N3 (6 dps/pilha) + Badalada Oxidante N1 (3 pilhas), o alvo recebe 3 pilhas a 6 dps/pilha
##      (72 em 4 s) e nunca passa de 5 pilhas.
##   3. Badalada na Hora Parada aplica 0 pilhas.
## A ferrugem mora no EnemyStatus (src/ai/enemy_status.gd); a carta só diz as pilhas e o dano por pilha (cards.json).
## O dano é medido pela vida do boneco (a vida de 100 000 não acaba). Cada aceite roda a 60 e a 144 qps.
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
const STACKS_BY_LEVEL: Array[int] = [3, 4, 5]
const DOT_BY_LEVEL: Array[float] = [48.0, 64.0, 80.0]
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


class Log extends RefCounted:
	var effects: Array = []

	func on_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
		effects.append({"card": card_id, "kind": kind, "at": at, "data": data})


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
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
	_log = Log.new()
	_hero.card_effect.connect(_log.on_effect)


func _advance_for(seconds: float) -> void:
	var left: float = seconds
	while left > EXACT * 0.01:
		var dt: float = minf(_step, left)
		_room.world.step(dt)
		left -= dt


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


func _special_hit(mod: CombatModifier, victims: Array[Actor], is_echo: bool = false) -> void:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_SPECIAL
	strike.source = _hero
	strike.origin = _hero.ground_pos
	strike.direction = Vector2.RIGHT
	strike.damage = 40.0
	strike.is_echo = is_echo
	mod.on_strike_hit(_hero, strike, victims)


func _mod_in(slot: StringName) -> CombatModifier:
	for mod: CombatModifier in _hero.modifiers():
		if CardFactory.slot_of(mod.card_id) == slot:
			return mod
	return null


# ------------------------------------------------------------ Aceite 1: pilhas e dano total

func test_badalada_aplica_3_4_5_pilhas_e_48_64_80_de_dano_em_4_s() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			_room_with([["ferrugem_especial", level]], rate)
			var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
			var mod: CombatModifier = _mod_in(CombatModifier.SLOT_SPECIAL)
			var victims: Array[Actor] = [dummy]
			_special_hit(mod, victims)
			assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), STACKS_BY_LEVEL[level - 1], "Badalada Oxidante N%d: %d pilhas (%d qps)." % [level, STACKS_BY_LEVEL[level - 1], rate])
			var before: float = dummy.health
			_advance_for(4.5)
			assert_almost_eq(before - dummy.health, DOT_BY_LEVEL[level - 1], 0.01, "Badalada Oxidante N%d: %.0f de dano de ferrugem em 4,0 s (%d qps)." % [level, DOT_BY_LEVEL[level - 1], rate])
			assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Badalada Oxidante: a ferrugem acaba depois de 4,0 s (N%d, %d qps)." % [level, rate])


func test_pilhas_chegam_pela_badalada_de_verdade() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_especial", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
		_advance_for(0.1)
		_input.next.special_pressed = true
		_advance_for(1.0)
		assert_gte(dummy.status.stacks(EnemyStatus.FERRUGEM), 3, "Badalada Oxidante: a Badalada de verdade deixa 3 pilhas (%d qps)." % rate)


func test_elite_tambem_recebe_as_pilhas() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_especial", 1]], rate)
		var elite: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0), true)
		var victims: Array[Actor] = [elite]
		_special_hit(_mod_in(CombatModifier.SLOT_SPECIAL), victims)
		assert_eq(elite.status.stacks(EnemyStatus.FERRUGEM), 3, "Badalada Oxidante: elite recebe 100%% das pilhas (%d qps)." % rate)


func test_emite_uma_pilha_por_alvo() -> void:
	_room_with([["ferrugem_especial", 2]], 60)
	var first: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
	var second: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 1.0))
	var victims: Array[Actor] = [first, second]
	_special_hit(_mod_in(CombatModifier.SLOT_SPECIAL), victims)
	assert_eq(_log.effects.size(), 2, "Efeito: 1 pilha emitida por alvo atingido.")
	for effect: Dictionary in _log.effects:
		assert_eq(effect["kind"], Hero.EFFECT_STACK, "Efeito: o kind é pilha.")
		assert_eq(effect["card"], &"ferrugem_especial", "Efeito: leva o id da carta.")
		assert_eq(int(effect["data"]["stacks"]), 4, "Efeito: stacks é o total no inimigo (4 em N2).")


# ------------------------------------------------------------ Aceite 2: com a Lâmina, o maior dano por pilha

func test_com_lamina_n3_o_dano_por_pilha_e_6_e_nunca_passa_de_5_pilhas() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_ataque", 3], ["ferrugem_especial", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		var special: CombatModifier = _mod_in(CombatModifier.SLOT_SPECIAL)
		assert_almost_eq(_hero.rust_damage_per_stack(), 6.0, EXACT, "Pré-condição: o maior dano por pilha entre as cartas é 6 (%d qps)." % rate)
		var victims: Array[Actor] = [dummy]
		_special_hit(special, victims)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 3, "Oxidante N1 + Lâmina N3: 3 pilhas (%d qps)." % rate)
		var before: float = dummy.health
		_advance_for(4.5)
		assert_almost_eq(before - dummy.health, 72.0, 0.01, "Oxidante N1 + Lâmina N3: 3 pilhas a 6 dps/pilha = 72 em 4 s (%d qps)." % rate)
	for rate: int in RATES:
		_room_with([["ferrugem_ataque", 3], ["ferrugem_especial", 3]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		var victims: Array[Actor] = [dummy]
		_special_hit(_mod_in(CombatModifier.SLOT_SPECIAL), victims)
		_special_hit(_mod_in(CombatModifier.SLOT_SPECIAL), victims)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 5, "Regra: a ferrugem nunca passa de 5 pilhas (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 3: Hora Parada e eco

func test_badalada_na_hora_parada_aplica_zero_pilhas() -> void:
	for rate: int in RATES:
		_room_with([["ferrugem_especial", 1]], rate)
		var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var victims: Array[Actor] = [dummy]
		_special_hit(_mod_in(CombatModifier.SLOT_SPECIAL), victims)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra: Badalada na Hora Parada aplica 0 pilhas (%d qps)." % rate)
		assert_eq(_log.effects.size(), 0, "Regra: na Hora Parada não emite efeito (%d qps)." % rate)


func test_eco_e_golpe_de_ataque_nao_aplicam() -> void:
	_room_with([["ferrugem_especial", 1]], 60)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(2.0, 0.0))
	var mod: CombatModifier = _mod_in(CombatModifier.SLOT_SPECIAL)
	var victims: Array[Actor] = [dummy]
	_special_hit(mod, victims, true)
	assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra: o eco da Badalada não aplica pilha.")
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ATTACK
	strike.source = _hero
	mod.on_strike_hit(_hero, strike, victims)
	assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra: golpe de Ataque não aplica a ferrugem da Badalada Oxidante.")
