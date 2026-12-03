extends GutTest
## Bloqueio do jam (chefe, 03/12): o herói morre com a sala já vencida e o jogo não vai para a tela de morte. Regra:
##   (1) a morte SEMPRE leva à tela de morte (TowerRun.hero_fell) e ao recomeço, em qualquer estado da torre: sala vencida,
##       oferta aberta, entre a escolha e a luz chegar, no elevador, na subida, no Vigia caído esperando o fim;
##   (2) com a sala já vencida o herói não morre por dano residual: a vida não desce de 1 depois da vitória da sala.
## Sem janela; a 60 e a 144 qps.

const STEP60: float = 1.0 / 60.0
const RATES: Array[float] = [60.0, 144.0]


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _run(index: int = 0, tower: String = "") -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.tower_name = tower
	run.hero_input_source = FakeInput.new()
	run.enable_offers()
	add_child_autofree(run)
	run.set_process(false)
	run.start(index)
	return run


func _pump(run: TowerRun, seconds: float, rate: float = 60.0) -> void:
	var step: float = 1.0 / rate
	for _i: int in maxi(1, int(round(seconds * rate))):
		if run.room != null:
			run.room.world.step(step)
			run.room._process(step)
		run._process(step)


# Passa o tempo com quadros de verdade (o recomeço da sala chega por sinal adiado, que só anda entre quadros).
func _pump_frames(run: TowerRun, seconds: float, rate: float) -> void:
	var step: float = 1.0 / rate
	var steps: int = maxi(1, int(round(seconds * rate)))
	for i: int in steps:
		if run.room != null:
			run.room.world.step(step)
			run.room._process(step)
		run._process(step)
		if i % 6 == 0:
			await get_tree().process_frame


# Um golpe que mata de qualquer jeito (o dano contínuo e o tiro passam pela mesma Actor.take_hit).
func _lethal(kind: StringName = Strike.KIND_DOT) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = kind
	strike.damage = 1000000.0
	return strike


func _clear(run: TowerRun) -> void:
	run.room.room_cleared.emit(run.room._stats())
	run.room.phase = CombatRoom.Phase.CLEARED


# Mata o herói pelo caminho normal e passa o tempo; devolve quantas vezes a tela de morte foi pedida.
func _kill_and_wait(run: TowerRun, rate: float, seconds: float = 8.0) -> int:
	var fell: Array[int] = [0]
	run.hero_fell.connect(func(_stats: Dictionary) -> void: fell[0] += 1)
	var hero: Hero = run.room.hero
	hero.health_floor = 0.0  # regra 1 sozinha: mesmo sem o piso de 1 de vida, a morte tem saída
	hero.take_hit(_lethal())
	await _pump_frames(run, seconds, rate)
	# A cortina do recomeço anda em tempo de verdade (tween): espera ela acabar, até 3 s.
	var waited: float = 0.0
	while run.is_restarting() and waited < 3.0:
		await get_tree().create_timer(0.05).timeout
		run._process(0.05)
		waited += 0.05
	return fell[0]


func _restarted_alive(run: TowerRun) -> bool:
	return run.floor_index == 0 and run.room != null and run.room.hero.is_alive() and not run.is_restarting() \
			and run.room.phase == CombatRoom.Phase.FIGHT


func _expect_exit(run: TowerRun, state: String, rate: float) -> void:
	var fell: int = await _kill_and_wait(run, rate)
	assert_eq(fell, 1, "%s (%d qps): a morte pede a tela de morte uma vez" % [state, int(rate)])
	assert_true(_restarted_alive(run), "%s (%d qps): depois da morte a tentativa recomeça com o herói vivo (andar %d, fase %s)" % [state, int(rate), run.floor_index + 1, str(run.room.phase)])


func _to_open_offer(run: TowerRun, rate: float) -> void:
	_clear(run)
	_pump(run, 1.2, rate)


func test_luta_comum_a_morte_leva_a_tela_de_morte() -> void:
	for rate: float in RATES:
		await _expect_exit(_run(), "luta", rate)


func test_sala_vencida_antes_da_oferta() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		_clear(run)
		await _expect_exit(run, "sala vencida", rate)


func test_oferta_aberta() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		_to_open_offer(run, rate)
		assert_true(run.is_offer_active(), "pré-condição: a oferta abriu")
		await _expect_exit(run, "oferta aberta", rate)


func test_depois_da_escolha_com_a_luz_a_caminho() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		_to_open_offer(run, rate)
		run.choose_card(0)
		await _expect_exit(run, "escolha feita", rate)


func test_na_placa_do_elevador() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		_to_open_offer(run, rate)
		run.choose_card(0)
		run.room.hero.ground_pos = run.room.world.elevator.center()
		_pump(run, 0.5, rate)
		await _expect_exit(run, "no elevador", rate)


