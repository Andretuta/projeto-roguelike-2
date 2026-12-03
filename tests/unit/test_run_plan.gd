extends GutTest
## O sorteio da tentativa (RunPlan, 01/12/2026, L2). Aceite (design/fase-2-mecanicas-e-roguelike.md §3.5):
##   a mesma semente dá a mesma partida; a sala 1 abre e o Vigia fecha (corte do jam, 02/12: 6 salas + Vigia); as salas 2 e 3 e as
##   salas 4 e 5 trocam com 50% e cada sala de 2 a 6 usa A ou B com 50% (1000 sementes, entre 45% e 55%); as B têm o orçamento da tabela.
## O teste do TowerRun inteiro com a semente (ofertas, 2 rodadas) é o T5 (test_tower_seed.gd).

# Custo de cada inimigo da tabela do design (CC e At 4, T 1, elite 12); o elite é a Corda-Curta com a marca corda_dupla.
const COST: Dictionary = {"corda_curta": 4, "atirador_ponteiros": 4, "tique": 1}
const ELITE_COST: int = 12
const TOWER_FLOORS: Array = ["casa_pesos_1", "casa_pesos_2", "casa_pesos_3", "casa_pesos_4", "casa_pesos_5", "casa_pesos_6", "mostrador_iv"]
# Orçamento da composição B de cada sala (tabela 3.5): ondas 2 e 3 mais a sentinela de cada sala.
const BUDGET_B: Dictionary = {"casa_pesos_2": 62, "casa_pesos_3": 66, "casa_pesos_4": 68, "casa_pesos_5": 72, "casa_pesos_6": 74}

var _counts: Array[int] = []


func before_each() -> void:
	_counts = _tower_counts()


func _tower() -> Dictionary:
	return GameData.tower("")


func _tower_counts() -> Array[int]:
	var counts: Array[int] = []
	for id: Variant in _tower().get("floors", []):
		counts.append(RunPlan.variant_count(GameData.room(str(id))))
	return counts


func _draw(seed_value: int) -> RunPlan:
	return RunPlan.draw(TOWER_FLOORS, _tower().get("shuffle", []), _counts, seed_value)


# Custo de uma lista de ondas.
func _budget(waves: Array) -> int:
	var total: int = 0
	for wave: Variant in waves:
		for group: Variant in (wave as Dictionary).get("groups", []):
			var entry: Dictionary = group
			var amount: int = int(entry.get("count", 0))
			if entry.has("positions"):
				amount = (entry["positions"] as Array).size()
			var cost: int = int(COST.get(str(entry.get("enemy", "")), 0))
			if str(entry.get("mark", "")) == "corda_dupla":
				cost = ELITE_COST
			total += amount * cost
	return total


func test_os_dados_dizem_que_as_salas_2_e_3_e_4_e_5_trocam_e_2_a_6_tem_b() -> void:
	var groups: Array = _tower().get("shuffle", [])
	assert_eq(groups.size(), 2, "Dados: tower.shuffle tem 2 grupos.")
	var first: Array[int] = []
	for index: Variant in (groups[0] as Array):
		first.append(int(index))
	var second: Array[int] = []
	for index: Variant in (groups[1] as Array):
		second.append(int(index))
	assert_eq(first, [1, 2] as Array[int], "Dados: o 1º grupo troca os índices 1 e 2 (as salas 2 e 3).")
	assert_eq(second, [3, 4] as Array[int], "Dados: o 2º grupo troca os índices 3 e 4 (o elite e os atiradores).")
	assert_eq(_counts, [0, 1, 1, 1, 1, 1, 0] as Array[int], "Dados: as salas 2 a 6 têm 1 variante B; a sala 1 e o Vigia não têm.")


func test_plano_liso_e_a_ordem_dos_dados() -> void:
	var plan: RunPlan = RunPlan.plain(TOWER_FLOORS)
	assert_eq(plan.floors, TOWER_FLOORS as Array[String], "Plano liso: os andares na ordem dos dados.")
	assert_eq(plan.variants, [0, 0, 0, 0, 0, 0, 0] as Array[int], "Plano liso: tudo na composição A.")
	assert_false(plan.drawn, "Plano liso: não é sorteado.")
	assert_false(plan.order_changed(), "Plano liso: a ordem não mudou.")


