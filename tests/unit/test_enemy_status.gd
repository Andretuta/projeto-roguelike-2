extends GutTest
## EnemyStatus (Programador Líder, 02/12/2026; src/ai/enemy_status.gd, assets/data/enemy_status.json) e os ganchos que vêm
## com ele: Parado, Lento, Ferrugem e Marca como estado único por inimigo; fator de tempo composto; pausa na Hora Parada;
## schedule_strike com espera; Strike.tag e card_id; Hero.card_effect. Regras do GD (design/cartas-pacote-2.md §3).
## As contas de tempo rodam a 60 e a 144 qps. Sem janela: só --headless.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const ENEMY_HEALTH: float = 100000.0
const RATES: Array[int] = [60, 144]
const EXACT: float = 0.001


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


class Log extends RefCounted:
	var events: Array = []
	var pulses: Array = []

	func on_changed(kind: StringName, stacks: int, seconds_left: float) -> void:
		events.append([kind, stacks, seconds_left])

	func on_pulsed(stacks: int, damage: float) -> void:
		pulses.append([stacks, damage])

	func kinds_of(kind: StringName) -> Array:
		return events.filter(func(e: Array) -> bool: return e[0] == kind)


## Quem aplica a Ferrugem e conta quantas vezes lhe perguntaram o intervalo dos pulsos (como o herói com a Fricção).
class CountingSource extends Actor:
	var asked: int = 0
	var interval: float = 0.25

	func rust_pulse_interval() -> float:
		asked += 1
		return interval


var _room: CombatRoom = null
var _hero: Hero = null
var _step: float = 1.0 / 60.0
var _enemies_cfg: Dictionary = {}


func _room_with(rate: int) -> void:
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = FakeInput.new()
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_room.world.hold_enemies(9999.0)
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_step = 1.0 / float(rate)


func _advance(seconds: float) -> void:
	var left: float = seconds
	while left > EXACT * 0.01:
		var dt: float = minf(_step, left)
		_room.world.step(dt)
		left -= dt


func _enemy(elite: bool = false) -> Enemy:
	if _enemies_cfg.is_empty():
		_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = GameData.merged(all["corda_curta"], {"max_health": ENEMY_HEALTH})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 0.0)
	if elite:
		enemy.apply_group(1.0, "corda_dupla", {"elite": true, "no_shake": true, "no_knockback": true})
	else:
		enemy.apply_group(1.0, "teste", {"no_knockback": true})
	return enemy


func _in_room(elite: bool = false) -> Enemy:
	var enemy: Enemy = _enemy(elite)
	_room.world.add_enemy(enemy, _hero.ground_pos + Vector2(1.2, 0.0))
	return enemy


func _watch(status: EnemyStatus) -> Log:
	var log: Log = Log.new()
	status.changed.connect(log.on_changed)
	status.pulsed.connect(log.on_pulsed)
	return log


func _stop_time() -> HoraParada:
	var stop: HoraParada = _room.world.time_stop
	stop.set_corda(stop.corda_max())
	stop.toggle()
	assert_true(stop.is_stopped(), "Pré-condição: a Hora Parada está ligada.")
	return stop


# ------------------------------------------------------------ Parado

func test_todo_inimigo_tem_status_e_a_tabela_vem_do_json() -> void:
	var enemy: Enemy = _enemy()
	autofree(enemy)
	assert_not_null(enemy.status, "Regra: enemy.status nunca é nulo.")
	assert_almost_eq(GameData.num(EnemyStatus.table().get("parado", {}), "immune_after"), 2.0, EXACT)
	assert_almost_eq(GameData.num(EnemyStatus.table().get("ferrugem", {}), "pulse_interval"), 0.5, EXACT)
	assert_eq(int(GameData.num(EnemyStatus.table().get("ferrugem", {}), "max_stacks")), 5)


