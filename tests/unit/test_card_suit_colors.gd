extends GutTest
## Cores oficiais dos 4 naipes (direcao-de-arte.md, seção 2): uma fonte só (Palette.suit), lida pelas
## vagas do HUD e pela tela de oferta. Pressa #FF9F1C, Pausa #3FE0E8, Eco #9B6BFF, Ferrugem #5FBF7A.


func test_as_quatro_cores_sao_as_oficiais() -> void:
	assert_eq(Palette.suit("pressa"), Color("ff9f1c"), "Regra: Pressa é âmbar #FF9F1C.")
	assert_eq(Palette.suit("pausa"), Color("3fe0e8"), "Regra: Pausa é ciano #3FE0E8.")
	assert_eq(Palette.suit("eco"), Color("9b6bff"), "Regra: Eco é violeta #9B6BFF.")
	assert_eq(Palette.suit("ferrugem"), Color("5fbf7a"), "Regra: Ferrugem é verde-azinhavre #5FBF7A.")


func test_cada_naipe_do_cards_json_tem_cor_propria() -> void:
	var seen: Dictionary = {}
	for id: StringName in CardFactory.ids():
		var suit: String = str(CardFactory.card_cfg(id).get("suit", ""))
		assert_true(Palette.SUIT_IDS.has(suit), "Regra: o naipe '%s' de %s tem cor oficial." % [suit, id])
		seen[suit] = Palette.suit(suit)
	var colors: Array = seen.values()
	for i: int in colors.size():
		for j: int in range(i + 1, colors.size()):
			assert_ne(colors[i], colors[j], "Regra: dois naipes nunca dividem a cor (forma e cor).")


func test_o_que_nao_e_naipe_usa_o_reserva() -> void:
	assert_eq(Palette.suit(""), Palette.BRASS, "Regra: vaga vazia usa o latão da moldura.")
	assert_eq(Palette.suit("combo", Palette.IRON), Palette.IRON, "Regra: o reserva é o que o chamador pedir.")


func test_vaga_do_hud_pinta_com_a_cor_do_naipe() -> void:
	var holder: Control = Control.new()
	add_child_autofree(holder)
	var slots: CardSlots = CardSlots.create(holder)
	var deck: CardDeck = CardDeck.new()
	slots.bind(deck)
	deck.take(&"ferrugem_ataque")
	deck.take(&"eco_especial")
	deck.take(&"pressa_esquiva")
	assert_eq(slots._colors[0], Palette.SUIT_FERRUGEM, "Regra: a vaga Ataque com Lâmina Corroída é verde.")
	assert_eq(slots._colors[1], Palette.SUIT_ECO, "Regra: a vaga Especial com Badalada Dupla é violeta.")
	assert_eq(slots._colors[2], Palette.SUIT_PRESSA, "Regra: a vaga Esquiva com Passo Duplo é âmbar.")
	deck.clear()
	assert_eq(slots._colors[0], Palette.BRASS, "Regra: vaga vazia volta ao latão.")


func test_nenhuma_tela_guarda_copia_das_cores() -> void:
	for script: Script in [CardSlots, CardOfferScreen]:
		assert_false(script.get_script_constant_map().has("SUIT_COLORS"),
				"Regra: as cores dos naipes moram só em Palette (uma fonte), sem cópia provisória na tela.")
