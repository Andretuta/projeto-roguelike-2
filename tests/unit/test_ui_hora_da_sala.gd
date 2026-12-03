extends GutTest
## A Hora da Sala na tela ([2] Programador de UI e HUD; contrato production/FERRAMENTAS.md, 40): a faixa de chegada, a linha
## pequena do HUD e o selo "+1 nível" na oferta. Só mostra: lê CombatRoom.hour_id / hour_suit() e os itens com hour_bonus.
## Sem janela: só --headless.

const RATES: Array[int] = [60, 144]
const SUIT_OF_HOUR: Dictionary = {"cheia": "eco", "ligeira": "pressa", "pesada": "ferrugem", "surda": "pausa"}

var _provisional: Translation = null


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func before_each() -> void:
	# A chave da linha da oferta (oferta.hora_bonus) vem da Localização; até chegar, um texto provisório SÓ aqui.
	_provisional = null
	if tr("oferta.hora_bonus") == "oferta.hora_bonus":
		_provisional = Translation.new()
		_provisional.locale = TranslationServer.get_locale()
		_provisional.add_message("oferta.hora_bonus", "{hora}: {naipe} +1")
		TranslationServer.add_translation(_provisional)


func after_each() -> void:
	if _provisional != null:
		TranslationServer.remove_translation(_provisional)
	HoraDaSalaHud.clear_cache()


func _room_of(hour: StringName) -> CombatRoom:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = "casa_pesos_2"
	room.hour_id = hour
	room.hour_cfg = RunPlan.hour_cfg(GameData.tower().get("hours", {}), hour)
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


func _hud_for(hour: StringName) -> Array:
	var room: CombatRoom = _room_of(hour)
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind(room)
	return [hud, room]


# ------------------------------------------------------------------------------------------ A linha do HUD

func test_a_linha_do_hud_diz_a_hora_na_cor_do_naipe() -> void:
	for hour: String in SUIT_OF_HOUR:
		var pair: Array = _hud_for(StringName(hour))
		var hud: HoraDaSalaHud = (pair[0] as CombatHud).hour_hud()
		assert_true(hud.is_line_visible(), "Regra: sala com Hora mostra a linha (%s)." % hour)
		assert_eq(hud.hour_id(), StringName(hour))
		assert_eq(hud.suit_color(), Palette.suit(SUIT_OF_HOUR[hour]), "Regra: a cor é a do naipe da Hora (%s)." % hour)
		assert_ne(hud.hour_name(), "hora.%s.nome" % hour, "Regra: o nome vem de locales/ui.csv (%s)." % hour)
		assert_ne(hud.hour_rule(), "hora.%s.regra" % hour, "Regra: a regra vem de locales/ui.csv (%s)." % hour)


func test_sala_sem_hora_nao_mostra_linha_nem_faixa() -> void:
	var pair: Array = _hud_for(&"")
	var hud: HoraDaSalaHud = (pair[0] as CombatHud).hour_hud()
	assert_false(hud.is_line_visible())
	assert_false(hud.is_banner_visible())
	hud.play_banner(pair[1])
	assert_false(hud.is_banner_visible(), "Regra: sem Hora não há faixa.")
	assert_eq(hud.banners_played, 0)


func test_a_linha_some_ao_ligar_uma_sala_sem_hora() -> void:
	var pair: Array = _hud_for(&"pesada")
	var hud: CombatHud = pair[0]
	assert_true(hud.hour_hud().is_line_visible())
	hud.hour_hud().show_room(_room_of(&""))
	assert_false(hud.hour_hud().is_line_visible(), "Regra: a linha acompanha a sala (sem Hora = escondida).")


# ----------------------------------------------------------------------------------------- A faixa de chegada

