extends GutTest
## A Oferta da Porta (L5, 02/12/2026; design/versao-jam-dados.md §6, regra 7), sem janela: TowerRun e CardOffer
## reais, comandos falsos, o mundo anda à mão.
##   (a) sem mortes salvas, ou sem enable_offers(), a tentativa começa como sempre;
##   (b) com 1 morte ou mais, a sala 1 espera: inimigos segurados, relógio "Na hora" parado, tela abre depois do atraso;
##   (c) só cartas Novas, 3 naipes diferentes, pelo menos 1 de Ataque, nunca "Na hora";
##   (d) escolher equipa no nível 1 e solta os inimigos depois da pausa; o relógio começa aí;
##   (e) ela é a 1ª oferta da partida: a de depois da sala 1 segue as regras 1 a 4;
##   (f) sai da semente da tentativa (fluxo "porta"), sem mexer no sorteio das ofertas de depois;
##   (g) o recomeço depois da morte arma a Porta de novo e ela só abre com a cortina aberta.

const STEP: float = 1.0 / 60.0
const SEEDS: int = 5000
const PAD: float = 0.05


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


# Uma tentativa na sala 1. deaths: as mortes do salvamento; offers liga a oferta de cartas; seed >= 0 liga o sorteio.
func _run(deaths: int, offers: bool = true, seed_value: int = -1) -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	run.saved_deaths = deaths
	if offers:
		run.enable_offers()
	if seed_value >= 0:
		run.enable_draw(seed_value)
	add_child_autofree(run)
	run.start(0)
	run.room.hero.max_health = 100000.0
	run.room.hero.health = 100000.0
	return run


func _open_delay() -> float:
	return GameData.num(GameData.jam().get("offer_screen", {}), "open_delay", 0.8)


func _wait_open(run: TowerRun) -> void:
	run._process(_open_delay() + PAD)


func _clear_room(run: TowerRun, on_time: bool = false) -> void:
	run.room.room_cleared.emit({"on_time": on_time})


