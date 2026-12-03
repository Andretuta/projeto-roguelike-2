extends GutTest
## A tela de oferta e as vagas do HUD com a moldura das cartas (P6 do plano da fase 2; [2] Programador de UI e HUD).
## Sem janela: confere o que cada carta monta (base, faixa na cor do naipe, ícone do naipe no lugar do losango,
## pinos de nível, ilustração ou reserva), que 3 cartas cabem em 1920 x 1080 (1280 x 720 na janela) e que o
## texto não passa dos limites (título com 22 px ou mais; descrição em até 5 linhas).

const PROVA_DIR: String = "res://assets/art/ui/prova-cartas"


func before_each() -> void:
	CardArt.extra_dir = ""
	CardArt.clear_cache()


func after_each() -> void:
	CardArt.extra_dir = ""
	CardArt.clear_cache()
	CardFactory.reload()


func _screen() -> CardOfferScreen:
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	return screen


func _item(id: String, kind: String = "nova", level: int = 1) -> Dictionary:
	return {"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": kind, "level_after": level}


func _three() -> Array:
	return [_item("pressa_ataque"), _item("eco_especial"), _item("pausa_especial")]


func _card(screen: CardOfferScreen, index: int) -> Control:
	return screen._cards[index]["panel"]


func test_tres_cartas_de_480_por_720_cabem_em_1920_por_1080() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var view: Rect2 = Rect2(Vector2.ZERO, CardOfferScreen.VIEW)
	for index: int in 3:
		var rect: Rect2 = screen.card_rect(index)
		assert_eq(_card(screen, index).size, Vector2(480.0, 720.0), "Regra: a carta tem o tamanho do arquivo da moldura.")
		assert_true(view.encloses(Rect2(rect.position, rect.size + Vector2(0.0, 96.0))),
				"Regra: a carta %d, com o número e o tipo debaixo dela, cabe na tela de 1920 x 1080." % (index + 1))
	assert_true(screen.card_rect(0).end.x <= screen.card_rect(1).position.x, "Regra: as cartas não se sobrepõem.")
	assert_true(screen.card_rect(1).end.x <= screen.card_rect(2).position.x, "Regra: as cartas não se sobrepõem.")
	var window_scale: float = 1280.0 / 1920.0
	assert_true(float(screen.card_info(0)["title_size"]) * window_scale >= 14.0,
			"Regra: na janela de 1280 x 720 o título da carta fica com pelo menos 14 px.")


func test_a_carta_tem_moldura_faixa_na_cor_do_naipe_e_icone_no_lugar_do_losango() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var expected: Array[String] = ["pressa", "eco", "pausa"]
	for index: int in 3:
		var card: Control = _card(screen, index)
		assert_not_null(card.get_node_or_null("Frame"), "Regra: a carta %d leva a base da moldura." % (index + 1))
		assert_null(card.get_node_or_null("Emblem"), "Regra: o losango igual para todos saiu.")
		var band: TextureRect = card.get_node("Band")
		assert_eq(band.modulate, Palette.suit(expected[index]), "Regra: a faixa tem a cor oficial do naipe %s." % expected[index])
		var icon: TextureRect = card.get_node("SuitIcon1")
		assert_eq(icon.modulate, Palette.suit(expected[index]), "Regra: o ícone do naipe tem a cor do naipe.")
		assert_eq(icon.texture, CardArt.suit_icon(expected[index]), "Regra: cada naipe tem o ícone dele (forma e cor).")
		assert_not_null(card.get_node_or_null("SlotIcon"), "Regra: o ícone da vaga aparece no canto.")
	assert_ne(_card(screen, 0).get_node("SuitIcon1").texture, _card(screen, 1).get_node("SuitIcon1").texture,
			"Regra: naipes diferentes não dividem o mesmo ícone.")


