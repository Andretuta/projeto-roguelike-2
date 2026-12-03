extends GutTest
## A oferta de cartas em movimento ([2] Programador de UI e HUD; pedido do usuário, prioridade 1; direção em
## design/direcao-de-arte.md, seção 9): as 3 cartas entram viradas em leque, viram uma a uma, o foco levanta a carta, e a
## escolhida vira esfera de luz que voa até o herói. Cada aceite com tempo roda a 60 e a 144 qps (o tempo anda pelo
## _process da tela, como no jogo). Sem janela: só --headless.

const RATES: Array[int] = [60, 144]
const HERO_AT: Vector2 = Vector2(700.0, 800.0)

var _clock: float = 0.0
var _flips: Array = []


## O "Main" de mentira: tem room (com herói, mundo e fx.cards) e hud (um CombatHud de verdade).
class FakeCards extends RefCounted:
	var auras: Array = []

	func aura_da_escolha(color: Color) -> void:
		auras.append(color)


class FakeFx extends RefCounted:
	var cards: Object = null


class FakeWorld extends RefCounted:
	var fx: Object = null


class FakeRoom extends RefCounted:
	var hero: Node2D = null
	var world: Object = null


class FakeHost extends Node:
	var room: Object = null
	var hud: Object = null


func before_each() -> void:
	OfferMotion.clear_cache()
	_clock = 0.0
	_flips = []


func after_each() -> void:
	OfferMotion.clear_cache()


func _item(id: String, kind: String = "nova", level: int = 1) -> Dictionary:
	return {"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": kind, "level_after": level}


func _three() -> Array:
	return [_item("pressa_ataque"), _item("eco_especial"), _item("pausa_especial")]


func _screen(host: Node = null) -> CardOfferScreen:
	var screen: CardOfferScreen = CardOfferScreen.new()
	if host != null:
		host.add_child(screen)
	else:
		add_child_autofree(screen)
	screen.card_flipped.connect(func(index: int) -> void: _flips.append([index, _clock]))
	return screen


# Anda a tela por seconds, no passo de rate qps, pelo _process (o tempo do jogo e o da trava juntos).
func _run(screen: CardOfferScreen, seconds: float, rate: int) -> void:
	var step: float = 1.0 / float(rate)
	var count: int = roundi(seconds * float(rate))
	for i: int in count:
		_clock += step
		screen._process(step)


func _panel(screen: CardOfferScreen, index: int) -> Control:
	return screen._cards[index]["panel"]


func _back(screen: CardOfferScreen, index: int) -> Control:
	return _panel(screen, index).get_node("Back")


func _set_cfg(block: String, key: String, value: Variant) -> void:
	var cfg: Dictionary = OfferMotion.cfg()
	(cfg[block] as Dictionary)[key] = value


# --------------------------------------------------------------------------------------------- A entrada

func test_as_cartas_entram_de_costas_em_leque_e_caem_no_lugar() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	assert_true(screen.is_intro_running(), "Regra: ao abrir, a entrada está em andamento.")
	for index: int in 3:
		assert_true(_back(screen, index).visible, "Regra: a carta %d entra de costas (verso)." % (index + 1))
		assert_lt(_panel(screen, index).position.y, screen._cards[index]["origin"].y - 100.0, "Regra: começa acima do lugar (%d)." % index)
	assert_lt(_panel(screen, 0).rotation_degrees, 0.0, "Regra: o leque abre para a esquerda na 1ª carta.")
	assert_gt(_panel(screen, 2).rotation_degrees, 0.0, "Regra: e para a direita na última.")
	assert_almost_eq(_panel(screen, 1).rotation_degrees, 0.0, 0.01, "Regra: a do meio não gira.")
	_run(screen, OfferMotion.intro_seconds(3) + 0.1, 60)
	for index: int in 3:
		var final: Vector2 = screen._cards[index]["origin"]
		var offset: float = _panel(screen, index).position.y - final.y
		assert_true(offset <= 0.5 and offset >= -OfferMotion.num("foco", "sobe_px", 12.0) - 0.5, "Regra: a carta %d pousou (no lugar ou 12 px acima, se em foco)." % index)
		assert_false(_back(screen, index).visible, "Regra: depois da virada a face aparece (%d)." % index)
	assert_false(screen.is_intro_running())


