extends GutTest
## Pós-imagem (combo_pos_imagem, Pacote 2, 02/12/2026). Aceite do GD (design/cartas-pacote-2.md §2):
##   Esquiva + golpe 3 em 0,8 s dispara um eco de 35 de dano 0,35 s depois no mesmo ponto; golpe depois de 1,6 s não dispara
##   eco; esquiva na Hora Parada não arma a janela. O eco acumula separado do Golpe em Eco (0,35 s e 0,60 s).
## Números em cards.json. Cada aceite roda a 60 e a 144 qps. Sem janela: só --headless.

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
# Pressa (Passo Duplo) + Eco (Badalada Dupla) + o combo: nenhuma das duas faz eco de ataque.
const DECK: Array = [["pressa_esquiva", 1], ["eco_especial", 1], ["combo_pos_imagem", 1]]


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
var _drops: Array[Dictionary] = []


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
	_drops.clear()


func _advance() -> void:
	_room.world.step(_step)
	_clock = _room.world.sim_time


func _advance_watch(dummy: Enemy) -> void:
	var before: float = dummy.health
	_advance()
	if dummy.health < before - 0.001:
		_drops.append({"t": _clock, "dano": roundi(before - dummy.health)})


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


func _attack_strike(damage: float, combo_index: int) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ATTACK
	strike.source = _hero
	strike.origin = _hero.ground_pos
	strike.direction = Vector2.RIGHT
	strike.damage = damage
	strike.combo_index = combo_index
	return strike


# Esquiva (andando para cima, longe do alvo) e, depois de wait segundos, UM golpe de ataque no boneco à frente.
# Devolve as quedas de vida do boneco com o instante de cada uma e o instante em que o golpe começou.
func _dodge_then_attack(rate: int, wait: float, extra_cards: Array = []) -> Dictionary:
	_room_with(DECK + extra_cards, rate)
	var dummy: Enemy = _spawn(_hero.ground_pos + Vector2(1.2, 0.0))
	_advance()
	_drops.clear()
	_input.next.move = Vector2.UP
	_input.next.dodge_pressed = true
	_advance_watch(dummy)
	var attack_at: float = _clock + wait
	while _clock < attack_at - 0.0001:
		_advance_watch(dummy)
	# O herói andou para cima ao esquivar: volta ao lado do boneco antes do golpe.
	_hero.ground_pos = dummy.ground_pos - Vector2(1.2, 0.0)
	_input.next.attack_pressed = true
	var started_at: float = _clock + _step
	var end: float = _clock + 1.5
	while _clock < end:
		_advance_watch(dummy)
	return {"drops": _drops.duplicate(true), "started": started_at, "dummy": dummy}


# ------------------------------------------------------------ Aceite: o eco de 0,35 s

func test_esquiva_e_golpe_em_08_s_dispara_eco_de_100_por_cento_035_s_depois() -> void:
	for rate: int in RATES:
		var run: Dictionary = _dodge_then_attack(rate, 0.8)
		var drops: Array = run["drops"]
		assert_eq(drops.size(), 2, "Pós-imagem: o golpe e um eco, nada mais (%d qps)." % rate)
		if drops.size() < 2:
			continue
		assert_eq(int(drops[0]["dano"]), 20, "Pós-imagem: o golpe 1 dá 20 (%d qps)." % rate)
		assert_eq(int(drops[1]["dano"]), 20, "Pós-imagem: o eco dá 100%% do dano do golpe, 20 (%d qps)." % rate)
		var gap: float = float(drops[1]["t"]) - float(drops[0]["t"])
		assert_almost_eq(gap, 0.35, 2.0 * _step + 0.001, "Pós-imagem: o eco cai 0,35 s depois do golpe (%d qps)." % rate)


func test_o_eco_leva_100_por_cento_do_dano_do_golpe_3() -> void:
	for rate: int in RATES:
		_room_with(DECK, rate)
		var mod: CombatModifier = _combo()
		mod.on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		for index: int in int(0.8 / _step):
			_advance()
		mod.on_strike_started(_hero, _attack_strike(35.0, 2))
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 1, "Pós-imagem: o golpe 3 agenda 1 eco (%d qps)." % rate)
		if scheduled.size() != 1:
			continue
		var entry: Dictionary = scheduled[0]
		var echo: Strike = entry["strike"]
		assert_almost_eq(float(entry["left"]), 0.35, EXACT, "Pós-imagem: o eco é agendado para 0,35 s (%d qps)." % rate)
		assert_almost_eq(echo.damage, 35.0, EXACT, "Pós-imagem: o eco do golpe 3 dá 35 (%d qps)." % rate)
		assert_true(echo.is_echo, "Pós-imagem: o eco é marcado como eco (%d qps)." % rate)
		assert_false(echo.cancels_telegraph, "Pós-imagem: o eco não cancela o aviso do inimigo (%d qps)." % rate)
		assert_true(bool(entry.get("wait", false)), "Pós-imagem: o eco espera a Hora Parada (%d qps)." % rate)
		assert_eq(echo.card_id, &"combo_pos_imagem", "Pós-imagem: o eco leva o id do combo (%d qps)." % rate)


func test_golpe_depois_de_16_s_nao_dispara_eco() -> void:
	for rate: int in RATES:
		var run: Dictionary = _dodge_then_attack(rate, 1.6)
		assert_eq((run["drops"] as Array).size(), 1, "Pós-imagem: com a janela de 1,5 s vencida o golpe não faz eco (%d qps)." % rate)


