extends GutTest
## A 4ª vaga, dos combos (L6, 02/12/2026; design/cartas-pacote-2.md §2), sem janela. Os combos de verdade
## (cards/mods/combo_*.gd) são do Programador de Gameplay e ainda não estão nos dados: aqui os 4 entram por um
## cards.json de teste, com um combo que não faz nada (tests/unit/combo_probe.gd).
##   (a) CardFactory: suits_of, ids() só das 12 comuns, combo_ids(), is_combo, slot_of;
##   (b) CardDeck: nível único, sem "Na hora", troca de combo, combo_active pelos 2 naipes, bind e clear;
##   (c) Hero.modifiers(): o combo vem sempre por último;
##   (d) CardOffer: elegibilidade, 3ª posição, no máximo 1, chance de 0,45, garantia, nunca na 1ª oferta nem na Porta,
##       combo equipado não volta, outro combo é Troca, e sem combo elegível o sorteio é o de sempre;
##   (e) TowerRun: a garantia conta as ofertas seguidas sem combo; escolher um combo "Na hora" não dá nível.

const PROBE: String = "res://tests/unit/combo_probe.gd"
const COMBOS: Dictionary = {
	"combo_estilhaco": ["pausa", "ferrugem"],
	"combo_tempo_guardado": ["pausa", "eco"],
	"combo_pos_imagem": ["pressa", "eco"],
	"combo_friccao": ["pressa", "ferrugem"],
}
const SEEDS: int = 10000

# Baralhos de teste (cartas comuns com script): os naipes decidem os combos elegíveis.
const DECK_ONE_SUIT: Array = [&"pressa_ataque"]
const DECK_ESTILHACO: Array = [&"ferrugem_ataque", &"pausa_especial"]
const DECK_THREE_SUITS: Array = [&"pressa_ataque", &"eco_especial", &"pausa_esquiva"]
const DECK_TWO_COMBOS: Array = [&"pausa_ataque", &"ferrugem_especial", &"eco_esquiva"]


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func after_each() -> void:
	CardFactory.reload()


# Põe os 4 combos (e, se pedido, números da oferta) num cards.json de teste.
func _inject(offer_extra: Dictionary = {}) -> void:
	var data: Dictionary = CardFactory.data().duplicate(true)
	var cards: Dictionary = data["cards"]
	for id: String in COMBOS:
		cards[id] = {"mod": PROBE, "name_key": "card.%s" % id, "slot": "combo", "suits": COMBOS[id]}
	var offer: Dictionary = data["offer"]
	for key: Variant in offer_extra:
		offer[key] = offer_extra[key]
	CardFactory._data = data


func _deck(ids: Array) -> CardDeck:
	var deck: CardDeck = CardDeck.new()
	for id: Variant in ids:
		deck.take(StringName(id))
	return deck


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _combo_of(offer: Array[Dictionary]) -> Dictionary:
	for item: Dictionary in offer:
		if item["slot"] == CardDeck.COMBO_SLOT:
			return item
	return {}


func _ids_of(offer: Array[Dictionary]) -> Array[String]:
	var list: Array[String] = []
	for item: Dictionary in offer:
		list.append(str(item["id"]))
	return list


# ------------------------------------------------------------------ (a) a fábrica

func test_suits_of_cartas_comuns_e_combos() -> void:
	_inject()
	assert_eq(CardFactory.suits_of(&"pressa_ataque"), [&"pressa"] as Array[StringName], "carta comum: o naipe dela")
	assert_eq(CardFactory.suits_of(&"combo_estilhaco"), [&"pausa", &"ferrugem"] as Array[StringName], "combo: os 2 naipes")
	assert_eq(CardFactory.suits_of(&"nao_existe"), [] as Array[StringName], "id desconhecido: nenhum")


func test_ids_seguem_sendo_as_12_comuns_e_os_combos_ficam_a_parte() -> void:
	_inject()
	assert_eq(CardFactory.ids().size(), 12, "ids() são só as 12 comuns")
	assert_eq(CardFactory.combo_ids().size(), 4)
	assert_eq(CardFactory.all_ids().size(), 16)
	for id: StringName in CardFactory.combo_ids():
		assert_true(CardFactory.is_combo(id))
		assert_eq(CardFactory.slot_of(id), CombatModifier.SLOT_COMBO, "a vaga do combo é a 4ª")
		assert_eq(CardFactory.suit_of(id), &"", "o combo não tem um naipe só")
	for id: StringName in CardFactory.ids():
		assert_false(CardFactory.is_combo(id))
	assert_eq(CombatModifier.SLOT_COMBO, CardDeck.COMBO_SLOT)


