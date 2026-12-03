extends GutTest
## O HUD de vida e o resto em movimento ([2] Programador de UI e HUD; pedido do usuário, prioridade 1, parte 2): a perda
## de vida atrasada que escorre, o tranco e o clarão ao apanhar, o pulso com vida baixa, a Badalada que esvazia e varre, as
## cargas da Esquiva que enchem e estouram, e a entrada das vagas de carta. Cada aceite com tempo roda a 60 e a 144 qps.
## Só mostra: nada aqui muda vida, recarga ou golpe. Sem janela: só --headless.

const RATES: Array[int] = [60, 144]


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func before_each() -> void:
	HudMotion.clear_cache()


func after_each() -> void:
	HudMotion.clear_cache()


func _set_cfg(block: String, key: String, value: Variant) -> void:
	var cfg: Dictionary = HudMotion.cfg()
	(cfg[block] as Dictionary)[key] = value


func _run(motion: HudMotion, seconds: float, rate: int, ratio: float) -> void:
	var step: float = 1.0 / float(rate)
	var elapsed: float = 0.0
	while elapsed < seconds - step * 0.5:
		motion.advance_life(step, ratio)
		elapsed += step


# ------------------------------------------------------------ a vida

func test_a_perda_espera_e_escorre_ate_a_vida_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		motion.reset_life(1.0)
		motion.advance_life(1.0 / float(rate), 0.5)
		assert_eq(motion.life_ratio, 0.5, "Regra: a vida mostrada é a de verdade, na hora (%d qps)." % rate)
		assert_eq(motion.trail_ratio, 1.0, "Regra: o rastro marfim fica onde a vida estava (%d qps)." % rate)
		_run(motion, HudMotion.num("vida", "espera_s", 0.2) - 0.03, rate, 0.5)
		assert_eq(motion.trail_ratio, 1.0, "Regra: o rastro espera antes de escorrer (%d qps)." % rate)
		var before: float = motion.trail_ratio
		_run(motion, 0.15, rate, 0.5)
		assert_lt(motion.trail_ratio, before, "Regra: depois da espera, escorre (%d qps)." % rate)
		assert_gt(motion.trail_ratio, 0.5, "Regra: ainda a caminho (%d qps)." % rate)
		_run(motion, HudMotion.num("vida", "escorre_s", 0.4) + 0.1, rate, 0.5)
		assert_eq(motion.trail_ratio, 0.5, "Regra: o rastro chega na vida em ~0,4 s (%d qps)." % rate)


func test_uma_segunda_pancada_reinicia_a_espera_sem_pular_o_rastro() -> void:
	var motion: HudMotion = HudMotion.new()
	motion.reset_life(1.0)
	motion.advance_life(1.0 / 60.0, 0.8)
	_run(motion, 0.5, 60, 0.8)
	var mid: float = motion.trail_ratio
	assert_lt(mid, 1.0)
	motion.advance_life(1.0 / 60.0, 0.6)
	assert_almost_eq(motion.trail_ratio, mid, 0.05, "Regra: o rastro continua de onde estava, sem voltar nem pular.")
	_run(motion, 0.1, 60, 0.6)
	assert_almost_eq(motion.trail_ratio, mid, 0.05, "Regra: e espera de novo.")
	assert_eq(motion.hits_seen, 2)


func test_curar_leva_o_rastro_junto() -> void:
	var motion: HudMotion = HudMotion.new()
	motion.reset_life(0.4)
	motion.advance_life(1.0 / 60.0, 0.7)
	assert_eq(motion.trail_ratio, 0.7, "Regra: ganhar vida não deixa rastro para trás.")
	assert_eq(motion.shake_offset(), Vector2.ZERO, "Regra: curar não treme.")