func test_mesma_semente_mesma_partida() -> void:
	for seed_value: int in [1, 2, 7, 4242, 987654321]:
		var first: RunPlan = _draw(seed_value)
		var second: RunPlan = _draw(seed_value)
		assert_eq(first.floors, second.floors, "Semente %d: a ordem repete." % seed_value)
		assert_eq(first.variants, second.variants, "Semente %d: as variantes repetem." % seed_value)
		for i: int in 5:
			assert_eq(first.offers_rng.randi(), second.offers_rng.randi(), "Semente %d: o fluxo das ofertas repete (%d)." % [seed_value, i])
		for position: int in 4:
			assert_eq(first.spawn_rng(position).randi(), second.spawn_rng(position).randi(), "Semente %d: o fluxo do andar %d repete." % [seed_value, position])


func test_fluxos_diferentes_nao_se_copiam() -> void:
	var plan: RunPlan = _draw(99)
	var offers: int = plan.offers_rng.randi()
	assert_ne(offers, plan.spawn_rng(0).randi(), "O fluxo das ofertas não é o do andar 0.")
	assert_ne(plan.spawn_rng(0).randi(), plan.spawn_rng(1).randi(), "O fluxo do andar 0 não é o do andar 1.")
	assert_ne(_draw(99).offers_rng.randi(), _draw(100).offers_rng.randi(), "Sementes vizinhas dão ofertas diferentes.")


func test_sala_1_abre_e_o_vigia_fecha_em_mil_sementes() -> void:
	var swapped_first: int = 0
	var swapped_second: int = 0
	var swapped_any: int = 0
	for seed_value: int in range(1, 1001):
		var plan: RunPlan = _draw(seed_value)
		assert_eq(plan.floors[0], "casa_pesos_1", "Semente %d: a sala 1 é sempre a primeira." % seed_value)
		assert_eq(plan.floors[5], "casa_pesos_6", "Semente %d: a sala 6 (2 elites) é sempre a penúltima." % seed_value)
		assert_eq(plan.floors[6], "mostrador_iv", "Semente %d: o Vigia é sempre o último." % seed_value)
		assert_eq(plan.variants[0], 0, "Semente %d: a sala 1 não tem variante." % seed_value)
		assert_eq(plan.variants[6], 0, "Semente %d: o Vigia não tem variante." % seed_value)
		if plan.floors[1] == "casa_pesos_3":
			swapped_first += 1
			assert_eq(plan.floors[2], "casa_pesos_2", "Semente %d: trocada é 3 e depois 2." % seed_value)
		else:
			assert_eq([plan.floors[1], plan.floors[2]], ["casa_pesos_2", "casa_pesos_3"], "Semente %d: sem troca é 2 e depois 3." % seed_value)
		if plan.floors[3] == "casa_pesos_5":
			swapped_second += 1
			assert_eq(plan.floors[4], "casa_pesos_4", "Semente %d: trocada é 5 e depois 4." % seed_value)
		else:
			assert_eq([plan.floors[3], plan.floors[4]], ["casa_pesos_4", "casa_pesos_5"], "Semente %d: sem troca é 4 e depois 5." % seed_value)
		if plan.order_changed():
			swapped_any += 1
	assert_between(swapped_first, 450, 550, "Em 1000 sementes a troca 2↔3 sai entre 45%% e 55%% das vezes (saiu %d)." % swapped_first)
	assert_between(swapped_second, 450, 550, "Em 1000 sementes a troca 4↔5 sai entre 45%% e 55%% das vezes (saiu %d)." % swapped_second)
	assert_between(swapped_any, 700, 800, "Em 1000 sementes alguma troca sai em ~75%% das tentativas (saiu %d)." % swapped_any)


func test_cada_variante_sai_perto_de_metade_em_mil_sementes() -> void:
	var b_count: Dictionary = {"casa_pesos_2": 0, "casa_pesos_3": 0, "casa_pesos_4": 0, "casa_pesos_5": 0, "casa_pesos_6": 0}
	for seed_value: int in range(1, 1001):
		var plan: RunPlan = _draw(seed_value)
		for position: int in plan.floors.size():
			var id: String = plan.floors[position]
			assert_between(plan.variants[position], 0, _counts[TOWER_FLOORS.find(id)], "Semente %d: variante dentro do que a sala tem." % seed_value)
			if plan.variants[position] > 0:
				b_count[id] = int(b_count[id]) + 1
	for id: String in b_count:
		assert_between(int(b_count[id]), 450, 550, "Em 1000 sementes a variante B da %s sai entre 45%% e 55%% das vezes (saiu %d)." % [id, b_count[id]])


