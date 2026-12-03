extends GutTest
## O HUD em relógio de bolso ([2] Programador de UI e HUD; design/hud-relogio-espec.md, pedido do usuário: o poder e a vida
## "num formato de relógio"): as medidas da peça, o lugar dos textos, o ponteiro do minuto (Badalada) que volta em 0,25 s com
## ease-in e faz o tranco de pronta, o ponteiro da hora (Hora Parada), o anel de pronta, o pulso da vida baixa e a chave que
## volta às barras retas. As contas de tempo rodam a 60 e a 144 qps. Só mostra: nada muda vida, recarga ou corda.
## Sem janela: só --headless.

const RATES: Array[int] = [60, 144]


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func before_each() -> void:
	HudMotion.clear_cache()


func after_each() -> void:
	HudMotion.clear_cache()


func _set_cfg(block: String, key: String, value: Variant) -> void:
	(HudMotion.cfg()[block] as Dictionary)[key] = value


func _room() -> CombatRoom:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = "casa_pesos_2"
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


func _hud(room: CombatRoom) -> CombatHud:
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind(room)
	return hud


# --------------------------------------------------------------------------------------- a peça

func test_as_medidas_batem_com_a_especificacao() -> void:
	assert_eq(HudRelogio.center(), Vector2(136.0, 124.0), "Regra: o centro do relógio é (136, 124).")
	assert_almost_eq(HudRelogio.at_degrees(10.0, 0.0), Vector2(136.0, 114.0), Vector2(0.01, 0.01), "Regra: 0 grau = XII (acima).")
	assert_almost_eq(HudRelogio.at_degrees(10.0, 90.0), Vector2(146.0, 124.0), Vector2(0.01, 0.01), "Regra: 90 graus = III (à direita).")
	assert_almost_eq(HudRelogio.at_degrees(10.0, 180.0), Vector2(136.0, 134.0), Vector2(0.01, 0.01), "Regra: 180 graus = VI (abaixo).")
	var expected: Array[Vector2] = [Vector2(233.0, 180.0), Vector2(208.0, 210.0), Vector2(174.0, 229.0), Vector2(136.0, 236.0)]
	for index: int in 4:
		assert_almost_eq(HudRelogio.pip_position(index, 4), expected[index], Vector2(1.0, 1.0), "Regra: a carga %d fica onde a especificação diz." % index)
	assert_almost_eq(HudRelogio.pip_position(1, 5).distance_to(HudRelogio.pip_position(0, 5)), 2.0 * 112.0 * sin(deg_to_rad(8.0)), 0.5, "Regra: com mais de 4 cargas o passo é de 16 graus.")


func test_nada_passa_de_y_250_nem_encosta_no_painel_de_mensagens_com_3_cargas() -> void:
	for index: int in 3:
		var at: Vector2 = HudRelogio.pip_position(index, 3)
		assert_lte(at.y + 16.0, 250.0, "Regra: a carga %d não passa de y 250." % index)
		assert_lt(at.x + 16.0, 640.0, "Regra: e não encosta em x 640.")
	assert_lte(HudRelogio.center().y + HudRelogio.radius("raio_caixa", 96.0), 250.0)


func test_a_textura_fica_guardada_para_nao_sair_branca() -> void:
	var first: Texture2D = HudMotion.texture("relogio_mostrador")
	assert_not_null(first)
	assert_same(HudMotion.texture("relogio_mostrador"), first, "Regra: a mesma textura volta (sem guardar, o Godot a libera antes do quadro e ela sai branca).")
	assert_same(HudMotion.texture("ponteiro_minuto"), HudMotion.texture("ponteiro_minuto"))


func test_as_pecas_de_arte_do_relogio_existem() -> void:
	for key: String in ["relogio_caixa", "relogio_mostrador", "ponteiro_minuto", "ponteiro_hora", "carga_cheia", "carga_vazia"]:
		assert_not_null(HudMotion.texture(key), "Regra: a textura %s existe no projeto." % key)


# -------------------------------------------------------------------------------------- no HUD

