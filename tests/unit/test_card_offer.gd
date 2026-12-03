extends GutTest
## Simulador de ofertas de cartas (T1, 01/12/2026): 10 000 ofertas com sementes de 1 a 10 000,
## em baralhos variados. Confere as regras da §6 de design/versao-jam-dados.md (dados em cards.json).

const SEEDS: int = 10000
const FREQ_TOLERANCE: float = 0.02


func _deck(levels: Dictionary) -> CardDeck:
	var deck: CardDeck = CardDeck.new()
	for id: Variant in levels:
		# Primeira entrada numa vaga vazia dá nível 1 + bônus: bônus = nível - 1 põe a carta no nível pedido.
		deck.take(StringName(id), int(levels[id]) - 1)
	return deck


func _decks() -> Array[CardDeck]:
	return [
		_deck({}),
		_deck({&"pressa_ataque": 1}),
		_deck({&"pressa_ataque": 2, &"eco_especial": 1, &"pressa_esquiva": 3}),
		_deck({&"ferrugem_ataque": 3, &"pausa_especial": 2, &"pressa_esquiva": 1}),
		_deck({&"pressa_ataque": 3, &"eco_especial": 3, &"pressa_esquiva": 3}),
	]


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_regras_da_oferta_em_10000_sementes() -> void:
	var decks: Array[CardDeck] = _decks()
	var checked: int = 0
	for seed_value: int in range(1, SEEDS + 1):
		var deck: CardDeck = decks[seed_value % decks.size()]
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
		var ids: Dictionary = {}
		var troca: int = 0
		var suits: Dictionary = {}
		for item: Dictionary in offer:
			var id: StringName = item["id"]
			assert_false(ids.has(id), "Regra: a oferta não repete carta (semente %d)." % seed_value)
			ids[id] = true
			if item["kind"] == &"troca":
				troca += 1
			var suit: StringName = CardFactory.suit_of(id)
			suits[suit] = int(suits.get(suit, 0)) + 1
			assert_lte(int(item["level_after"]), CardFactory.max_level(), "Regra: nenhuma carta passa do nível 3 (semente %d)." % seed_value)
			assert_lt(deck.level_of(id), CardFactory.max_level(), "Regra: carta já no nível 3 não entra na oferta (semente %d)." % seed_value)
		assert_lte(troca, 1, "Regra: no máximo 1 Troca por oferta (semente %d)." % seed_value)
		for suit: Variant in suits:
			assert_lte(int(suits[suit]), 2, "Regra: no máximo 2 cartas do mesmo naipe (semente %d)." % seed_value)
		assert_between(offer.size(), 1, 3, "Regra: a oferta tem de 1 a 3 cartas (semente %d)." % seed_value)
		checked += 1
	assert_eq(checked, SEEDS, "Simulador: as 10 000 ofertas foram conferidas.")


func test_primeira_oferta_tem_3_naipes_e_ataque() -> void:
	var empty: CardDeck = _deck({})
	for seed_value: int in range(1, SEEDS + 1):
		var offer: Array[Dictionary] = CardOffer.roll(empty, _rng(seed_value), [], true)
		assert_eq(offer.size(), 3, "Regra 5: a primeira oferta tem 3 cartas (semente %d)." % seed_value)
		var suits: Dictionary = {}
		var attack: int = 0
		for item: Dictionary in offer:
			suits[CardFactory.suit_of(item["id"])] = true
			if item["slot"] == CombatModifier.SLOT_ATTACK:
				attack += 1
		assert_eq(suits.size(), 3, "Regra 5: a primeira oferta tem 3 naipes diferentes (semente %d)." % seed_value)
		assert_gte(attack, 1, "Regra 5: a primeira oferta tem pelo menos 1 carta de Ataque (semente %d)." % seed_value)


func test_mesma_semente_mesma_oferta() -> void:
	var deck: CardDeck = _deck({&"pressa_ataque": 2, &"eco_especial": 1})
	for seed_value: int in [1, 77, 4242, 9999]:
		var first: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
		var again: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
		assert_eq(first, again, "Regra: a mesma semente e o mesmo baralho dão a mesma oferta (semente %d)." % seed_value)


func _kind_weights(pool: Array[Dictionary]) -> Dictionary:
	var totals: Dictionary = {&"melhoria": 0.0, &"troca": 0.0, &"nova": 0.0, &"total": 0.0}
	for item: Dictionary in pool:
		var w: float = float(item["weight"])
		totals[item["kind"]] = float(totals.get(item["kind"], 0.0)) + w
		totals[&"total"] = float(totals[&"total"]) + w
	return totals