func test_parado_nao_acumula_vale_o_maior_restante_e_so_avisa_quando_muda() -> void:
	var status: EnemyStatus = EnemyStatus.new()
	var log: Log = _watch(status)
	assert_true(status.apply_stop(1.0), "Parado pega.")
	status.tick(0.4)
	assert_true(status.apply_stop(0.5), "Outro Parado menor: pega, mas não muda nada.")
	assert_almost_eq(status.seconds_left(EnemyStatus.PARADO), 0.6, EXACT, "Regra: não acumula; vale o maior restante (0,6 s, não 1,1 s).")
	assert_eq(log.kinds_of(EnemyStatus.PARADO).size(), 1, "Só o nascimento avisou; o menor não mudou nada.")
	assert_true(status.apply_stop(2.0))
	assert_almost_eq(status.seconds_left(EnemyStatus.PARADO), 2.0, EXACT, "Parado maior renova para o maior.")
	assert_almost_eq(status.total(EnemyStatus.PARADO), 2.0, EXACT, "total é a duração da última aplicação (o arco da tela).")
	assert_eq(log.kinds_of(EnemyStatus.PARADO).size(), 2, "A renovação avisou.")
	assert_eq(status.stacks(EnemyStatus.PARADO), 1)


func test_parado_acaba_com_aviso_e_deixa_2_s_de_imunidade() -> void:
	for rate: int in RATES:
		var step: float = 1.0 / float(rate)
		var status: EnemyStatus = EnemyStatus.new()
		var log: Log = _watch(status)
		status.apply_stop(1.5)
		var ticks: int = 0
		while status.is_stopped() and ticks < 1000:
			status.tick(step)
			ticks += 1
		assert_almost_eq(float(ticks) * step, 1.5, step + EXACT, "Regra: o Parado dura 1,5 s (%d qps)." % rate)
		var last: Array = log.kinds_of(EnemyStatus.PARADO).back()
		assert_eq(last[1], 0, "Acabou: stacks 0 (%d qps)." % rate)
		assert_eq(last[2], 0.0, "Acabou: 0,0 s (%d qps)." % rate)
		assert_almost_eq(status.immune_left(), 2.0, EXACT, "Regra: depois dele, 2,0 s de imunidade (%d qps)." % rate)
		assert_false(status.apply_stop(1.5), "Regra: dentro da imunidade, não pega (%d qps)." % rate)
		var immune_ticks: int = 0
		while status.immune_left() > 0.0 and immune_ticks < 1000:
			status.tick(step)
			immune_ticks += 1
		assert_almost_eq(float(immune_ticks) * step, 2.0, step + EXACT, "A imunidade dura 2,0 s (%d qps)." % rate)
		assert_true(status.apply_stop(1.5), "Passada a imunidade, pega de novo (%d qps)." % rate)


func test_elite_e_guardiao_ficam_parados_04_vezes() -> void:
	var elite: Enemy = _enemy(true)
	autofree(elite)
	elite.status.apply_stop(1.5)
	assert_almost_eq(elite.status.seconds_left(EnemyStatus.PARADO), 0.6, EXACT, "Regra: elite x0,4: 1,5 s viram 0,6 s.")
	var guardian: Enemy = _enemy()
	autofree(guardian)
	guardian.config["guardian"] = true
	guardian.status.apply_stop(2.5)
	assert_almost_eq(guardian.status.seconds_left(EnemyStatus.PARADO), 1.0, EXACT, "Regra: guardião (Vigia) x0,4: 2,5 s viram 1,0 s.")
	var common: Enemy = _enemy()
	autofree(common)
	common.status.apply_stop(1.5)
	assert_almost_eq(common.status.seconds_left(EnemyStatus.PARADO), 1.5, EXACT, "Inimigo comum: sem redução.")


# ------------------------------------------------------------ Lento e o fator de tempo composto