func test_a_curva_da_faixa_entra_fica_cheia_e_sai() -> void:
	var total: float = HoraDaSalaHud.total_seconds()
	assert_eq(HoraDaSalaHud.alpha_at(-1.0), 0.0)
	assert_eq(HoraDaSalaHud.alpha_at(0.0), 0.0, "Regra: começa transparente.")
	assert_eq(HoraDaSalaHud.alpha_at(total * 0.5), 1.0, "Regra: no meio, cheia.")
	assert_gt(HoraDaSalaHud.alpha_at(total - 0.1), 0.0)
	assert_lt(HoraDaSalaHud.alpha_at(total - 0.1), 0.5, "Regra: sai aos poucos no fim.")
	assert_eq(HoraDaSalaHud.alpha_at(total), 0.0, "Regra: acabou a duração = sumiu.")
	assert_almost_eq(total, 2.6, 0.001, "Regra: a faixa dura 2,6 s (assets/data/ui_hora_da_sala.json).")


func test_a_faixa_aparece_com_nome_e_regra_e_some_sozinha_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var pair: Array = _hud_for(&"pesada")
		var hud: HoraDaSalaHud = (pair[0] as CombatHud).hour_hud()
		var room: CombatRoom = pair[1]
		hud.play_banner(room)
		assert_true(hud.is_banner_visible(), "Regra: a faixa aparece na chegada (%d qps)." % rate)
		assert_eq(hud._name_label.text, hud.hour_name(), "Regra: o nome da Hora (%d qps)." % rate)
		assert_eq(hud._rule_label.text, hud.hour_rule(), "Regra: a regra de 1 linha (%d qps)." % rate)
		assert_eq(hud._name_label.get_theme_color(&"font_color"), Palette.suit("ferrugem"), "Regra: nome na cor do naipe (%d qps)." % rate)
		var seen_max: float = 0.0
		var elapsed: float = 0.0
		var step: float = 1.0 / float(rate)
		while elapsed < HoraDaSalaHud.total_seconds() - step * 0.5:
			hud._process(step)
			elapsed += step
			seen_max = maxf(seen_max, hud._band.modulate.a)
		assert_almost_eq(seen_max, 1.0, 0.001, "Regra: chega à opacidade cheia (%d qps)." % rate)
		hud._process(step * 2.0)
		assert_false(hud.is_banner_visible(), "Regra: some sozinha depois de 2,6 s (%d qps)." % rate)
		assert_false(hud.is_processing(), "Regra: a faixa pára de gastar quadro quando some (%d qps)." % rate)


func test_a_faixa_nao_trava_o_jogo_nem_pega_o_mouse() -> void:
	var pair: Array = _hud_for(&"ligeira")
	var hud: HoraDaSalaHud = (pair[0] as CombatHud).hour_hud()
	var scale_before: float = Engine.time_scale
	hud.play_banner(pair[1])
	assert_false(get_tree().paused, "Regra: a faixa não pausa o jogo.")
	assert_eq(Engine.time_scale, scale_before, "Regra: a faixa não mexe no tempo.")
	for node: Node in hud._band.find_children("*", "Control", true, false) + [hud._band, hud, hud._line]:
		assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "Regra: nada da faixa pega o clique (%s)." % node.name)


func test_a_faixa_toca_uma_vez_por_sala() -> void:
	var pair: Array = _hud_for(&"cheia")
	var hud: HoraDaSalaHud = (pair[0] as CombatHud).hour_hud()
	hud.play_banner(pair[1])
	hud._process(HoraDaSalaHud.total_seconds() + 0.1)
	hud.play_banner(pair[1])
	assert_eq(hud.banners_played, 1, "Regra: a mesma sala não repete a faixa.")
	assert_false(hud.is_banner_visible())
	var other: CombatRoom = _room_of(&"surda")
	hud.play_banner(other)
	assert_eq(hud.banners_played, 2, "Regra: sala nova, faixa nova.")
	assert_eq(hud.hour_id(), &"surda")


func test_na_subida_a_faixa_espera_a_chegada() -> void:
	var run: TowerRun = TowerRun.new()
	add_child_autofree(run)
	run.stage = TowerRun.Stage.ARRIVING
	var room: CombatRoom = _room_of(&"pesada")
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind_run(run)
	hud.bind(room)
	assert_true(hud.hour_hud().is_line_visible(), "Regra: a linha já aparece durante a subida.")
	assert_false(hud.hour_hud().is_banner_visible(), "Regra: a faixa espera o herói chegar.")
	run.stage = TowerRun.Stage.NONE
	run.ascent_finished.emit(2)
	assert_true(hud.hour_hud().is_banner_visible(), "Regra: ao fim da subida a faixa aparece.")
	assert_eq(hud.hour_hud().banners_played, 1)