func test_a_vaga_combo_esta_nos_dados() -> void:
	assert_eq(CardFactory.slot_of(&"combo_estilhaco"), CombatModifier.SLOT_COMBO, "os 4 combos já estão nos dados, na 4ª vaga")
	var names: Dictionary = CardFactory.data().get("slot_names", {})
	assert_eq(names.get("combo"), "combo", "slot_names tem a 4ª vaga")
	var offer: Dictionary = CardFactory.offer_cfg()
	assert_eq(float(offer.get("combo_chance", -1.0)), 0.45)
	assert_eq(int(offer.get("combo_pity_after", -1)), 1)
	assert_eq(int(offer.get("max_troca", -1)), 1)


# ------------------------------------------------------------------ (b) o baralho

func test_combo_entra_no_nivel_1_sem_bonus_e_outro_combo_e_troca() -> void:
	_inject()
	var deck: CardDeck = _deck(DECK_ESTILHACO)
	var taken: Dictionary = deck.take(&"combo_estilhaco", 1)
	assert_eq(int(taken["level"]), 1, "o combo tem nível único: o bônus 'Na hora' não vale")
	assert_eq(taken["kind"], &"nova")
	assert_eq(taken["slot"], CardDeck.COMBO_SLOT)
	assert_eq(deck.card_in(CardDeck.COMBO_SLOT), &"combo_estilhaco")
	assert_eq(deck.combo_id(), &"combo_estilhaco")
	assert_eq(deck.level_of(&"combo_estilhaco"), 1)
	var again: Dictionary = deck.take(&"combo_estilhaco", 1)
	assert_eq(int(again["level"]), 1, "o mesmo combo de novo não sobe nível")
	var swapped: Dictionary = deck.take(&"combo_friccao", 0)
	assert_eq(swapped["kind"], &"troca", "outro combo na vaga ocupada é uma troca")
	assert_eq(deck.combo_id(), &"combo_friccao")
	assert_eq(int(swapped["level"]), 1)


func test_combo_active_precisa_dos_2_naipes_nas_vagas_comuns() -> void:
	_inject()
	var deck: CardDeck = _deck([&"ferrugem_ataque"])
	assert_false(deck.combo_active(), "sem combo na vaga não há combo ativo")
	deck.take(&"combo_estilhaco")
	assert_false(deck.combo_active(), "só 1 dos 2 naipes (ferrugem): apagado")
	deck.take(&"pausa_especial")
	assert_true(deck.combo_active(), "pausa + ferrugem: ativo")
	deck.take(&"pressa_especial")
	assert_false(deck.combo_active(), "a Troca tirou o naipe pausa: apagado")
	assert_eq(deck.combo_id(), &"combo_estilhaco", "mas o combo continua na vaga")
	deck.take(&"pausa_especial")
	assert_true(deck.combo_active(), "o naipe voltou: o combo religa")
	deck.take(&"pausa_esquiva")
	deck.take(&"pressa_especial")
	assert_true(deck.combo_active(), "o naipe pausa agora está na esquiva e ferrugem no ataque: segue ativo")
	# Cada um dos 2 naipes sozinho não basta, na ordem que for.
	for lone: StringName in [&"pausa_ataque", &"ferrugem_ataque"]:
		var half: CardDeck = _deck([lone])
		half.take(&"combo_estilhaco")
		assert_false(half.combo_active(), "só um dos 2 naipes (%s): apagado" % lone)


func test_bind_entrega_o_combo_ativo_ao_heroi_e_o_apagado_nao() -> void:
	_inject()
	var hero: Hero = autofree(Hero.new())
	var deck: CardDeck = _deck(DECK_ESTILHACO)
	deck.take(&"combo_estilhaco")
	deck.bind(hero)
	var mods: Array[CombatModifier] = hero.modifiers()
	assert_eq(mods.size(), 3, "2 comuns + o combo ativo")
	assert_eq(mods[-1].card_id, &"combo_estilhaco", "o combo vem por último")
	deck.take(&"pressa_especial")
	deck.bind(hero)
	assert_eq(hero.modifiers().size(), 2, "o combo apagado não chega ao herói")
	for modifier: CombatModifier in hero.modifiers():
		assert_ne(modifier.card_id, &"combo_estilhaco")
	deck.clear()
	assert_eq(deck.combo_id(), &"", "morrer zera o combo também")
	assert_false(deck.combo_active())
	deck.bind(hero)
	assert_eq(hero.modifiers().size(), 0)