func test_lento_vale_a_maior_lentidao_e_a_maior_duracao() -> void:
	var status: EnemyStatus = EnemyStatus.new()
	assert_true(status.apply_slow(0.5, 2.0))
	assert_almost_eq(status.time_factor(), 0.5, EXACT)
	status.apply_slow(0.7, 3.0)
	assert_almost_eq(status.time_factor(), 0.5, EXACT, "Regra: vale a maior lentidão (0,5, não 0,7).")
	assert_almost_eq(status.seconds_left(EnemyStatus.LENTO), 3.0, EXACT, "Regra: e a maior duração (3,0 s).")
	status.apply_slow(0.3, 1.0)
	assert_almost_eq(status.time_factor(), 0.3, EXACT, "Uma lentidão maior vale.")
	assert_almost_eq(status.seconds_left(EnemyStatus.LENTO), 3.0, EXACT, "mas não encurta a duração.")
	assert_false(status.apply_slow(1.0, 2.0), "Fator 1,0 não é Lento.")
	status.tick(3.0)
	assert_almost_eq(status.time_factor(), 1.0, EXACT, "Acabou: o relógio volta ao normal.")
	assert_false(status.is_slowed_or_stopped())


func test_lento_vale_100_por_cento_em_elite() -> void:
	var elite: Enemy = _enemy(true)
	autofree(elite)
	elite.status.apply_slow(0.5, 2.0)
	assert_almost_eq(elite.status.seconds_left(EnemyStatus.LENTO), 2.0, EXACT, "Regra: no elite o Lento vale 100% (sem redução).")
	assert_almost_eq(elite.time_factor, 0.5, EXACT)


func test_fator_de_tempo_composto_e_o_setter_antigo_ainda_funciona() -> void:
	var enemy: Enemy = _enemy()
	autofree(enemy)
	assert_almost_eq(enemy.time_factor, 1.0, EXACT)
	enemy.status.apply_slow(0.5, 5.0)
	assert_almost_eq(enemy.time_factor, 0.5, EXACT, "Lento: 0,5.")
	enemy.status.apply_stop(1.0)
	assert_almost_eq(enemy.time_factor, 0.0, EXACT, "Parado manda: 0,0.")
	enemy.status.clear(EnemyStatus.PARADO)
	assert_almost_eq(enemy.time_factor, 0.5, EXACT, "Sem o Parado, volta ao Lento.")
	enemy.status.clear(EnemyStatus.LENTO)
	enemy.time_factor = 0.0
	assert_almost_eq(enemy.time_factor, 0.0, EXACT, "Regra: quem escreve time_factor (fotos e testes) muda o fator manual.")
	enemy.time_factor = 1.0
	assert_almost_eq(enemy.time_factor, 1.0, EXACT)


func test_o_parado_para_o_relogio_do_inimigo_por_1_5_s_a_60_e_144_qps() -> void:
	for rate: int in RATES:
		_room_with(rate)
		var enemy: Enemy = _in_room()
		_advance(_step)
		enemy.status.apply_stop(1.5)
		var frozen: float = 0.0
		var guard: int = 0
		while enemy.time_factor <= 0.0 and guard < 2000:
			_advance(_step)
			frozen += _step
			guard += 1
		assert_almost_eq(frozen, 1.5, 1.0 * _step + EXACT, "Regra: o inimigo fica com time_factor 0 por 1,5 s (%d qps)." % rate)
		assert_almost_eq(enemy.time_factor, 1.0, EXACT, "e volta a 1,0 (%d qps)." % rate)


# ------------------------------------------------------------ Ferrugem

func test_ferrugem_5_pilhas_renova_4_s_e_pulsa_a_cada_05_s() -> void:
	var status: EnemyStatus = EnemyStatus.new()
	var log: Log = _watch(status)
	for _i: int in 7:
		status.apply_rust(1, null, 4.0)
	assert_eq(status.stacks(EnemyStatus.FERRUGEM), 5, "Regra: o teto é 5 pilhas.")
	assert_almost_eq(status.seconds_left(EnemyStatus.FERRUGEM), 4.0, EXACT, "Cada pilha renova para 4,0 s.")
	assert_eq(log.kinds_of(EnemyStatus.FERRUGEM).size(), 7, "Cada pilha (ou renovação) avisou.")
	status.tick(0.5)
	assert_eq(log.pulses.size(), 1, "Pulsa a cada 0,5 s.")
	assert_eq(log.pulses[0][0], 5)
	assert_almost_eq(float(log.pulses[0][1]), 4.0 * 5.0 * 0.5, EXACT, "Dano do pulso: 4 por pilha por segundo x 5 pilhas x 0,5 s = 10.")