# ------------------------------------------------------------------------------------------ O selo na oferta

func _item(id: String, kind: String, level_after: int, bonus: int = 0) -> Dictionary:
	var item: Dictionary = {"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": kind, "level_after": level_after}
	if bonus > 0:
		item["hour_bonus"] = bonus
	return item


func _screen() -> CardOfferScreen:
	var screen: CardOfferScreen = CardOfferScreen.new()
	add_child_autofree(screen)
	return screen


func test_o_selo_da_hora_so_nas_cartas_com_hour_bonus() -> void:
	var screen: CardOfferScreen = _screen()
	# ferrugem_ataque é do naipe da Hora Pesada (nível já com o +1); pressa_ataque não.
	screen.show_offer([_item("ferrugem_ataque", "nova", 2, 1), _item("pressa_especial", "nova", 1), _item("pausa_esquiva", "nova", 1)],
			CardDeck.new(), false, false, &"pesada")
	var with_seal: Control = screen._cards[0]["panel"]
	assert_not_null(with_seal.get_node_or_null("HourSeal"), "Regra: carta com hour_bonus leva o selo da Hora.")
	assert_eq((with_seal.get_node("HourSeal/Plus") as Label).text, "+1")
	for index: int in [1, 2]:
		assert_null((screen._cards[index]["panel"] as Control).get_node_or_null("HourSeal"), "Regra: sem hour_bonus, sem selo (%d)." % index)
	assert_null(with_seal.get_node_or_null("OnTimeSeal"), "Regra: sem 'Na hora' não há o selo dourado.")
	assert_true(screen._cards[0]["pick"]["hour"])
	assert_true(screen._cards[0]["pick"]["leveled_up"], "Regra: a carta subiu de nível pela Hora.")
	assert_eq(screen._cards[0]["pick"]["level"], 2, "Regra: o nível mostrado é o level_after (já com o bônus da Hora).")


func test_o_selo_da_hora_e_diferente_do_na_hora_e_os_dois_somam() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer([_item("ferrugem_ataque", "nova", 2, 1), _item("pressa_especial", "nova", 1), _item("pausa_esquiva", "nova", 1)],
			CardDeck.new(), true, false, &"pesada")
	var panel: Control = screen._cards[0]["panel"]
	var hour_seal: Panel = panel.get_node("HourSeal")
	var on_time_seal: Panel = panel.get_node("OnTimeSeal")
	assert_ne(hour_seal.position, on_time_seal.position, "Regra: cada selo no seu lugar (Hora à esquerda, Na hora à direita).")
	assert_lt(hour_seal.position.x, on_time_seal.position.x)
	var hour_style: StyleBoxFlat = hour_seal.get_theme_stylebox(&"panel")
	var time_style: StyleBoxFlat = on_time_seal.get_theme_stylebox(&"panel")
	assert_eq(hour_style.border_color, Palette.suit("ferrugem"), "Regra: o aro do selo da Hora é o do naipe.")
	assert_ne(hour_style.bg_color, time_style.bg_color, "Regra: o selo da Hora não é o disco de ouro do 'Na hora'.")
	assert_eq(screen._cards[0]["pick"]["level"], 3, "Regra: os dois bônus somam (2 + 1 do Na hora, no teto N3).")
	assert_not_null((screen._cards[1]["panel"] as Control).get_node_or_null("OnTimeSeal"), "Regra: o 'Na hora' segue em todas as comuns.")
	assert_null((screen._cards[1]["panel"] as Control).get_node_or_null("HourSeal"))