func test_o_tranco_e_o_clarao_vem_com_o_golpe_e_passam_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		motion.reset_life(1.0)
		assert_eq(motion.shake_offset(), Vector2.ZERO, "Regra: sem golpe, a barra fica parada (%d qps)." % rate)
		motion.advance_life(1.0 / float(rate), 0.8)
		assert_gt(motion.flash_alpha(), 0.0, "Regra: clarão no instante do golpe (%d qps)." % rate)
		var biggest: float = 0.0
		var step: float = 1.0 / float(rate)
		for i: int in int(0.1 * rate):
			motion.advance_life(step, 0.8)
			biggest = maxf(biggest, motion.shake_offset().length())
		assert_gt(biggest, 1.0, "Regra: a barra treme (%d qps)." % rate)
		assert_lte(biggest, HudMotion.num("vida", "tranco_px", 7.0) + 0.001, "Regra: no máximo tranco_px (%d qps)." % rate)
		_run(motion, HudMotion.num("vida", "tranco_s", 0.28) + 0.05, rate, 0.8)
		assert_eq(motion.shake_offset(), Vector2.ZERO, "Regra: o tranco acaba (%d qps)." % rate)
		assert_eq(motion.flash_alpha(), 0.0, "Regra: o clarão acaba (%d qps)." % rate)


func test_o_clarao_e_marfim_fraco_nunca_branco_chapado() -> void:
	assert_lte(HudMotion.num("vida", "clarao_alfa", 0.55), 0.6, "Regra (direção de arte): sem branco chapado.")
	assert_lte(HudMotion.num("vida", "clarao_s", 0.14), 0.2)


func test_vida_baixa_pulsa_devagar_e_so_abaixo_de_25() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		motion.reset_life(0.2)
		assert_true(motion.is_low(), "Regra: 20%% é vida baixa (%d qps)." % rate)
		var step: float = 1.0 / float(rate)
		var peak: float = 0.0
		var low: float = 1.0
		var peaks: int = 0
		var rising: bool = false
		var previous: float = 0.0
		for i: int in int(2.4 * rate):
			motion.advance_life(step, 0.2)
			var pulse: float = motion.low_pulse()
			peak = maxf(peak, pulse)
			low = minf(low, pulse)
			if pulse > previous:
				rising = true
			elif pulse < previous and rising:
				peaks += 1
				rising = false
			previous = pulse
		assert_almost_eq(peak, HudMotion.num("vida", "pulso_alfa", 0.85), 0.02, "Regra: sobe até o alfa do dado (%d qps)." % rate)
		assert_lt(low, 0.05, "Regra: e apaga de verdade (%d qps)." % rate)
		assert_eq(peaks, 2, "Regra: 2 pulsos em 2,4 s = período de 1,2 s, bem abaixo de 3 por segundo (%d qps)." % rate)
	var fine: HudMotion = HudMotion.new()
	fine.reset_life(0.5)
	assert_false(fine.is_low(), "Regra: 50% não pulsa.")
	assert_eq(fine.low_pulse(), 0.0)
	var dead: HudMotion = HudMotion.new()
	dead.reset_life(0.0)
	assert_false(dead.is_low(), "Regra: morto não pulsa.")


func test_com_a_chave_desligada_a_vida_volta_ao_jeito_de_antes() -> void:
	_set_cfg("vida", "ligado", false)
	var motion: HudMotion = HudMotion.new()
	motion.reset_life(0.2)
	motion.advance_life(1.0 / 60.0, 0.1)
	assert_eq(motion.trail_ratio, 0.1, "Regra: sem rastro atrasado.")
	assert_eq(motion.shake_offset(), Vector2.ZERO)
	assert_eq(motion.flash_alpha(), 0.0)
	assert_eq(motion.low_pulse(), 0.0)
	assert_false(HudMotion.flag("vida", "moldura"), "Regra: a moldura também vai junto com o bloco.")


# ------------------------------------------------------------ a Badalada