func test_ferrugem_pulsa_8_vezes_em_4_s_a_60_144_e_outros_passos() -> void:
	for rate: int in [30, 60, 144, 240]:
		var step: float = 1.0 / float(rate)
		var status: EnemyStatus = EnemyStatus.new()
		var log: Log = _watch(status)
		status.apply_rust(1, null, 4.0)
		var elapsed: float = 0.0
		while status.stacks(EnemyStatus.FERRUGEM) > 0 and elapsed < 10.0:
			status.tick(step)
			elapsed += step
		assert_eq(log.pulses.size(), 8, "Regra: 1 pilha dura 4 s e dá 8 pulsos, o último no fim da pilha (%d qps)." % rate)
		assert_almost_eq(elapsed, 4.0, step + EXACT, "A pilha dura 4,0 s (%d qps)." % rate)
		assert_eq(log.kinds_of(EnemyStatus.FERRUGEM).back()[1], 0, "Acabou: avisou com 0 pilhas (%d qps)." % rate)


func test_ferrugem_usa_o_maior_dano_por_pilha_entre_as_cartas() -> void:
	var status: EnemyStatus = EnemyStatus.new()
	var log: Log = _watch(status)
	status.apply_rust(1, null, 4.0)
	status.apply_rust(1, null, 6.0)
	status.tick(0.5)
	assert_almost_eq(float(log.pulses[0][1]), 6.0 * 2.0 * 0.5, EXACT, "Regra: uma tabela só; vale o maior dano por pilha (6, não 4 nem 10).")


func test_ferrugem_pega_o_maior_dano_do_heroi_equipado() -> void:
	_room_with(60)
	var deck: CardDeck = CardDeck.new()
	deck.take(&"ferrugem_ataque", 2)
	deck.bind(_hero)
	assert_almost_eq(_hero.rust_damage_per_stack(), 6.0, EXACT, "Lâmina N3 equipada: o herói diz 6 por pilha.")
	var enemy: Enemy = _in_room()
	var log: Log = _watch(enemy.status)
	enemy.status.apply_rust(1, _hero, 4.0)
	_advance(0.5)
	assert_eq(log.pulses.size(), 1)
	assert_almost_eq(float(log.pulses[0][1]), 6.0 * 1.0 * 0.5, EXACT, "O pulso usa o maior entre o que a carta passou (4) e o que o herói tem equipado (6).")
	assert_almost_eq(ENEMY_HEALTH - enemy.health, 3.0, EXACT, "e o dano cai no inimigo.")


func test_consume_rust_devolve_as_pilhas_e_limpa() -> void:
	var status: EnemyStatus = EnemyStatus.new()
	var log: Log = _watch(status)
	status.apply_rust(3, null, 4.0)
	assert_eq(status.consume_rust(), 3, "Regra (Estilhaço): consume_rust devolve as pilhas.")
	assert_eq(status.stacks(EnemyStatus.FERRUGEM), 0)
	assert_eq(log.kinds_of(EnemyStatus.FERRUGEM).back()[1], 0, "e avisa que acabou.")
	assert_eq(status.consume_rust(), 0, "Sem pilhas: 0.")
	status.tick(1.0)
	assert_eq(log.pulses.size(), 0, "Sem Ferrugem, sem pulso.")