func test_a_entrada_e_a_virada_somam_no_maximo_0_9_s() -> void:
	assert_lte(OfferMotion.intro_seconds(3), 0.9, "Regra: até a última carta virar, no máximo 0,9 s.")
	assert_lte(OfferMotion.pick_seconds(), 0.9, "Regra: da escolha até a luz chegar no herói, no máximo 0,9 s.")
	assert_almost_eq(OfferMotion.num("entrada", "escalona_s", 0.0), 0.09, 0.001, "Regra: escalonadas em 90 ms.")
	assert_almost_eq(OfferMotion.num("virada", "duracao_s", 0.0), 0.28, 0.001, "Regra: a virada leva 0,28 s.")


func test_as_cartas_viram_uma_a_uma_com_150_ms_de_diferenca_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		_flips = []
		_clock = 0.0
		var screen: CardOfferScreen = _screen()
		screen.show_offer(_three(), CardDeck.new(), false)
		_run(screen, OfferMotion.intro_seconds(3) + 0.1, rate)
		assert_eq(_flips.size(), 3, "Regra: cada carta avisa a sua virada, uma vez (%d qps)." % rate)
		var order: Array = []
		for flip: Array in _flips:
			order.append(flip[0])
		assert_eq(order, [0, 1, 2], "Regra: viram da esquerda para a direita (%d qps)." % rate)
		var step: float = 1.0 / float(rate)
		for index: int in 3:
			var expected: float = OfferMotion.num("virada", "comeca_s", 0.3) + float(index) * 0.15 + 0.14
			assert_almost_eq(float(_flips[index][1]), expected, step * 2.0, "Regra: a face aparece no ponto zero da virada, a meio caminho (%d, %d qps)." % [index, rate])
		assert_almost_eq(float(_flips[1][1]) - float(_flips[0][1]), 0.15, step * 2.0, "Regra: 150 ms entre uma e outra (%d qps)." % rate)
		screen.free()


func test_a_escala_em_x_passa_por_zero_e_a_face_troca_nesse_ponto() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var start: float = OfferMotion.num("virada", "comeca_s", 0.3)
	var duration: float = OfferMotion.num("virada", "duracao_s", 0.28)
	screen.advance(start - 0.001)
	assert_almost_eq(_panel(screen, 0).scale.x, 1.0, 0.05, "Regra: antes de virar, escala cheia.")
	assert_true(_back(screen, 0).visible)
	screen.advance(duration * 0.4)
	assert_lt(_panel(screen, 0).scale.x, 0.6, "Regra: a caminho do zero, a carta já estreitou.")
	assert_true(_back(screen, 0).visible, "Regra: ainda o verso antes do ponto zero.")
	screen.advance(duration * 0.1 - 0.001)
	assert_lte(_panel(screen, 0).scale.x, 0.1, "Regra: no ponto zero a escala em x é a menor.")
	screen.advance(0.003)
	assert_false(_back(screen, 0).visible, "Regra: passou do zero, a face aparece (sem trocar texto no meio do giro: o verso é um nó à parte).")
	screen.advance(duration)
	assert_almost_eq(_panel(screen, 0).scale.x, 1.0 * _panel(screen, 0).scale.y, 0.02, "Regra: acabada a virada, a escala em x volta ao tamanho da carta (sem distorção).")


func test_a_virada_solta_faiscas_e_o_lampejo_marfim() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	assert_eq(screen.light_layer().spark_count(), 0, "Regra: antes de virar não há faísca.")
	screen.advance(OfferMotion.num("virada", "comeca_s", 0.3) + OfferMotion.num("virada", "duracao_s", 0.28) * 0.5 + 0.005)
	assert_gt(screen.light_layer().spark_count(), 0, "Regra: faíscas na hora da virada.")
	var flash: Control = _panel(screen, 0).get_node("Flash")
	assert_gt(flash.modulate.a, 0.0, "Regra: o lampejo marfim aparece na virada.")
	assert_lte(flash.modulate.a, OfferMotion.num("virada", "lampejo_alfa", 0.5) + 0.001, "Regra: o lampejo não lava a carta (alfa máximo do dado).")
	screen.advance(OfferMotion.num("virada", "lampejo_s", 0.06) + 0.01)
	assert_eq(_panel(screen, 0).get_node("Flash").modulate.a, 0.0, "Regra: o lampejo dura 60 ms.")