func test_os_pinos_acendem_ate_o_nivel_da_carta() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer([_item("pressa_ataque", "nova", 1), _item("eco_especial", "melhoria", 2), _item("pausa_especial", "melhoria", 3)],
			CardDeck.new(), false)
	for index: int in 3:
		var lit: int = 0
		for pip: int in CardFactory.max_level():
			var node: TextureRect = _card(screen, index).get_node("Pip%d" % (pip + 1))
			if node.modulate.a > 0.5:
				lit += 1
		assert_eq(lit, index + 1, "Regra: a carta %d acende %d pino(s)." % [index + 1, index + 1])
	var on_time: CardOfferScreen = _screen()
	on_time.show_offer([_item("pressa_ataque", "nova", 1)], CardDeck.new(), true)
	assert_eq(on_time.card_info(0)["level"], 2, "Regra: 'Na hora' acende um pino a mais.")


func test_sem_arquivo_de_ilustracao_aparece_a_reserva_com_o_icone_do_naipe() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	var ids: Array = ["pressa_ataque", "eco_especial", "pausa_especial"]
	var checked: int = 0
	for index: int in 3:
		if CardArt.illustration(ids[index]) != null:
			continue  # esta carta já ganhou arte própria: a reserva só vale para quem ainda não tem arquivo
		checked += 1
		assert_false(screen.card_info(index)["art"], "Regra: sem o arquivo, a carta %d mostra a reserva." % (index + 1))
		assert_not_null(_card(screen, index).get_node_or_null("Reserve"), "Regra: a reserva é a placa azul-noite.")
		assert_not_null(_card(screen, index).get_node_or_null("ReserveIcon1"), "Regra: a reserva leva o ícone do naipe.")
		assert_null(_card(screen, index).get_node_or_null("Art"), "Regra: não há ilustração para mostrar.")
	if checked == 0:
		pending("as 3 cartas já têm arte própria: a reserva não aparece mais nesta oferta")


func test_com_o_arquivo_a_ilustracao_entra_atras_da_moldura() -> void:
	CardArt.extra_dir = ProjectSettings.globalize_path(PROVA_DIR)
	if CardArt.illustration("eco_especial") == null:
		pending("a ilustração de prova eco_especial não está na pasta prova-cartas")
		return
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	# Mão Ligeira ganhou arte própria (02/12): o que a carta mostra segue o arquivo, tenha ele ou não.
	assert_eq(screen.card_info(0)["art"], CardArt.illustration("pressa_ataque") != null, "Regra: a carta mostra a ilustração se o arquivo existe, senão a reserva.")
	assert_true(screen.card_info(1)["art"], "Regra: Badalada Dupla tem o arquivo e mostra a ilustração.")
	var card: Control = _card(screen, 1)
	var art: TextureRect = card.get_node("Art")
	assert_eq(art.position, Vector2(44.0, 83.0), "Regra: a arte fica em (44, 83), atrás da base.")
	assert_eq(art.size, Vector2(392.0, 256.0), "Regra: a arte tem 392 x 256.")
	assert_lt(art.get_index(), card.get_node("Frame").get_index(), "Regra: a arte é desenhada antes da base da moldura.")
	assert_null(card.get_node_or_null("Reserve"), "Regra: com ilustração não há reserva.")


func test_a_carta_de_combo_divide_faixa_e_icones_nas_duas_cores() -> void:
	var cards: Dictionary = CardFactory.data()["cards"]
	cards["combo_mock"] = {"name_key": "card.badalada_muda", "slot": "especial", "suit": "pausa", "suits": ["pausa", "ferrugem"]}
	var screen: CardOfferScreen = _screen()
	screen.show_offer([_item("combo_mock")], CardDeck.new(), false)
	assert_true(screen.card_info(0)["bicolor"], "Regra: a carta de 2 naipes é bicolor.")
	var card: Control = _card(screen, 0)
	assert_eq((card.get_node("BandHalf1/Band") as TextureRect).modulate, Palette.SUIT_PAUSA, "Regra: a metade esquerda da faixa é do 1º naipe.")
	assert_eq((card.get_node("BandHalf2/Band") as TextureRect).modulate, Palette.SUIT_FERRUGEM, "Regra: a metade direita é do 2º naipe.")
	assert_not_null(card.get_node_or_null("SuitIcon2"), "Regra: os dois ícones de naipe aparecem.")
	assert_not_null(card.get_node_or_null("ReserveIcon2"), "Regra: a reserva do combo leva os dois ícones.")