func test_golpe_dentro_da_janela_de_14_s_ainda_faz_eco() -> void:
	for rate: int in RATES:
		var run: Dictionary = _dodge_then_attack(rate, 1.4)
		assert_eq((run["drops"] as Array).size(), 2, "Pós-imagem: a 1,4 s da esquiva a janela ainda está aberta (%d qps)." % rate)


func test_um_eco_por_esquiva_o_golpe_usa_a_janela() -> void:
	for rate: int in RATES:
		_room_with(DECK, rate)
		var mod: CombatModifier = _combo()
		mod.on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		mod.on_strike_started(_hero, _attack_strike(20.0, 0))
		mod.on_strike_started(_hero, _attack_strike(20.0, 1))
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 1, "Pós-imagem: o 2º golpe depois da mesma esquiva não faz eco (%d qps)." % rate)
		mod.on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		mod.on_strike_started(_hero, _attack_strike(20.0, 0))
		assert_eq(scheduled.size(), 2, "Pós-imagem: uma esquiva nova arma de novo (%d qps)." % rate)


# ------------------------------------------------------------ Aceite: Hora Parada

func test_esquiva_na_hora_parada_nao_arma_a_janela() -> void:
	for rate: int in RATES:
		_room_with(DECK, rate)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada (%d qps)." % rate)
		var mod: CombatModifier = _combo()
		mod.on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		assert_almost_eq(float((mod as Object).call("window_left")), 0.0, EXACT, "Regra: esquiva na Hora Parada não arma a janela (%d qps)." % rate)
		stop.toggle()
		var scheduled: Array = _room.world.get(&"_scheduled")
		var before: int = scheduled.size()
		mod.on_strike_started(_hero, _attack_strike(20.0, 0))
		assert_eq((_room.world.get(&"_scheduled") as Array).size(), before, "Regra: sem janela armada o golpe não faz eco (%d qps)." % rate)


func test_golpe_na_hora_parada_nao_dispara_eco_e_a_janela_espera() -> void:
	for rate: int in RATES:
		_room_with(DECK, rate)
		var mod: CombatModifier = _combo()
		mod.on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		var stop: HoraParada = _room.world.time_stop
		stop.set_corda(stop.corda_max())
		stop.toggle()
		var armed_before: float = float((mod as Object).call("window_left"))
		mod.on_strike_started(_hero, _attack_strike(20.0, 0))
		assert_eq((_room.world.get(&"_scheduled") as Array).size(), 0, "Regra: golpe na Hora Parada não dispara eco (%d qps)." % rate)
		for index: int in int(1.0 / _step):
			_advance()
		assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada segue ligada (%d qps)." % rate)
		assert_almost_eq(float((mod as Object).call("window_left")), armed_before, EXACT, "Regra: a janela espera a Hora Parada (%d qps)." % rate)


# ------------------------------------------------------------ Separado do Golpe em Eco

func test_acumula_separado_do_golpe_em_eco() -> void:
	for rate: int in RATES:
		var run: Dictionary = _dodge_then_attack(rate, 0.5, [["eco_ataque", 1]])
		var drops: Array = run["drops"]
		# Golpe 20, Pós-imagem 20 a +0,35 s, Golpe em Eco 7 a +0,60 s.
		assert_eq(drops.size(), 3, "Pós-imagem + Golpe em Eco: o golpe e 2 ecos (%d qps)." % rate)
		if drops.size() < 3:
			continue
		assert_eq(int(drops[1]["dano"]), 20, "Pós-imagem: o primeiro eco, a 0,35 s, dá 20 (%d qps)." % rate)
		assert_eq(int(drops[2]["dano"]), 7, "Golpe em Eco N1: o segundo eco, a 0,60 s, dá 7 (%d qps)." % rate)
		assert_almost_eq(float(drops[1]["t"]) - float(drops[0]["t"]), 0.35, 2.0 * _step + 0.001, "Cadência da Pós-imagem: 0,35 s (%d qps)." % rate)
		assert_almost_eq(float(drops[2]["t"]) - float(drops[0]["t"]), 0.60, 2.0 * _step + 0.001, "Cadência do Golpe em Eco: 0,60 s (%d qps)." % rate)


func test_combo_apagado_sem_o_naipe_nao_faz_eco() -> void:
	for rate: int in RATES:
		# Pressa + combo, sem nenhuma carta de Eco: apagado (nem chega ao herói).
		_room_with([["pressa_esquiva", 1], ["combo_pos_imagem", 1]], rate)
		assert_null(_combo(), "Pré-condição: o combo está apagado (falta Eco) (%d qps)." % rate)


# O HUD (fio da vaga do Combo) lê a janela armada: janela_armada com seconds = duração total, 1 por esquiva.
func test_esquiva_emite_janela_armada_com_a_duracao_total_para_o_hud() -> void:
	for rate: int in RATES:
		_room_with(DECK, rate)
		var seen: Array[Dictionary] = []
		_hero.card_effect.connect(func(card_id: StringName, kind: StringName, _at: Vector2, data: Dictionary) -> void:
			if kind == Hero.EFFECT_WINDOW_ARMED:
				seen.append({"card": card_id, "data": data}))
		_combo().on_dodge_started(_hero, _hero.ground_pos, Vector2.RIGHT)
		assert_eq(seen.size(), 1, "Pós-imagem: 1 janela_armada por esquiva (%d qps)." % rate)
		if seen.is_empty():
			continue
		assert_eq(seen[0]["card"], &"combo_pos_imagem", "Janela: leva o id do combo (%d qps)." % rate)
		assert_almost_eq(float(seen[0]["data"]["seconds"]), 1.5, EXACT, "Janela: seconds é a duração total, 1,5 s (%d qps)." % rate)