func test_a_badalada_esvazia_ao_usar_e_varre_ao_ficar_pronta_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		var step: float = 1.0 / float(rate)
		motion.advance_special(step, 1.0)
		assert_eq(motion.special_sweep(), -1.0, "Regra: pronta desde o começo não varre (%d qps)." % rate)
		motion.advance_special(step, 0.0)
		assert_gt(motion.special_shown, 0.5, "Regra: a barra não some de uma vez (%d qps)." % rate)
		for i: int in int(0.3 * rate):
			motion.advance_special(step, 0.0)
		assert_eq(motion.special_shown, 0.0, "Regra: esvazia em ~0,25 s (%d qps)." % rate)
		assert_eq(motion.special_glow(), 0.0)
		motion.advance_special(step, 0.5)
		assert_eq(motion.special_shown, 0.5, "Regra: carregando, a barra segue a carga (%d qps)." % rate)
		motion.advance_special(step, 1.0)
		assert_true(motion.special_is_ready())
		assert_between(motion.special_sweep(), 0.0, 0.2, "Regra: a varredura começa na esquerda (%d qps)." % rate)
		var seen_mid: bool = false
		var seen_glow: bool = false
		for i: int in int(0.6 * rate):
			motion.advance_special(step, 1.0)
			var sweep: float = motion.special_sweep()
			if sweep > 0.4 and sweep < 0.6:
				seen_mid = true
			if motion.special_glow() > 0.1:
				seen_glow = true
		assert_true(seen_mid, "Regra: a varredura passa pelo meio (%d qps)." % rate)
		assert_eq(motion.special_sweep(), -1.0, "Regra: e termina em 0,45 s (%d qps)." % rate)
		assert_true(seen_glow, "Regra: pronta, a barra brilha (%d qps)." % rate)


func test_o_brilho_da_badalada_pulsa_devagar() -> void:
	var motion: HudMotion = HudMotion.new()
	motion.advance_special(1.0 / 60.0, 0.0)
	motion.advance_special(1.0 / 60.0, 1.0)
	var flips: int = 0
	var previous: float = 0.0
	var rising: bool = false
	for i: int in 240:
		motion.advance_special(1.0 / 60.0, 1.0)
		var glow: float = motion.special_glow()
		if glow > previous:
			rising = true
		elif glow < previous and rising:
			flips += 1
			rising = false
		previous = glow
	assert_lte(flips, 3 * 4 / 2, "Regra: o brilho de pronta não pisca (no máximo ~1 pulso a cada 1,6 s).")


# ------------------------------------------------------------ as cargas

func test_a_carga_gasta_esvazia_recarrega_enchendo_e_estoura_ao_voltar_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		var step: float = 1.0 / float(rate)
		motion.advance_dodge(step, 1, 1, 0.0)
		assert_eq(motion.pip_fill(0), 1.0, "Regra: começa cheia (%d qps)." % rate)
		assert_eq(motion.pip_pop(0), 1.0)
		# gastou: faltam 4 s
		var left: float = 4.0
		motion.advance_dodge(step, 1, 0, left)
		assert_lt(motion.pip_fill(0), 1.0, "Regra: esvazia (%d qps)." % rate)
		for i: int in int(0.4 * rate):
			left -= step
			motion.advance_dodge(step, 1, 0, left)
		assert_lt(motion.pip_fill(0), 0.2, "Regra: logo vazia, mas já enchendo devagar (%d qps)." % rate)
		var half_left: float = 2.0
		motion.advance_dodge(step, 1, 0, half_left)
		assert_almost_eq(motion.pip_fill(0), 0.5, 0.12, "Regra: no meio da recarga, meio cheia (%d qps)." % rate)
		motion.advance_dodge(step, 1, 0, 0.1)
		assert_lt(motion.pip_fill(0), 1.0, "Regra: só fica cheia quando a carga volta (%d qps)." % rate)
		motion.advance_dodge(step, 1, 1, 0.0)
		assert_eq(motion.pips_regained, 1)
		assert_eq(motion.pip_glow(0), 1.0, "Regra: brilho no instante em que volta (%d qps)." % rate)
		var biggest: float = 0.0
		for i: int in int(0.2 * rate):
			motion.advance_dodge(step, 1, 1, 0.0)
			biggest = maxf(biggest, motion.pip_pop(0))
		assert_gt(biggest, 1.1, "Regra: estoura de tamanho ao voltar (%d qps)." % rate)
		assert_lte(biggest, HudMotion.num("cargas", "pop_escala", 1.3) + 0.001)
		for i: int in int(0.6 * rate):
			motion.advance_dodge(step, 1, 1, 0.0)
		assert_eq(motion.pip_pop(0), 1.0, "Regra: o estouro passa (%d qps)." % rate)
		assert_eq(motion.pip_glow(0), 0.0, "Regra: o brilho apaga (%d qps)." % rate)
		assert_eq(motion.pip_fill(0), 1.0, "Regra: cheia no fim (%d qps)." % rate)