func test_titulo_e_descricao_de_toda_carta_cabem_sem_passar_dos_limites() -> void:
	var screen: CardOfferScreen = _screen()
	var checked: int = 0
	for id: StringName in CardFactory.ids():
		var name_key: String = str(CardFactory.card_cfg(id).get("name_key", ""))
		for level: int in range(1, CardFactory.max_level() + 1):
			var desc_key: String = "%s.desc.%d" % [name_key, level]
			if tr(desc_key) == desc_key or tr(name_key) == name_key:
				continue  # texto ainda sem chave em locales/ (P10): a tela mostra a chave; não é desta conferência
			screen.show_offer([_item(str(id), "nova", level)], CardDeck.new(), false)
			var info: Dictionary = screen.card_info(0)
			assert_true(int(info["title_size"]) >= 22, "Regra: o título de %s no nível %d fica com 22 px ou mais." % [id, level])
			assert_true(int(info["desc_size"]) >= 20, "Regra: a descrição de %s no nível %d não desce de 20 px." % [id, level])
			assert_true(int(info["desc_lines"]) <= CardOfferScreen.DESC_MAX_LINES,
					"Regra: a descrição de %s no nível %d cabe em %d linhas." % [id, level, CardOfferScreen.DESC_MAX_LINES])
			checked += 1
	assert_gt(checked, 0, "Regra: alguma carta tem texto em locales/ para conferir.")


func test_o_clique_continua_valendo_na_carta_nova() -> void:
	var screen: CardOfferScreen = _screen()
	watch_signals(screen)
	screen.show_offer(_three(), CardDeck.new(), false)
	screen._process(1.0)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	screen._on_card_gui_input(click, 1)
	assert_signal_emitted_with_parameters(screen, "card_chosen", [1])


func test_o_foco_acende_o_brilho_so_da_carta_em_foco() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	assert_true(_card(screen, 0).get_node("Glow").visible, "Regra: a carta em foco tem o brilho.")
	assert_false(_card(screen, 1).get_node("Glow").visible, "Regra: as outras não.")
	screen._set_focus(2)
	assert_false(_card(screen, 0).get_node("Glow").visible, "Regra: o brilho segue o foco.")
	assert_true(_card(screen, 2).get_node("Glow").visible, "Regra: o brilho segue o foco.")


# --- As vagas do HUD ---


func _slots(deck: CardDeck) -> CardSlots:
	var holder: Control = Control.new()
	add_child_autofree(holder)
	var slots: CardSlots = CardSlots.create(holder)
	slots.bind(deck)
	return slots


func test_a_vaga_do_hud_mostra_miniatura_naipe_e_pinos() -> void:
	var deck: CardDeck = CardDeck.new()
	var slots: CardSlots = _slots(deck)
	assert_true(slots.row_info(0)["empty"], "Regra: vaga sem carta aparece vazia.")
	deck.take(&"eco_especial", 1)
	var info: Dictionary = slots.row_info(1)
	assert_false(info["empty"], "Regra: a vaga Especial tem a Badalada Dupla.")
	assert_eq(info["suits"], ["eco"], "Regra: a vaga sabe o naipe da carta.")
	assert_eq(info["level"], 2, "Regra: o nível vem do baralho.")
	assert_false(info["art"], "Regra: sem o arquivo, a vaga mostra a reserva (placa com o ícone do naipe).")
	var lit: int = 0
	for pip: TextureRect in slots._rows[1]["pips"]:
		if pip.visible and pip.modulate.is_equal_approx(Palette.GOLD):
			lit += 1
	assert_eq(lit, 2, "Regra: 2 pinos acesos para o nível 2.")
	var icon: TextureRect = slots._rows[1]["suit"]
	assert_true(icon.visible, "Regra: o ícone do naipe aparece na miniatura.")
	assert_eq(icon.texture, CardArt.suit_icon("eco"), "Regra: o ícone é o do naipe Eco.")
	deck.clear()
	assert_true(slots.row_info(1)["empty"], "Regra: a vaga esvazia junto com o baralho.")


