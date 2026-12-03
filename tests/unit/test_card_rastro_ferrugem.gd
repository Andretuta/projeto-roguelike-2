extends GutTest
## Rastro de Ferrugem (ferrugem_esquiva, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §1.7):
##   1. A esquiva cria uma faixa com duração 2,5 / 3,5 / 4,5 s; inimigo sobre a faixa ganha 1 pilha em 0,0 s, a 2ª em
##      0,5 s, a 3ª em 1,0 s, até no máximo 5.
##   2. Inimigo fora da faixa (> 0,5 + raio do corpo) ganha 0 pilhas.
##   3. Criar 4 rastros mantém no máximo 3 ativos; durante a Hora Parada o rastro não vence nem aplica pilhas.
## A ferrugem mora no EnemyStatus (src/ai/enemy_status.gd). Números em cards.json. Cada aceite roda a 60 e a 144 qps.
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
const DURATION_BY_LEVEL: Array[float] = [2.5, 3.5, 4.5]
const BODY: float = 0.45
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
	deck.take(&"ferrugem_esquiva", level - 1)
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


func _spawn(at: Vector2) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste_sem_empurrao", {"no_knockback": true})
	_room.world.add_enemy(enemy, at)
	return enemy


func _mod() -> CombatModifier:
	return _hero.modifiers()[0]


func _strips() -> Array:
	return _mod().call("strips")


# Esquiva real para a direita (o herói sai de (10, 6)).
func _dodge() -> void:
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance()


# Faixa "de teste": nasce num ponto qualquer (chamada direta do gancho) e fica parada onde está.
func _strip_at(origin: Vector2, direction: Vector2 = Vector2.RIGHT) -> void:
	_mod().on_dodge_started(_hero, origin, direction)


# ------------------------------------------------------------ Aceite 1: duração e pilhas no tempo

func test_faixa_dura_25_35_45_s() -> void:
	for rate: int in RATES:
		for level: int in [1, 2, 3]:
			_room_with(level, rate)
			_dodge()
			var born: float = _clock
			assert_eq(_strips().size(), 1, "Pré-condição: a esquiva criou 1 faixa (N%d, %d qps)." % [level, rate])
			var gone: float = -1.0
			var end: float = _clock + 6.0
			while _clock < end and gone < 0.0:
				_advance()
				if _strips().is_empty():
					gone = _clock
			assert_gt(gone, 0.0, "Rastro: a faixa acaba (N%d, %d qps)." % [level, rate])
			assert_almost_eq(gone - born, DURATION_BY_LEVEL[level - 1], 3.0 * _step + 0.001, "Rastro N%d: a faixa dura %.1f s (%d qps)." % [level, DURATION_BY_LEVEL[level - 1], rate])


func test_pilhas_a_cada_05_s_ate_5_sobre_a_faixa() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		# A faixa vai de (10, 6) a (13,2, 6): o inimigo fica no meio dela.
		var dummy: Enemy = _spawn(Vector2(11.6, 6.0))
		_dodge()
		var times: Array[float] = []
		var last: int = 0
		var end: float = _clock + 2.4
		while _clock < end:
			_advance()
			var now: int = dummy.status.stacks(EnemyStatus.FERRUGEM)
			if now > last:
				times.append(_clock)
			last = now
		assert_eq(times.size(), 5, "Rastro: 5 pilhas em 2,4 s sobre a faixa (%d qps)." % rate)
		if times.size() < 5:
			continue
		assert_lt(times[0] - 0.0, 0.2, "Rastro: a 1ª pilha chega logo que a faixa chega ao inimigo (%d qps)." % rate)
		for index: int in range(1, 5):
			assert_almost_eq(times[index] - times[index - 1], 0.5, 2.0 * _step + 0.001, "Rastro: a pilha %d chega 0,5 s depois da anterior (%d qps)." % [index + 1, rate])
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 5, "Rastro: o teto é de 5 pilhas (%d qps)." % rate)


func test_pilhas_chegam_com_o_dano_por_pilha_do_herói() -> void:
	_room_with(1, 60)
	var dummy: Enemy = _spawn(Vector2(11.6, 6.0))
	_dodge()
	_advance_for(0.2)
	assert_gte(dummy.status.stacks(EnemyStatus.FERRUGEM), 1, "Pré-condição: o inimigo levou a 1ª pilha.")
	assert_almost_eq(_hero.rust_damage_per_stack(), 4.0, EXACT, "Rastro: o dano por pilha da carta é 4.")


# ------------------------------------------------------------ Aceite 2: fora da faixa

func test_inimigo_fora_da_faixa_ganha_zero_pilhas() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		# Perto da borda: 0,90 U do eixo (dentro de 0,5 + 0,45) e 1,00 U (fora).
		var inside: Enemy = _spawn(Vector2(11.6, 6.90))
		var outside: Enemy = _spawn(Vector2(11.6, 7.00))
		var far: Enemy = _spawn(Vector2(11.6, 9.0))
		_dodge()
		_advance_for(1.0)
		assert_gte(inside.status.stacks(EnemyStatus.FERRUGEM), 1, "Rastro: a 0,90 U do eixo ainda pisa na faixa (%d qps)." % rate)
		assert_eq(outside.status.stacks(EnemyStatus.FERRUGEM), 0, "Rastro: a 1,00 U do eixo (> 0,5 + 0,45) não pisa (%d qps)." % rate)
		assert_eq(far.status.stacks(EnemyStatus.FERRUGEM), 0, "Rastro: longe da faixa, 0 pilhas (%d qps)." % rate)