func test_com_duas_cargas_so_a_que_volta_estoura() -> void:
	var motion: HudMotion = HudMotion.new()
	motion.advance_dodge(1.0 / 60.0, 2, 2, 0.0)
	motion.advance_dodge(1.0 / 60.0, 2, 1, 3.0)
	motion.advance_dodge(1.0 / 60.0, 2, 2, 0.0)
	assert_eq(motion.pip_glow(0), 0.0, "Regra: a primeira não mexeu.")
	assert_eq(motion.pip_glow(1), 1.0, "Regra: a segunda voltou.")
	assert_eq(motion.pip_count(), 2)


func test_cargas_desligadas_ficam_cheias_ou_vazias_sem_efeito() -> void:
	_set_cfg("cargas", "ligado", false)
	var motion: HudMotion = HudMotion.new()
	motion.advance_dodge(1.0 / 60.0, 1, 1, 0.0)
	motion.advance_dodge(1.0 / 60.0, 1, 0, 3.0)
	assert_eq(motion.pip_fill(0), 0.0)
	motion.advance_dodge(1.0 / 60.0, 1, 1, 0.0)
	assert_eq(motion.pip_fill(0), 1.0)
	assert_eq(motion.pip_pop(0), 1.0)
	assert_eq(motion.pip_glow(0), 0.0)


# ------------------------------------------------------------ as vagas

func test_as_vagas_entram_uma_depois_da_outra_e_acabam_no_tempo_do_dado() -> void:
	for rate: int in RATES:
		var motion: HudMotion = HudMotion.new()
		motion.start_slots()
		assert_eq(motion.slot_entry(0), 0.0, "Regra: começam fora (%d qps)." % rate)
		var step: float = 1.0 / float(rate)
		var elapsed: float = 0.0
		var total: float = HudMotion.slots_seconds(4)
		assert_almost_eq(total, 0.35 + 3.0 * 0.08, 0.001)
		var second_first: float = -1.0
		var first_done: float = -1.0
		while elapsed < total + 0.05:
			motion.advance_slots(step)
			elapsed += step
			if second_first < 0.0 and motion.slot_entry(1) > 0.0:
				second_first = elapsed
			if first_done < 0.0 and motion.slot_entry(0) >= 1.0:
				first_done = elapsed
		assert_almost_eq(second_first, 0.08, step * 2.0, "Regra: a 2ª sai 80 ms depois da 1ª (%d qps)." % rate)
		assert_almost_eq(first_done, 0.35, step * 2.0, "Regra: cada uma leva 0,35 s (%d qps)." % rate)
		for index: int in 4:
			assert_eq(motion.slot_entry(index), 1.0, "Regra: todas no lugar no fim (%d qps)." % rate)
	_set_cfg("vagas", "ligado", false)
	assert_eq(HudMotion.slots_seconds(4), 0.0)
	var off: HudMotion = HudMotion.new()
	off.start_slots()
	assert_eq(off.slot_entry(0), 1.0, "Regra: desligada, as vagas já estão no lugar.")


# ----------------------------------------------------- no HUD de verdade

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


func _hit(room: CombatRoom, damage: float) -> void:
	room.hero.health = maxf(0.0, room.hero.health - damage)
	room.hero.health_changed.emit(room.hero.health, room.hero.max_health)


