extends GutTest
## Cartas do T2 (01/12/2026): Mão Ligeira, Passo Duplo e Badalada Dupla, com o gancho tick.
## Aceites (design/fase-2-mecanicas-e-roguelike.md §3.2, números em cards.json):
##   Mão Ligeira N1: o combo de 3 golpes dura 0,92 s (1,150 × 0,80), com até 1 passo de folga.
##   Passo Duplo N1: 2 esquivas em menos de 0,3 s; a 3ª só depois de 0,9 s.
##   Badalada Dupla N1: 2º acerto 0,8 s depois, no mesmo centro, com 24 de dano; sem 3º.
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
const BASE_COMBO: float = 1.15
const COMBO_0_92: float = 0.92
const DODGE_TIME: float = 0.22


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
var _ended_at: float = -1.0
var _dodges: Array[float] = []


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
	_ended_at = -1.0
	_dodges.clear()
	_hero.attack_started.connect(_on_attack_started)
	_hero.dodged.connect(func(_origin: Vector2, _direction: Vector2) -> void: _dodges.append(_clock))


# Os 0,8 s da Badalada Dupla contam com o mundo andando (relógio da simulação, world.sim_time): a pausa
# de acerto congela o eco junto, como congela recargas e a janela do combo. O 0,87 s visível é aceito
# (decisão do Programador Líder, 01/12/2026).
# Relógio da simulação (world.sim_time): a pausa de acerto (hitstop) não conta, como no jogo.
# Tolerância de 2 passos nos tempos: 1 passo do golpe nascer depois da decisão + 1 de arredondamento.
func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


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


# Segundos de um combo de 3 golpes com o botão segurado (do 1º golpe ao fim do 3º).
func _combo_seconds(rate: int, cards: Array) -> float:
	_room_with(cards, rate)
	_input.next.attack_held = true
	var guard: int = 0
	while _ended_at < 0.0 and guard < 600:
		_advance()
		guard += 1
		if _started.has(2) and _hero.state == Hero.State.FREE:
			_ended_at = _clock
	if _ended_at < 0.0 or not _started.has(0):
		return -1.0
	return _ended_at - float(_started[0])


# Tempos (s) em que o herói começa uma esquiva, apertando esquiva a cada passo por 2 s.
func _dodge_starts(rate: int, cards: Array) -> Array[float]:
	_room_with(cards, rate)
	while _clock < 0.2:
		_advance()
	_dodges.clear()
	var end: float = _clock + 2.0
	while _clock < end:
		_input.next.dodge_pressed = true
		_advance()
	return _dodges.duplicate()


# Golpes do especial contra um alvo parado 1,2 U à frente. Anda para cima antes do especial, se moving.
func _special_run(rate: int, cards: Array, moving: bool) -> Dictionary:
	_room_with(cards, rate)
	var dummy: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(1.2, 0.0))
	while _clock < 0.2:
		_advance()
	if moving:
		_input.next.move = Vector2.UP
		var walk_end: float = _clock + 0.3
		while _clock < walk_end:
			_input.next.move = Vector2.UP
			_advance()
	_input.next.move = Vector2.UP if moving else Vector2.ZERO
	var hits: Array[Dictionary] = []
	var first_origin: Vector2 = Vector2.ZERO
	var echo_origin: Vector2 = Vector2.ZERO
	var captured: bool = false
	_input.next.special_pressed = true
	var end: float = _clock + 2.6
	var previous: float = dummy.health
	while _clock < end:
		_advance()
		if dummy.health < previous - 0.001:
			hits.append({"t": _clock, "dano": previous - dummy.health})
		previous = dummy.health
		if not captured and _hero.state == Hero.State.SPECIAL and _hero.is_strike_active():
			var strike: Strike = _hero.get(&"_strike")
			if strike != null:
				first_origin = strike.origin
				captured = true
				var scheduled: Array = _room.world.get(&"_scheduled")
				if not scheduled.is_empty():
					echo_origin = (scheduled[0]["strike"] as Strike).origin
	return {"hits": hits, "first_origin": first_origin, "echo_origin": echo_origin, "moved": _hero.ground_pos}


# ------------------------------------------------------------ Mão Ligeira

func test_combo_sem_carta_dura_115_60qps() -> void:
	var seconds: float = _combo_seconds(60, [])
	assert_almost_eq(seconds, BASE_COMBO, 2.0 * _step + 0.001, "Base: o combo de 3 golpes sem carta dura 1,15 s (60 qps).")