func _step_world(run: TowerRun, seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		run.room.world.step(minf(STEP, left))
		left -= STEP


func _ids(offer: Array) -> Array[String]:
	var ids: Array[String] = []
	for item: Dictionary in offer:
		ids.append(str(item["id"]))
	return ids


func _suits(offer: Array) -> Dictionary:
	var suits: Dictionary = {}
	for item: Dictionary in offer:
		suits[CardFactory.suit_of(StringName(item["id"]))] = true
	return suits


func _has_attack(offer: Array) -> bool:
	for item: Dictionary in offer:
		if item["slot"] == CombatModifier.SLOT_ATTACK:
			return true
	return false


# ------------------------------------------------------------------ (a) quando não abre

func test_sem_mortes_a_tentativa_comeca_como_sempre() -> void:
	var run: TowerRun = _run(0)
	watch_signals(run)
	assert_false(run.door_offer_applies())
	assert_false(run.is_offer_active(), "sem mortes salvas não há oferta a caminho")
	assert_false(run.room.world.enemies_held(), "os inimigos não ficam segurados")
	run._process(5.0)
	assert_signal_not_emitted(run, "offer_opened")


func test_sem_oferta_ligada_nao_abre_mesmo_com_mortes() -> void:
	var run: TowerRun = _run(4, false)
	watch_signals(run)
	assert_false(run.door_offer_applies())
	run._process(5.0)
	assert_signal_not_emitted(run, "offer_opened")
	assert_false(run.room.world.enemies_held())


func test_o_numero_vem_dos_dados() -> void:
	assert_eq(int(GameData.num(GameData.jam(), "door_offer_from_deaths", -1.0)), 1, "jam.door_offer_from_deaths = 1")


# ------------------------------------------------------------------ (b) a sala espera

func test_com_uma_morte_a_sala_espera_com_os_inimigos_segurados() -> void:
	var run: TowerRun = _run(1)
	watch_signals(run)
	assert_true(run.door_offer_applies())
	assert_true(run.is_offer_active(), "a Porta está a caminho")
	assert_true(run.room.world.enemies_held(), "os inimigos da sala 1 ficam segurados")
	assert_signal_not_emitted(run, "offer_opened", "a tela só abre depois do atraso")
	run._process(_open_delay() * 0.5)
	assert_signal_not_emitted(run, "offer_opened", "no meio do atraso ainda não")
	_step_world(run, 3.0)
	assert_eq(run.room.world.clock_seconds(), 0.0, "o relógio 'Na hora' não anda com a sala parada")
	assert_false(run.room.world.is_clock_running())


func test_o_atraso_da_porta_e_o_dos_dados() -> void:
	var run: TowerRun = _run(1)
	watch_signals(run)
	run._process(_open_delay() - 0.1)
	assert_signal_not_emitted(run, "offer_opened")
	run._process(0.2)
	assert_signal_emit_count(run, "offer_opened", 1, "abre uma vez, passado o atraso")
	run._process(5.0)
	assert_signal_emit_count(run, "offer_opened", 1, "e não abre de novo")


# ------------------------------------------------------------------ (c) o que ela traz

func test_a_porta_traz_so_cartas_novas_em_3_naipes_com_1_de_ataque() -> void:
	var run: TowerRun = _run(1, true, 31)
	watch_signals(run)
	_wait_open(run)
	assert_true(run.is_door_offer())
	assert_eq(run.offer.size(), 3)
	for item: Dictionary in run.offer:
		assert_eq(item["kind"], &"nova", "só Novas")
		assert_eq(int(item["level_after"]), 1)
	assert_eq(_suits(run.offer).size(), 3, "3 naipes diferentes")
	assert_true(_has_attack(run.offer), "pelo menos 1 de Ataque")
	var params: Array = get_signal_parameters(run, "offer_opened")
	assert_eq(params[1], false, "a Porta nunca vale 'Na hora'")


func test_porta_so_aceita_novas_mesmo_com_baralho_cheio() -> void:
	var deck: CardDeck = CardDeck.new()
	deck.take(&"eco_especial", 0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for seed_value: int in range(1, 301):
		rng.seed = seed_value
		var offer: Array[Dictionary] = CardOffer.roll(deck, rng, [], true, true)
		assert_eq(offer.size(), 3, "oferta cheia (semente %d)" % seed_value)
		for item: Dictionary in offer:
			assert_eq(item["kind"], &"nova", "nada de Melhoria nem Troca (semente %d)" % seed_value)
			assert_ne(item["slot"], CombatModifier.SLOT_SPECIAL, "a vaga ocupada não entra (semente %d)" % seed_value)


func test_as_regras_da_porta_em_milhares_de_sementes() -> void:
	var tower: Dictionary = GameData.tower("")
	var broken: int = 0
	var seen: Dictionary = {}
	for seed_value: int in range(1, SEEDS + 1):
		var plan: RunPlan = RunPlan.for_tower(tower, seed_value)
		var offer: Array[Dictionary] = CardOffer.roll(CardDeck.new(), plan.door_rng, [], true, true)
		var ids: Dictionary = {}
		for item: Dictionary in offer:
			ids[item["id"]] = true
			if item["kind"] != &"nova":
				broken += 1
		seen[",".join(_ids(offer))] = true
		if offer.size() != 3 or ids.size() != 3 or _suits(offer).size() != 3 or not _has_attack(offer):
			broken += 1
	assert_eq(broken, 0, "3 cartas diferentes, 3 naipes, 1 de Ataque, só Novas, em %d sementes" % SEEDS)
	assert_gt(seen.size(), 50, "a semente muda a oferta (há ofertas diferentes)")


# ------------------------------------------------------------------ (d) escolher

func test_escolher_na_porta_equipa_no_nivel_1_e_solta_os_inimigos_depois_da_pausa() -> void:
	var run: TowerRun = _run(1)
	watch_signals(run)
	_wait_open(run)
	var wanted: StringName = StringName(run.offer[1]["id"])
	var taken: Dictionary = run.choose_card(1)
	assert_eq(StringName(taken.get("id", &"")), wanted)
	assert_eq(int(taken.get("level", 0)), 1, "a Porta entra no nível 1, sem 'Na hora'")
	assert_eq(run.deck.card_in(CardFactory.slot_of(wanted)), wanted)
	assert_eq(run.room.hero.modifiers().size(), 1, "a carta já vale no herói")
	assert_false(run.is_offer_active())
	assert_false(run.is_door_offer())
	assert_false(run.room.ascent_blocked, "a Porta não trava o elevador")
	assert_true(run.room.world.enemies_held(), "uma pausa curta antes de os inimigos andarem")
	assert_eq(run.room.world.clock_seconds(), 0.0)
	var hold: float = GameData.num(GameData.jam().get("offer_screen", {}), "door_release_hold", 0.6)
	_step_world(run, hold + 0.1)
	assert_false(run.room.world.enemies_held(), "passada a pausa, os inimigos andam")
	_step_world(run, 1.0)
	assert_between(run.room.world.clock_seconds(), 0.85, 1.15, "o relógio da sala 1 começa só agora")
	assert_eq(run.choose_card(0), {}, "uma segunda escolha não vale")


# ------------------------------------------------------------------ (e) a primeira oferta da partida

func test_a_oferta_de_depois_da_sala_1_segue_as_regras_normais() -> void:
	var run: TowerRun = _run(1)
	watch_signals(run)
	_wait_open(run)
	run.choose_card(0)
	assert_eq(run._offers_opened, 1, "a Porta conta como a 1ª oferta da partida")
	_clear_room(run, true)
	_wait_open(run)
	assert_signal_emit_count(run, "offer_opened", 2)
	assert_false(run.is_door_offer(), "a de depois da sala 1 não é a da Porta")
	assert_eq(run._offers_opened, 2)
	assert_eq(run.offer.size(), 3)
	assert_eq(get_signal_parameters(run, "offer_opened", 1)[1], true, "e a sala 'Na hora' vale nela")
	assert_true(run.room.ascent_blocked, "e trava a subida até a escolha")
	var troca: int = 0
	for item: Dictionary in run.offer:
		troca += 1 if item["kind"] == &"troca" else 0
	assert_lte(troca, 1, "no máximo 1 Troca")
	run.choose_card(0)
	assert_false(run.room.ascent_blocked, "a escolha libera o elevador")


func test_sala_vencida_antes_da_porta_abrir_deixa_so_a_oferta_normal() -> void:
	var run: TowerRun = _run(1)
	watch_signals(run)
	_clear_room(run)
	_wait_open(run)
	assert_signal_emit_count(run, "offer_opened", 1, "só a oferta de depois da sala")
	assert_false(run.is_door_offer())


# ------------------------------------------------------------------ (f) a semente

func test_a_mesma_semente_da_a_mesma_porta() -> void:
	var first: TowerRun = _run(1, true, 77)
	_wait_open(first)
	var second: TowerRun = _run(1, true, 77)
	_wait_open(second)
	assert_eq(_ids(first.offer), _ids(second.offer), "mesma semente, mesma Porta")
	var other: TowerRun = _run(1, true, 78)
	_wait_open(other)
	var ids_by_seed: Dictionary = {_ids(first.offer): true}
	for seed_value: int in [78, 79, 80, 81, 82, 83]:
		var run: TowerRun = _run(1, true, seed_value)
		_wait_open(run)
		ids_by_seed[_ids(run.offer)] = true
	assert_gt(ids_by_seed.size(), 2, "sementes diferentes dão Portas diferentes")


func test_a_porta_nao_mexe_no_sorteio_das_ofertas_de_depois() -> void:
	var with_door: TowerRun = _run(1, true, 55)
	_wait_open(with_door)
	with_door.choose_card(0)
	var fresh: RunPlan = RunPlan.for_tower(GameData.tower(""), 55)
	assert_eq(with_door.plan.offers_rng.state, fresh.offers_rng.state, "o fluxo das ofertas segue intacto")
	assert_ne(with_door.plan.door_rng.state, fresh.door_rng.state, "a Porta gastou o fluxo dela")


# ------------------------------------------------------------------ (g) o recomeço

func test_o_recomeco_arma_a_porta_e_ela_so_abre_com_a_cortina_aberta() -> void:
	var run: TowerRun = _run(1)
	_wait_open(run)
	run.choose_card(0)
	run.room.hero_defeated.emit({})
	run.saved_deaths = 2
	run.restart()
	watch_signals(run)
	var guard: int = 0
	while run.is_restarting() and guard < 400:
		run._fade._process(0.05)
		run._process(0.05)
		assert_signal_not_emitted(run, "offer_opened", "com a cortina fechada a Porta não abre")
		guard += 1
	assert_false(run.is_restarting(), "o recomeço terminou")
	assert_true(run.is_offer_active(), "a Porta da tentativa nova está armada")
	assert_almost_eq(run._door_wait, _open_delay(), 0.0001, "a conta do atraso só começou com a cortina aberta")
	assert_true(run.room.world.enemies_held(), "a sala nova espera, de inimigos segurados")
	for slot: StringName in CardDeck.SLOTS:
		assert_eq(run.deck.card_in(slot), &"", "morrer zerou as cartas: a Porta só tem Novas")
	_wait_open(run)
	assert_signal_emit_count(run, "offer_opened", 1)
	assert_true(run.is_door_offer())
	for item: Dictionary in run.offer:
		assert_eq(item["kind"], &"nova")


func test_a_hora_parada_nao_solta_os_inimigos_da_porta() -> void:
	# O fim da Hora Parada devolve uma pausa curta (world.hold_enemies) e apagava o hold infinito da Porta: os inimigos
	# andavam e o relógio "Na hora" começava antes da oferta (revisão do Diretor Técnico, 02/12).
	var run: TowerRun = _run(1)
	var world: CombatWorld = run.room.world
	assert_true(world.enemies_held(), "a Porta armada segura os inimigos")
	world.hold_enemies(0.3)
	assert_true(world.enemies_held(), "hold_enemies não solta o que a Porta prendeu")
	world.time_stop._finish()
	_step_world(run, 1.0)
	assert_true(world.enemies_held(), "nem o fim da Hora Parada, nem 1 s de mundo")
	assert_false(world.is_clock_running(), "o relógio não começou")
	assert_almost_eq(run.room.clock_seconds(), 0.0, 0.0001, "e marca zero")
	# Escolhida a carta, a Porta solta com a pausa de sempre e o relógio começa depois dela.
	_wait_open(run)
	run.choose_card(0)
	assert_true(world.enemies_held(), "solta com a pausa de door_release_hold")
	_step_world(run, GameData.num(GameData.jam().get("offer_screen", {}), "door_release_hold", 0.6) + PAD)
	assert_false(world.enemies_held(), "e passada a pausa, solta")


func test_morrer_com_a_porta_armada_cancela_a_porta() -> void:
	var run: TowerRun = _run(1)
	watch_signals(run)
	run.room.hero_defeated.emit({})
	_wait_open(run)
	assert_signal_not_emitted(run, "offer_opened")
	assert_false(run.is_offer_active())


func test_tentativa_nova_pelo_start_rearma_a_porta() -> void:
	var run: TowerRun = _run(1)
	_wait_open(run)
	run.choose_card(0)
	run.start(0)
	assert_true(run.is_offer_active(), "o start() de uma tentativa nova arma a Porta de novo")
	assert_true(run.room.world.enemies_held())
	assert_false(run.is_door_offer(), "a oferta de antes foi embora")
	assert_eq(run.deck.card_in(&"attack"), &"")