func test_o_clique_durante_a_virada_revela_tudo_e_nao_escolhe() -> void:
	var screen: CardOfferScreen = _screen()
	watch_signals(screen)
	screen.show_offer(_three(), CardDeck.new(), false)
	screen.advance(0.2)
	screen.choose(1)
	assert_false(screen.is_intro_running(), "Regra: o clique pula a entrada.")
	assert_eq(_flips.size(), 3, "Regra: as 3 cartas ficam viradas na hora.")
	for index: int in 3:
		assert_false(_back(screen, index).visible, "Regra: sem verso depois de pular (%d)." % index)
	assert_signal_not_emitted(screen, "card_chosen", "Regra: o clique que pula a virada não escolhe.")
	assert_false(screen.can_choose(), "Regra: e fica uma guarda curta contra a escolha sem querer.")
	_run(screen, OfferMotion.cfg().get("clique_pula_guarda_s", 0.12) + 0.05, 60)
	assert_true(screen.can_choose(), "Regra: passada a guarda, escolhe.")
	screen.choose(1)
	assert_signal_emitted_with_parameters(screen, "card_chosen", [1])


func test_so_se_escolhe_depois_que_a_ultima_carta_virou() -> void:
	for rate: int in RATES:
		var screen: CardOfferScreen = _screen()
		screen.show_offer(_three(), CardDeck.new(), false)
		_run(screen, OfferMotion.intro_seconds(3) - 0.05, rate)
		assert_false(screen.can_choose(), "Regra: antes de a última virar ninguém escolhe (%d qps)." % rate)
		_run(screen, 0.1, rate)
		assert_true(screen.can_choose(), "Regra: ela virou, escolhe (%d qps)." % rate)
		screen.free()


# ------------------------------------------------------------------------------------------------- O foco

func test_o_foco_levanta_inclina_e_escurece_as_outras() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	var rise: float = OfferMotion.num("foco", "sobe_px", 12.0)
	var origin_y: float = screen._cards[0]["origin"].y
	assert_almost_eq(_panel(screen, 0).position.y, origin_y - rise, 0.6, "Regra: a carta em foco sobe 12 px.")
	assert_gt(absf(_panel(screen, 0).rotation_degrees), 0.5, "Regra: e inclina de leve.")
	assert_almost_eq(_panel(screen, 1).position.y, origin_y, 0.6, "Regra: as outras ficam no lugar.")
	assert_almost_eq(_panel(screen, 1).modulate.r, OfferMotion.num("foco", "escurece", 0.62), 0.02, "Regra: e escurecem.")
	assert_almost_eq(_panel(screen, 0).modulate.r, 1.0, 0.02, "Regra: a em foco fica clara.")
	screen._set_focus(2)
	_run(screen, 1.0, 60)
	assert_almost_eq(_panel(screen, 2).position.y, origin_y - rise, 0.6, "Regra: o foco muda, a carta nova sobe.")
	assert_almost_eq(_panel(screen, 0).position.y, origin_y, 0.6, "Regra: e a antiga desce.")
	assert_true((_panel(screen, 2).get_node("Glow") as Control).visible, "Regra: a carta em foco brilha.")


func test_o_brilho_do_foco_e_na_cor_do_naipe() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var box: StyleBoxFlat = _panel(screen, 0).get_node("Glow").get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(box.border_color, Palette.suit("pressa"), "Regra: a borda ganha o brilho do naipe (Pressa), não o dourado.")


# ----------------------------------------------------------------------------------------------- A escolha