func test_combo_sem_carta_dura_115_144qps() -> void:
	var seconds: float = _combo_seconds(144, [])
	assert_almost_eq(seconds, BASE_COMBO, 2.0 * _step + 0.001, "Base: o combo de 3 golpes sem carta dura 1,15 s (144 qps).")


func test_mao_ligeira_n1_combo_092_60qps() -> void:
	var seconds: float = _combo_seconds(60, [["pressa_ataque", 1]])
	assert_almost_eq(seconds, COMBO_0_92, 2.0 * _step + 0.001, "Mão Ligeira N1: o combo de 3 golpes dura 0,92 s (60 qps, até 1 passo de folga).")


func test_mao_ligeira_n1_combo_092_144qps() -> void:
	var seconds: float = _combo_seconds(144, [["pressa_ataque", 1]])
	assert_almost_eq(seconds, COMBO_0_92, 2.0 * _step + 0.001, "Mão Ligeira N1: o combo de 3 golpes dura 0,92 s (144 qps, até 1 passo de folga).")


# ------------------------------------------------------------ Passo Duplo

func test_passo_duplo_n1_60qps() -> void:
	var starts: Array[float] = _dodge_starts(60, [["pressa_esquiva", 1]])
	assert_gte(starts.size(), 3, "Passo Duplo N1: a esquiva sai pelo menos 3 vezes em 2 s (60 qps).")
	if starts.size() < 3:
		return
	assert_lt(starts[1] - starts[0], 0.3, "Passo Duplo N1: a 2ª esquiva sai em menos de 0,3 s da 1ª (60 qps).")
	assert_gte(starts[2] - starts[0], 0.9, "Passo Duplo N1: a 3ª esquiva só sai depois de 0,9 s (60 qps).")


func test_passo_duplo_n1_144qps() -> void:
	var starts: Array[float] = _dodge_starts(144, [["pressa_esquiva", 1]])
	assert_gte(starts.size(), 3, "Passo Duplo N1: a esquiva sai pelo menos 3 vezes em 2 s (144 qps).")
	if starts.size() < 3:
		return
	assert_lt(starts[1] - starts[0], 0.3, "Passo Duplo N1: a 2ª esquiva sai em menos de 0,3 s da 1ª (144 qps).")
	assert_gte(starts[2] - starts[0], 0.9, "Passo Duplo N1: a 3ª esquiva só sai depois de 0,9 s (144 qps).")


func test_sem_carta_a_2a_esquiva_so_sai_depois_de_055() -> void:
	# Contraste: sem o Passo Duplo, a recarga de 0,55 s deixa a 2ª esquiva para depois.
	var starts: Array[float] = _dodge_starts(60, [])
	assert_gte(starts.size(), 2, "Base: a esquiva sai pelo menos 2 vezes em 2 s (60 qps).")
	if starts.size() < 2:
		return
	assert_gte(starts[1] - starts[0], 0.55, "Base: sem carta, a 2ª esquiva espera a recarga de 0,55 s (60 qps).")


# ------------------------------------------------------------ Badalada Dupla

func test_badalada_dupla_parada_60qps() -> void:
	_check_badalada(60, false)


func test_badalada_dupla_parada_144qps() -> void:
	_check_badalada(144, false)


func test_badalada_dupla_em_movimento_60qps() -> void:
	_check_badalada(60, true)


func test_badalada_dupla_em_movimento_144qps() -> void:
	_check_badalada(144, true)


func _check_badalada(rate: int, moving: bool) -> void:
	var run: Dictionary = _special_run(rate, [["eco_especial", 1]], moving)
	var hits: Array = run["hits"]
	var label: String = "%d qps, %s" % [rate, "em movimento" if moving else "parado"]
	assert_eq(hits.size(), 2, "Badalada Dupla N1: são exatamente 2 acertos (1º e eco; sem 3º) (%s)." % label)
	if hits.size() < 2:
		return
	assert_almost_eq(float(hits[0]["dano"]), 40.0, 0.5, "Badalada N1: o 1º acerto dá 40 de dano (%s)." % label)
	assert_almost_eq(float(hits[1]["dano"]), 24.0, 0.5, "Badalada Dupla N1: o 2º acerto dá 24 de dano, 60%% de 40 (%s)." % label)
	assert_almost_eq(float(hits[1]["t"]) - float(hits[0]["t"]), 0.8, 2.0 * _step + 0.001, "Badalada Dupla N1: o 2º acerto sai 0,8 s depois do 1º (%s)." % label)
	assert_true(run["echo_origin"] == run["first_origin"], "Badalada Dupla: o eco usa o mesmo centro do golpe (strike.origin fixo, decisão A6) (%s)." % label)
	if moving:
		assert_true(run["moved"] != run["first_origin"], "Badalada Dupla: com o herói em movimento o centro do eco não segue o herói (%s)." % label)