func test_o_intervalo_dos_pulsos_e_pedido_na_aplicacao_e_nao_a_cada_passo() -> void:
	var source: CountingSource = CountingSource.new()
	add_child_autofree(source)
	var status: EnemyStatus = EnemyStatus.new()
	var log: Log = _watch(status)
	status.apply_rust(1, source, 4.0)
	var asked_at_apply: int = source.asked
	assert_gt(asked_at_apply, 0, "Pré-condição: a aplicação pergunta o intervalo às cartas.")
	for i: int in 130:
		status.tick(1.0 / 60.0)
	assert_eq(source.asked, asked_at_apply, "Regra (revisão do Diretor Técnico): 130 passos de Ferrugem não perguntam o intervalo de novo.")
	assert_eq(log.pulses.size(), 8, "e o pulso segue o intervalo pedido (0,25 s): 2,17 s dão 8 pulsos.")
	source.interval = 0.5
	status.apply_rust(1, source, 4.0)
	assert_eq(source.asked, asked_at_apply + 1, "Uma nova aplicação pergunta de novo (renova o intervalo).")
	var before: int = log.pulses.size()
	for i: int in 120:
		status.tick(1.0 / 60.0)
	assert_between(log.pulses.size() - before, 3, 5, "e o intervalo novo (0,5 s) vale: 2 s dão 3 a 5 pulsos, não 8.")


func test_o_pulso_de_ferrugem_e_dot_sem_empurrao_e_em_nome_do_heroi() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	var seen: Array[Strike] = []
	enemy.damaged.connect(func(_a: Actor, strike: Strike) -> void: seen.append(strike))
	enemy.status.apply_rust(1, _hero, 4.0)
	_advance(0.55)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0].kind, Strike.KIND_DOT, "Regra: o pulso é Strike.KIND_DOT (sem som de acerto).")
	assert_true(seen[0].is_echo, "e é eco (não cria pilha nem dispara carta).")
	assert_eq(seen[0].knockback, 0.0, "e não empurra.")
	assert_eq(seen[0].source, _hero, "e sai em nome do herói.")


# ------------------------------------------------------------ Hora Parada

func test_hora_parada_pausa_lento_e_parado_e_congela_a_ferrugem_inteira() -> void:
	for rate: int in RATES:
		_room_with(rate)
		var enemy: Enemy = _in_room()
		enemy.status.apply_slow(0.5, 2.0)
		enemy.status.apply_rust(2, _hero, 4.0)
		var slow_before: float = enemy.status.seconds_left(EnemyStatus.LENTO)
		var rust_before: float = enemy.status.seconds_left(EnemyStatus.FERRUGEM)
		var health_before: float = enemy.health
		_stop_time()
		assert_true(enemy.status.is_paused(), "Regra: na Hora Parada o status está pausado (%d qps)." % rate)
		assert_almost_eq(enemy.time_factor, 0.0, EXACT, "e o fator composto é 0 (%d qps)." % rate)
		_advance(1.0)
		assert_almost_eq(enemy.status.seconds_left(EnemyStatus.LENTO), slow_before, EXACT, "Regra: o Lento não perde tempo na Hora Parada (%d qps)." % rate)
		assert_almost_eq(enemy.status.seconds_left(EnemyStatus.FERRUGEM), rust_before, EXACT, "Regra: a Ferrugem não perde tempo (%d qps)." % rate)
		assert_almost_eq(enemy.health, health_before, EXACT, "Regra: a Ferrugem não pulsa na Hora Parada (%d qps)." % rate)
		assert_eq(enemy.status.apply_rust(1, _hero, 4.0), 2, "Regra: e não soma pilha (%d qps)." % rate)
		_room.world.time_stop.abort()
		assert_false(enemy.status.is_paused(), "Depois da parada, o relógio anda de novo (%d qps)." % rate)
		_advance(0.5)
		assert_lt(enemy.status.seconds_left(EnemyStatus.LENTO), slow_before - 0.4, "O Lento volta a andar (%d qps)." % rate)
		assert_lt(enemy.health, health_before, "e a Ferrugem volta a pulsar (%d qps)." % rate)


func test_parado_pausa_na_hora_parada() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	enemy.status.apply_stop(2.0)
	_stop_time()
	_advance(1.0)
	assert_almost_eq(enemy.status.seconds_left(EnemyStatus.PARADO), 2.0, EXACT, "Regra: o Parado não perde tempo na Hora Parada.")


