extends GutTest
## O relógio "Na hora" (Programador Líder, 02/12/2026; design/versao-jam-dados.md 2.1 e regra 8 das ofertas):
##   (a) par_seconds das 4 salas do jam (45, 45, 45, 50) vem de combat_rooms.json; o mostrador do Vigia não tem relógio;
##   (b) o relógio só anda depois do arrival_hold; só a Hora Parada o para (Parado de carta, pausa do acerto e Lento não);
##   (c) limpar em 44,9 s dá on_time e em 45,1 s não; o relógio para quando a sala acaba;
##   (d) a oferta da sala "Na hora" dá +1 nível: Nova no N2, Melhoria de N1 a N3, Troca no nível da que sai + 1, nunca N3+.
## As contas de tempo rodam a 60 e a 144 qps. Sem janela: só --headless.

const RATES: Array[int] = [60, 144]
const EXACT: float = 0.001


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


var _room: CombatRoom = null
var _step: float = 1.0 / 60.0
var _stats: Array[Dictionary] = []


# Sala real do jam, sem os processos (nada surge: o relógio anda só pelo que o teste dá ao mundo).
func _room_of(room_id: String, rate: int) -> void:
	_room = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	_room.hero_input_source = FakeInput.new()
	_room.room_id = room_id
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_room.hero.max_health = 100000.0
	_room.hero.health = 100000.0
	_step = 1.0 / float(rate)
	_stats.clear()
	_room.room_cleared.connect(func(stats: Dictionary) -> void: _stats.append(stats))
	_room.hero_defeated.connect(func(stats: Dictionary) -> void: _stats.append(stats))


func _advance(seconds: float) -> void:
	var left: float = seconds
	while left > EXACT * 0.01:
		var dt: float = minf(_step, left)
		_room.world.step(dt)
		left -= dt


# Anda até o relógio chegar a target (sem passar de target, a menos que passe: and_beyond).
func _advance_clock_to(target: float, and_beyond: bool = false) -> void:
	var guard: int = 0
	while guard < 20000:
		var clock: float = _room.clock_seconds()
		if and_beyond and clock >= target:
			return
		if not and_beyond and clock + _step > target + 1e-9:
			return
		_room.world.step(_step)
		guard += 1


func _stop_time() -> HoraParada:
	var stop: HoraParada = _room.world.time_stop
	stop.set_corda(stop.corda_max())
	stop.toggle()
	assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada.")
	return stop


func _enemy() -> Enemy:
	var all: Dictionary = GameData.load_json(GameData.ENEMIES_PATH)["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": 100000.0})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	enemy.apply_group(1.0, "teste", {"no_knockback": true})
	_room.world.add_enemy(enemy, _room.hero.ground_pos + Vector2(1.2, 0.0))
	return enemy


# ------------------------------------------------------------ (a) os dados

func test_par_seconds_das_4_salas_vem_dos_dados_e_o_vigia_nao_tem() -> void:
	var expected: Dictionary = {"casa_pesos_1": 45.0, "casa_pesos_2": 45.0, "casa_pesos_3": 45.0, "casa_pesos_4": 50.0}
	for room_id: String in expected:
		assert_almost_eq(GameData.num(GameData.room(room_id), "par_seconds", 0.0), float(expected[room_id]), EXACT, "Regra: %s tem par_seconds %d." % [room_id, int(expected[room_id])])
	assert_false(GameData.room("mostrador_iv").has("par_seconds"), "Regra: o mostrador do Vigia não tem relógio.")
	_room_of("casa_pesos_4", 60)
	assert_true(_room.has_clock())
	assert_almost_eq(_room.par_seconds(), 50.0, EXACT)
	_room_of("mostrador_iv", 60)
	assert_false(_room.has_clock(), "Regra: sala sem par_seconds não tem relógio.")
	assert_almost_eq(_room.par_seconds(), 0.0, EXACT)
	assert_false(_room.is_on_time(), "e nunca está na hora.")


# ------------------------------------------------------------ (b) quando anda