func test_durante_a_subida_saindo() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		_to_open_offer(run, rate)
		run.choose_card(0)
		run.room.hero.ground_pos = run.room.world.elevator.center()
		run.room.phase = CombatRoom.Phase.LEAVING
		run.begin_ascent()
		_pump(run, 0.6, rate)
		assert_eq(run.stage, TowerRun.Stage.LEAVING, "pré-condição: ainda saindo da sala")
		await _expect_exit(run, "subida (saindo)", rate)


func test_durante_a_subida_chegando() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		_to_open_offer(run, rate)
		run.choose_card(0)
		run.room.hero.ground_pos = run.room.world.elevator.center()
		run.room.phase = CombatRoom.Phase.LEAVING
		run.begin_ascent()
		_pump(run, 3.5, rate)
		assert_eq(run.stage, TowerRun.Stage.ARRIVING, "pré-condição: já na sala de cima")
		await _expect_exit(run, "subida (chegando)", rate)


func test_no_vigia_caido_esperando_o_fim() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run(6)
		_clear(run)
		_pump(run, 0.5, rate)
		await _expect_exit(run, "Vigia caído (espera do fim)", rate)


# ------------------------------------------------------------------ regra 2: sala vencida não mata

func _hit_many(hero: Hero, times: int) -> void:
	for _i: int in times:
		hero._hurt_invulnerable_left = 0.0
		hero.take_hit(_lethal())
		hero._hurt_invulnerable_left = 0.0
		hero.take_hit(_lethal(&"melee"))


func test_sala_vencida_o_dano_residual_nao_mata_e_a_vida_nao_passa_de_1() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		watch_signals(run)
		run.room._clear_room()
		var hero: Hero = run.room.hero
		assert_almost_eq(hero.health_floor, 1.0, 0.001, "a sala vencida põe o piso de 1 no herói")
		_hit_many(hero, 3)
		await _pump_frames(run, 4.0, rate)
		assert_true(hero.is_alive(), "%d qps: o herói segue vivo depois do dano residual" % int(rate))
		assert_almost_eq(hero.health, 1.0, 0.001, "%d qps: a vida fica em 1" % int(rate))
		assert_signal_not_emitted(run, "hero_fell", "%d qps: nenhuma tela de morte depois da vitória" % int(rate))
		assert_eq(run.room.phase, CombatRoom.Phase.CLEARED, "%d qps: a sala segue vencida" % int(rate))
		clear_signal_watcher()


func test_o_piso_so_vale_na_sala_vencida_e_some_na_sala_seguinte() -> void:
	var run: TowerRun = _run()
	var hero: Hero = run.room.hero
	assert_almost_eq(hero.health_floor, 0.0, 0.001, "na luta não há piso")
	run.room._clear_room()
	assert_almost_eq(hero.health_floor, 1.0, 0.001, "vencida: piso 1")
	run._swap_rooms()
	assert_eq(run.room.hero, hero, "o mesmo herói sobe")
	assert_almost_eq(hero.health_floor, 0.0, 0.001, "na sala seguinte o piso some")
	hero.health_floor = 0.0
	hero.take_hit(_lethal())
	assert_false(hero.is_alive(), "sem piso, o golpe mortal mata (a morte vale na luta)")


func test_um_heroi_que_chega_morto_a_sala_nova_e_dado_por_caido() -> void:
	var run: TowerRun = _run()
	watch_signals(run)
	var hero: Hero = run.room.hero
	hero.health = 0.0  # morreu sem o sinal chegar a sala nenhuma
	run._swap_rooms()
	await get_tree().process_frame
	assert_signal_emit_count(run, "hero_fell", 1, "a sala nova avisa a queda do herói morto que chegou")
	assert_eq(run.room.phase, CombatRoom.Phase.DEFEATED, "e entra na fase de recomeço")
	clear_signal_watcher()


func test_golpe_mortal_na_luta_ainda_mata_normalmente() -> void:
	var run: TowerRun = _run()
	var hero: Hero = run.room.hero
	hero.take_hit(_lethal())
	assert_false(hero.is_alive(), "luta: o golpe mortal mata")
	assert_eq(run.room.phase, CombatRoom.Phase.DEFEATED, "e a sala entra em recomeço")


# Depois da morte e do recomeço (pelo caminho com cortina) a subida da partida nova tem de começar.
func test_depois_do_recomeco_a_subida_comeca() -> void:
	for rate: float in RATES:
		var run: TowerRun = _run()
		await _kill_and_wait(run, rate)
		assert_true(_restarted_alive(run), "%d qps: recomeçou" % int(rate))
		run.begin_ascent()
		assert_eq(run.stage, TowerRun.Stage.LEAVING, "%d qps: a subida da partida nova começa (a trava de herói caído foi limpa)" % int(rate))