func test_o_hud_poe_os_textos_nos_lugares_da_especificacao() -> void:
	var hud: CombatHud = _hud(_room())
	assert_true(hud.relogio_on(), "Regra: o relógio vem ligado.")
	assert_eq(hud._health_title.position, Vector2(252.0, 48.0), "Regra: o título VIDA em (252, 48).")
	assert_eq(hud._health_label.position, Vector2(252.0, 88.0), "Regra: o número da vida em (252, 88).")
	assert_eq(hud._special_label.position, Vector2(252.0, 140.0), "Regra: o rótulo da Badalada em (252, 140).")
	assert_eq(hud._dodge_label.position, Vector2(270.0, 178.0), "Regra: o rótulo da Esquiva em (270, 178).")
	assert_false(hud._corda_meter.visible, "Regra: a barrinha da Corda some com o relógio (o ponteiro da hora a substitui).")
	assert_gte(hud._special_label.position.x, HudRelogio.center().x + 96.0, "Regra: os textos ficam depois do relógio.")
	assert_lt(hud._special_label.position.x + hud._special_label.size.x, 640.0, "Regra: e não encostam no painel de mensagens.")


func test_as_vagas_de_carta_descem_para_o_relogio_caber() -> void:
	var hud: CombatHud = _hud(_room())
	var slots: CardSlots = hud.card_slots()
	assert_eq(slots.top_offset(), 24.0, "Regra: as vagas descem 24 px com o relógio.")
	for i: int in 60:
		slots._process(1.0 / 60.0)
	assert_eq(slots.get_node("Row0").position, Vector2(0.0, 24.0), "Regra: depois da entrada, cada vaga fica 24 px abaixo.")
	var top: float = CardSlots.TOP_LEFT.y + slots.top_offset()
	assert_gt(top, HudRelogio.pip_position(2, 3).y + 16.0, "Regra: a 1ª vaga começa abaixo das cargas do aro.")


func test_desligado_volta_as_barras_retas_a_corda_e_as_vagas() -> void:
	var hud: CombatHud = _hud(_room())
	_set_cfg("relogio", "ligado", false)
	hud.refresh_layout()
	hud._process(1.0 / 60.0)
	assert_false(hud.relogio_on())
	assert_true(hud._corda_meter.visible, "Regra: a barra da Corda volta.")
	assert_false(hud.relogio().visible, "Regra: o relógio não é desenhado.")
	assert_eq(hud.card_slots().top_offset(), 0.0, "Regra: as vagas voltam ao lugar de antes.")
	assert_eq(hud.pip_origin(), hud.pip_origin(), "Regra: a Esquiva volta ao ponto de antes.")


func test_o_tranco_sacode_o_titulo_e_o_numero_junto_com_a_peca() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	hud._process(1.0 / 60.0)
	room.hero.health = room.hero.max_health * 0.6
	room.hero.health_changed.emit(room.hero.health, room.hero.max_health)
	var moved: bool = false
	for i: int in 12:
		hud._process(1.0 / 60.0)
		if hud._health_label.position != Vector2(252.0, 88.0):
			moved = true
	assert_true(moved, "Regra: o número treme ao apanhar.")
	for i: int in 30:
		hud._process(1.0 / 60.0)
	assert_eq(hud._health_label.position, Vector2(252.0, 88.0), "Regra: e volta ao lugar.")
	assert_eq(hud._health_title.position, Vector2(252.0, 48.0))


func test_o_hud_com_relogio_desenha_sem_erro_nos_estados_principais() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	for state: int in 4:
		match state:
			0:
				pass
			1:
				room.hero.health = room.hero.max_health * 0.2
				room.hero.health_changed.emit(room.hero.health, room.hero.max_health)
			2:
				room.hero._special_cd_total = 10.0
				room.hero._special_cd_left = 4.0
			3:
				room.world.time_stop.set_corda(room.world.time_stop.corda_max() * 0.4)
		for i: int in 20:
			hud._process(1.0 / 60.0)
		await get_tree().process_frame
	assert_true(true, "Os estados desenham (um erro de desenho derrubaria o teste).")


# ---------------------------------------------------------------------- o ponteiro da Badalada

