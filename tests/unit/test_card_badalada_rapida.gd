extends GutTest
## Badalada Rápida (pressa_especial, Pacote 2 Lote 1, 03/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.3):
##   1. Badalada em recarga (4,0 s) + 1 golpe de ataque que acerta 1 inimigo tira 0,40 / 0,55 / 0,70 s em N1/N2/N3.
##   2. 1 golpe que acerta 4 inimigos ao mesmo tempo tira só 0,40 s no N1 (uma vez por golpe, não por inimigo).
##   3. Golpe que erra, eco ou golpe na Hora Parada tira 0 s.
## Método: a mesma sequência com e sem a carta (controle). A diferença da recarga é a redução da carta, e
## como os dois caminhos têm as mesmas entradas, a diferença tem de sair exata (tolerância 0,001).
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
const REDUCTION_BY_LEVEL: Array[float] = [0.40, 0.55, 0.70]
const EXACT: float = 0.001
const ONE_TARGET: Array[Vector2] = [Vector2(1.2, 0.0)]
# Quatro alvos dentro do arco de 120° do golpe 1 (a 1,2 U), espalhados em ±20°.
const FOUR_TARGETS: Array[Vector2] = [
	Vector2(1.128, -0.410),
	Vector2(1.191, -0.146),
	Vector2(1.191, 0.146),
	Vector2(1.128, 0.410),
]
const FAR_TARGET: Array[Vector2] = [Vector2(5.0, 0.0)]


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


# Relógio da simulação (world.sim_time): a pausa de acerto (hitstop) não conta, como no jogo.
func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _spawn_dummy(at: Vector2) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	# Sem empurrão: os alvos ficam onde o golpe os encontrou.
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


# Usa o Especial (a recarga de 4,0 s começa), espera ele acabar, dá UM golpe de ataque e segue 1,0 s.
# Devolve a recarga que sobrou no fim e quantos alvos o golpe de ataque acertou.
func _cooldown_after_attack(rate: int, cards: Array, points: Array[Vector2]) -> Dictionary:
	_room_with(cards, rate)
	var dummies: Array[Enemy] = []
	for point: Vector2 in points:
		dummies.append(_spawn_dummy(_hero.ground_pos + point))
	while _clock < 0.2:
		_advance()
	_input.next.special_pressed = true
	_advance()
	var guard: int = 0
	while _hero.state != Hero.State.FREE and guard < 600:
		_advance()
		guard += 1
	var before: Array[float] = []
	for dummy: Enemy in dummies:
		before.append(dummy.health)
	_input.next.attack_pressed = true
	var end: float = _clock + 1.0
	while _clock < end:
		_advance()
	var hit: int = 0
	for index: int in dummies.size():
		if dummies[index].health < before[index] - 0.001:
			hit += 1
	return {"left": _hero.special_cooldown_left(), "hit": hit}


# ------------------------------------------------------------ Aceite 1: 0,40 / 0,55 / 0,70 em N1 / N2 / N3

func test_um_golpe_tira_040_055_070_da_recarga() -> void:
	for rate: int in RATES:
		var control: Dictionary = _cooldown_after_attack(rate, [], ONE_TARGET)
		for level: int in [1, 2, 3]:
			var run: Dictionary = _cooldown_after_attack(rate, [["pressa_especial", level]], ONE_TARGET)
			assert_eq(int(run["hit"]), 1, "Pré-condição: o golpe de ataque acertou 1 inimigo (N%d, %d qps)." % [level, rate])
			var reduction: float = float(control["left"]) - float(run["left"])
			assert_almost_eq(reduction, REDUCTION_BY_LEVEL[level - 1], EXACT, "Badalada Rápida N%d: 1 golpe que acerta 1 inimigo tira %.2f s da recarga (%d qps)." % [level, REDUCTION_BY_LEVEL[level - 1], rate])


# ------------------------------------------------------------ Aceite 2: 4 alvos, uma vez só

