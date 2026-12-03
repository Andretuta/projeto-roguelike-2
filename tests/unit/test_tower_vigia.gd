extends GutTest
## A torre com o Vigia (L6, 01/12/2026), sem janela:
##   (a) a torre padrão e a variante "vigia" têm os mesmos 7 andares (corte do jam, 02/12: 6 salas + Vigia) e o 7º é o mostrador_iv;
##   (b) a sala do chefe põe "boss" nas stats; as outras não;
##   (c) o sorteio de golpes do Vigia vem do fluxo da tentativa (mesma semente, mesma luta);
##   (d) o fim da torre espera "final_delay" (a 60 e a 144 qps) e um novo start() cancela a espera;
##   (e) a tela final com o Vigia usa a frase da quarta hora.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const FINAL_DELAY: float = 3.0


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _room(room_id: String, rng: RandomNumberGenerator = null) -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = room_id
	room.spawn_rng = rng
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


# Passa os quadros até o Vigia nascer (a espera de surgimento dos dados) e devolve o corpo.
func _boss_of(room: CombatRoom) -> Vigia:
	var guard: int = 0
	while guard < 1200:
		room.world.step(1.0 / 60.0)
		room._process(1.0 / 60.0)
		for enemy: Enemy in room.world.enemies:
			if enemy is Vigia:
				return enemy as Vigia
		guard += 1
	return null


func _tower_run(variant: String) -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.tower_name = variant
	run.hero_input_source = FakeInput.new()
	add_child_autofree(run)
	run.set_process(false)
	return run


# Dá a sala do topo por vencida e conta os segundos (no passo dado) até o fim da torre sair.
func _seconds_to_finish(qps: float) -> Dictionary:
	var run: TowerRun = _tower_run("vigia")
	run.start(6)
	var seen: Dictionary = {"count": 0, "boss": false}
	run.run_finished.connect(func(stats: Dictionary) -> void:
		seen["count"] = int(seen["count"]) + 1
		seen["boss"] = bool(stats.get("boss", false)))
	run.room.room_cleared.emit(run.room._stats())
	var before: int = int(seen["count"])
	var step: float = 1.0 / qps
	var elapsed: float = 0.0
	while int(seen["count"]) == 0 and elapsed < FINAL_DELAY * 2.0:
		run._process(step)
		elapsed += step
	return {"before": before, "seconds": elapsed, "step": step, "count": int(seen["count"]), "boss": bool(seen["boss"])}


func test_a_torre_padrao_e_a_variante_vigia_tem_sete_andares_e_terminam_no_vigia() -> void:
	var standard: Array = GameData.tower().get("floors", [])
	var vigia: Array = GameData.tower("vigia").get("floors", [])
	assert_eq(vigia.size(), 7, "Regra: a torre com o Vigia tem 7 andares.")
	assert_eq(vigia[6], "mostrador_iv", "Regra: o 7º andar é a arena do Vigia.")
	assert_eq(vigia, standard, "Regra: a torre padrão é a do Vigia (o Vigia entrou no padrão no corte do jam).")
	assert_eq(standard.slice(0, 6), ["casa_pesos_1", "casa_pesos_2", "casa_pesos_3", "casa_pesos_4", "casa_pesos_5", "casa_pesos_6"], "Regra: as 6 salas antes do Vigia.")
	assert_eq(GameData.tower("vigia").get("shuffle"), GameData.tower().get("shuffle"), "Regra: o sorteio dos andares é o mesmo.")
	var run: TowerRun = _tower_run("vigia")
	run.start(0)
	assert_eq(run.floor_count(), 7, "Regra: o TowerRun lê os 7 andares.")
	assert_true(GameData.has_room("mostrador_iv"), "Regra: a arena existe nos dados.")


func test_a_sala_do_chefe_marca_boss_nas_stats() -> void:
	assert_true(bool(_room("mostrador_iv")._stats().get("boss", false)), "Regra: a arena do Vigia marca boss.")
	assert_false(bool(_room("casa_pesos_1")._stats().get("boss", true)), "Regra: a Casa dos Pesos não marca boss.")