# ------------------------------------------------------------------ (c) o herói

func test_o_heroi_roda_o_combo_por_ultimo_mesmo_equipado_primeiro() -> void:
	_inject()
	var hero: Hero = autofree(Hero.new())
	var combo: CombatModifier = CardFactory.make(&"combo_friccao", 1)
	var attack: CombatModifier = CardFactory.make(&"pressa_ataque", 1)
	var dodge: CombatModifier = CardFactory.make(&"pressa_esquiva", 1)
	hero.equip_modifier(CombatModifier.SLOT_COMBO, combo)
	hero.equip_modifier(CombatModifier.SLOT_ATTACK, attack)
	hero.equip_modifier(CombatModifier.SLOT_DODGE, dodge)
	var mods: Array[CombatModifier] = hero.modifiers()
	assert_eq(mods.size(), 3)
	assert_eq(mods[0], attack)
	assert_eq(mods[1], dodge)
	assert_eq(mods[2], combo, "o combo é o último nos ganchos")


# ------------------------------------------------------------------ (d) a oferta

func test_sem_combo_elegivel_o_sorteio_e_o_de_sempre() -> void:
	var before: Dictionary = {}
	for seed_value: int in range(1, 1001):
		before[seed_value] = _ids_of(CardOffer.roll(_deck(DECK_ONE_SUIT), _rng(seed_value)))
	_inject()
	for seed_value: int in range(1, 1001):
		var after: Array[String] = _ids_of(CardOffer.roll(_deck(DECK_ONE_SUIT), _rng(seed_value)))
		assert_eq(after, before[seed_value], "com combos nos dados mas nenhum elegível, a oferta não muda (semente %d)" % seed_value)


func test_as_regras_do_combo_em_10000_ofertas() -> void:
	_inject()
	var decks: Array = [DECK_ESTILHACO, DECK_THREE_SUITS, DECK_TWO_COMBOS]
	var broken: int = 0
	var seen_combo: int = 0
	for seed_value: int in range(1, SEEDS + 1):
		var deck: CardDeck = _deck(decks[seed_value % decks.size()])
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value), [], false, false, seed_value % 2)
		var combos: int = 0
		var troca: int = 0
		var ids: Dictionary = {}
		var suits: Dictionary = {}
		for index: int in offer.size():
			var item: Dictionary = offer[index]
			ids[item["id"]] = true
			if item["kind"] == &"troca":
				troca += 1
			if item["slot"] == CardDeck.COMBO_SLOT:
				combos += 1
				seen_combo += 1
				if index != offer.size() - 1 or int(item["level_after"]) != 1 or item["kind"] != &"nova":
					broken += 1
				for suit: StringName in CardFactory.suits_of(item["id"]):
					if not deck.has_suit(suit):
						broken += 1
			else:
				var suit_key: StringName = CardFactory.suit_of(item["id"])
				suits[suit_key] = int(suits.get(suit_key, 0)) + 1
		for suit_key: Variant in suits:
			if int(suits[suit_key]) > 2:
				broken += 1
		if offer.size() != 3 or ids.size() != 3 or combos > 1 or troca > 1:
			broken += 1
	assert_eq(broken, 0, "nenhum combo sem os 2 naipes, no máximo 1 por oferta, sempre na 3ª posição e no nível 1")
	assert_gt(seen_combo, 1000, "e eles aparecem (%d vezes)" % seen_combo)


func test_a_chance_do_combo_e_a_dos_dados() -> void:
	_inject()
	var hits: int = 0
	for seed_value: int in range(1, 4001):
		if not _combo_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value))).is_empty():
			hits += 1
	assert_between(float(hits) / 4000.0, 0.41, 0.49, "combo_chance 0,45 (deu %.3f)" % (float(hits) / 4000.0))


func test_a_garantia_traz_o_combo_depois_de_1_oferta_elegivel_sem_combo() -> void:
	_inject()
	for seed_value: int in range(1, 1001):
		var offer: Array[Dictionary] = CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value), [], false, false, 1)
		assert_false(_combo_of(offer).is_empty(), "com 1 oferta seca atrás, a próxima traz o combo (semente %d)" % seed_value)
	_inject({"combo_chance": 0.0})
	for seed_value: int in range(1, 301):
		assert_true(_combo_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value), [], false, false, 0)).is_empty(), "chance 0 e sem garantia: nunca")
		assert_false(_combo_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value), [], false, false, 1)).is_empty(), "chance 0 mas com garantia: sempre")


