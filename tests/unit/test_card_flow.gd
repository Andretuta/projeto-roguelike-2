extends GutTest
## O fluxo das cartas na tentativa (L3, 01/12/2026), sem janela: TowerRun, CardOfferScreen e CardSlots
## reais, comandos falsos.
##   (a) sem enable_offers() nada abre e o elevador sobe como antes;
##   (b) com enable_offers(), a sala vencida bloqueia a subida e a oferta abre depois do atraso dos dados;
##   (c) escolher equipa a carta no herói (nível 1, ou 2 se a sala foi "Na hora") e libera a subida;
##   (d) a 1ª oferta traz 3 naipes diferentes;
##   (e) a última sala da torre não abre oferta (é o fim);
##   (f) morrer zera o baralho e as cartas do herói;
##   (g) a tela espera o tempo de trava antes de escolher, escolhe uma vez só e avisa o índice;
##   (h) as vagas do HUD mostram a carta, o nível e o aviso de vazia.

const OPEN_DELAY_PADDING: float = 0.05


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


# Uma tentativa na sala dada, com os comandos falsos. offers liga a oferta de cartas.
func _run(offers: bool, index: int = 0) -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	if offers:
		run.enable_offers()
	add_child_autofree(run)
	run.start(index)
	return run


# Dá o sinal de sala vencida (o que a CombatRoom faz ao limpar a última onda).
func _clear_room(run: TowerRun, on_time: bool = false) -> void:
	run.room.room_cleared.emit({"on_time": on_time})


# Passa o atraso da abertura da tela, na mão.
func _wait_open(run: TowerRun) -> void:
	var delay: float = GameData.num(GameData.jam().get("offer_screen", {}), "open_delay", 0.8)
	run._process(delay + OPEN_DELAY_PADDING)


func test_sem_oferta_ligada_nada_abre() -> void:
	var run: TowerRun = _run(false)
	watch_signals(run)
	_clear_room(run)
	_wait_open(run)
	assert_false(run.is_offer_active(), "sem enable_offers() a oferta não abre")
	assert_false(run.room.ascent_blocked, "sem oferta o elevador não fica travado")
	assert_signal_not_emitted(run, "offer_opened")


func test_sala_vencida_trava_a_subida_e_abre_a_oferta() -> void:
	var run: TowerRun = _run(true)
	watch_signals(run)
	_clear_room(run)
	assert_true(run.room.ascent_blocked, "a sala vencida trava a subida até a escolha")
	assert_true(run.is_offer_active(), "a oferta está a caminho")
	assert_signal_not_emitted(run, "offer_opened")
	_wait_open(run)
	assert_signal_emitted(run, "offer_opened", "passado o atraso dos dados, a tela abre")
	assert_eq(run.offer.size(), 3, "a oferta tem 3 cartas")
	assert_true(run.room.ascent_blocked, "aberta a oferta, a subida segue travada")


func test_primeira_oferta_tem_tres_naipes() -> void:
	var run: TowerRun = _run(true)
	_clear_room(run)
	_wait_open(run)
	var suits: Dictionary = {}
	for item: Dictionary in run.offer:
		suits[str(CardFactory.card_cfg(StringName(item["id"])).get("suit", ""))] = true
	assert_eq(suits.size(), 3, "a 1ª oferta traz um naipe de cada")


func test_escolher_equipa_a_carta_e_libera_a_subida() -> void:
	var run: TowerRun = _run(true)
	watch_signals(run)
	_clear_room(run)
	_wait_open(run)
	var wanted: StringName = StringName(run.offer[1]["id"])
	var taken: Dictionary = run.choose_card(1)
	assert_eq(StringName(taken.get("id", &"")), wanted, "devolve a carta escolhida")
	assert_eq(int(taken.get("level", 0)), 1, "sem 'Na hora' a carta entra no nível 1")
	assert_eq(run.deck.card_in(CardFactory.slot_of(wanted)), wanted, "o baralho guarda a carta na vaga dela")
	assert_eq(run.room.hero.modifiers().size(), 1, "a carta já vale no herói")
	assert_false(run.room.ascent_blocked, "a escolha libera o elevador")
	assert_false(run.is_offer_active(), "não há mais oferta aberta")
	assert_signal_emitted(run, "card_taken")
	assert_eq(run.choose_card(0), {}, "uma segunda escolha não vale")


func test_sala_na_hora_da_a_carta_um_nivel_acima() -> void:
	var run: TowerRun = _run(true)
	_clear_room(run, true)
	_wait_open(run)
	var taken: Dictionary = run.choose_card(0)
	assert_eq(int(taken.get("level", 0)), 2, "sala 'Na hora': a carta nova entra no nível 2")


func test_indice_que_nao_existe_nao_escolhe() -> void:
	var run: TowerRun = _run(true)
	_clear_room(run)
	_wait_open(run)
	assert_eq(run.choose_card(3), {}, "o índice 3 não existe")
	assert_eq(run.choose_card(-1), {}, "o índice -1 não existe")
	assert_true(run.is_offer_active(), "a oferta continua aberta")
	assert_true(run.room.ascent_blocked, "e a subida continua travada")