func test_a_semente_da_tentativa_manda_no_sorteio_do_vigia() -> void:
	var first: RandomNumberGenerator = RandomNumberGenerator.new()
	first.seed = 77
	var again: RandomNumberGenerator = RandomNumberGenerator.new()
	again.seed = 77
	var other: RandomNumberGenerator = RandomNumberGenerator.new()
	other.seed = 78
	var boss_a: Vigia = _boss_of(_room("mostrador_iv", first))
	var boss_b: Vigia = _boss_of(_room("mostrador_iv", again))
	var boss_c: Vigia = _boss_of(_room("mostrador_iv", other))
	var boss_default: Vigia = _boss_of(_room("mostrador_iv"))
	assert_not_null(boss_a, "Regra: o Vigia nasce na onda da sala.")
	if boss_a == null or boss_b == null or boss_c == null or boss_default == null:
		return
	assert_eq(boss_a._rng.seed, boss_b._rng.seed, "Regra: a mesma semente repete o sorteio de golpes.")
	assert_ne(boss_a._rng.seed, boss_c._rng.seed, "Regra: outra semente muda o sorteio.")
	assert_ne(boss_a._rng.seed, boss_default._rng.seed, "Regra: com fluxo da tentativa o Vigia sai da semente fixa dos dados.")


func test_o_fim_da_torre_espera_o_atraso_a_60_qps() -> void:
	var result: Dictionary = _seconds_to_finish(60.0)
	assert_eq(int(result["before"]), 0, "Regra: o fim não sai no instante em que o Vigia cai.")
	assert_eq(int(result["count"]), 1, "Regra: o fim sai uma vez só.")
	assert_almost_eq(float(result["seconds"]), FINAL_DELAY, float(result["step"]) + 0.001, "Regra: espera final_delay (3,0 s).")
	assert_true(bool(result["boss"]), "Regra: as stats do fim levam boss.")


func test_o_fim_da_torre_espera_o_atraso_a_144_qps() -> void:
	var result: Dictionary = _seconds_to_finish(144.0)
	assert_eq(int(result["before"]), 0, "Regra: o fim não sai no instante em que o Vigia cai.")
	assert_eq(int(result["count"]), 1, "Regra: o fim sai uma vez só.")
	assert_almost_eq(float(result["seconds"]), FINAL_DELAY, float(result["step"]) + 0.001, "Regra: espera final_delay (3,0 s).")


func test_recomecar_durante_a_espera_cancela_o_fim() -> void:
	var run: TowerRun = _tower_run("vigia")
	run.start(6)
	watch_signals(run)
	run.room.room_cleared.emit(run.room._stats())
	run._process(1.0)
	run.start(0)
	run._process(FINAL_DELAY * 2.0)
	assert_signal_not_emitted(run, "run_finished", "Regra: uma tentativa nova não herda o fim da anterior.")
	clear_signal_watcher()


func test_sala_sem_atraso_fecha_a_torre_na_hora() -> void:
	# A torre do salão (só para teste) termina numa sala sem final_delay: fecha como antes, sem espera.
	var run: TowerRun = _tower_run("salao")
	run.start(GameData.tower("salao").get("floors", []).size() - 1)
	watch_signals(run)
	run.room.room_cleared.emit(run.room._stats())
	assert_signal_emit_count(run, "run_finished", 1, "Regra: a torre sem chefe fecha como antes (sem espera).")
	clear_signal_watcher()


func test_a_tela_final_com_o_vigia_usa_a_frase_da_quarta_hora() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	var label: Label = screens.get(&"_day_label") as Label
	screens.show_final(12)
	var plain: String = label.text
	screens.show_final(12, true)
	var boss: String = label.text
	assert_eq(plain, tr("hist.dia").format({"n": UiFonts.integer(12)}), "Regra: sem o Vigia vale a frase de sempre.")
	assert_eq(boss, tr("fim.dia").format({"n": UiFonts.integer(12)}), "Regra: com o Vigia vale 'A quarta hora passou.'")
	assert_ne(plain, boss, "Regra: as duas frases são diferentes.")


func test_a_tela_final_so_diz_vitoria_quando_o_vigia_cai() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	var title: Label = screens.get(&"_final_label") as Label
	screens.show_final(12)
	var plain: String = title.text
	screens.show_final(12, true)
	var boss: String = title.text
	assert_eq(plain, tr("fim.continua"), "Regra: sem o Vigia o título segue sendo 'Continua.'")
	assert_eq(boss, tr(str(GameData.jam().get("final_title_boss", ""))), "Regra: com o Vigia o título é o da chave final_title_boss.")
	assert_eq(str(GameData.jam().get("final_title_boss", "")), "fim.vitoria", "Regra: a chave da vitória é fim.vitoria.")
	assert_ne(boss, "fim.vitoria", "Regra: a chave fim.vitoria tem texto (não aparece a chave crua).")
	assert_ne(boss, plain, "Regra: a vitória não diz 'Continua.'")
