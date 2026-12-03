extends GutTest
## Instante Perfeito (pausa_esquiva, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.5):
##   1. Esquivar através de um golpe inimigo, N1/N2/N3, deixa todos os inimigos vivos (elite incluído) com
##      time_factor 0,50 por 2,0 / 2,5 / 3,0 s.
##   2. Um segundo golpe evitado 1,0 s depois não dispara de novo; depois de 4,0 s volta a disparar.
##   3. Não para o relógio da sala. (Extra do contrato: na Hora Parada nada dispara; emite card_effect janela_armada.)
## O Lento mora no EnemyStatus (src/ai/enemy_status.gd); a carta só diz o fator e os segundos (cards.json).
## Tempo no relógio da simulação (world.sim_time), tolerância de 2 passos. Cada aceite roda a 60 e a 144 qps.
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
const SECONDS_BY_LEVEL: Array[float] = [2.0, 2.5, 3.0]
const COOLDOWN: float = 4.0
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
	var recharges: Array = []

	func on_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
		var entry: Dictionary = {"card": card_id, "kind": kind, "at": at, "data": data}
		if kind == Hero.EFFECT_RECHARGE:
			recharges.append(entry)
		else:
			effects.append(entry)


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _clock: float = 0.0
var _enemies_cfg: Dictionary = {}
var _log: Log = null


func _room_with(level: int, rate: int) -> void:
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
	deck.take(&"pausa_esquiva", level - 1)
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
	while _clock < end - EXACT * 0.01:
		_advance()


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


func _enemy_strike() -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ENEMY_MELEE
	strike.shape = Strike.Shape.CIRCLE
	strike.origin = _hero.ground_pos
	strike.direction = Vector2.LEFT
	strike.reach = 1.5
	strike.damage = 10.0
	return strike


# Esquiva real do herói e, dentro da janela de invencibilidade (0,18 s), um golpe inimigo atravessa.
# Devolve se o golpe feriu o herói. O fator dos inimigos fica a cargo do teste.
func _dodge_and_get_struck() -> bool:
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance()
	_advance()
	return _room.world.strike_hero(_enemy_strike())


# Os fatores de tempo de uma lista de inimigos agora.
func _factors(enemies: Array[Enemy]) -> Array[float]:
	var list: Array[float] = []
	for enemy: Enemy in enemies:
		list.append(enemy.time_factor)
	return list


# ------------------------------------------------------------ Aceite 1

func test_esquivar_atraves_do_golpe_deixa_todos_lentos_em_050() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			_room_with(level, rate)
			var enemies: Array[Enemy] = [
				_spawn(_hero.ground_pos + Vector2(-3.0, 0.0)),
				_spawn(_hero.ground_pos + Vector2(-5.0, 2.0)),
				_spawn(_hero.ground_pos + Vector2(-5.0, -2.0), true),
			]
			_advance()
			var hurt: bool = _dodge_and_get_struck()
			assert_false(hurt, "Pré-condição: o golpe atravessou o herói invencível (N%d, %d qps)." % [level, rate])
			assert_eq(_hero.health, HERO_HEALTH, "Pré-condição: o herói não perdeu vida (N%d, %d qps)." % [level, rate])
			var begin: float = _clock
			for factor: float in _factors(enemies):
				assert_almost_eq(factor, 0.50, EXACT, "Instante Perfeito N%d: todos os inimigos (elite incluído) ficam com time_factor 0,50 (%d qps)." % [level, rate])
			var finish: float = -1.0
			var end: float = _clock + 5.0
			while _clock < end and finish < 0.0:
				_advance()
				if enemies[2].time_factor > 0.999:
					finish = _clock
			assert_gt(finish, 0.0, "Instante Perfeito: o Lento acaba (N%d, %d qps)." % [level, rate])
			assert_almost_eq(finish - begin, SECONDS_BY_LEVEL[level - 1], 2.0 * _step + 0.001, "Instante Perfeito N%d: Lento por %.1f s (%d qps)." % [level, SECONDS_BY_LEVEL[level - 1], rate])


func test_lento_mais_fraco_sobe_para_050_e_renova() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var enemy: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
		enemy.status.apply_slow(0.70, 1.0)
		var mod: CombatModifier = _hero.modifiers()[0]
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_almost_eq(enemy.time_factor, 0.50, EXACT, "Instante Perfeito: o Lento de 30%% sobe para 50%% (%d qps)." % rate)
		assert_almost_eq(enemy.status.seconds_left(EnemyStatus.LENTO), 2.0, EXACT, "Instante Perfeito: a duração renova para 2,0 s (%d qps)." % rate)


func test_inimigo_morto_nao_entra_na_conta() -> void:
	_room_with(1, 60)
	var live: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
	var dead: Enemy = _spawn(_hero.ground_pos + Vector2(-4.0, 0.0))
	dead.health = 0.0
	var mod: CombatModifier = _hero.modifiers()[0]
	mod.on_hit_avoided(_hero, _enemy_strike())
	assert_almost_eq(live.time_factor, 0.50, EXACT, "Instante Perfeito: o inimigo vivo fica Lento.")
	assert_eq(_log.effects.size(), 1, "Instante Perfeito: um golpe evitado emite 1 efeito.")
	if not _log.effects.is_empty():
		assert_eq(int(_log.effects[0]["data"]["enemies"]), 1, "Instante Perfeito: só 1 inimigo vivo foi atingido.")