func test_ordem_e_variante_nao_andam_juntas() -> void:
	# Quatro combinações (trocou ou não, B da sala 2 ou não) aparecem; nenhuma some.
	var seen: Dictionary = {}
	for seed_value: int in range(1, 401):
		var plan: RunPlan = _draw(seed_value)
		var b_of_room_2: bool = plan.variants[plan.floors.find("casa_pesos_2")] > 0
		seen["%s-%s" % [plan.order_changed(), b_of_room_2]] = true
	assert_eq(seen.size(), 4, "As 4 combinações de ordem e variante da sala 2 aparecem em 400 sementes.")


func test_variante_b_mantem_a_sentinela_e_o_orcamento() -> void:
	for id: String in BUDGET_B:
		var cfg: Dictionary = GameData.room(id)
		var waves_a: Array = RunPlan.waves_for(cfg, 0)
		var waves_b: Array = RunPlan.waves_for(cfg, 1)
		assert_eq(waves_b.size(), 3, "%s: a B também tem 3 ondas (a sentinela mais as ondas 2 e 3)." % id)
		assert_eq(waves_b[0], waves_a[0], "%s: a onda 1 (as sentinelas) é a da variante A, com as mesmas posições." % id)
		assert_ne(waves_b[1], waves_a[1], "%s: a onda 2 da B é outra." % id)
		assert_ne(waves_b[2], waves_a[2], "%s: a onda 3 da B é outra." % id)
		assert_eq(_budget(waves_b), int(BUDGET_B[id]), "%s: o orçamento da B é o da tabela do design." % id)
		assert_eq(_budget(waves_a), int(BUDGET_B[id]), "%s: a A tem o mesmo orçamento da B (as duas valem o mesmo)." % id)


func test_waves_for_cai_na_a_quando_nao_ha_variante() -> void:
	var cfg: Dictionary = GameData.room("casa_pesos_2")
	assert_eq(RunPlan.waves_for(cfg, 0), cfg["waves"], "Variante 0 é a A.")
	assert_eq(RunPlan.waves_for(cfg, 5), cfg["waves"], "Variante que não existe cai na A.")
	assert_eq(RunPlan.waves_for(cfg, -1), cfg["waves"], "Variante negativa cai na A.")
	var sala_1: Dictionary = GameData.room("casa_pesos_1")
	assert_eq(RunPlan.waves_for(sala_1, 1), sala_1["waves"], "Sala sem wave_variants usa a A, qualquer que seja a variante.")


func test_variante_malformada_cai_na_a() -> void:
	var cfg: Dictionary = {"waves": [{"n": 1}], "wave_variants": [{"nao": "e uma lista"}, [{"n": 5}, {"n": 6}]]}
	assert_eq(RunPlan.waves_for(cfg, 1), [{"n": 1}], "Uma variante que não é lista de ondas cai na A.")
	assert_eq(RunPlan.waves_for(cfg, 2), [{"n": 5}, {"n": 6}], "Uma variante em lista vale como está (composição inteira).")


func test_grupo_de_tres_embaralha_sem_perder_ninguem() -> void:
	var ids: Array = ["a", "b", "c", "d", "e"]
	var shapes: Dictionary = {}
	for seed_value: int in range(1, 200):
		var plan: RunPlan = RunPlan.draw(ids, [[1, 2, 3]], [0, 0, 0, 0, 0], seed_value)
		assert_eq(plan.floors[0], "a", "O índice 0 fica.")
		assert_eq(plan.floors[4], "e", "O último índice fica.")
		var middle: Array = [plan.floors[1], plan.floors[2], plan.floors[3]]
		middle.sort()
		assert_eq(middle, ["b", "c", "d"], "O grupo só troca entre si, sem perder nem repetir ninguém.")
		shapes[",".join(plan.floors)] = true
	assert_eq(shapes.size(), 6, "Um grupo de 3 aparece nas 6 ordens possíveis em 200 sementes.")