func test_o_relogio_so_anda_depois_do_arrival_hold() -> void:
	for rate: int in RATES:
		_room_of("casa_pesos_1", rate)
		_room.world.hold_enemies(1.5)
		_advance(1.4)
		assert_almost_eq(_room.clock_seconds(), 0.0, EXACT, "Regra: durante o arrival_hold o relógio marca 0 (%d qps)." % rate)
		assert_false(_room.world.is_clock_running(), "e ainda não começou (%d qps)." % rate)
		_advance(1.0)
		assert_almost_eq(_room.clock_seconds(), 0.9, 2.0 * _step + EXACT, "Regra: passado o hold, ele anda (%d qps)." % rate)
		assert_true(_room.world.is_clock_running())


func test_a_hora_parada_nao_soma_no_relogio_e_o_resto_sim() -> void:
	for rate: int in RATES:
		_room_of("casa_pesos_1", rate)
		_advance(2.0)
		assert_almost_eq(_room.clock_seconds(), 2.0, 2.0 * _step + EXACT, "Pré-condição: 2,0 s de luta (%d qps)." % rate)
		var before: float = _room.clock_seconds()
		var stop: HoraParada = _stop_time()
		var guard: int = 0
		while stop.is_stopped() and guard < 3000:
			_advance(_step)
			guard += 1
		assert_lt(absf(_room.clock_seconds() - before), 2.0 * _step + EXACT, "Regra: durante os 3,0 s da Hora Parada o relógio não sobe (%d qps)." % rate)
		var after_stop: float = _room.clock_seconds()
		_advance(1.0)
		assert_almost_eq(_room.clock_seconds() - after_stop, 1.0, 2.0 * _step + EXACT, "e depois dela volta a andar (%d qps)." % rate)


func test_parado_de_carta_lento_e_pausa_do_acerto_nao_param_o_relogio() -> void:
	for rate: int in RATES:
		_room_of("casa_pesos_1", rate)
		var enemy: Enemy = _enemy()
		enemy.status.apply_stop(5.0)
		enemy.status.apply_slow(0.5, 5.0)
		_advance(1.0)
		assert_almost_eq(_room.clock_seconds(), 1.0, 2.0 * _step + EXACT, "Regra: o Parado e o Lento de carta não param o relógio (%d qps)." % rate)
		var before: float = _room.clock_seconds()
		_room.world.set(&"_hitstop_left", 0.3)
		_advance(0.5)
		assert_almost_eq(_room.clock_seconds() - before, 0.5, 2.0 * _step + EXACT, "Regra: a pausa do acerto também não o para (só a Hora Parada) (%d qps)." % rate)


# ------------------------------------------------------------ (c) o resultado

func test_limpar_em_44_9_s_da_na_hora_e_em_45_1_s_nao() -> void:
	for rate: int in RATES:
		_room_of("casa_pesos_1", rate)
		_advance_clock_to(44.9)
		assert_lt(_room.clock_seconds(), 44.9 + 1e-6)
		assert_gt(_room.clock_seconds(), 44.9 - _step - 1e-6)
		_room._clear_room()
		assert_eq(_stats.size(), 1, "A sala avisou que acabou (%d qps)." % rate)
		var early: Dictionary = _stats[0]
		assert_true(bool(early["on_time"]), "Regra: limpar em 44,9 s dá on_time (%d qps)." % rate)
		assert_almost_eq(float(early["par_seconds"]), 45.0, EXACT)
		assert_almost_eq(float(early["clock"]), _room.clock_seconds(), EXACT)
		_room_of("casa_pesos_1", rate)
		_advance_clock_to(45.1, true)
		_room._clear_room()
		assert_false(bool(_stats[0]["on_time"]), "Regra: limpar em 45,1 s não dá on_time (%d qps)." % rate)
		_room_of("casa_pesos_1", rate)
		_advance_clock_to(45.0)
		_room._clear_room()
		assert_true(bool(_stats[0]["on_time"]), "Limpar até 45,0 s ainda dá on_time (tempo <= par_seconds) (%d qps)." % rate)