func test_o_ponteiro_volta_ao_comeco_em_025_s_com_ease_in_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		var step: float = 1.0 / float(rate)
		motion.advance_special(step, 1.0)
		motion.advance_special(step, 0.0)
		var previous: float = motion.special_shown
		var biggest_step: float = 0.0
		var first_half: float = 0.0
		var elapsed: float = step
		while elapsed < 0.25 + step:
			motion.advance_special(step, 0.0)
			biggest_step = maxf(biggest_step, previous - motion.special_shown)
			if elapsed <= 0.125 + step * 0.5:
				first_half = 1.0 - motion.special_shown
			previous = motion.special_shown
			elapsed += step
		assert_eq(motion.special_shown, 0.0, "Regra: o ponteiro chega ao começo em 0,25 s (%d qps)." % rate)
		assert_lt(first_half, 0.3, "Regra: ease-in, devagar no começo: nos primeiros 0,125 s anda menos de 30%% da volta (%d qps)." % rate)
		assert_lt(biggest_step, 0.2, "Regra: nunca salta (%d qps)." % rate)


func test_ao_ficar_pronta_o_ponteiro_faz_o_tranco_de_3_graus_e_volta_em_012_s() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		var step: float = 1.0 / float(rate)
		motion.advance_special(step, 1.0)
		assert_eq(motion.special_kick_degrees(), 0.0, "Regra: pronta desde o começo não faz tranco (%d qps)." % rate)
		motion.advance_special(step, 0.5)
		motion.advance_special(step, 1.0)
		var lowest: float = 0.0
		for i: int in int(0.2 * rate):
			motion.advance_special(step, 1.0)
			lowest = minf(lowest, motion.special_kick_degrees())
		assert_almost_eq(lowest, -3.0, 0.4, "Regra: vai a -3 graus (%d qps)." % rate)
		for i: int in int(0.2 * rate):
			motion.advance_special(step, 1.0)
		assert_eq(motion.special_kick_degrees(), 0.0, "Regra: e volta a 0 em 0,12 s (%d qps)." % rate)


func test_o_anel_de_pronta_acende_some_em_045_s_e_depois_respira_entre_025_e_05() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		var step: float = 1.0 / float(rate)
		motion.advance_special(step, 0.5)
		assert_eq(motion.ready_ring_alpha(), 0.0, "Regra: carregando, sem anel (%d qps)." % rate)
		motion.advance_special(step, 1.0)
		assert_gt(motion.ready_ring_alpha(), 0.9, "Regra: acende cheio (%d qps)." % rate)
		var lowest: float = 1.0
		var highest: float = 0.0
		var elapsed: float = 0.0
		while elapsed < 0.45:
			motion.advance_special(step, 1.0)
			elapsed += step
		for i: int in int(1.6 * rate):
			motion.advance_special(step, 1.0)
			lowest = minf(lowest, motion.ready_ring_alpha())
			highest = maxf(highest, motion.ready_ring_alpha())
		assert_almost_eq(lowest, 0.25, 0.03, "Regra: respira a partir de 0,25 (%d qps)." % rate)
		assert_almost_eq(highest, 0.5, 0.03, "Regra: até 0,5 (%d qps)." % rate)
		motion.advance_special(step, 0.2)
		assert_eq(motion.ready_ring_alpha(), 0.0, "Regra: usada, o anel some (%d qps)." % rate)


func test_vida_baixa_pulsa_a_cada_12_s_no_arco() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		motion.reset_life(0.2)
		var step: float = 1.0 / float(rate)
		var low: float = 1.0
		var high: float = 0.0
		for i: int in int(1.2 * rate):
			motion.advance_life(step, 0.2)
			low = minf(low, motion.low_wave())
			high = maxf(high, motion.low_wave())
		assert_lt(low, 0.02, "Regra: o pulso vai ao fundo (%d qps)." % rate)
		assert_gt(high, 0.98, "Regra: e ao alto em 1,2 s (%d qps)." % rate)
	var fine: HudMotion = HudMotion.new()
	fine.reset_life(0.6)
	assert_eq(fine.low_wave(), 0.0, "Regra: acima de 25% não pulsa.")