func test_indice_que_a_torre_nao_tem_e_ignorado() -> void:
	var plan: RunPlan = RunPlan.draw(["s1", "s2"], [[1, 2]], [0, 0], 5)
	assert_eq(plan.floors, ["s1", "s2"] as Array[String], "A torre do salão (2 andares) ignora o grupo [1, 2]: nada troca.")


# --- O TowerRun ---


func _first_swapped_seed() -> int:
	for seed_value: int in range(1, 100):
		if _draw(seed_value).floors[1] == "casa_pesos_3":
			return seed_value
	return -1


func test_tower_run_sem_sorteio_fica_na_ordem_dos_dados() -> void:
	var run: TowerRun = TowerRun.new()
	add_child_autofree(run)
	run.start(0)
	assert_eq(run.floor_ids(), TOWER_FLOORS, "Sem sorteio os andares ficam na ordem dos dados.")
	assert_false(run.plan.drawn, "Sem sorteio o plano é o liso.")
	assert_eq(run.room.wave_variant, 0, "Sem sorteio a sala usa a composição A.")
	assert_true(run.room.spawn_rng == null, "Sem sorteio a sala usa o acaso do motor.")


func test_tower_run_com_semente_usa_o_plano_e_o_numero_do_andar_pela_posicao() -> void:
	var seed_value: int = _first_swapped_seed()
	assert_gt(seed_value, 0, "Pré-condição: há uma semente que troca a ordem entre 1 e 99.")
	var run: TowerRun = TowerRun.new()
	add_child_autofree(run)
	run.enable_draw(seed_value)
	run.start(1)
	var expected: RunPlan = _draw(seed_value)
	assert_eq(run.plan.seed_value, seed_value, "A primeira tentativa usa a semente pedida.")
	assert_eq(run.floor_ids(), expected.floors, "O TowerRun segue a ordem do plano.")
	assert_eq(run.room.room_id, "casa_pesos_3", "Trocada, o andar 2 é a sala 3.")
	assert_eq(run.room.floor_number, 2, "O número do andar vem da posição (andar 2), não do 'floor' da sala (3).")
	assert_eq(run.room.wave_variant, expected.variant_at(1), "A sala leva a variante sorteada para a posição dela.")
	assert_true(run.room.spawn_rng != null, "Com sorteio a sala tem o fluxo de surgimento da tentativa.")
	var waves: Array = RunPlan.waves_for(GameData.room("casa_pesos_3"), expected.variant_at(1))
	assert_eq(run.room.wave_count(), waves.size(), "A sala usa as ondas da variante sorteada.")


func test_tower_run_a_semente_pedida_vale_so_para_a_primeira_tentativa() -> void:
	var run: TowerRun = TowerRun.new()
	add_child_autofree(run)
	run.enable_draw(40)
	run.start(0)
	assert_eq(run.plan.seed_value, 40, "Tentativa 1: a semente pedida.")
	run.start(0)
	assert_eq(run.plan.seed_value, 41, "Tentativa 2: a semente pedida mais 1.")
	run.enable_draw(40)
	run.start(0)
	assert_eq(run.plan.seed_value, 40, "Pedir a semente de novo recomeça a conta.")


func test_tower_run_sem_semente_pedida_sorteia_uma_nova_a_cada_tentativa() -> void:
	var run: TowerRun = TowerRun.new()
	add_child_autofree(run)
	run.enable_draw()
	var seeds: Dictionary = {}
	for i: int in 6:
		run.start(0)
		seeds[run.plan.seed_value] = true
		assert_gte(run.plan.seed_value, 0, "A semente sorteada não é negativa.")
	assert_gt(seeds.size(), 1, "Seis tentativas sem semente pedida não repetem a mesma semente.")


func test_tower_run_sala_unica_mantem_o_floor_dos_dados() -> void:
	var run: TowerRun = TowerRun.new()
	add_child_autofree(run)
	run.enable_draw(3)
	run.start_room("casa_pesos_3")
	assert_eq(run.floor_ids(), ["casa_pesos_3"], "A sala única é o único andar.")
	assert_eq(run.room.floor_number, 3, "Numa sala só, vale o 'floor' dos dados (como antes do sorteio).")