# Uma tela dentro de um "Main" de mentira com herói em HERO_AT, o CardFx de mentira e um HUD de verdade.
func _host_with_hero() -> Dictionary:
	var host: FakeHost = FakeHost.new()
	add_child_autofree(host)
	var hero: Node2D = Node2D.new()
	hero.position = HERO_AT
	host.add_child(hero)
	var cards: FakeCards = FakeCards.new()
	var fx: FakeFx = FakeFx.new()
	fx.cards = cards
	var world: FakeWorld = FakeWorld.new()
	world.fx = fx
	var room: FakeRoom = FakeRoom.new()
	room.hero = hero
	room.world = world
	host.room = room
	var hud: CombatHud = CombatHud.new()
	host.add_child(hud)
	host.hud = hud
	var screen: CardOfferScreen = _screen(host)
	return {"screen": screen, "cards": cards, "hud": hud, "hero": hero, "host": host}


func test_a_escolha_vira_luz_voa_ate_o_heroi_e_chama_a_aura_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var env: Dictionary = _host_with_hero()
		var screen: CardOfferScreen = env["screen"]
		var cards: FakeCards = env["cards"]
		watch_signals(screen)
		screen.show_offer(_three(), CardDeck.new(), false)
		_run(screen, 1.2, rate)
		assert_true(screen.can_choose())
		screen.choose(1)
		assert_signal_emitted_with_parameters(screen, "card_chosen", [1])
		assert_true(screen.is_pick_running(), "Regra: a escolha começa a animar (%d qps)." % rate)
		assert_false(screen.is_open(), "Regra: escolhida, a tela deixa de estar aberta (o jogo volta a andar).")
		var color: Color = Palette.suit("eco")
		_run(screen, OfferMotion.num("escolha", "encolhe_s", 0.2) * 0.5, rate)
		assert_signal_not_emitted(screen, "card_light_started", "Regra: a carta ainda encolhe, a luz não saiu (%d qps)." % rate)
		_run(screen, OfferMotion.num("escolha", "encolhe_s", 0.2) * 0.5 + 0.1, rate)
		assert_signal_emitted_with_parameters(screen, "card_light_started", [1, color])
		assert_true(screen.light_layer().head_visible(), "Regra: a esfera de luz voa (%d qps)." % rate)
		assert_gt(screen.light_layer().trail_count(), 2, "Regra: com rastro (%d qps)." % rate)
		assert_signal_not_emitted(screen, "card_light_arrived", "Regra: ainda não chegou (%d qps)." % rate)
		_run(screen, OfferMotion.num("escolha", "voo_s", 0.45), rate)
		assert_signal_emitted_with_parameters(screen, "card_light_arrived", [color])
		assert_eq(cards.auras, [color], "Regra: a luz chegou, a aura do herói é chamada uma vez, na cor do naipe (%d qps)." % rate)
		_run(screen, 1.0, rate)
		assert_eq(screen.card_count(), 0, "Regra: acabado o voo a tela se limpa (%d qps)." % rate)
		assert_false(screen.light_layer().is_active(), "Regra: e a camada de luz também (%d qps)." % rate)
		# O GUT trava ao limpar a observação de sinais de um objeto já liberado (laço sem fim na limpeza): solta antes.
		clear_signal_watcher()
		(env["host"] as Node).free()
		_flips = []
		_clock = 0.0


func test_a_luz_termina_no_ponto_do_heroi() -> void:
	var env: Dictionary = _host_with_hero()
	var screen: CardOfferScreen = env["screen"]
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	screen.choose(0)
	var last: Vector2 = Vector2.ZERO
	var guard: int = 0
	while screen.is_pick_running() and not screen._pick_arrived and guard < 200:
		_run(screen, 1.0 / 60.0, 60)
		if screen.light_layer().head_visible():
			last = screen.light_layer().head_position()
		guard += 1
	var target: Vector2 = HERO_AT - Vector2(0.0, OfferMotion.num("escolha", "heroi_acima_px", 90.0))
	assert_lt(last.distance_to(target), 80.0, "Regra: o último ponto da luz está perto do herói (acima dos pés).")