func test_a_vaga_do_hud_usa_a_ilustracao_quando_ela_existe() -> void:
	CardArt.extra_dir = ProjectSettings.globalize_path(PROVA_DIR)
	if CardArt.illustration("eco_especial") == null:
		pending("a ilustração de prova eco_especial não está na pasta prova-cartas")
		return
	var deck: CardDeck = CardDeck.new()
	var slots: CardSlots = _slots(deck)
	deck.take(&"eco_especial")
	assert_true(slots.row_info(1)["art"], "Regra: com o arquivo, a miniatura de 98 x 64 mostra a ilustração.")
	assert_eq((slots._rows[1]["art"] as TextureRect).size, Vector2(98.0, 64.0), "Regra: a miniatura tem 98 x 64.")


func test_as_vagas_cabem_na_coluna_da_esquerda() -> void:
	var last_bottom: float = CardSlots.TOP_LEFT.y + float(CardSlots.SLOTS.size()) * CardSlots.ROW_HEIGHT
	assert_true(last_bottom < 1080.0, "Regra: as vagas terminam dentro da tela de 1080.")
	assert_true(CardSlots.TOP_LEFT.x + CardSlots.ROW_WIDTH < 480.0, "Regra: as vagas ficam na coluna da esquerda.")


# --- Sinais para o som (P9, ligados pelo Programador de Gameplay) ---


func test_oferta_avisa_na_hora_ao_abrir() -> void:
	var screen: CardOfferScreen = _screen()
	watch_signals(screen)
	screen.show_offer(_three(), CardDeck.new(), true)
	assert_signal_emit_count(screen, "offer_shown", 1, "Regra: a abertura avisa 1 vez.")
	assert_signal_emitted_with_parameters(screen, "offer_shown", [true, 3])
	screen.show_offer(_three(), CardDeck.new(), false)
	assert_signal_emitted_with_parameters(screen, "offer_shown", [false, 3])


func test_escolha_avisa_card_picked_uma_vez_com_tipo_e_nivel() -> void:
	var screen: CardOfferScreen = _screen()
	watch_signals(screen)
	screen.show_offer([_item("pressa_ataque", "nova", 1), _item("eco_especial", "melhoria", 2), _item("pausa_especial", "troca", 1)],
			CardDeck.new(), false)
	screen._process(1.0)
	screen.choose(1)
	assert_signal_emit_count(screen, "card_picked", 1, "Regra: 1 aviso por escolha.")
	var info: Dictionary = get_signal_parameters(screen, "card_picked")[0]
	assert_eq(info["kind"], &"melhoria", "Regra: o tipo da carta escolhida.")
	assert_eq(info["level"], 2, "Regra: o nível que a tela mostrava.")
	assert_true(info["leveled_up"], "Regra: melhoria sobe de nível.")
	screen.choose(2)
	assert_signal_emit_count(screen, "card_picked", 1, "Regra: depois de escolher, a tela não avisa de novo.")
	var other: CardOfferScreen = _screen()
	watch_signals(other)
	other.show_offer([_item("pausa_especial", "troca", 1)], CardDeck.new(), false)
	other._process(1.0)
	other.choose(0)
	var swap: Dictionary = get_signal_parameters(other, "card_picked")[0]
	assert_eq(swap["kind"], &"troca", "Regra: troca avisa como troca.")
	assert_false(swap["leveled_up"], "Regra: troca sem 'Na hora' não sobe de nível.")
	var timed: CardOfferScreen = _screen()
	watch_signals(timed)
	timed.show_offer([_item("pausa_especial", "nova", 1)], CardDeck.new(), true)
	timed._process(1.0)
	timed.choose(0)
	assert_true(get_signal_parameters(timed, "card_picked")[0]["leveled_up"], "Regra: 'Na hora' sobe de nível.")


func test_a_vaga_acende_ao_ganhar_trocar_ou_subir_de_nivel_e_nao_ao_ligar() -> void:
	var deck: CardDeck = CardDeck.new()
	deck.take(&"eco_especial")
	var holder: Control = Control.new()
	add_child_autofree(holder)
	var slots: CardSlots = CardSlots.create(holder)
	watch_signals(slots)
	slots.bind(deck)
	assert_signal_not_emitted(slots, "slot_lit", "Regra: ligar o baralho não acende nada.")
	deck.take(&"pressa_ataque")
	assert_signal_emit_count(slots, "slot_lit", 1, "Regra: carta nova acende a vaga 1 vez.")
	assert_signal_emitted_with_parameters(slots, "slot_lit", [&"attack", &"pressa_ataque", 1])
	deck.take(&"pressa_ataque")
	assert_signal_emit_count(slots, "slot_lit", 2, "Regra: subir de nível acende de novo.")
	deck.take(&"ferrugem_ataque")
	assert_signal_emit_count(slots, "slot_lit", 3, "Regra: trocar de carta acende de novo.")
	deck.clear()
	assert_signal_emit_count(slots, "slot_lit", 3, "Regra: esvaziar não acende.")