func test_nunca_na_primeira_oferta_nem_na_porta() -> void:
	_inject({"combo_chance": 1.0})
	for seed_value: int in range(1, 501):
		assert_true(_combo_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value), [], true, false, 5)).is_empty(), "1ª oferta: sem combo")
		assert_true(_combo_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value), [], false, true, 5)).is_empty(), "Porta: sem combo")


func test_combo_equipado_nao_volta_e_outro_combo_e_troca() -> void:
	_inject({"combo_chance": 1.0})
	var offered: Dictionary = {}
	for seed_value: int in range(1, 1501):
		var deck: CardDeck = _deck(DECK_TWO_COMBOS)
		deck.take(&"combo_estilhaco")
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
		var combo: Dictionary = _combo_of(offer)
		assert_false(combo.is_empty(), "com chance 1 e outro combo elegível ele sai")
		offered[combo["id"]] = true
		assert_eq(combo["kind"], &"troca", "com um combo na vaga, o outro é Troca")
		var troca: int = 0
		for item: Dictionary in offer:
			troca += 1 if item["kind"] == &"troca" else 0
		assert_lte(troca, 1, "a Troca do combo conta no máximo de 1 Troca (semente %d)" % seed_value)
	assert_false(offered.has(&"combo_estilhaco"), "o combo que já está equipado não é oferecido")
	assert_true(offered.has(&"combo_tempo_guardado"))


func test_a_mesma_semente_da_a_mesma_oferta_com_combo() -> void:
	_inject({"combo_chance": 1.0})
	for seed_value: int in range(1, 101):
		var first: Array[String] = _ids_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value)))
		var second: Array[String] = _ids_of(CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value)))
		assert_eq(first, second)


func test_a_pool_comum_nunca_traz_combo_pela_porta_dos_fundos() -> void:
	_inject({"combo_chance": 0.0})
	for seed_value: int in range(1, 501):
		var offer: Array[Dictionary] = CardOffer.roll(_deck(DECK_ESTILHACO), _rng(seed_value))
		assert_true(_combo_of(offer).is_empty(), "chance 0 e sem garantia: só cartas comuns")


# ------------------------------------------------------------------ (e) a tentativa

func _run() -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	run.enable_offers()
	run.enable_draw(9)
	add_child_autofree(run)
	run.start(0)
	return run


func test_a_garantia_conta_as_ofertas_seguidas_sem_combo() -> void:
	_inject({"combo_chance": 0.0})
	var run: TowerRun = _run()
	for id: StringName in DECK_ESTILHACO:
		run.deck.take(id)
	run._offers_opened = 1
	run._open_offer()
	assert_true(_combo_of(run.offer).is_empty(), "chance 0: a 1ª oferta elegível vem sem combo")
	assert_eq(run._combo_dry, 1, "e a conta de ofertas secas sobe")
	run.offer = []
	run._open_offer()
	assert_false(_combo_of(run.offer).is_empty(), "a 2ª elegível traz 1 combo garantido")
	assert_eq(run._combo_dry, 0, "e a conta zera")
	run.start(0)
	assert_eq(run._combo_dry, 0, "tentativa nova começa a conta de novo")


func test_oferta_sem_combo_possivel_nao_conta_como_seca() -> void:
	_inject({"combo_chance": 0.0})
	var run: TowerRun = _run()
	run.deck.take(&"pressa_ataque")
	run._offers_opened = 1
	run._open_offer()
	assert_eq(run._combo_dry, 0, "sem combo elegível a oferta não conta")


func test_escolher_o_combo_na_hora_nao_da_nivel_e_o_heroi_o_recebe() -> void:
	_inject({"combo_chance": 1.0})
	var run: TowerRun = _run()
	for id: StringName in DECK_ESTILHACO:
		run.deck.take(id)
	run._offers_opened = 1
	run._offer_on_time = true
	run._open_offer()
	run._offer_on_time = true
	var index: int = -1
	for i: int in run.offer.size():
		if run.offer[i]["slot"] == CardDeck.COMBO_SLOT:
			index = i
	assert_gte(index, 0, "a oferta trouxe o combo")
	var taken: Dictionary = run.choose_card(index)
	assert_eq(int(taken["level"]), 1, "'Na hora' não dá nível ao combo")
	assert_eq(run.deck.combo_id(), &"combo_estilhaco")
	assert_true(run.deck.combo_active())
	var carried: Array[CombatModifier] = run.room.hero.modifiers()
	assert_eq(carried[-1].card_id, &"combo_estilhaco", "o herói roda o combo por último")