func test_as_outras_duas_escurecem_a_35_por_cento_e_descem() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	var base_y: float = screen._cards[2]["origin"].y
	screen.choose(0)
	_run(screen, 0.15, 60)
	assert_almost_eq(_panel(screen, 2).modulate.r, 0.35, 0.05, "Regra: as outras escurecem a 35%.")
	_run(screen, 0.3, 60)
	assert_gt(_panel(screen, 2).position.y, base_y + 200.0, "Regra: e descem.")
	assert_lt(_panel(screen, 2).modulate.a, 0.2, "Regra: e somem.")


func test_o_veu_some_logo_para_a_luz_voar_sobre_o_jogo() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	screen.choose(0)
	_run(screen, OfferMotion.num("escolha", "veu_some_s", 0.3) + 0.05, 60)
	assert_eq(screen._veil.color.a, 0.0, "Regra: o véu escuro some em 0,3 s.")
	assert_eq(screen._veil.mouse_filter, Control.MOUSE_FILTER_IGNORE, "Regra: e deixa o jogo receber o clique.")


func test_a_vaga_do_hud_so_acende_quando_a_luz_chega() -> void:
	var env: Dictionary = _host_with_hero()
	var screen: CardOfferScreen = env["screen"]
	var hud: CombatHud = env["hud"]
	var deck: CardDeck = CardDeck.new()
	hud.card_slots().bind(deck)
	var lit: Array = []
	hud.card_slots().slot_lit.connect(func(slot: StringName, _id: StringName, _level: int) -> void: lit.append(slot))
	screen.show_offer(_three(), deck, false)
	_run(screen, 1.2, 60)
	screen.choose(0)
	deck.take(&"pressa_ataque")
	assert_eq(lit, [], "Regra: a carta já está no baralho, mas a vaga espera a luz.")
	assert_eq(hud.card_slots().lit_pending_count(), 1)
	_run(screen, OfferMotion.pick_seconds() - 0.1, 60)
	assert_eq(lit, [], "Regra: a luz ainda voa, a vaga não acendeu.")
	_run(screen, 0.2, 60)
	assert_eq(lit, [&"attack"], "Regra: a luz chegou, a vaga da carta acende (uma vez).")
	assert_gt(hud.card_slots().lit_left(0), 0.0, "Regra: com o brilho na cor do naipe.")


func test_sem_a_luz_a_vaga_nao_fica_presa() -> void:
	var holder: Control = Control.new()
	add_child_autofree(holder)
	var slots: CardSlots = CardSlots.create(holder)
	var deck: CardDeck = CardDeck.new()
	slots.bind(deck)
	var lit: Array = []
	slots.slot_lit.connect(func(slot: StringName, _id: StringName, _level: int) -> void: lit.append(slot))
	slots.hold_lit_for(0.5)
	deck.take(&"pressa_ataque")
	assert_eq(lit, [])
	slots._process(0.6)
	assert_eq(lit, [&"attack"], "Regra: a luz que não chega solta a vaga sozinha depois de 0,5 s.")


# ------------------------------------------------------------------------------------ Chaves liga/desliga

func test_com_a_entrada_e_a_virada_desligadas_as_cartas_aparecem_como_antes() -> void:
	OfferMotion.cfg()
	_set_cfg("entrada", "ligado", false)
	_set_cfg("virada", "ligado", false)
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	assert_false(screen.is_intro_running(), "Regra: sem entrada e sem virada não há fase de entrada.")
	for index: int in 3:
		assert_false(_back(screen, index).visible, "Regra: nenhuma carta de costas (%d)." % index)
	assert_eq(_flips.size(), 0, "Regra: nenhum som de virada.")


func test_com_a_virada_desligada_a_entrada_cai_ja_de_frente() -> void:
	OfferMotion.cfg()
	_set_cfg("virada", "ligado", false)
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	assert_false(_back(screen, 0).visible, "Regra: sem a virada a carta cai com a face.")
	assert_almost_eq(OfferMotion.intro_seconds(3), 0.35 + 2.0 * 0.09, 0.001, "Regra: só a queda conta no tempo.")