func test_frequencia_dos_pesos_no_primeiro_sorteio() -> void:
	# Baralho: Mão Ligeira no Ataque (nível 1). Soma os pesos reais da reserva de cartas do JSON.
	var deck: CardDeck = _deck({&"pressa_ataque": 1})
	var expected: Dictionary = _kind_weights(CardOffer._pool(deck, [], CardFactory.offer_cfg()))
	var total_w: float = float(expected[&"total"])
	var kinds: Dictionary = {&"melhoria": 0, &"troca": 0, &"nova": 0}
	for seed_value: int in range(1, SEEDS + 1):
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
		kinds[offer[0]["kind"]] += 1
	var share_melhoria: float = float(kinds[&"melhoria"]) / SEEDS
	var share_troca: float = float(kinds[&"troca"]) / SEEDS
	var share_nova: float = float(kinds[&"nova"]) / SEEDS
	assert_almost_eq(share_melhoria, float(expected[&"melhoria"]) / total_w, FREQ_TOLERANCE, "Pesos: Melhoria sai na proporção esperada no 1º sorteio.")
	assert_almost_eq(share_troca, float(expected[&"troca"]) / total_w, FREQ_TOLERANCE, "Pesos: Troca sai na proporção esperada no 1º sorteio.")
	assert_almost_eq(share_nova, float(expected[&"nova"]) / total_w, FREQ_TOLERANCE, "Pesos: Nova sai na proporção esperada no 1º sorteio.")


func test_recusada_perde_peso() -> void:
	var deck: CardDeck = _deck({&"pressa_ataque": 1})
	var refused: Array[StringName] = [&"pressa_esquiva"]
	var pool_normal: Array[Dictionary] = CardOffer._pool(deck, [], CardFactory.offer_cfg())
	var pool_refused: Array[Dictionary] = CardOffer._pool(deck, refused, CardFactory.offer_cfg())
	var normal_w: float = 0.0
	for item: Dictionary in pool_normal:
		if item["id"] == &"pressa_esquiva":
			normal_w = float(item["weight"])
	var total_w: float = 0.0
	var refused_w: float = 0.0
	for item: Dictionary in pool_refused:
		var w: float = float(item["weight"])
		total_w += w
		if item["id"] == &"pressa_esquiva":
			refused_w = w
	var scale: float = float(CardFactory.offer_cfg().get("refused_scale", 0.5))
	assert_almost_eq(refused_w, normal_w * scale, 0.0001, "Regra 3: peso da carta recusada cai pelo refused_scale do JSON.")
	var hits: int = 0
	for seed_value: int in range(1, SEEDS + 1):
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value), refused)
		if offer[0]["id"] == &"pressa_esquiva":
			hits += 1
	assert_almost_eq(float(hits) / SEEDS, refused_w / total_w, FREQ_TOLERANCE, "Regra 3: a carta recusada na oferta anterior tem peso reduzido no sorteio.")


func test_poucas_cartas_devolve_as_que_ha() -> void:
	# Mão Ligeira, Badalada Muda e Passo Duplo no nível 3: sobram só Trocas nas vagas ocupadas. Pressa e Pausa não formam
	# nenhum dos 4 combos (com Eco ou Ferrugem na mão a oferta traria um combo).
	# Só 1 Troca por oferta: devolve 1 carta, não 3.
	var deck: CardDeck = _deck({&"pressa_ataque": 3, &"pausa_especial": 3, &"pressa_esquiva": 3})
	for seed_value: int in range(1, 201):
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
		assert_eq(offer.size(), 1, "Regra 4: se sobrarem menos de 3 cartas, mostram-se as que há (semente %d)." % seed_value)
		assert_eq(offer[0]["kind"], &"troca", "Regra 4: a carta que sobra é uma Troca (semente %d)." % seed_value)


func _slot_states(slot: StringName) -> Array[Dictionary]:
	var states: Array[Dictionary] = [{}]
	var max_lvl: int = CardFactory.max_level()
	for id: StringName in CardFactory.ids():
		if CardFactory.slot_of(id) != slot:
			continue
		for lvl: int in range(1, max_lvl + 1):
			states.append({"id": id, "level": lvl})
	return states


# Força bruta: para cada baralho possível (um por vaga, níveis 0 a 3) em que existe um trio válido
# (sem Troca dupla e no máximo 2 do mesmo naipe), a oferta tem de ser de 3 cartas.
func test_forca_bruta_acha_3_entao_a_oferta_tem_3() -> void:
	var cfg: Dictionary = CardFactory.offer_cfg()
	var none: Array[StringName] = []
	var atk_states: Array[Dictionary] = _slot_states(CombatModifier.SLOT_ATTACK)
	var esp_states: Array[Dictionary] = _slot_states(CombatModifier.SLOT_SPECIAL)
	var dod_states: Array[Dictionary] = _slot_states(CombatModifier.SLOT_DODGE)
	var decks_with_trio: int = 0
	var code: int = 0
	for a_state: Dictionary in atk_states:
		for e_state: Dictionary in esp_states:
			for d_state: Dictionary in dod_states:
				code += 1
				var deck: CardDeck = CardDeck.new()
				for st: Dictionary in [a_state, e_state, d_state]:
					if not st.is_empty():
						deck.take(StringName(st["id"]), int(st["level"]) - 1)
				var pool: Array[Dictionary] = CardOffer._pool(deck, none, cfg)
				var trio: bool = false
				for a: int in pool.size():
					for b: int in range(a + 1, pool.size()):
						for c: int in range(b + 1, pool.size()):
							if _trio_ok([pool[a], pool[b], pool[c]], cfg):
								trio = true
				if not trio:
					continue
				decks_with_trio += 1
				for seed_value: int in range(1, 21):
					var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value))
					assert_eq(offer.size(), 3, "Regra 4: há 3 cartas válidas neste baralho, então a oferta tem 3 (código %d, semente %d)." % [code, seed_value])
	assert_gt(decks_with_trio, 0, "Força bruta: pelo menos um baralho tem trio válido (o teste não é vazio).")


