extends GutTest
## A 4ª vaga, do combo, no HUD e na oferta ([2] Programador de UI e HUD; design/cartas-pacote-2.md, 3): faixa bicolor,
## 40% de opacidade quando falta um dos 2 naipes, sem pinos (nível único) e sem o "Na hora" na carta do combo.
## Os combos de verdade ainda não estão nos dados: entram por um cards.json de teste (tests/unit/combo_probe.gd).

const PROBE: String = "res://tests/unit/combo_probe.gd"
const COMBO: StringName = &"combo_estilhaco"


func before_each() -> void:
	var data: Dictionary = CardFactory.data().duplicate(true)
	var cards: Dictionary = data["cards"]
	cards[String(COMBO)] = {"mod": PROBE, "name_key": "card.badalada_muda", "slot": "combo", "suits": ["pausa", "ferrugem"]}
	CardFactory._data = data


func after_each() -> void:
	CardFactory.reload()


func _slots(deck: CardDeck) -> CardSlots:
	var slots: CardSlots = CardSlots.new()
	add_child_autofree(slots)
	slots.bind(deck)
	return slots


func _deck(ids: Array) -> CardDeck:
	var deck: CardDeck = CardDeck.new()
	for id: Variant in ids:
		deck.take(StringName(id))
	return deck


func test_o_hud_tem_4_vagas_e_a_ultima_e_o_combo() -> void:
	var slots: CardSlots = _slots(CardDeck.new())
	assert_eq(CardSlots.SLOTS.size(), 4, "Regra: Ataque, Especial, Esquiva e Combo.")
	assert_eq(CardSlots.SLOTS[CardSlots.COMBO_INDEX]["slot"], CardDeck.COMBO_SLOT)
	assert_true(slots.row_info(CardSlots.COMBO_INDEX)["empty"], "Regra: sem combo a vaga está vazia.")
	assert_false((slots._rows[CardSlots.COMBO_INDEX]["strip_a"] as Control).visible, "Regra: vazia não tem faixa.")


func test_combo_ativo_mostra_a_faixa_bicolor_sem_pinos_e_sem_apagar() -> void:
	var deck: CardDeck = _deck([&"ferrugem_ataque", &"pausa_especial", COMBO])
	var slots: CardSlots = _slots(deck)
	assert_true(deck.combo_active())
	var info: Dictionary = slots.row_info(CardSlots.COMBO_INDEX)
	assert_false(info["empty"])
	assert_eq(info["suits"], ["pausa", "ferrugem"], "Regra: os 2 naipes do combo, na ordem do cards.json.")
	assert_eq(info["dim"], 1.0, "Regra: ativo = opacidade cheia.")
	var row: Dictionary = slots._rows[CardSlots.COMBO_INDEX]
	assert_true((row["strip_a"] as ColorRect).visible and (row["strip_b"] as ColorRect).visible, "Regra: faixa bicolor.")
	assert_eq((row["strip_a"] as ColorRect).color, Palette.suit("pausa"), "Regra: metade de cada naipe.")
	assert_eq((row["strip_b"] as ColorRect).color, Palette.suit("ferrugem"))
	for pip: TextureRect in row["pips"]:
		assert_false(pip.visible, "Regra: combo tem nível único, sem pinos.")
	assert_string_contains(slots._slot_labels[CardSlots.COMBO_INDEX].text, tr("vaga.combo").to_upper())
	assert_false(slots._slot_labels[CardSlots.COMBO_INDEX].text.contains(tr("vaga.combo_inativo").to_upper()), "Regra: ativo não diz 'inativo'.")


func test_sem_um_dos_naipes_o_combo_fica_a_40_por_cento_e_volta_ao_cheio() -> void:
	var deck: CardDeck = _deck([&"ferrugem_ataque", COMBO])
	var slots: CardSlots = _slots(deck)
	assert_false(deck.combo_active(), "Regra: falta o naipe pausa.")
	assert_eq(slots.row_info(CardSlots.COMBO_INDEX)["dim"], 0.4, "Regra: inativo = 40% de opacidade.")
	var row: Dictionary = slots._rows[CardSlots.COMBO_INDEX]
	assert_almost_eq((row["frame"] as CanvasItem).modulate.a, 0.4, 0.001)
	assert_almost_eq((row["strip_a"] as CanvasItem).modulate.a, 0.4, 0.001)
	assert_almost_eq(slots._card_labels[CardSlots.COMBO_INDEX].modulate.a, 0.4, 0.001)
	assert_string_contains(slots._slot_labels[CardSlots.COMBO_INDEX].text, tr("vaga.combo_inativo").to_upper(), "Regra: a vaga diz que está inativo.")
	deck.take(&"pausa_especial")
	assert_true(deck.combo_active())
	assert_eq(slots.row_info(CardSlots.COMBO_INDEX)["dim"], 1.0, "Regra: o naipe voltou = opacidade cheia.")
	assert_almost_eq((row["frame"] as CanvasItem).modulate.a, 1.0, 0.001)
	assert_false(slots._slot_labels[CardSlots.COMBO_INDEX].text.contains(tr("vaga.combo_inativo").to_upper()))


func test_o_combo_inativo_repetido_nao_apaga_mais_a_cada_atualizacao() -> void:
	var deck: CardDeck = _deck([&"ferrugem_ataque", COMBO])
	var slots: CardSlots = _slots(deck)
	for i: int in 5:
		slots._refresh(false)
	var row: Dictionary = slots._rows[CardSlots.COMBO_INDEX]
	assert_almost_eq((row["suit"] as CanvasItem).modulate.a, 0.4 * (1.0 if (row["art"] as TextureRect).visible else 0.55), 0.001,
			"Regra: atualizar de novo não multiplica o 40% outra vez.")


func test_entrar_o_combo_acende_a_vaga_com_o_sinal_slot_lit() -> void:
	var deck: CardDeck = _deck([&"ferrugem_ataque", &"pausa_especial"])
	var slots: CardSlots = _slots(deck)
	var lit: Array = []
	slots.slot_lit.connect(func(slot: StringName, id: StringName, level: int) -> void: lit.append([slot, id, level]))
	deck.take(COMBO)
	assert_eq(lit, [[CardDeck.COMBO_SLOT, COMBO, 1]], "Regra: o combo que entra acende a 4ª vaga (som ui_vaga_acende).")


func _item(id: String, kind: String, level: int = 1) -> Dictionary:
	return {"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": kind, "level_after": level}


func test_na_hora_a_carta_do_combo_nao_ganha_selo_nem_nivel_nem_pinos() -> void:
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	screen.show_offer([_item("pressa_ataque", "nova"), _item("eco_especial", "nova"), _item(String(COMBO), "nova")], CardDeck.new(), true)
	for index: int in 2:
		assert_not_null((screen._cards[index]["panel"] as Control).get_node_or_null("OnTimeSeal"), "Regra: carta comum leva o selo (%d)." % index)
	var combo_panel: Control = screen._cards[2]["panel"]
	assert_null(combo_panel.get_node_or_null("OnTimeSeal"), "Regra: o combo nunca leva o selo 'Na hora'.")
	assert_null(combo_panel.get_node_or_null("Pip1"), "Regra: o combo tem nível único, sem pinos.")
	var pick: Dictionary = screen._cards[2]["pick"]
	assert_eq(pick["level"], 1, "Regra: o combo fica no nível 1 mesmo 'Na hora'.")
	assert_false(pick["on_time"])
	assert_eq(screen._cards[2]["suits"], ["pausa", "ferrugem"], "Regra: faixa bicolor com os 2 naipes do combo.")