func test_com_a_escolha_desligada_a_carta_some_como_antes() -> void:
	OfferMotion.cfg()
	_set_cfg("escolha", "ligado", false)
	var screen: CardOfferScreen = _screen()
	watch_signals(screen)
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	screen.choose(2)
	assert_signal_emitted_with_parameters(screen, "card_chosen", [2])
	assert_false(screen.is_pick_running(), "Regra: sem a chave, não há voo de luz.")
	assert_false(screen.light_layer().head_visible())


func test_o_foco_desligado_volta_ao_foco_de_antes() -> void:
	OfferMotion.cfg()
	_set_cfg("foco", "ligado", false)
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	assert_almost_eq(_panel(screen, 0).scale.y, CardOfferScreen.FOCUS_SCALE, 0.001, "Regra: o foco só aumenta a carta (como antes).")
	assert_almost_eq(_panel(screen, 0).position.y, float(screen._cards[0]["origin"].y), 0.001, "Regra: e não sobe.")
	assert_almost_eq(_panel(screen, 1).modulate.r, CardOfferScreen.DIM, 0.001, "Regra: as outras escurecem como antes.")


# ---------------------------------------------------------------------------------------------- O verso

func test_o_verso_vem_da_textura_do_dado_e_sem_arquivo_cai_no_verso_de_codigo() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var back: Control = _back(screen, 0)
	assert_true(back is TextureRect, "Regra: o verso é a textura do dado (ui_carta_verso_480x720.png).")
	assert_not_null((back as TextureRect).texture)
	assert_eq(back.size, Vector2(480.0, 720.0))
	OfferMotion.cfg()
	_set_cfg("verso", "textura", "res://nao_existe.png")
	var other: CardOfferScreen = _screen()
	other.show_offer(_three(), CardDeck.new(), false)
	assert_true(_back(other, 0) is Panel, "Regra: sem o arquivo, um verso desenhado em código.")


func test_card_rect_e_card_point_dizem_o_lugar_de_repouso_mesmo_na_entrada() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var view: Rect2 = Rect2(Vector2.ZERO, CardOfferScreen.VIEW)
	for index: int in 3:
		assert_true(view.encloses(screen.card_rect(index)), "Regra: o retângulo de repouso cabe na tela (%d)." % index)
	assert_eq(screen.card_point(1), screen.card_rect(1).get_center())


func test_a_esfera_e_maior_e_o_rastro_dura_6_a_8_quadros_a_60_qps() -> void:
	var env: Dictionary = _host_with_hero()
	var screen: CardOfferScreen = env["screen"]
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 60)
	screen.choose(0)
	var most: int = 0
	var guard: int = 0
	while screen.is_pick_running() and not screen._pick_arrived and guard < 200:
		_run(screen, 1.0 / 60.0, 60)
		if screen.light_layer().head_visible():
			assert_gte(screen.light_layer().core_radius(), 24.0, "Regra: núcleo de ~24 px (fundo claro da sala).")
			assert_gte(screen.light_layer().halo_radius(), 80.0, "Regra: halo de ~80 px.")
			most = maxi(most, screen.light_layer().trail_count())
		guard += 1
	assert_between(most, 6, 9, "Regra: o rastro dura 6 a 8 quadros (pontos vivos ao mesmo tempo).")
	(env["host"] as Node).free()


func test_o_rastro_dura_o_mesmo_tempo_a_144_qps() -> void:
	var env: Dictionary = _host_with_hero()
	var screen: CardOfferScreen = env["screen"]
	screen.show_offer(_three(), CardDeck.new(), false)
	_run(screen, 1.2, 144)
	screen.choose(0)
	var most: int = 0
	var guard: int = 0
	while screen.is_pick_running() and not screen._pick_arrived and guard < 400:
		_run(screen, 1.0 / 144.0, 144)
		most = maxi(most, screen.light_layer().trail_count())
		guard += 1
	assert_between(most, 12, 20, "Regra: o rastro dura ~0,12 s também a 144 qps (%d pontos)." % most)
	(env["host"] as Node).free()
