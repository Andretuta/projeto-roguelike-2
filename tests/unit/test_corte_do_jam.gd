extends GutTest
## O corte do jam (design/corte-do-jam.md, 02/12/2026), só dados + 1 linha de código, sem janela:
##   (a) a torre padrão tem 7 andares (6 salas e o Vigia), troca 2↔3 e 4↔5, e as 4 Horas caem nas posições 2 a 5;
##   (b) as salas novas casa_pesos_5 (atiradores) e casa_pesos_6 (2 elites) herdam o chão, os pilares e os pontos do molde,
##       têm o par_seconds da tabela e o orçamento certo nas duas composições;
##   (c) o Vigia tem 5000 de vida (v3 do GD), entra no andar 7 e o teto do Estalo acompanha (12% = 600);
##   (d) a tela final da vitória usa a chave fim.vitoria (pt e en) e "Jogar de novo" continua funcionando.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const SEEDS: int = 1000
const COST: Dictionary = {"corda_curta": 4, "atirador_ponteiros": 4, "tique": 1}
const ELITE_COST: int = 12
const HOURS: Array[String] = ["cheia", "ligeira", "pesada", "surda"]


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _tower_plan(seed_value: int) -> RunPlan:
	return RunPlan.for_tower(GameData.tower(), seed_value)


func _room_of(room_id: String, variant: int = 0) -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = room_id
	room.wave_variant = variant
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	room.hero.max_health = 100000.0
	room.hero.health = 100000.0
	return room


# Quantos inimigos a onda tem (os que surgem na hora mais a fila).
func _wave_total(room: CombatRoom, wave: int) -> int:
	if wave == 0:
		return room.world.enemies.size()
	var before: int = room.world.enemies.size()
	room._start_wave(wave)
	var total: int = room.world.enemies.size() - before
	for item: Dictionary in room._queue:
		total += int(item["count"])
	room._queue.clear()
	return total


func _budget(waves: Array) -> int:
	var total: int = 0
	for wave: Variant in waves:
		for group: Variant in (wave as Dictionary).get("groups", []):
			var entry: Dictionary = group
			var amount: int = int(entry.get("count", 0))
			if entry.has("positions"):
				amount = (entry["positions"] as Array).size()
			var cost: int = ELITE_COST if str(entry.get("mark", "")) == "corda_dupla" else int(COST.get(str(entry.get("enemy", "")), 0))
			total += amount * cost
	return total


func _count_of(waves: Array, enemy: String, mark: String = "") -> int:
	var total: int = 0
	for wave: Variant in waves:
		for group: Variant in (wave as Dictionary).get("groups", []):
			var entry: Dictionary = group
			if str(entry.get("enemy", "")) == enemy and str(entry.get("mark", "")) == mark:
				total += (entry["positions"] as Array).size() if entry.has("positions") else int(entry.get("count", 0))
	return total


# ------------------------------------------------------------------ (a) a torre

func test_a_torre_padrao_tem_sete_andares_e_o_vigia_no_fim() -> void:
	var tower: Dictionary = GameData.tower()
	assert_eq(tower["floors"], ["casa_pesos_1", "casa_pesos_2", "casa_pesos_3", "casa_pesos_4", "casa_pesos_5", "casa_pesos_6", "mostrador_iv"], "7 andares, o Vigia no 7º")
	var groups: Array = []
	for group: Variant in tower["shuffle"]:
		groups.append((group as Array).map(func(index: Variant) -> int: return int(index)))
	assert_eq(groups, [[1, 2], [3, 4]], "2↔3 e o elite ↔ os atiradores")
	var positions: Array = (tower["hours"]["positions"] as Array).map(func(position: Variant) -> int: return int(position))
	assert_eq(positions, [2, 3, 4, 5], "as 4 Horas nas posições 2 a 5")
	assert_eq(GameData.tower("vigia")["floors"], tower["floors"], "a variante vigia tem a mesma lista (fica para os testes)")