func test_o_relogio_para_quando_a_sala_acaba_e_a_morte_nao_e_na_hora() -> void:
	_room_of("casa_pesos_1", 60)
	_advance(3.0)
	_room._clear_room()
	var at_end: float = _room.clock_seconds()
	_advance(2.0)
	assert_almost_eq(_room.clock_seconds(), at_end, EXACT, "Regra: sala vencida, o relógio para.")
	assert_false(_room.world.is_clock_running())
	_room_of("casa_pesos_1", 60)
	_advance(3.0)
	_room._on_hero_died(_room.hero)
	assert_eq(_stats.size(), 1)
	assert_false(bool(_stats[0]["on_time"]), "Regra: morrer não é 'Na hora', mesmo cedo.")
	var at_death: float = _room.clock_seconds()
	_advance(1.0)
	assert_almost_eq(_room.clock_seconds(), at_death, EXACT, "e o relógio para.")


func test_sala_sem_par_seconds_limpa_sem_na_hora() -> void:
	_room_of("mostrador_iv", 60)
	_advance(5.0)
	_room._clear_room()
	assert_false(bool(_stats[0]["on_time"]), "Regra: o mostrador do Vigia não tem relógio.")
	assert_almost_eq(float(_stats[0]["par_seconds"]), 0.0, EXACT)


# ------------------------------------------------------------ (d) a recompensa

func test_a_oferta_na_hora_da_mais_um_nivel_e_nunca_passa_de_3() -> void:
	var nova: CardDeck = CardDeck.new()
	assert_eq(int(nova.take(&"pressa_ataque", 1)["level"]), 2, "Regra: Nova 'Na hora' entra no N2.")
	var melhoria: CardDeck = CardDeck.new()
	melhoria.take(&"pressa_ataque")
	assert_eq(int(melhoria.take(&"pressa_ataque", 1)["level"]), 3, "Regra: Melhoria de N1 'Na hora' vai a N3 (+2).")
	var cheia: CardDeck = CardDeck.new()
	cheia.take(&"pressa_ataque", 1)
	assert_eq(int(cheia.take(&"pressa_ataque", 1)["level"]), 3, "Regra: nenhuma carta passa de N3 (Melhoria de N2 'Na hora' fica em N3).")
	var troca: CardDeck = CardDeck.new()
	troca.take(&"pressa_ataque", 1)
	var swapped: Dictionary = troca.take(&"ferrugem_ataque", 1)
	assert_eq(swapped["kind"], &"troca")
	assert_eq(int(swapped["level"]), 3, "Regra: Troca 'Na hora' entra no nível da que sai (2) + 1 = 3.")
	var sem: CardDeck = CardDeck.new()
	assert_eq(int(sem.take(&"pressa_ataque")["level"]), 1, "Sem 'Na hora', nada muda.")


func test_o_tower_run_leva_o_resultado_do_relogio_real_a_oferta() -> void:
	for target: float in [20.0, 46.0]:
		var run: TowerRun = TowerRun.new()
		run.hero_input_source = FakeInput.new()
		run.enable_offers()
		add_child_autofree(run)
		run.start(0)
		var seen: Array = []
		run.offer_opened.connect(func(_offer: Array, on_time: bool) -> void: seen.append(on_time))
		var world: CombatWorld = run.room.world
		var guard: int = 0
		while world.clock_seconds() < target and guard < 2000:
			world.step(0.1)
			guard += 1
		run.room._clear_room()
		run._process(GameData.num(GameData.jam().get("offer_screen", {}), "open_delay", 0.8) + 0.05)
		assert_eq(seen.size(), 1, "A oferta abriu (relógio %.0f s)." % target)
		assert_eq(bool(seen[0]), target < 45.0, "Regra: o on_time da oferta vem do relógio real da sala, não de um valor dado (relógio %.0f s)." % target)
		var taken: Dictionary = run.choose_card(0)
		assert_eq(int(taken["level"]), 2 if target < 45.0 else 1, "e a carta entra no N2 só na sala 'Na hora' (relógio %.0f s)." % target)
