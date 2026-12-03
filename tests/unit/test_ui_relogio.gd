extends GutTest
## O relógio "Na hora" na tela (hud.relogio; [2] Programador de UI e HUD): tempo / meta, ciano dentro da meta,
## apagado depois dela, escondido na sala sem relógio (o mostrador do Vigia). Lê room.clock_seconds() e par_seconds().


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _hud_for(room_id: String) -> Array:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = room_id
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind(room)
	return [hud, room]


func _text(hud: CombatHud) -> String:
	return (hud.get(&"_clock_label") as RichTextLabel).get_parsed_text()


func test_clock_text_conta_minutos_e_segundos_inteiros() -> void:
	assert_eq(CombatHud.clock_text(0.0), "0:00")
	assert_eq(CombatHud.clock_text(38.9), "0:38", "Regra: segundos inteiros que já passaram.")
	assert_eq(CombatHud.clock_text(45.0), "0:45")
	assert_eq(CombatHud.clock_text(61.0), "1:01")
	assert_eq(CombatHud.clock_text(-3.0), "0:00", "Regra: nunca negativo.")


func test_o_relogio_mostra_tempo_e_meta_na_casa_dos_pesos() -> void:
	var pair: Array = _hud_for("casa_pesos_1")
	var hud: CombatHud = pair[0]
	var room: CombatRoom = pair[1]
	room.world.set(&"_clock", 38.0)
	hud._update_clock()
	assert_true((hud.get(&"_clock_label") as Control).visible, "Regra: sala com meta mostra o relógio.")
	assert_string_contains(_text(hud), "0:38 / 0:45", "Regra: tempo / meta (45 s na sala 1).")


func test_dentro_da_meta_ciano_e_depois_dela_apagado() -> void:
	var pair: Array = _hud_for("casa_pesos_1")
	var hud: CombatHud = pair[0]
	var room: CombatRoom = pair[1]
	var label: RichTextLabel = hud.get(&"_clock_label")
	room.world.set(&"_clock", 44.0)
	hud._update_clock()
	assert_true(room.is_on_time())
	assert_eq(hud.get(&"_clock_label").get(&"_shown_key").ends_with(Palette.TIME_CYAN.to_html()), true, "Regra: dentro da meta = ciano.")
	room.world.set(&"_clock", 46.0)
	hud._update_clock()
	assert_false(room.is_on_time())
	assert_eq(label.get(&"_shown_key").ends_with(Palette.TIME_CYAN.to_html()), false, "Regra: passou da meta = sai do ciano.")
	assert_string_contains(_text(hud), "0:46 / 0:45", "Regra: o relógio continua contando depois da meta.")


func test_o_relogio_some_no_mostrador_do_vigia() -> void:
	var pair: Array = _hud_for("mostrador_iv")
	var hud: CombatHud = pair[0]
	hud._update_clock()
	assert_false((hud.get(&"_clock_label") as Control).visible, "Regra: o Vigia não tem relógio.")


func _item(id: String, kind: String = "nova", level: int = 1) -> Dictionary:
	return {"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": kind, "level_after": level}


func test_o_selo_mais_um_nivel_aparece_nas_3_cartas_so_quando_na_hora() -> void:
	for on_time: bool in [true, false]:
		var screen: CardOfferScreen = CardOfferScreen.new()
		add_child_autofree(screen)
		screen.show_offer([_item("pressa_ataque"), _item("eco_especial"), _item("pausa_especial")], CardDeck.new(), on_time)
		assert_eq(screen._cards.size(), 3)
		for index: int in 3:
			var card: Control = screen._cards[index]["panel"]
			assert_eq(card.get_node_or_null("OnTimeSeal") != null, on_time,
					"Regra: selo '+1' só na oferta do Na hora (carta %d, na_hora=%s)." % [index + 1, on_time])


func test_o_hud_entrega_as_vagas_de_carta_para_o_som() -> void:
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	assert_not_null(hud.card_slots(), "Regra: card_slots() devolve as vagas (o som de acender liga em slot_lit).")
	assert_true(hud.card_slots().has_signal(&"slot_lit"))


func test_o_texto_do_relogio_so_e_refeito_quando_o_segundo_ou_a_cor_mudam() -> void:
	for fps: int in [60, 144]:
		var pair: Array = _hud_for("casa_pesos_1")
		var hud: CombatHud = pair[0]
		var room: CombatRoom = pair[1]
		var before: int = hud.get(&"_clock_updates")
		room.world.set(&"_clock", 10.0)
		for i: int in 120:
			room.world.set(&"_clock", 10.0 + float(i) * 0.5 / 120.0)
			hud._update_clock()
		assert_eq(int(hud.get(&"_clock_updates")) - before, 1, "Regra: 120 passos dentro do mesmo segundo = 1 atualização (%d qps)." % fps)
		room.world.set(&"_clock", 11.2)
		hud._update_clock()
		assert_eq(int(hud.get(&"_clock_updates")) - before, 2, "Regra: o segundo mudou = mais 1.")
		room.world.set(&"_clock", 45.5)
		hud._update_clock()
		room.world.set(&"_clock", 45.9)
		hud._update_clock()
		assert_eq(int(hud.get(&"_clock_updates")) - before, 3, "Regra: passou da meta no mesmo segundo 0:45 = só a cor mudou, 1 atualização.")


func test_a_oferta_da_porta_tem_titulo_proprio_e_nunca_a_faixa_na_hora() -> void:
	var items: Array = [_item("pressa_ataque"), _item("eco_especial"), _item("pausa_especial")]
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	screen.show_offer(items, CardDeck.new(), false, true)
	assert_eq((screen.get(&"_title") as Label).text, tr("oferta.porta.titulo"), "Regra: a Porta mostra 'oferta.porta.titulo'.")
	assert_false((screen.get(&"_banner") as Label).visible, "Regra: a Porta nunca é 'Na hora'.")
	screen.show_offer(items, CardDeck.new(), false)
	assert_eq((screen.get(&"_title") as Label).text, tr("oferta.titulo"), "Regra: a oferta de sempre volta ao título de sempre.")