func test_a_carta_de_combo_nunca_leva_o_selo_da_hora() -> void:
	var data: Dictionary = CardFactory.data().duplicate(true)
	(data["cards"] as Dictionary)["combo_estilhaco"] = {"mod": "res://tests/unit/combo_probe.gd", "name_key": "card.badalada_muda", "slot": "combo", "suits": ["ferrugem", "pausa"]}
	CardFactory._data = data
	var screen: CardOfferScreen = _screen()
	var combo: Dictionary = _item("combo_estilhaco", "nova", 1, 1)
	screen.show_offer([_item("ferrugem_ataque", "nova", 2, 1), _item("pressa_especial", "nova", 1), combo], CardDeck.new(), true, false, &"pesada")
	assert_null((screen._cards[2]["panel"] as Control).get_node_or_null("HourSeal"), "Regra: o combo não tem selo da Hora.")
	assert_null((screen._cards[2]["panel"] as Control).get_node_or_null("OnTimeSeal"), "Regra: nem o 'Na hora'.")
	assert_false(screen._cards[2]["pick"]["hour"])
	CardFactory.reload()


func test_sem_a_hora_na_chamada_nao_ha_selo_nem_linha() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer([_item("ferrugem_ataque", "nova", 2, 1), _item("pressa_especial", "nova", 1), _item("pausa_esquiva", "nova", 1)],
			CardDeck.new(), false, true, &"")
	assert_null((screen._cards[0]["panel"] as Control).get_node_or_null("HourSeal"), "Regra: a Porta e a oferta sem Hora não mostram o selo.")
	assert_false(screen._hour_banner.visible)


func test_a_linha_da_hora_na_oferta_diz_hora_e_naipe() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer([_item("ferrugem_ataque", "nova", 2, 1), _item("pressa_especial", "nova", 1), _item("pausa_esquiva", "nova", 1)],
			CardDeck.new(), false, false, &"pesada")
	assert_true(screen._hour_banner.visible)
	assert_string_contains(screen._hour_banner.text, tr("hora.pesada.nome"), "Regra: a linha diz a Hora.")
	assert_string_contains(screen._hour_banner.text, tr("naipe.ferrugem"), "Regra: e o naipe que ganha o nível.")
	assert_eq(screen._hour_banner.get_theme_color(&"font_color"), Palette.suit("ferrugem"))
	assert_false(screen._banner.visible, "Regra: sem 'Na hora' a linha dele fica escondida.")
	screen.show_offer([_item("ferrugem_ataque", "nova", 2, 1), _item("pressa_especial", "nova", 1), _item("pausa_esquiva", "nova", 1)],
			CardDeck.new(), true, false, &"pesada")
	assert_true(screen._banner.visible and screen._hour_banner.visible, "Regra: com os dois bônus, as duas linhas aparecem.")
	assert_lt(screen._banner.position.x + screen._banner.size.x, screen._hour_banner.position.x + 1.0, "Regra: uma ao lado da outra, sem se cobrir.")


func test_hora_sem_carta_com_bonus_nao_mostra_linha() -> void:
	var screen: CardOfferScreen = _screen()
	screen.show_offer([_item("ferrugem_ataque", "nova", 3), _item("pressa_especial", "nova", 1), _item("pausa_esquiva", "nova", 1)],
			CardDeck.new(), false, false, &"pesada")
	assert_false(screen._hour_banner.visible, "Regra: carta no teto não ganha bônus, então nada de linha nem selo.")
	assert_null((screen._cards[0]["panel"] as Control).get_node_or_null("HourSeal"))


func test_a_faixa_da_hora_some_na_hora_em_que_a_oferta_abre() -> void:
	var pair: Array = _hud_for(&"surda")
	var hud: CombatHud = pair[0]
	hud.hour_hud().play_banner(pair[1])
	assert_true(hud.hour_hud().is_banner_visible())
	hud._on_offer_opened([], false)
	assert_false(hud.hour_hud().is_banner_visible(), "Regra: a oferta abre por cima, a faixa não aparece por baixo das cartas.")
	assert_false(hud.hour_hud().is_processing())
	assert_true(hud.hour_hud().is_line_visible(), "Regra: a linha pequena da Hora fica (é a lembrança fixa).")