func _trio_ok(items: Array[Dictionary], cfg: Dictionary) -> bool:
	var max_troca: int = int(cfg.get("max_troca", 1))
	var max_suit: int = int(cfg.get("max_same_suit", 2))
	var troca_n: int = 0
	var suits: Dictionary = {}
	for item: Dictionary in items:
		if item["kind"] == &"troca":
			troca_n += 1
		suits[item["suit"]] = int(suits.get(item["suit"], 0)) + 1
	if troca_n > max_troca:
		return false
	for suit: Variant in suits:
		if int(suits[suit]) > max_suit:
			return false
	return true


# ------------------------------------------------------------ Pesos conferidos à mão (sem usar a conta do código)
# Pendência do lote 1 (Programador de Ferramentas, 02/12/2026): o teste do ×1,5 do naipe não pode usar o próprio
# CardOffer._pool para calcular o esperado. Aqui os números estão escritos à mão, do design (nova 3, melhoria 2, troca 1;
# ×1,5 se o herói já tem o naipe; ×0,5 se a carta foi recusada na oferta anterior).
# Baralho: só Mão Ligeira (pressa, Ataque) no nível 1. Naipe em mãos: pressa.
func test_pesos_do_naipe_em_maos_escritos_a_mao() -> void:
	var deck: CardDeck = _deck({&"pressa_ataque": 1})
	var weights: Dictionary = {}
	for item: Dictionary in CardOffer._pool(deck, [] as Array[StringName], CardFactory.offer_cfg()):
		weights[item["id"]] = float(item["weight"])
	# Melhoria de carta que já tenho, do naipe em mãos: 2 × 1,5.
	assert_almost_eq(float(weights[&"pressa_ataque"]), 3.0, 0.0001, "Peso: melhoria do naipe em mãos = 2 × 1,5 = 3,0.")
	# Nova em vaga vazia, naipe em mãos (pressa): 3 × 1,5.
	assert_almost_eq(float(weights[&"pressa_especial"]), 4.5, 0.0001, "Peso: nova do naipe em mãos = 3 × 1,5 = 4,5.")
	assert_almost_eq(float(weights[&"pressa_esquiva"]), 4.5, 0.0001, "Peso: nova do naipe em mãos (esquiva) = 4,5.")
	# Nova em vaga vazia, naipe que não tenho: 3.
	assert_almost_eq(float(weights[&"eco_especial"]), 3.0, 0.0001, "Peso: nova de naipe fora = 3,0.")
	assert_almost_eq(float(weights[&"pausa_especial"]), 3.0, 0.0001, "Peso: nova de naipe fora (pausa) = 3,0.")
	assert_almost_eq(float(weights[&"eco_esquiva"]), 3.0, 0.0001, "Peso: nova de naipe fora (eco, esquiva) = 3,0.")
	assert_almost_eq(float(weights[&"pausa_esquiva"]), 3.0, 0.0001, "Peso: nova de naipe fora (pausa, esquiva) = 3,0.")
	# Troca (a vaga de Ataque está ocupada), naipe que não tenho: 1.
	assert_almost_eq(float(weights[&"ferrugem_ataque"]), 1.0, 0.0001, "Peso: troca de naipe fora = 1,0.")
	assert_almost_eq(float(weights[&"eco_ataque"]), 1.0, 0.0001, "Peso: troca de naipe fora (eco) = 1,0.")
	assert_almost_eq(float(weights[&"pausa_ataque"]), 1.0, 0.0001, "Peso: troca de naipe fora (pausa) = 1,0.")


func test_peso_da_carta_recusada_vale_metade_escrito_a_mao() -> void:
	var deck: CardDeck = _deck({&"pressa_ataque": 1})
	var refused: Array[StringName] = [&"eco_especial", &"pressa_especial"]
	var weights: Dictionary = {}
	for item: Dictionary in CardOffer._pool(deck, refused, CardFactory.offer_cfg()):
		weights[item["id"]] = float(item["weight"])
	assert_almost_eq(float(weights[&"eco_especial"]), 1.5, 0.0001, "Peso: nova de naipe fora e recusada = 3 × 0,5 = 1,5.")
	assert_almost_eq(float(weights[&"pressa_especial"]), 2.25, 0.0001, "Peso: nova do naipe em mãos e recusada = 3 × 1,5 × 0,5 = 2,25.")
	assert_almost_eq(float(weights[&"pausa_especial"]), 3.0, 0.0001, "Peso: carta não recusada não muda.")