# ------------------------------------------------------------ Níveis 2 e 3 (a 60 qps)

func test_mao_ligeira_n2_combo_084_60qps() -> void:
	var seconds: float = _combo_seconds(60, [["pressa_ataque", 2]])
	assert_almost_eq(seconds, BASE_COMBO * 0.73, 2.0 * _step + 0.001, "Mão Ligeira N2: o combo de 3 golpes dura 1,15 × 0,73 = 0,84 s (60 qps, 2 passos de folga).")


func test_mao_ligeira_n3_combo_077_60qps() -> void:
	var seconds: float = _combo_seconds(60, [["pressa_ataque", 3]])
	assert_almost_eq(seconds, BASE_COMBO * 0.67, 2.0 * _step + 0.001, "Mão Ligeira N3: o combo de 3 golpes dura 1,15 × 0,67 = 0,77 s (60 qps, 2 passos de folga).")


func test_passo_duplo_n2_2_cargas_recarga_06_60qps() -> void:
	var starts: Array[float] = _dodge_starts(60, [["pressa_esquiva", 2]])
	assert_gte(starts.size(), 3, "Passo Duplo N2: a esquiva sai pelo menos 3 vezes em 2 s (60 qps).")
	if starts.size() < 3:
		return
	assert_lt(starts[1] - starts[0], 0.3, "Passo Duplo N2: 2 cargas, a 2ª esquiva sai em menos de 0,3 s (60 qps).")
	assert_almost_eq(starts[2] - (starts[1] + DODGE_TIME), 0.6, 2.0 * _step + 0.001, "Passo Duplo N2: a recarga da carga é 0,6 s, contada do fim da 2ª esquiva (60 qps).")


func test_passo_duplo_n3_3_cargas_recarga_06_60qps() -> void:
	var starts: Array[float] = _dodge_starts(60, [["pressa_esquiva", 3]])
	assert_gte(starts.size(), 4, "Passo Duplo N3: a esquiva sai pelo menos 4 vezes em 2 s (60 qps).")
	if starts.size() < 4:
		return
	assert_lt(starts[1] - starts[0], 0.3, "Passo Duplo N3: 3 cargas, a 2ª esquiva sai em menos de 0,3 s (60 qps).")
	assert_lt(starts[2] - starts[1], 0.3, "Passo Duplo N3: 3 cargas, a 3ª esquiva sai em menos de 0,3 s da 2ª (60 qps).")
	assert_almost_eq(starts[3] - (starts[2] + DODGE_TIME), 0.6, 2.0 * _step + 0.001, "Passo Duplo N3: a recarga da carga é 0,6 s, contada do fim da 3ª esquiva (60 qps).")


func test_passo_duplo_entra_com_cargas_cheias_60qps() -> void:
	_room_with([], 60)
	assert_eq(_hero.dodge_charges(), 1, "Base: o herói começa com 1 carga de esquiva (60 qps).")
	var deck: CardDeck = CardDeck.new()
	deck.take(&"pressa_esquiva", 0)
	deck.bind(_hero)
	assert_eq(_hero.dodge_charges(), 2, "Regra: o Passo Duplo N1 entra com as cargas cheias (2), sem esperar a recarga (60 qps).")


func test_badalada_dupla_n2_eco_32_60qps() -> void:
	_check_badalada_level(2, 0.8)


func test_badalada_dupla_n3_eco_40_60qps() -> void:
	_check_badalada_level(3, 1.0)


func _check_badalada_level(level: int, fraction: float) -> void:
	var run: Dictionary = _special_run(60, [["eco_especial", level]], false)
	var hits: Array = run["hits"]
	assert_eq(hits.size(), 2, "Badalada Dupla N%d: são exatamente 2 acertos (1º e eco; sem 3º) (60 qps)." % level)
	if hits.size() < 2:
		return
	assert_almost_eq(float(hits[1]["dano"]), 40.0 * fraction, 0.5, "Badalada Dupla N%d: o eco dá %d de dano (60 qps)." % [level, roundi(40.0 * fraction)])
	assert_almost_eq(float(hits[1]["t"]) - float(hits[0]["t"]), 0.8, 2.0 * _step + 0.001, "Badalada Dupla N%d: o eco sai 0,8 s depois (60 qps)." % level)