func test_as_quatro_horas_caem_em_toda_tentativa_e_nunca_nos_andares_1_6_e_7() -> void:
	var tower: Dictionary = GameData.tower()
	for seed_value: int in range(1, SEEDS + 1):
		var plan: RunPlan = RunPlan.for_tower(tower, seed_value)
		var seen: Dictionary = {}
		for position: int in plan.floors.size():
			var hour: StringName = plan.hour_at(position)
			if position >= 1 and position <= 4:
				assert_true(HOURS.has(String(hour)), "andar %d tem Hora (semente %d)" % [position + 1, seed_value])
				seen[hour] = true
			else:
				assert_eq(hour, &"", "andar %d nunca tem Hora (semente %d)" % [position + 1, seed_value])
		assert_eq(seen.size(), 4, "as 4 Horas diferentes na tentativa (semente %d)" % seed_value)


func test_as_duas_trocas_saem_entre_45_e_55_por_cento_e_a_mesma_semente_repete() -> void:
	var swapped_first: int = 0
	var swapped_second: int = 0
	for seed_value: int in range(1, SEEDS + 1):
		var plan: RunPlan = _tower_plan(seed_value)
		var again: RunPlan = _tower_plan(seed_value)
		assert_eq(plan.floors, again.floors, "a mesma semente dá a mesma torre (%d)" % seed_value)
		assert_eq(plan.hours, again.hours, "e as mesmas Horas (%d)" % seed_value)
		assert_eq(plan.floors[0], "casa_pesos_1", "a sala 1 abre")
		assert_eq(plan.floors[5], "casa_pesos_6", "a sala 6 é a penúltima")
		assert_eq(plan.floors[6], "mostrador_iv", "o Vigia fecha")
		if plan.floors[1] == "casa_pesos_3":
			swapped_first += 1
		if plan.floors[3] == "casa_pesos_5":
			swapped_second += 1
	assert_between(swapped_first, 450, 550, "2↔3 em ~50%% (saiu %d)" % swapped_first)
	assert_between(swapped_second, 450, 550, "4↔5 em ~50%% (saiu %d)" % swapped_second)


# ------------------------------------------------------------------ (b) as salas novas

func test_as_salas_novas_herdam_o_chao_do_molde_e_tem_o_par_da_tabela() -> void:
	var five: Dictionary = GameData.room("casa_pesos_5")
	var six: Dictionary = GameData.room("casa_pesos_6")
	var three: Dictionary = GameData.room("casa_pesos_3")
	var four: Dictionary = GameData.room("casa_pesos_4")
	for key: String in ["pillars", "spawn_points", "hero_start", "arrival_pad", "scenery"]:
		assert_eq(five[key], three[key], "casa_pesos_5 herda %s da sala 3" % key)
		assert_eq(six[key], four[key], "casa_pesos_6 herda %s da sala 4" % key)
	assert_eq((five["spawn_points"] as Array).size(), 24, "24 pontos de surgimento herdados (sala 5)")
	assert_eq((six["spawn_points"] as Array).size(), 24, "24 pontos de surgimento herdados (sala 6)")
	assert_eq(int(five["floor"]), 5, "a sala 5 é o andar 5")
	assert_eq(int(six["floor"]), 6, "a sala 6 é o andar 6")
	assert_almost_eq(float(five["par_seconds"]), 50.0, 0.001, "par da sala 5 = 50")
	assert_almost_eq(float(six["par_seconds"]), 55.0, 0.001, "par da sala 6 = 55")


func test_o_orcamento_das_salas_novas_e_o_da_tabela_nas_duas_composicoes() -> void:
	for pair: Array in [["casa_pesos_5", 72], ["casa_pesos_6", 74]]:
		var cfg: Dictionary = GameData.room(str(pair[0]))
		assert_eq(RunPlan.variant_count(cfg), 1, "%s tem 1 variante B" % pair[0])
		assert_eq(_budget(RunPlan.waves_for(cfg, 0)), int(pair[1]), "%s composição A: orçamento %d" % [pair[0], pair[1]])
		assert_eq(_budget(RunPlan.waves_for(cfg, 1)), int(pair[1]), "%s composição B: orçamento %d" % [pair[0], pair[1]])
		assert_eq(RunPlan.waves_for(cfg, 1)[0], RunPlan.waves_for(cfg, 0)[0], "%s: a sentinela é a mesma nas duas" % pair[0])