func test_no_parado_de_carta_a_ferrugem_continua_pulsando() -> void:
	for rate: int in RATES:
		_room_with(rate)
		var enemy: Enemy = _in_room()
		enemy.status.apply_rust(1, _hero, 4.0)
		enemy.status.apply_stop(2.0)
		var health_before: float = enemy.health
		_advance(1.05)
		assert_lt(enemy.status.seconds_left(EnemyStatus.PARADO), 1.0, "O Parado anda (%d qps)." % rate)
		assert_almost_eq(health_before - enemy.health, 4.0, EXACT, "Regra: no Parado de carta a Ferrugem segue pulsando: 2 pulsos de 1 pilha x 4 x 0,5 = 4 (%d qps)." % rate)


func test_freeze_one_e_o_parado_do_status() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	var stop: HoraParada = _room.world.time_stop
	assert_true(stop.freeze_one(enemy, 1.0), "freeze_one pega.")
	assert_true(stop.is_frozen(enemy), "Regra: is_frozen vê o Parado do status.")
	assert_true(enemy.status.is_stopped())
	assert_almost_eq(enemy.time_factor, 0.0, EXACT)
	stop.abort()
	assert_false(enemy.status.is_stopped(), "abort tira o Parado de carta (sala trocada ou herói morto).")
	assert_almost_eq(enemy.time_factor, 1.0, EXACT)


func test_a_marca_da_hora_parada_vai_para_o_status_e_sai_no_fim() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	var log: Log = _watch(enemy.status)
	var stop: HoraParada = _stop_time()
	var strike: Strike = Strike.new()
	strike.damage = 20.0
	stop.note(enemy, strike)
	stop.note(enemy, strike)
	assert_eq(enemy.status.stacks(EnemyStatus.MARCA), 1, "Regra: a Hora Parada marca o inimigo.")
	assert_almost_eq(enemy.status.damage_logged_while_stopped, 40.0, EXACT, "e o dano guardado fica no status.")
	assert_eq(log.kinds_of(EnemyStatus.MARCA).size(), 1, "A Marca avisou uma vez (a 2ª nota não muda nada).")
	stop.abort()
	assert_eq(enemy.status.stacks(EnemyStatus.MARCA), 0, "Parada descartada: a Marca sai.")
	assert_almost_eq(enemy.status.damage_logged_while_stopped, 0.0, EXACT)


func test_a_marca_sai_depois_do_estalo() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	var stop: HoraParada = _stop_time()
	var strike: Strike = Strike.new()
	strike.damage = 20.0
	strike.source = _hero
	stop.note(enemy, strike)
	assert_eq(enemy.status.stacks(EnemyStatus.MARCA), 1)
	var guard: int = 0
	while (stop.is_stopped() or stop.is_estalo_running()) and guard < 3000:
		_advance(_step)
		guard += 1
	assert_lt(guard, 3000, "A parada e o Estalo acabam.")
	assert_eq(enemy.status.stacks(EnemyStatus.MARCA), 0, "Regra: depois do Estalo a Marca sai.")
	assert_lt(enemy.health, ENEMY_HEALTH, "e o dano guardado caiu.")


# ------------------------------------------------------------ Morte

func test_a_morte_limpa_todos_os_estados_com_aviso() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	var log: Log = _watch(enemy.status)
	enemy.status.apply_slow(0.5, 5.0)
	enemy.status.apply_stop(5.0)
	enemy.status.apply_rust(3, _hero, 4.0)
	var killer: Strike = Strike.new()
	killer.damage = ENEMY_HEALTH * 2.0
	enemy.take_hit(killer)
	assert_false(enemy.is_alive())
	for kind: StringName in [EnemyStatus.PARADO, EnemyStatus.LENTO, EnemyStatus.FERRUGEM]:
		assert_eq(enemy.status.stacks(kind), 0, "Regra: morto, sem estado (%s)." % kind)
		assert_eq(log.kinds_of(kind).back()[1], 0, "e avisou que acabou (%s)." % kind)


# ------------------------------------------------------------ Golpes agendados e card_effect