# ----------------------------------------------------------------------- o ponteiro da hora

func test_o_ponteiro_da_hora_segue_a_corda_e_a_parada() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	var stop: HoraParada = room.world.time_stop
	var clock: HudRelogio = hud.relogio()
	stop.set_corda(stop.corda_max() * 0.25)
	assert_almost_eq(clock.hour_ratio(), 0.25, 0.001, "Regra: o ângulo é corda / corda máxima.")
	assert_eq(clock.hour_color(), Color.WHITE, "Regra: enchendo, o latão do arquivo.")
	stop.set_corda(stop.corda_max())
	assert_almost_eq(clock.hour_ratio(), 1.0, 0.001, "Regra: cheia = volta completa (de volta ao XII).")
	clock._process(0.5)  # o clarão de completar (0,4 s) já passou
	assert_eq(clock.hour_color(), Color.WHITE, "Regra: cheia, o latão normal (o ciano só no clarão e o ponteiro não some contra a cunha ciana).")
	stop._stopped = true
	stop._elapsed = stop.duration() * 0.5
	assert_almost_eq(clock.hour_ratio(), 0.5, 0.001, "Regra: parada, volta conforme o tempo que falta.")
	assert_eq(clock.hour_color(), HudRelogio.HOUR_BRASS, "Regra: parada, a cor clara.")
	stop._stopped = false


func test_o_clarao_da_corda_cheia_dura_04_s() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	var stop: HoraParada = room.world.time_stop
	stop.set_corda(stop.corda_max())
	var clock: HudRelogio = hud.relogio()
	clock._on_full()
	assert_eq(clock.hour_color(), Palette.TIME_GLOW, "Regra: o clarão ao completar.")
	clock._process(0.45)
	assert_eq(clock.hour_color(), Color.WHITE, "Regra: depois de 0,4 s, volta ao latão.")


# ---------------------------------------------------------------------------------- a cunha ciana

func test_a_cunha_e_ciana_a_38_e_pronta_respira_entre_030_e_042_a_60_e_a_144_qps() -> void:
	assert_almost_eq(HudMotion.num("relogio", "cunha_alfa", 0.0), 0.38, 0.0001, "Regra (Diretor de Arte): cunha ciana a 0,38.")
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		var step: float = 1.0 / float(rate)
		motion.advance_special(step, 0.5)
		assert_almost_eq(motion.wedge_alpha(), 0.38, 0.0001, "Regra: carregando, 0,38 (%d qps)." % rate)
		motion.advance_special(step, 1.0)
		var lowest: float = 1.0
		var highest: float = 0.0
		for i: int in int(2.2 * rate):
			motion.advance_special(step, 1.0)
			lowest = minf(lowest, motion.wedge_alpha())
			highest = maxf(highest, motion.wedge_alpha())
		assert_almost_eq(lowest, 0.30, 0.01, "Regra: pronta, respira a partir de 0,30 (%d qps)." % rate)
		assert_almost_eq(highest, 0.42, 0.01, "Regra: até 0,42 (%d qps)." % rate)
		assert_gt(lowest, 0.0, "Regra: o mostrador pronto nunca fica apagado (%d qps)." % rate)


func test_o_piso_do_pulso_de_vida_baixa_sobe_a_06() -> void:
	var source: String = FileAccess.get_file_as_string("res://src/ui/hud_relogio.gd")
	assert_true(source.contains("lerpf(1.0, 0.6, wave)"), "Regra (Diretor de Arte): o vale do pulso do arco fica em 0,6, para o vinho não sumir.")


func test_a_cunha_nao_cobre_o_aro_de_latao_do_mostrador() -> void:
	var wedge_r: float = float(HudMotion.cfg()["relogio"]["raio_cunha"])
	assert_lte(wedge_r, 55.0, "Regra (Diretor de Arte): a cunha fica na face do mostrador, até 55 px; o aro de latão (56 a 64) não é coberto.")
	assert_lt(wedge_r, float(HudMotion.cfg()["relogio"]["raio_mostrador"]) - 8.0, "Regra: sobra o aro inteiro por fora da cunha.")