func test_quatro_alvos_no_mesmo_golpe_tiram_so_040_no_n1() -> void:
	for rate: int in RATES:
		var control: Dictionary = _cooldown_after_attack(rate, [], FOUR_TARGETS)
		var run: Dictionary = _cooldown_after_attack(rate, [["pressa_especial", 1]], FOUR_TARGETS)
		assert_eq(int(run["hit"]), 4, "Pré-condição: o golpe de ataque acertou os 4 alvos (%d qps)." % rate)
		var reduction: float = float(control["left"]) - float(run["left"])
		assert_almost_eq(reduction, 0.40, EXACT, "Regra: um golpe que acerta 4 inimigos tira 0,40 s uma vez só, não 1,60 s (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 3: erro, eco e Hora Parada tiram 0

func test_golpe_que_erra_nao_tira_recarga() -> void:
	for rate: int in RATES:
		var control: Dictionary = _cooldown_after_attack(rate, [], FAR_TARGET)
		var run: Dictionary = _cooldown_after_attack(rate, [["pressa_especial", 1]], FAR_TARGET)
		assert_eq(int(run["hit"]), 0, "Pré-condição: o golpe errou o alvo longe (%d qps)." % rate)
		assert_almost_eq(float(run["left"]), float(control["left"]), EXACT, "Regra: golpe que erra tira 0 s da recarga (%d qps)." % rate)


func test_golpe_de_eco_nao_tira_recarga() -> void:
	for rate: int in RATES:
		_room_with([["pressa_especial", 1]], rate)
		var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
		_input.next.special_pressed = true
		_advance()
		var guard: int = 0
		while _hero.state != Hero.State.FREE and guard < 600:
			_advance()
			guard += 1
		var mod: CombatModifier = _hero.modifiers()[0]
		var echo: Strike = Strike.new()
		echo.kind = Strike.KIND_ATTACK
		echo.is_echo = true
		echo.source = _hero
		echo.origin = _hero.ground_pos
		echo.direction = Vector2.RIGHT
		echo.damage = 7.0
		var victims: Array[Actor] = [dummy]
		var before: float = _hero.special_cooldown_left()
		mod.on_strike_hit(_hero, echo, victims)
		assert_gt(before, 0.0, "Pré-condição: a recarga da Badalada está correndo (%d qps)." % rate)
		assert_almost_eq(_hero.special_cooldown_left(), before, EXACT, "Regra: o eco não tira recarga da Badalada (%d qps)." % rate)


func test_golpe_na_hora_parada_nao_tira_recarga() -> void:
	for rate: int in RATES:
		_room_with([["pressa_especial", 1]], rate)
		var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
		_input.next.special_pressed = true
		_advance()
		var guard: int = 0
		while _hero.state != Hero.State.FREE and guard < 600:
			_advance()
			guard += 1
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
		var victims: Array[Actor] = [dummy]
		var before: float = _hero.special_cooldown_left()
		mod.on_strike_hit(_hero, strike, victims)
		assert_almost_eq(_hero.special_cooldown_left(), before, EXACT, "Regra: golpe na Hora Parada tira 0 s da recarga (%d qps)." % rate)


# ------------------------------------------------------------ Regra extra: o mesmo golpe conta uma vez

func test_mesmo_golpe_chamado_duas_vezes_conta_uma() -> void:
	for rate: int in RATES:
		_room_with([["pressa_especial", 1]], rate)
		var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
		_input.next.special_pressed = true
		_advance()
		var guard: int = 0
		while _hero.state != Hero.State.FREE and guard < 600:
			_advance()
			guard += 1
		var mod: CombatModifier = _hero.modifiers()[0]
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.source = _hero
		strike.origin = _hero.ground_pos
		strike.direction = Vector2.RIGHT
		strike.damage = 20.0
		var victims: Array[Actor] = [dummy]
		var before: float = _hero.special_cooldown_left()
		mod.on_strike_hit(_hero, strike, victims)
		mod.on_strike_hit(_hero, strike, victims)
		assert_almost_eq(before - _hero.special_cooldown_left(), 0.40, EXACT, "Regra: o mesmo golpe reduz a recarga uma vez só (N1, %d qps)." % rate)


# ------------------------------------------------------------ Hero.card_effect (recarga)

class EffectLog extends RefCounted:
	var effects: Array = []

	func on_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
		effects.append({"card": card_id, "kind": kind, "at": at, "data": data})


func test_emite_recarga_uma_vez_por_golpe_com_os_segundos_tirados() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			_room_with([["pressa_especial", level]], rate)
			var dummies: Array[Enemy] = []
			for point: Vector2 in FOUR_TARGETS:
				dummies.append(_spawn_dummy(_hero.ground_pos + point))
			var log: EffectLog = EffectLog.new()
			_hero.card_effect.connect(log.on_effect)
			_input.next.special_pressed = true
			_advance()
			var guard: int = 0
			while _hero.state != Hero.State.FREE and guard < 600:
				_advance()
				guard += 1
			log.effects.clear()
			var mod: CombatModifier = _hero.modifiers()[0]
			var strike: Strike = Strike.new()
			strike.kind = Strike.KIND_ATTACK
			strike.source = _hero
			strike.origin = _hero.ground_pos
			strike.direction = Vector2.RIGHT
			strike.damage = 20.0
			var victims: Array[Actor] = []
			for dummy: Enemy in dummies:
				victims.append(dummy)
			mod.on_strike_hit(_hero, strike, victims)
			assert_eq(log.effects.size(), 1, "Badalada Rápida: 1 golpe em 4 inimigos emite 1 efeito (N%d, %d qps)." % [level, rate])
			if log.effects.is_empty():
				continue
			var effect: Dictionary = log.effects[0]
			assert_eq(effect["card"], &"pressa_especial", "Efeito: leva o id da carta (N%d, %d qps)." % [level, rate])
			assert_eq(effect["kind"], Hero.EFFECT_RECHARGE, "Efeito: o kind é recarga (N%d, %d qps)." % [level, rate])
			assert_almost_eq(float(effect["data"]["seconds"]), REDUCTION_BY_LEVEL[level - 1], EXACT, "Efeito: seconds é o que o golpe tirou (N%d, %d qps)." % [level, rate])
			assert_almost_eq(float(effect["data"]["cooldown_left"]), _hero.special_cooldown_left(), EXACT, "Efeito: cooldown_left é o que sobrou da recarga (N%d, %d qps)." % [level, rate])


func test_nao_emite_recarga_quando_nao_tira_nada() -> void:
	for rate: int in RATES:
		_room_with([["pressa_especial", 1]], rate)
		var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
		var log: EffectLog = EffectLog.new()
		_hero.card_effect.connect(log.on_effect)
		var mod: CombatModifier = _hero.modifiers()[0]
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		strike.source = _hero
		strike.origin = _hero.ground_pos
		strike.direction = Vector2.RIGHT
		strike.damage = 20.0
		var victims: Array[Actor] = [dummy]
		# Badalada pronta (sem recarga): nada a tirar, nada a mostrar.
		mod.on_strike_hit(_hero, strike, victims)
		assert_eq(log.effects.size(), 0, "Badalada Rápida: sem recarga em andamento não emite efeito (%d qps)." % rate)
		# Eco e golpe que erra (sem vítimas) também não.
		var echo: Strike = strike.duplicate_strike()
		echo.is_echo = true
		mod.on_strike_hit(_hero, echo, victims)
		var none: Array[Actor] = []
		mod.on_strike_hit(_hero, strike, none)
		assert_eq(log.effects.size(), 0, "Badalada Rápida: eco e golpe que erra não emitem efeito (%d qps)." % rate)