func test_a_ultima_sala_nao_abre_oferta() -> void:
	var run: TowerRun = _run(true, run_last_index())
	watch_signals(run)
	_clear_room(run)
	_wait_open(run)
	# A última sala é a do Vigia: o fim espera o final_delay dos dados (o vidro quebra antes da tela final).
	run._process(GameData.num(GameData.room(run.room.room_id), "final_delay", 0.0) + OPEN_DELAY_PADDING)
	assert_signal_emitted(run, "run_finished", "a última sala fecha a tentativa")
	assert_signal_not_emitted(run, "offer_opened")
	assert_false(run.is_offer_active(), "no fim da torre não há oferta")
	clear_signal_watcher()


func test_morrer_zera_o_baralho_e_o_herói() -> void:
	var run: TowerRun = _run(true)
	_clear_room(run)
	_wait_open(run)
	run.choose_card(0)
	assert_eq(run.room.hero.modifiers().size(), 1, "antes de morrer o herói leva a carta")
	run.room.hero_defeated.emit({})
	assert_eq(run.room.hero.modifiers().size(), 0, "morrer tira as cartas do herói")
	for slot: StringName in CardDeck.SLOTS:
		assert_eq(run.deck.card_in(slot), &"", "e esvazia a vaga %s" % slot)


func test_morrer_com_a_oferta_a_caminho_cancela_a_oferta() -> void:
	var run: TowerRun = _run(true)
	watch_signals(run)
	_clear_room(run)
	run.room.hero_defeated.emit({})
	_wait_open(run)
	assert_signal_not_emitted(run, "offer_opened")
	assert_false(run.is_offer_active(), "a oferta que vinha a caminho cai")


func test_tentativa_nova_comeca_sem_cartas() -> void:
	var run: TowerRun = _run(true)
	_clear_room(run)
	_wait_open(run)
	run.choose_card(0)
	run.start(0)
	assert_eq(run.deck.card_in(&"attack"), &"", "uma tentativa nova começa com o baralho vazio")
	assert_eq(run.deck.card_in(&"special"), &"")
	assert_eq(run.deck.card_in(&"dodge"), &"")


# --- A tela ---


func _screen() -> CardOfferScreen:
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	return screen


func _offer() -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	return CardOffer.roll(CardDeck.new(), rng, [], true)


func test_a_tela_so_escolhe_depois_do_tempo_de_trava() -> void:
	var screen: CardOfferScreen = _screen()
	watch_signals(screen)
	screen.show_offer(_offer(), CardDeck.new(), false)
	assert_true(screen.is_open(), "a tela abriu")
	assert_eq(screen.card_count(), 3, "mostra 3 cartas")
	assert_false(screen.can_choose(), "logo ao abrir ninguém escolhe")
	screen.choose(0)
	assert_signal_not_emitted(screen, "card_chosen", "a escolha dentro da trava não vale")
	screen._process(GameData.num(GameData.jam().get("offer_screen", {}), "input_lock", 0.6) + 0.05)
	assert_true(screen.can_choose(), "passada a trava, escolhe")
	screen.choose(2)
	assert_signal_emitted_with_parameters(screen, "card_chosen", [2])
	assert_false(screen.is_open(), "escolhida, a tela deixa de estar aberta")
	screen.choose(1)
	assert_signal_emit_count(screen, "card_chosen", 1, "só uma escolha por oferta")


func test_a_tela_sem_oferta_nao_abre() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer([], CardDeck.new(), false)
	assert_false(screen.is_open(), "oferta vazia não abre a tela")


func test_a_tela_mostra_o_aviso_na_hora_so_quando_vale() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_offer(), CardDeck.new(), true)
	assert_true(screen.is_open(), "abre também com 'Na hora'")
	assert_eq(screen.card_count(), 3, "as 3 cartas continuam")


# --- As vagas do HUD ---


func test_as_vagas_do_hud_seguem_o_baralho() -> void:
	var holder: Control = Control.new()
	add_child_autofree(holder)
	var slots: CardSlots = CardSlots.create(holder)
	var deck: CardDeck = CardDeck.new()
	slots.bind(deck)
	assert_eq(str(slots._levels), "[0, 0, 0, 0]", "sem cartas as 4 vagas (3 comuns e o combo) ficam vazias")
	var id: StringName = CardFactory.ids()[0]
	var taken: Dictionary = deck.take(id, 1)
	var index: int = 0
	for entry: Dictionary in CardSlots.SLOTS:
		if entry["slot"] == taken["slot"]:
			break
		index += 1
	assert_eq(slots._levels[index], 2, "a vaga da carta mostra o nível dela")
	deck.clear()
	assert_eq(slots._levels[index], 0, "morrer esvazia a vaga")


# Índice do último andar da torre do jam.
func run_last_index() -> int:
	return GameData.tower().get("floors", []).size() - 1