# --- Vaga que acende e brilho da carta escolhida (proposta do Artista Técnico, feita do meu jeito) ---


func _ticks(slots: CardSlots, fps: int, seconds: float) -> void:
	for i: int in int(round(seconds * float(fps))):
		slots._process(1.0 / float(fps))


func test_a_vaga_acende_na_cor_do_naipe_e_apaga_em_035_s_a_60_e_144_qps() -> void:
	for fps: int in [60, 144]:
		var deck: CardDeck = CardDeck.new()
		var slots: CardSlots = _slots(deck)
		deck.take(&"pressa_ataque")
		slots.light(&"attack")
		var row: Dictionary = slots._rows[0]
		assert_true((row["lit_bar"] as ColorRect).visible, "Regra: a vaga com carta acende (%d qps)." % fps)
		assert_eq((row["lit_bar"] as ColorRect).color.r, Palette.SUIT_PRESSA.r, "Regra: a barra tem a cor do naipe.")
		assert_false((slots._rows[1]["lit_bar"] as ColorRect).visible, "Regra: só a vaga da carta acende.")
		_ticks(slots, fps, 0.17)
		assert_gt(slots.lit_left(0), 0.0, "Regra: aos 0,17 s ainda está acesa (%d qps)." % fps)
		assert_lt((row["lit_bar"] as ColorRect).color.a, 0.83, "Regra: some aos poucos.")
		_ticks(slots, fps, 0.25)
		assert_eq(slots.lit_left(0), 0.0, "Regra: aos 0,42 s apagou (%d qps)." % fps)
		assert_false((row["lit_bar"] as ColorRect).visible, "Regra: apagada, a barra some (%d qps)." % fps)
		assert_false(slots.is_processing(), "Regra: apagada, a vaga para de gastar quadro.")


func test_vaga_vazia_nao_acende_e_o_heroi_acende_pelos_sinais() -> void:
	var deck: CardDeck = CardDeck.new()
	var slots: CardSlots = _slots(deck)
	slots.light(&"attack")
	assert_eq(slots.lit_left(0), 0.0, "Regra: vaga vazia não acende.")
	deck.take(&"eco_especial")
	deck.take(&"pressa_esquiva")
	var hero: Hero = Hero.new()
	autofree(hero)
	slots.bind_hero(hero)
	hero.special_started.emit()
	assert_gt(slots.lit_left(1), 0.0, "Regra: o especial acende a vaga Especial.")
	hero.dodged.emit(Vector2.ZERO, Vector2.RIGHT)
	assert_gt(slots.lit_left(2), 0.0, "Regra: a esquiva acende a vaga Esquiva.")
	hero.attack_started.emit(0)
	assert_eq(slots.lit_left(0), 0.0, "Regra: sem carta de Ataque, o golpe não acende nada.")
	slots.bind_hero(null)
	slots._lit_left[1] = 0.0
	hero.special_started.emit()
	assert_eq(slots.lit_left(1), 0.0, "Regra: solto o herói, os sinais não chegam mais.")


func test_a_carta_escolhida_ganha_brilho_na_cor_do_naipe() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer(_three(), CardDeck.new(), false)
	screen._process(1.0)
	screen.choose(1)
	var glow: Panel = _card(screen, 1).get_node("Glow")
	var box: StyleBoxFlat = glow.get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_true(glow.visible, "Regra: a carta escolhida mostra o brilho.")
	assert_eq(box.border_color, Palette.SUIT_ECO, "Regra: a moldura do brilho é a cor do naipe (Eco).")
	assert_eq(box.shadow_color.r, Palette.SUIT_ECO.r, "Regra: a sombra também.")
	assert_eq(CardArt.hud_cfg()["carta_brilho_s"], 0.45, "Regra: 0,45 s de brilho.")