func test_sala_5_e_a_dos_atiradores_e_sala_6_tem_dois_elites() -> void:
	var five: Dictionary = GameData.room("casa_pesos_5")
	var six: Dictionary = GameData.room("casa_pesos_6")
	for variant: int in 2:
		var waves_five: Array = RunPlan.waves_for(five, variant)
		var waves_six: Array = RunPlan.waves_for(six, variant)
		assert_eq(_count_of(waves_five, "atirador_ponteiros"), 6, "sala 5 (variante %d): 6 atiradores no total (1 + 2 + 3)" % variant)
		assert_eq(_count_of(waves_six, "corda_curta", "corda_dupla"), 2, "sala 6 (variante %d): 2 elites" % variant)
	for variant: int in 2:
		assert_eq(RunPlan.waves_for(five, variant).size(), 3, "sala 5: sentinela e 2 ondas")
		assert_eq(RunPlan.waves_for(six, variant).size(), 3, "sala 6: sentinela e 2 ondas")


func test_as_salas_novas_montam_e_cada_onda_tem_o_numero_de_inimigos_da_tabela() -> void:
	# Onda 1 (sentinela) · 2 · 3, composição A, contadas na sala de verdade.
	var expected: Dictionary = {"casa_pesos_5": [3, 12, 12], "casa_pesos_6": [3, 13, 9]}
	for id: String in expected:
		var room: CombatRoom = _room_of(id)
		var want: Array = expected[id]
		for wave: int in 3:
			assert_eq(_wave_total(room, wave), int(want[wave]), "%s onda %d: %d inimigos" % [id, wave + 1, want[wave]])
		assert_eq(room.floor_number, int(GameData.room(id)["floor"]), "%s: o número do andar vem dos dados" % id)
		assert_almost_eq(room.par_seconds(), float(GameData.room(id)["par_seconds"]), 0.001, "%s: o relógio usa o par dos dados" % id)


# ------------------------------------------------------------------ (c) o Vigia

func test_o_vigia_tem_5000_de_vida_e_o_teto_do_estalo_acompanha() -> void:
	var boss: Dictionary = GameData.load_json("res://assets/data/boss_vigia.json")
	var stats: Dictionary = (boss["vigia"] as Dictionary) if boss.has("vigia") else boss
	assert_almost_eq(float(stats["max_health"]), 5000.0, 0.001, "Vigia: vida 5000 (v3 do GD, 02/12)")
	var fraction: float = float((stats["hora_parada"] as Dictionary)["estalo_cap_fraction_of_max_health"])
	assert_almost_eq(fraction * float(stats["max_health"]), 600.0, 0.001, "o teto do Estalo é 12%% da vida (600)")


func test_o_vigia_nasce_com_5000_na_arena_do_andar_7() -> void:
	var room: CombatRoom = _room_of("mostrador_iv")
	var boss: Vigia = null
	var guard: int = 0
	while boss == null and guard < 1200:
		room.world.step(1.0 / 60.0)
		room._process(1.0 / 60.0)
		for enemy: Enemy in room.world.enemies:
			if enemy is Vigia:
				boss = enemy as Vigia
		guard += 1
	assert_not_null(boss, "o Vigia nasce na arena")
	if boss != null:
		assert_almost_eq(boss.max_health, 5000.0, 0.001, "o Vigia na sala tem 5000")


# ------------------------------------------------------------------ (d) a tela final

func test_vitoria_tem_texto_final_em_pt_e_en() -> void:
	var rows: Dictionary = {}
	var file: FileAccess = FileAccess.open("res://locales/narrativa.csv", FileAccess.READ)
	assert_not_null(file, "a tabela de narrativa abre")
	if file == null:
		return
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			rows[row[0]] = row
	assert_true(rows.has("fim.vitoria"), "a chave fim.vitoria existe")
	if rows.has("fim.vitoria"):
		var row: PackedStringArray = rows["fim.vitoria"]
		assert_eq(row[1], "O Vigia caiu. A torre é sua, por hoje.", "pt (Diretor de Narrativa)")
		assert_eq(row[2], "The Watcher has fallen. The tower is yours, for today.", "en (proposta; a Localização confere)")
	assert_eq(str(GameData.jam().get("final_title_boss", "")), "fim.vitoria", "jam.json aponta para a chave")