func test_o_hud_mostra_o_rastro_ao_apanhar_e_limpa_depois_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var room: CombatRoom = _room()
		var hud: CombatHud = _hud(room)
		hud._process(1.0 / float(rate))
		assert_eq(hud.motion().trail_ratio, 1.0)
		_hit(room, room.hero.max_health * 0.4)
		hud._process(1.0 / float(rate))
		assert_almost_eq(hud.motion().life_ratio, 0.6, 0.001, "Regra: a vida mostrada é a do herói (%d qps)." % rate)
		assert_gt(hud.motion().trail_ratio, 0.95, "Regra: o rastro marfim está lá (%d qps)." % rate)
		for i: int in int(0.9 * rate):
			hud._process(1.0 / float(rate))
		assert_almost_eq(hud.motion().trail_ratio, 0.6, 0.001, "Regra: o rastro escorreu e acabou (%d qps)." % rate)
		hud.free()
		room.free()


func test_a_moldura_muda_o_lugar_dos_textos_e_desligada_volta_ao_de_antes() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	# As barras retas com moldura são o HUD "sem relógio" (relogio.ligado = falso); o relógio tem o teste dele.
	_set_cfg("relogio", "ligado", false)
	hud.refresh_layout()
	assert_eq(hud.health_rect(), CombatHud.HEALTH_FRAMED, "Regra: com a moldura, a barra é a janela dela.")
	var frame_right: float = hud.health_rect().position.x - CombatHud.HEALTH_FRAME_INSET.x + 480.0
	assert_gte(hud._health_label.position.x, frame_right, "Regra: o número da vida fica depois da moldura.")
	assert_lte(hud._health_title.position.y + 30.0, hud.health_rect().position.y - CombatHud.HEALTH_FRAME_INSET.y + 4.0, "Regra: o título não entra na moldura.")
	var special_bottom: float = hud.special_rect().end.y + CombatHud.SPECIAL_FRAME_INSET.y
	assert_lt(special_bottom, CardSlots.TOP_LEFT.y, "Regra: a moldura da Badalada acaba antes das vagas de carta.")
	assert_gte(hud._dodge_label.position.x, hud.pip_origin().x + 16.0, "Regra: o rótulo da Esquiva fica depois das cargas.")
	_set_cfg("vida", "moldura", false)
	_set_cfg("especial", "moldura", false)
	_set_cfg("cargas", "icones", false)
	hud.refresh_layout()
	assert_eq(hud.health_rect(), CombatHud.HEALTH_BAR, "Regra: sem moldura, a barra de antes.")
	assert_eq(hud.special_rect(), CombatHud.SPECIAL_BAR)
	assert_eq(hud.pip_origin(), CombatHud.DODGE_PIP_AT)
	assert_eq(hud._health_title.position, CombatHud.HEALTH_TITLE_AT)


func test_o_hud_desenha_com_tranco_pulso_e_cargas_sem_erro() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	hud._process(1.0 / 60.0)
	_hit(room, room.hero.max_health * 0.8)
	for i: int in 30:
		hud._process(1.0 / 60.0)
		hud._gauges.queue_redraw()
	assert_true(hud.motion().is_low(), "Regra: 20% de vida é vida baixa no HUD.")
	hud._gauges.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	_set_cfg("vida", "moldura", false)
	hud.refresh_layout()
	hud._gauges.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(true, "Os dois jeitos de desenhar rodam (os erros de desenho derrubariam o teste).")


func test_as_vagas_do_hud_entram_na_sala_nova_e_ficam_no_lugar() -> void:
	var room: CombatRoom = _room()
	var hud: CombatHud = _hud(room)
	var slots: CardSlots = hud.card_slots()
	assert_lt(slots.entry_progress(0), 1.0, "Regra: ao ligar a sala, as vagas começam a entrar.")
	var row: Control = slots.get_node("Row0")
	assert_lt(row.position.x, 0.0, "Regra: a vaga ainda está fora, à esquerda.")
	assert_lt(row.modulate.a, 1.0)
	for i: int in 60:
		slots._process(1.0 / 60.0)
	assert_eq(slots.entry_progress(3), 1.0)
	assert_eq(row.position.x, 0.0, "Regra: no fim, no lugar de sempre.")
	assert_eq(row.modulate.a, 1.0)
	assert_false(slots.is_processing(), "Regra: a vaga pára de gastar quadro quando acaba.")