# ------------------------------------------------------------ Aceite 2: recarga de 4,0 s

func test_segundo_golpe_evitado_em_1_s_nao_dispara_e_depois_de_4_s_dispara() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var enemy: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
		var mod: CombatModifier = _hero.modifiers()[0]
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_eq(_log.effects.size(), 1, "Pré-condição: o 1º golpe evitado dispara (%d qps)." % rate)
		_advance_for(1.0)
		var left_before: float = enemy.status.seconds_left(EnemyStatus.LENTO)
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_eq(_log.effects.size(), 1, "Instante Perfeito: o 2º golpe evitado 1,0 s depois não dispara (%d qps)." % rate)
		assert_almost_eq(enemy.status.seconds_left(EnemyStatus.LENTO), left_before, EXACT, "Instante Perfeito: o Lento não renova com a carta em recarga (%d qps)." % rate)
		assert_almost_eq(float((mod as Object).call("cooldown_left")), 3.0, 2.0 * _step + 0.001, "Instante Perfeito: a recarga corre no relógio do herói (%d qps)." % rate)
		_advance_for(3.0 + 2.0 * _step)
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_eq(_log.effects.size(), 2, "Instante Perfeito: 4,0 s depois do 1º, volta a disparar (%d qps)." % rate)
		assert_almost_eq(enemy.status.seconds_left(EnemyStatus.LENTO), 2.0, EXACT, "Instante Perfeito: o novo disparo renova o Lento (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 3: relógio da sala e Hora Parada

func test_nao_para_o_relogio_da_sala() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var enemy: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
		var before: float = _room.world.sim_time
		var mod: CombatModifier = _hero.modifiers()[0]
		mod.on_hit_avoided(_hero, _enemy_strike())
		_advance_for(1.0)
		assert_almost_eq(_room.world.sim_time - before, 1.0, 2.0 * _step + 0.001, "Instante Perfeito: o relógio da sala corre normal com o Lento ligado (%d qps)." % rate)
		assert_almost_eq(enemy.time_factor, 0.50, EXACT, "Pré-condição: o inimigo continua Lento (%d qps)." % rate)


func test_na_hora_parada_nada_dispara() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var enemy: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var mod: CombatModifier = _hero.modifiers()[0]
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_false(enemy.status.is_active(EnemyStatus.LENTO), "Regra: na Hora Parada o Instante Perfeito não aplica Lento (%d qps)." % rate)
		assert_eq(_log.effects.size(), 0, "Regra: na Hora Parada não emite efeito (%d qps)." % rate)
		assert_almost_eq(float((mod as Object).call("cooldown_left")), 0.0, EXACT, "Regra: na Hora Parada a recarga não começa (%d qps)." % rate)


func test_emite_recarga_com_a_duracao_total_para_o_hud() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var _enemy: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
		var mod: CombatModifier = _hero.modifiers()[0]
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_eq(_log.recharges.size(), 1, "Instante Perfeito: ao disparar, 1 recarga começa (%d qps)." % rate)
		if _log.recharges.is_empty():
			continue
		assert_eq(_log.recharges[0]["card"], &"pausa_esquiva", "Recarga: leva o id da carta (%d qps)." % rate)
		assert_almost_eq(float(_log.recharges[0]["data"]["seconds"]), 4.0, EXACT, "Recarga: seconds é a duração total, 4,0 s (%d qps)." % rate)
		mod.on_hit_avoided(_hero, _enemy_strike())
		assert_eq(_log.recharges.size(), 1, "Recarga: um golpe durante a recarga não reinicia o anel (%d qps)." % rate)


func test_emite_janela_armada_com_os_numeros_do_nivel() -> void:
	_room_with(3, 60)
	var _enemy: Enemy = _spawn(_hero.ground_pos + Vector2(-3.0, 0.0))
	var mod: CombatModifier = _hero.modifiers()[0]
	mod.on_hit_avoided(_hero, _enemy_strike())
	assert_eq(_log.effects.size(), 1, "Instante Perfeito: 1 golpe evitado emite 1 efeito.")
	if _log.effects.is_empty():
		return
	var effect: Dictionary = _log.effects[0]
	assert_eq(effect["card"], &"pausa_esquiva", "Efeito: leva o id da carta.")
	assert_eq(effect["kind"], Hero.EFFECT_WINDOW_ARMED, "Efeito: o kind é janela_armada.")
	assert_almost_eq(float(effect["data"]["seconds"]), 3.0, EXACT, "Efeito: seconds é 3,0 em N3.")
	assert_almost_eq(float(effect["data"]["factor"]), 0.5, EXACT, "Efeito: factor é 0,5.")