func test_a_tela_final_da_vitoria_mostra_o_botao_de_jogar_de_novo() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	watch_signals(screens)
	screens.show_final(7, true)
	assert_eq(screens.mode, RunScreens.Mode.FINAL, "a tela final abriu")
	assert_false(screens.can_play_again(), "o botão ainda está aparecendo")
	await wait_seconds(3.2)
	assert_true(screens.can_play_again(), "o botão 'Jogar de novo' fica ativo depois da entrada")
	screens.press_play_again()
	assert_signal_emit_count(screens, "play_again_pressed", 1, "'Jogar de novo' funciona na tela da vitória")
	clear_signal_watcher()


# ------------------------------------------------------------------ (e) v2: dano do Vigia e cura da subida

func test_v4_o_dano_do_vigia_e_as_pausas_vem_dos_dados_do_gd() -> void:
	var stats: Dictionary = (GameData.load_json("res://assets/data/boss_vigia.json")["vigia"] as Dictionary)
	var attacks: Dictionary = stats["attacks"]
	assert_almost_eq(float(attacks["A"]["damage"]), 15.0, 0.001, "A: 15 (v4)")
	assert_almost_eq(float(attacks["B"]["hits"][0]["damage"]), 15.0, 0.001, "B 1º golpe: 15 (v4)")
	assert_almost_eq(float(attacks["B"]["hits"][1]["damage"]), 9.0, 0.001, "B 2º golpe: 9 (v4)")
	assert_almost_eq(float(attacks["B"]["hits"][1]["at"]), 0.9, 0.001, "B: o 'at' do 2º golpe não muda")
	assert_almost_eq(float(attacks["C"]["damage"]), 12.0, 0.001, "C: 12 (v4)")
	assert_eq(int(attacks["D"]["count"]), 3, "D: 3 círculos")
	assert_almost_eq(float(attacks["D"]["damage"]), 12.0, 0.001, "D: 12 (v4)")
	assert_almost_eq(float(stats["phases"][0]["pause"]), 2.5, 0.001, "pausa da fase 1: 2,5")
	assert_almost_eq(float(stats["phases"][1]["pause"]), 2.0, 0.001, "pausa da fase 2: 2,0")
	assert_almost_eq(float(attacks["A"]["telegraph"]), 1.0, 0.001, "o aviso de A não muda")
	assert_almost_eq(float(stats["max_health"]), 5000.0, 0.001, "a vida é 5000 (v3)")


func test_v2_as_subidas_curam_10_e_a_do_vigia_cura_tudo() -> void:
	assert_almost_eq(GameData.num(GameData.tower().get("ascent", {}), "heal"), 10.0, 0.001, "tower.ascent.heal = 10")
	assert_almost_eq(GameData.num(GameData.room("mostrador_iv"), "ascent_heal"), 100.0, 0.001, "mostrador_iv.ascent_heal = 100")
	assert_false(GameData.room("casa_pesos_6").has("ascent_heal"), "as outras salas usam o padrão da torre")


func _ride_heal(from_index: int, health: float) -> float:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	add_child_autofree(run)
	run.set_process(false)
	run.start(from_index)
	run.room.hero.health = health
	run.begin_ascent()
	var guard: int = 0
	while run.stage != TowerRun.Stage.NONE and guard < 2000:
		run._process(1.0 / 60.0)
		guard += 1
	return run.room.hero.health


func test_v2_a_subida_normal_cura_10_e_a_do_vigia_cura_ate_o_teto() -> void:
	assert_almost_eq(_ride_heal(2, 40.0), 50.0, 0.05, "subida entre salas comuns: 40 -> 50")
	assert_almost_eq(_ride_heal(2, 95.0), 100.0, 0.05, "o teto de vida segue 100")
	assert_almost_eq(_ride_heal(5, 20.0), 100.0, 0.05, "subida para o Vigia: 20 -> 100 (cura total)")
	assert_almost_eq(_ride_heal(5, 1.0), 100.0, 0.05, "subida para o Vigia: 1 -> 100")