func test_strike_tag_e_card_id_vao_na_copia() -> void:
	var strike: Strike = Strike.new()
	assert_eq(strike.tag, &"", "Regra: tag nasce vazia.")
	assert_eq(strike.card_id, &"")
	strike.tag = &"estalo"
	strike.card_id = &"eco_ataque"
	var copy: Strike = strike.duplicate_strike()
	assert_eq(copy.tag, &"estalo", "duplicate_strike leva a tag.")
	assert_eq(copy.card_id, &"eco_ataque", "e o card_id.")


func test_schedule_strike_avisa_o_card_effect_no_agendamento_e_na_queda() -> void:
	_room_with(60)
	var enemy: Enemy = _in_room()
	var seen: Array = []
	_hero.card_effect.connect(func(id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void: seen.append([id, kind, at, data]))
	var echo: Strike = Strike.new()
	echo.kind = Strike.KIND_ATTACK
	echo.shape = Strike.Shape.CIRCLE
	echo.origin = enemy.ground_pos
	echo.reach = 1.5
	echo.damage = 10.0
	echo.is_echo = true
	echo.source = _hero
	echo.card_id = &"eco_ataque"
	_room.world.schedule_strike(0.6, echo, true)
	assert_eq(seen.size(), 1, "Regra: o agendamento avisa o card_effect.")
	assert_eq(seen[0][0], &"eco_ataque")
	assert_eq(seen[0][1], Hero.EFFECT_ECO_SCHEDULED)
	assert_eq(seen[0][2], echo.origin, "at é o ponto no chão (U).")
	var data: Dictionary = seen[0][3]
	assert_almost_eq(float(data["delay"]), 0.6, EXACT, "data leva o atraso até bater.")
	assert_eq(data["shape"], &"circle")
	assert_almost_eq(float(data["radius"]), 1.5, EXACT, "e o raio (círculo) ou o alcance (arco).")
	_advance(0.7)
	assert_eq(seen.size(), 2, "A queda avisa uma vez.")
	assert_eq(seen[1][1], Hero.EFFECT_ECO_LANDS)
	assert_lt(enemy.health, ENEMY_HEALTH, "e o golpe agendado acertou.")


func test_golpe_agendado_sem_card_id_nao_avisa_ninguem() -> void:
	_room_with(60)
	var seen: Array = []
	_hero.card_effect.connect(func(_id: StringName, _kind: StringName, _at: Vector2, _data: Dictionary) -> void: seen.append(1))
	var plain: Strike = Strike.new()
	_room.world.schedule_strike(0.1, plain)
	_advance(0.3)
	assert_eq(seen.size(), 0, "Golpe agendado que não é de carta não gera card_effect.")


func test_o_que_espera_a_hora_parada_pausa_e_o_que_nao_espera_corre() -> void:
	for rate: int in RATES:
		_room_with(rate)
		var enemy: Enemy = _in_room()
		var waits: Strike = Strike.new()
		waits.shape = Strike.Shape.CIRCLE
		waits.origin = enemy.ground_pos
		waits.reach = 1.0
		waits.damage = 7.0
		var runs: Strike = waits.duplicate_strike()
		runs.damage = 3.0
		_room.world.schedule_strike(0.5, waits, true)
		_room.world.schedule_strike(0.5, runs, false)
		_advance(0.2)
		var stop: HoraParada = _stop_time()
		_advance(1.0)
		var scheduled: Array = _room.world.get(&"_scheduled")
		assert_eq(scheduled.size(), 1, "Regra: o que não espera cai durante a parada; o que espera fica (%d qps)." % rate)
		assert_almost_eq(float(scheduled[0]["left"]), 0.3, 2.0 * _step, "O que espera guardou os 0,3 s que faltavam (%d qps)." % rate)
		var guard: int = 0
		while stop.is_stopped() and guard < 3000:
			_advance(_step)
			guard += 1
		_advance(0.5)
		assert_eq((_room.world.get(&"_scheduled") as Array).size(), 0, "Depois da parada, o que esperava cai (%d qps)." % rate)