func test_inimigo_atras_do_ponto_de_partida_nao_pisa() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var behind: Enemy = _spawn(Vector2(8.0, 6.0))
		_dodge()
		_advance_for(1.0)
		assert_eq(behind.status.stacks(EnemyStatus.FERRUGEM), 0, "Rastro: a faixa só vai para a frente da esquiva (%d qps)." % rate)


# ------------------------------------------------------------ Relógio por inimigo

func test_duas_faixas_sobrepostas_nao_estouram_pilhas() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var origin: Vector2 = _hero.ground_pos + Vector2(3.0, 0.0)
		var dummy: Enemy = _spawn(origin + Vector2(0.0, 0.5))
		_strip_at(origin)
		_strip_at(origin)
		_advance_for(1.02)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 3, "Rastro: 2 faixas no mesmo ponto dão 1 pilha por 0,5 s (3 pilhas em 1,0 s), não o dobro (%d qps)." % rate)


func test_sair_e_entrar_de_novo_nao_da_pilha_de_graca() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var origin: Vector2 = _hero.ground_pos + Vector2(3.0, 0.0)
		var dummy: Enemy = _spawn(origin + Vector2(0.0, 0.5))
		_strip_at(origin)
		_advance_for(0.1)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 1, "Pré-condição: 1 pilha ao entrar (%d qps)." % rate)
		dummy.ground_pos = origin + Vector2(0.0, 3.0)
		_advance_for(0.1)
		dummy.ground_pos = origin + Vector2(0.0, 0.5)
		_advance_for(0.1)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 1, "Rastro: sair e entrar antes de 0,5 s não dá pilha extra (%d qps)." % rate)


func test_parado_de_carta_continua_levando_pilhas() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var origin: Vector2 = _hero.ground_pos + Vector2(3.0, 0.0)
		var dummy: Enemy = _spawn(origin + Vector2(0.0, 0.5))
		dummy.status.apply_stop(2.0)
		_strip_at(origin)
		_advance_for(1.02)
		assert_true(dummy.status.is_stopped(), "Pré-condição: o inimigo está Parado (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 3, "Rastro: em Parado de carta a faixa segue aplicando (%d qps)." % rate)


# ------------------------------------------------------------ Aceite 3: no máximo 3 faixas e Hora Parada

func test_4_rastros_mantem_so_3_e_apaga_o_mais_antigo() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var origins: Array[Vector2] = [Vector2(2.0, 2.0), Vector2(4.0, 2.0), Vector2(6.0, 2.0), Vector2(8.0, 2.0)]
		for origin: Vector2 in origins:
			_strip_at(origin)
		var strips: Array = _strips()
		assert_eq(strips.size(), 3, "Rastro: 4 rastros mantêm no máximo 3 ativos (%d qps)." % rate)
		var kept: Array = strips.map(func(strip: Dictionary) -> Vector2: return strip["origin"])
		assert_false(kept.has(origins[0]), "Rastro: o mais antigo é o que sai (%d qps)." % rate)
		assert_true(kept.has(origins[3]), "Rastro: o mais novo fica (%d qps)." % rate)


func test_hora_parada_nao_cria_faixa() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		_strip_at(_hero.ground_pos)
		assert_eq(_strips().size(), 0, "Regra: esquiva na Hora Parada não cria faixa (%d qps)." % rate)
		assert_eq(_log.effects.size(), 0, "Regra: na Hora Parada não emite faixa_nasce (%d qps)." % rate)


func test_hora_parada_pausa_a_faixa_sem_vencer_nem_aplicar_pilhas() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		var origin: Vector2 = _hero.ground_pos + Vector2(3.0, 0.0)
		var dummy: Enemy = _spawn(origin + Vector2(0.0, 3.0))
		_strip_at(origin)
		_advance_for(0.5)
		var left_before: float = float(_strips()[0]["seconds_left"])
		dummy.ground_pos = origin + Vector2(0.0, 0.5)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		_advance_for(1.0)
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada segue ligada (%d qps)." % rate)
		assert_almost_eq(float(_strips()[0]["seconds_left"]), left_before, EXACT, "Regra: a faixa não vence durante a Hora Parada (%d qps)." % rate)
		assert_eq(dummy.status.stacks(EnemyStatus.FERRUGEM), 0, "Regra: a faixa não aplica pilha durante a Hora Parada (%d qps)." % rate)


func test_emite_faixa_nasce_com_os_numeros_do_nivel() -> void:
	_room_with(3, 60)
	_dodge()
	var born: Array = _log.effects.filter(func(e: Dictionary) -> bool: return e["kind"] == Hero.EFFECT_STRIP_BORN)
	assert_eq(born.size(), 1, "Efeito: 1 esquiva emite 1 faixa_nasce.")
	if born.is_empty():
		return
	var effect: Dictionary = born[0]
	assert_eq(effect["card"], &"ferrugem_esquiva", "Efeito: leva o id da carta.")
	assert_almost_eq(float(effect["data"]["seconds"]), 4.5, EXACT, "Efeito: seconds é 4,5 em N3.")
	assert_almost_eq(float(effect["data"]["length"]), 3.2, EXACT, "Efeito: length é 3,2.")
	assert_almost_eq(float(effect["data"]["width"]), 1.0, EXACT, "Efeito: width é 1,0.")
	assert_eq(effect["data"]["direction"], Vector2.RIGHT, "Efeito: direction é a da esquiva.")


func test_a_faixa_vai_ate_onde_o_heroi_chegou_no_maximo_32() -> void:
	for rate: int in RATES:
		_room_with(1, rate)
		_dodge()
		_advance_for(0.5)
		var strip: Dictionary = _strips()[0]
		var length: float = (strip["end"] as Vector2).distance_to(strip["origin"] as Vector2)
		assert_almost_eq(length, 3.2, 0.01, "Rastro: a faixa tem 3,2 U depois da esquiva inteira (%d qps)." % rate)
