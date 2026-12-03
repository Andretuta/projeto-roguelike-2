extends GutTest
## A Hora da Sala (L7, 02/12/2026; design/roguelike-variedade-jam.md, item 1), sem janela. Aceite do GD:
##   1. o sorteio: nas posições 2 a 5 sempre 1 Hora, sem repetir (as 4 Horas em toda tentativa, desde o corte do jam de 02/12);
##      posição 1, a sala 6 e a arena do Vigia nunca; cada Hora em 100% das tentativas; 24 ordens; mesma semente, mesmas Horas; ligar as Horas não muda ordem, variantes nem fluxos;
##   2. Pesada: vida = round(max_health x health_scale x 1,30) (Corda-Curta 98, Tique 26, Atirador 65, elite 244);
##   3. Ligeira: andar x 1,20; aviso, golpe, recuperação e tiro iguais;
##   4. Cheia: contagens da sala 2 A = 3 / 13 / 17 por onda (26 viram 33);
##   5. Surda: recarga da Badalada 6,0 s; com a Badalada Rápida N1 e 1 golpe que acerta, 5,6 s;
##   6. oferta: 100% com 1 carta comum do naipe quando há candidata, +1 nível (teto 3), regras de §6 com 0 violações, o
##      fluxo das ofertas gasta igual com e sem Hora, o combo só cede o lugar se for a única saída;
##   7. par_seconds efetivo = base + par_add_seconds.
## Mais o TowerRun: cada sala recebe a Hora do plano, a escolha soma o +1 da Hora ao "Na hora" (teto N3) e
## offer_hour() diz qual vale.

const PROBE: String = "res://tests/unit/combo_probe.gd"
const COMBOS: Dictionary = {
	"combo_estilhaco": ["pausa", "ferrugem"],
	"combo_tempo_guardado": ["pausa", "eco"],
	"combo_pos_imagem": ["pressa", "eco"],
	"combo_friccao": ["pressa", "ferrugem"],
}
const SUIT_OF_HOUR: Dictionary = {"cheia": "eco", "ligeira": "pressa", "pesada": "ferrugem", "surda": "pausa"}
const HOURS: Array[String] = ["cheia", "ligeira", "pesada", "surda"]
const SEEDS: int = 2000
const OFFER_SEEDS: int = 10000
const EXACT: float = 0.001
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"waves": [],
	"par_seconds": 45,
}


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func after_each() -> void:
	CardFactory.reload()


# ------------------------------------------------------------------ ajudantes

func _hours_cfg() -> Dictionary:
	return GameData.tower().get("hours", {})


func _vigia_tower() -> Dictionary:
	return GameData.tower("vigia")


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


# Sala real do jam (ou de teste, com room_override) com a Hora dada, sem os processos.
func _room_of(room_id: String, hour: StringName = &"", override: Dictionary = {}) -> CombatRoom:
	var room: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = room_id
	if room_id == "":
		room.room_override = GameData.merged(TEST_ROOM, override)
	room.hour_id = hour
	room.hour_cfg = RunPlan.hour_cfg(_hours_cfg(), hour)
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	room.hero.max_health = 100000.0
	room.hero.health = 100000.0
	return room


# Um inimigo de verdade na sala (o caminho do surgimento: setup, apply_group e a Hora).
func _spawn(room: CombatRoom, id: StringName) -> Enemy:
	room._spawn_enemy(id, Vector2(10.0, 10.0), true, {})
	return room.world.enemies[room.world.enemies.size() - 1]


# Põe os 4 combos (de teste, que não fazem nada) nos dados.
func _inject_combos() -> void:
	var data: Dictionary = CardFactory.data().duplicate(true)
	var cards: Dictionary = data["cards"]
	for id: String in COMBOS:
		cards[id] = {"mod": PROBE, "name_key": "card.%s" % id, "slot": "combo", "suits": COMBOS[id]}
	CardFactory._data = data


func _deck(ids: Array) -> CardDeck:
	var deck: CardDeck = CardDeck.new()
	for id: Variant in ids:
		deck.take(StringName(id))
	return deck


# Os naipes das cartas comuns de uma oferta (o combo não tem naipe de carta comum).
func _suit_count(offer: Array[Dictionary], suit: String) -> int:
	var count: int = 0
	for item: Dictionary in offer:
		if item["slot"] != CardDeck.COMBO_SLOT and str(CardFactory.suit_of(item["id"])) == suit:
			count += 1
	return count


func _has_combo(offer: Array[Dictionary]) -> bool:
	for item: Dictionary in offer:
		if item["slot"] == CardDeck.COMBO_SLOT:
			return true
	return false


# Quantos inimigos a onda tem: os que surgem na hora (sentinelas, positions) mais a fila. A onda 1 já começou na montagem.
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


# ------------------------------------------------------------------ (a) os dados

func test_dados_4_horas_com_o_naipe_e_os_numeros_do_design() -> void:
	var cfg: Dictionary = _hours_cfg()
	assert_true(bool(cfg.get("enabled", false)), "as Horas estão ligadas")
	var positions: Array[int] = []
	for value: Variant in cfg["positions"]:
		positions.append(int(value))
	assert_eq(positions, [2, 3, 4, 5] as Array[int], "posições 2, 3, 4 e 5")
	assert_true(bool(cfg["no_repeat"]), "sem repetir na tentativa")
	assert_true(bool(cfg["offer_guaranteed_suit"]), "a oferta garante o naipe")
	assert_eq(int(cfg["offer_suit_card_bonus_levels"]), 1, "+1 nível")
	var list: Dictionary = cfg["list"]
	assert_eq(list.keys().size(), 4, "são 4 Horas")
	var suits: Dictionary = {}
	for id: String in HOURS:
		assert_true(list.has(id), "tem a Hora %s" % id)
		assert_eq(str(list[id]["suit"]), SUIT_OF_HOUR[id], "o naipe da Hora %s" % id)
		suits[list[id]["suit"]] = true
	assert_eq(suits.size(), 4, "cada Hora tem um naipe diferente")
	assert_almost_eq(float(list["pesada"]["enemy_health_scale"]), 1.3, 0.0001, "Pesada: vida x 1,30")
	assert_almost_eq(float(list["pesada"]["par_add_seconds"]), 10.0, 0.0001, "Pesada: meta +10 s")
	assert_almost_eq(float(list["ligeira"]["enemy_move_speed_scale"]), 1.2, 0.0001, "Ligeira: andar x 1,20")
	assert_false(list["ligeira"].has("par_add_seconds"), "Ligeira: meta igual")
	assert_almost_eq(float(list["cheia"]["group_count_scale"]), 1.25, 0.0001, "Cheia: grupos x 1,25")
	assert_almost_eq(float(list["cheia"]["par_add_seconds"]), 8.0, 0.0001, "Cheia: meta +8 s")
	assert_almost_eq(float(list["surda"]["hero_special_cooldown_scale"]), 1.5, 0.0001, "Surda: recarga x 1,5")
	assert_false(list["surda"].has("par_add_seconds"), "Surda: meta igual")


func test_a_torre_do_salao_nao_tem_horas() -> void:
	var tower: Dictionary = GameData.tower("salao")
	for seed_value: int in range(1, 101):
		var plan: RunPlan = RunPlan.for_tower(tower, seed_value)
		for position: int in plan.floors.size():
			assert_eq(plan.hour_at(position), &"", "o salão não tem Hora (semente %d)" % seed_value)


# ------------------------------------------------------------------ (b) o sorteio

func test_posicoes_2_a_5_tem_1_hora_sem_repetir_e_o_resto_nunca() -> void:
	var tower: Dictionary = _vigia_tower()
	for seed_value: int in range(1, SEEDS + 1):
		var plan: RunPlan = RunPlan.for_tower(tower, seed_value)
		assert_eq(plan.floors.size(), 7, "a torre com o Vigia tem 7 andares")
		assert_eq(plan.hour_at(0), &"", "a sala 1 nunca tem Hora (semente %d)" % seed_value)
		assert_eq(plan.hour_at(5), &"", "a sala 6 (2 elites) nunca tem Hora (semente %d)" % seed_value)
		assert_eq(plan.hour_at(6), &"", "o Vigia nunca tem Hora (semente %d)" % seed_value)
		var seen: Dictionary = {}
		for position: int in range(1, 5):
			var hour: StringName = plan.hour_at(position)
			assert_true(HOURS.has(String(hour)), "posição %d tem uma Hora válida (semente %d)" % [position + 1, seed_value])
			assert_false(seen.has(hour), "a Hora não repete na tentativa (semente %d)" % seed_value)
			seen[hour] = true


func test_o_vigia_nunca_tem_hora_mesmo_se_a_posicao_dele_estiver_nos_dados() -> void:
	var cfg: Dictionary = _hours_cfg().duplicate(true)
	cfg["positions"] = [7, 1, 2, 3, 4]  # a arena do Vigia vem primeiro: sem a trava, ela levaria a 1ª Hora
	var floors: Array = _vigia_tower()["floors"]
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	for seed_value: int in range(1, 301):
		var plan: RunPlan = RunPlan.draw(floors, [], counts, seed_value, cfg)
		assert_eq(plan.hour_at(6), &"", "a arena do Vigia fica sem Hora (semente %d)" % seed_value)
		assert_ne(plan.hour_at(0), &"", "sem a trava da sala 1 nos dados, ela tem Hora (a trava é a lista de posições)")


func test_cada_hora_sai_em_toda_tentativa() -> void:
	var tower: Dictionary = _vigia_tower()
	var counts: Dictionary = {}
	for seed_value: int in range(1, SEEDS + 1):
		var plan: RunPlan = RunPlan.for_tower(tower, seed_value)
		for position: int in range(1, 5):
			var hour: String = String(plan.hour_at(position))
			counts[hour] = int(counts.get(hour, 0)) + 1
	for id: String in HOURS:
		assert_eq(int(counts.get(id, 0)), SEEDS, "a Hora %s sai em 100%% das tentativas (4 Horas em 4 posições)" % id)


func test_saem_as_24_ordens_das_horas() -> void:
	var tower: Dictionary = _vigia_tower()
	var orders: Dictionary = {}
	for seed_value: int in range(1, 4001):
		var plan: RunPlan = RunPlan.for_tower(tower, seed_value)
		orders["%s|%s|%s|%s" % [plan.hour_at(1), plan.hour_at(2), plan.hour_at(3), plan.hour_at(4)]] = true
	assert_eq(orders.size(), 24, "as 4 Horas em ordem: 24 ordens")


func test_mesma_semente_mesmas_horas() -> void:
	var tower: Dictionary = _vigia_tower()
	for seed_value: int in range(1, 301):
		var first: RunPlan = RunPlan.for_tower(tower, seed_value)
		var second: RunPlan = RunPlan.for_tower(tower, seed_value)
		assert_eq(first.hours, second.hours, "mesma semente, mesmas Horas (semente %d)" % seed_value)
		assert_eq(first.hour_rng.state, second.hour_rng.state, "e o mesmo fluxo da carta garantida")


func test_ligar_as_horas_nao_muda_ordem_variantes_nem_os_outros_fluxos() -> void:
	var tower: Dictionary = _vigia_tower()
	var floors: Array = tower["floors"]
	var counts: Array[int] = []
	for id: Variant in floors:
		counts.append(RunPlan.variant_count(GameData.room(str(id))))
	for seed_value: int in range(1, 501):
		var with_hours: RunPlan = RunPlan.draw(floors, tower["shuffle"], counts, seed_value, tower["hours"])
		var without: RunPlan = RunPlan.draw(floors, tower["shuffle"], counts, seed_value)
		assert_eq(with_hours.floors, without.floors, "a ordem não muda (semente %d)" % seed_value)
		assert_eq(with_hours.variants, without.variants, "as variantes não mudam (semente %d)" % seed_value)
		assert_eq(with_hours.offers_rng.state, without.offers_rng.state, "o fluxo das ofertas é o mesmo (semente %d)" % seed_value)
		assert_eq(with_hours.door_rng.state, without.door_rng.state, "o da Porta também (semente %d)" % seed_value)
		assert_eq(without.hours.count(&""), 7, "sem os dados das Horas, nenhuma Hora (semente %d)" % seed_value)


func test_desligado_ou_sem_posicoes_nao_ha_horas() -> void:
	var off: Dictionary = _hours_cfg().duplicate(true)
	off["enabled"] = false
	var floors: Array = _vigia_tower()["floors"]
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	assert_eq(RunPlan.draw(floors, [], counts, 7, off).hours.count(&""), 7, "enabled false: nenhuma Hora")
	assert_eq(RunPlan.draw(floors, [], counts, 7, {}).hours.count(&""), 7, "sem os dados: nenhuma Hora")
	assert_eq(RunPlan.plain(floors).hours.count(&""), 7, "plano liso: nenhuma Hora")


func test_com_menos_horas_que_posicoes_as_ultimas_ficam_sem_e_sem_no_repeat_pode_repetir() -> void:
	var few: Dictionary = _hours_cfg().duplicate(true)
	few["list"] = {"pesada": few["list"]["pesada"], "surda": few["list"]["surda"]}
	var floors: Array = _vigia_tower()["floors"]
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	for seed_value: int in range(1, 101):
		var plan: RunPlan = RunPlan.draw(floors, [], counts, seed_value, few)
		assert_eq(plan.hours.count(&""), 5, "2 Horas, 4 posições: as 2 últimas ficam sem (semente %d)" % seed_value)
		assert_eq(plan.hour_at(3), &"", "a posição 4 é a primeira que sobra")
		assert_eq(plan.hour_at(4), &"", "a posição 5 também sobra")
	var repeat: Dictionary = _hours_cfg().duplicate(true)
	repeat["no_repeat"] = false
	var repeated: bool = false
	for seed_value: int in range(1, 201):
		var plan: RunPlan = RunPlan.draw(floors, [], counts, seed_value, repeat)
		repeated = repeated or plan.hour_at(1) == plan.hour_at(2) or plan.hour_at(2) == plan.hour_at(3)
	assert_true(repeated, "com no_repeat falso a Hora pode repetir")


func test_o_fluxo_da_carta_garantida_nao_e_o_das_ofertas() -> void:
	var plan: RunPlan = RunPlan.for_tower(_vigia_tower(), 5)
	assert_ne(plan.hour_rng.state, plan.offers_rng.state, "a Hora tem fluxo próprio")
	assert_ne(plan.hour_rng.state, plan.door_rng.state, "e não é o da Porta")


func test_describe_mostra_as_horas() -> void:
	var plan: RunPlan = RunPlan.for_tower(_vigia_tower(), 3)
	assert_true(plan.describe().contains("horas=["), "o log da tentativa traz as Horas")
	assert_false(RunPlan.plain(["a", "b"]).describe().contains("horas="), "o plano liso não")


# ------------------------------------------------------------------ (c) as regras na sala

func test_pesada_a_vida_de_todos_x_1_30_e_arredonda() -> void:
	var room: CombatRoom = _room_of("casa_pesos_4", &"pesada")
	var base: CombatRoom = _room_of("casa_pesos_4")
	var seen: Dictionary = {}
	for target: CombatRoom in [room, base]:
		var tag: String = "pesada" if target == room else "base"
		for wave: int in range(1, 3):
			target._start_wave(wave)
		for item: Dictionary in target._queue:
			target._spawn_enemy(item["enemy"], Vector2(12.0, 12.0), true, item)
		target._queue.clear()
		for enemy: Enemy in target.world.enemies:
			var key: String = "%s:%s%s" % [tag, enemy.enemy_id, ":elite" if enemy.is_elite else ""]
			seen[key] = enemy.max_health
	assert_almost_eq(float(seen["pesada:corda_curta"]), 98.0, EXACT, "Corda-Curta: round(75 x 1,3) = 98 (também as sentinelas)")
	assert_almost_eq(float(seen["pesada:tique"]), 26.0, EXACT, "Tique: 20 x 1,3 = 26")
	assert_almost_eq(float(seen["pesada:atirador_ponteiros"]), 65.0, EXACT, "Atirador: 50 x 1,3 = 65")
	assert_almost_eq(float(seen["pesada:corda_curta:elite"]), 244.0, EXACT, "elite: round(75 x 2,5 x 1,3) = 244")
	assert_almost_eq(float(seen["base:corda_curta"]), 75.0, EXACT, "sem Hora, a vida é a dos dados")
	assert_almost_eq(float(seen["base:corda_curta:elite"]), 188.0, EXACT, "e o elite, 188")


func test_ligeira_anda_20_por_cento_mais_e_o_resto_fica_igual() -> void:
	var quick: CombatRoom = _room_of("casa_pesos_2", &"ligeira")
	var plain: CombatRoom = _room_of("casa_pesos_2")
	var enemies_cfg: Dictionary = GameData.load_json(GameData.ENEMIES_PATH)["enemies"]
	for id: StringName in [&"corda_curta", &"tique", &"atirador_ponteiros"]:
		var fast: Enemy = _spawn(quick, id)
		var slow: Enemy = _spawn(plain, id)
		assert_almost_eq(fast.move_speed_scale, 1.2, 0.0001, "%s: andar x 1,20" % id)
		assert_almost_eq(slow.move_speed_scale, 1.0, 0.0001, "%s: sem Hora, x 1,0" % id)
		fast.ground_pos = Vector2(6.0, 20.0)
		slow.ground_pos = Vector2(6.0, 20.0)
		fast._walk(Vector2.RIGHT, 3.0, 0.25)
		slow._walk(Vector2.RIGHT, 3.0, 0.25)
		var moved_fast: float = fast.ground_pos.x - 6.0
		var moved_slow: float = slow.ground_pos.x - 6.0
		assert_gt(moved_slow, 0.1, "%s: andou" % id)
		assert_almost_eq(moved_fast / moved_slow, 1.2, 0.001, "%s: andou 1,2 vezes a distância" % id)
		for key: String in ["telegraph", "aim_lock", "strike_time", "recovery", "projectile_speed", "damage", "move_speed"]:
			assert_eq(fast.config.get(key, null), enemies_cfg[String(id)].get(key, null), "%s: %s igual ao dos dados" % [id, key])


func test_cheia_as_contagens_da_sala_2_a_sao_3_13_17() -> void:
	var full: CombatRoom = _room_of("casa_pesos_2", &"cheia")
	var plain: CombatRoom = _room_of("casa_pesos_2")
	var plain_waves: Array[int] = [_wave_total(plain, 0), _wave_total(plain, 1), _wave_total(plain, 2)]
	var full_waves: Array[int] = [_wave_total(full, 0), _wave_total(full, 1), _wave_total(full, 2)]
	assert_eq(plain_waves, [3, 10, 13] as Array[int], "sem Hora: 3 sentinelas, 10 e 13 (26 no total)")
	assert_eq(full_waves, [3, 13, 17] as Array[int], "Cheia: as sentinelas (positions) não mudam; onda 2 = 8 + 4 + 1; onda 3 = 10 + 4 + 3")
	assert_eq(full_waves[0] + full_waves[1] + full_waves[2], 33, "26 viram 33")


func test_cheia_arredonda_meio_para_cima_e_nunca_zera() -> void:
	var full: CombatRoom = _room_of("casa_pesos_2", &"cheia")
	assert_eq(full.scaled_count(6), 8, "Tique 6 -> 7,5 -> 8")
	assert_eq(full.scaled_count(8), 10, "Tique 8 -> 10")
	assert_eq(full.scaled_count(3), 4, "Corda-Curta 3 -> 3,75 -> 4")
	assert_eq(full.scaled_count(2), 3, "Atirador 2 -> 2,5 -> 3")
	assert_eq(full.scaled_count(1), 1, "1 -> 1,25 -> 1 (o elite)")
	assert_eq(full.scaled_count(0), 0, "0 fica 0")
	var plain: CombatRoom = _room_of("casa_pesos_2")
	assert_eq(plain.scaled_count(6), 6, "sem a Cheia a contagem é a dos dados")


func test_surda_a_recarga_da_badalada_e_6_s_e_com_a_rapida_5_6() -> void:
	var deaf: CombatRoom = _room_of("casa_pesos_2", &"surda")
	var plain: CombatRoom = _room_of("casa_pesos_2")
	assert_almost_eq(deaf.hero.special_cooldown_scale, 1.5, 0.0001, "o herói da sala Surda leva x 1,5")
	assert_almost_eq(plain.hero.special_cooldown_scale, 1.0, 0.0001, "sem Hora, x 1,0")
	deaf.hero._start_special()
	plain.hero._start_special()
	assert_almost_eq(plain.hero.special_cooldown_left(), 4.0, EXACT, "sem Hora a Badalada recarrega em 4,0 s")
	assert_almost_eq(deaf.hero.special_cooldown_left(), 6.0, EXACT, "Surda: 6,0 s")
	# Badalada Rápida N1: cada golpe que acerta tira 0,40 s, nos dois casos.
	for room: CombatRoom in [deaf, plain]:
		room.hero.equip_modifier(CombatModifier.SLOT_SPECIAL, CardFactory.make(&"pressa_especial", 1))
		var enemy: Enemy = _spawn(room, &"corda_curta")
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_ATTACK
		var victims: Array[Actor] = [enemy]
		var before: float = room.hero.special_cooldown_left()
		(room.hero.modifiers()[0] as CombatModifier).on_strike_hit(room.hero, strike, victims)
		assert_almost_eq(before - room.hero.special_cooldown_left(), 0.4, EXACT, "a Rápida tira os mesmos 0,40 s")
	assert_almost_eq(deaf.hero.special_cooldown_left(), 5.6, EXACT, "Surda + Rápida N1 + 1 golpe: 5,6 s")
	assert_almost_eq(plain.hero.special_cooldown_left(), 3.6, EXACT, "sem Hora: 3,6 s")


func test_o_heroi_que_sobe_leva_a_recarga_da_sala_nova() -> void:
	var deaf: CombatRoom = _room_of("casa_pesos_2", &"surda")
	var hero: Hero = deaf.hero
	var next: CombatRoom = (load("res://scenes/rooms/combat_room.tscn") as PackedScene).instantiate()
	next.hero_input_source = FakeInput.new()
	next.room_id = "casa_pesos_3"
	next.carried_hero = deaf.release_hero()
	add_child_autofree(next)
	next.set_process(false)
	next.world.set_process(false)
	assert_same(next.hero, hero, "é o mesmo herói")
	assert_almost_eq(hero.special_cooldown_scale, 1.0, 0.0001, "a sala seguinte sem Hora devolve a recarga normal")


# ------------------------------------------------------------------ (g) a meta do relógio

func test_par_seconds_efetivo_e_base_mais_par_add_seconds() -> void:
	assert_almost_eq(_room_of("casa_pesos_2", &"pesada").par_seconds(), 55.0, EXACT, "Pesada: 45 + 10")
	assert_almost_eq(_room_of("casa_pesos_2", &"cheia").par_seconds(), 53.0, EXACT, "Cheia: 45 + 8")
	assert_almost_eq(_room_of("casa_pesos_2", &"ligeira").par_seconds(), 45.0, EXACT, "Ligeira: 45")
	assert_almost_eq(_room_of("casa_pesos_2", &"surda").par_seconds(), 45.0, EXACT, "Surda: 45")
	assert_almost_eq(_room_of("casa_pesos_2").par_seconds(), 45.0, EXACT, "sem Hora: 45")
	assert_almost_eq(_room_of("casa_pesos_4", &"pesada").par_seconds(), 60.0, EXACT, "sala 4: 50 + 10")
	var boss: CombatRoom = _room_of("", &"pesada", {"par_seconds": 0})
	assert_almost_eq(boss.par_seconds(), 0.0, EXACT, "sala sem relógio continua sem, mesmo com a Hora")
	assert_false(boss.has_clock(), "e não tem relógio")


func test_na_hora_vale_pela_meta_da_hora() -> void:
	var heavy: CombatRoom = _room_of("", &"pesada")
	var plain: CombatRoom = _room_of("", &"")
	for room: CombatRoom in [heavy, plain]:
		room.world.hold_enemies(0.0)
		var guard: int = 0
		while room.clock_seconds() < 50.0 and guard < 20000:
			room.world.step(1.0 / 60.0)
			guard += 1
	assert_true(heavy.is_on_time(), "aos 50 s a sala Pesada (meta 55) ainda está na hora")
	assert_false(plain.is_on_time(), "e a sala sem Hora (meta 45) já não está")


func test_as_stats_da_sala_dizem_a_hora() -> void:
	var room: CombatRoom = _room_of("casa_pesos_2", &"ligeira")
	assert_eq(room._stats()["hour"], "ligeira", "as stats levam a Hora")
	assert_eq(_room_of("casa_pesos_2")._stats()["hour"], "", "e vazio sem Hora")


# ------------------------------------------------------------------ (d) a oferta

func _random_deck(rng: RandomNumberGenerator) -> CardDeck:
	var deck: CardDeck = CardDeck.new()
	var ids: Array[StringName] = CardFactory.ids()
	for i: int in rng.randi_range(0, 4):
		deck.take(ids[rng.randi_range(0, ids.size() - 1)], rng.randi_range(0, 2))
	return deck


# O nível que a carta teria, sem a Hora nem o "Na hora": nova 1, melhoria +1, troca o nível da que sai.
func _base_after(deck: CardDeck, item: Dictionary) -> int:
	match item["kind"]:
		&"nova":
			return 1
		&"melhoria":
			return deck.level_of(item["id"]) + 1
		_:
			return deck.level_of(deck.card_in(item["slot"]))


func test_a_oferta_garante_o_naipe_e_soma_1_nivel_em_10000_ofertas() -> void:
	var max_level: int = CardFactory.max_level()
	var guaranteed: int = 0
	for seed_value: int in range(1, OFFER_SEEDS + 1):
		var deck_rng: RandomNumberGenerator = _rng(seed_value * 7)
		var deck: CardDeck = _random_deck(deck_rng)
		var hour: String = HOURS[seed_value % HOURS.size()]
		var suit: String = SUIT_OF_HOUR[hour]
		var plain_rng: RandomNumberGenerator = _rng(seed_value)
		var hour_offer_rng: RandomNumberGenerator = _rng(seed_value)
		var plain: Array[Dictionary] = CardOffer.roll(deck, plain_rng)
		var offer: Array[Dictionary] = CardOffer.roll(deck, hour_offer_rng, [], false, false, 0, {"suit": suit, "rng": _rng(seed_value + 99), "bonus_levels": 1})
		assert_eq(hour_offer_rng.state, plain_rng.state, "o fluxo das ofertas gasta igual com e sem Hora (semente %d)" % seed_value)
		assert_eq(offer.size(), plain.size(), "o tamanho da oferta não muda (semente %d)" % seed_value)
		var candidate: bool = false
		for id: StringName in CardFactory.ids():
			if str(CardFactory.suit_of(id)) == suit and deck.level_of(id) < max_level:
				candidate = true
		if candidate:
			assert_gte(_suit_count(offer, suit), 1, "há candidata: a oferta tem 1 carta do naipe %s (semente %d)" % [suit, seed_value])
			guaranteed += 1
		var ids: Dictionary = {}
		var trocas: int = 0
		var by_suit: Dictionary = {}
		for item: Dictionary in offer:
			assert_false(ids.has(item["id"]), "sem repetir (semente %d)" % seed_value)
			ids[item["id"]] = true
			trocas += 1 if item["kind"] == &"troca" else 0
			var item_suit: String = str(CardFactory.suit_of(item["id"]))
			by_suit[item_suit] = int(by_suit.get(item_suit, 0)) + 1
			var base_after: int = _base_after(deck, item)
			if item_suit == suit:
				var expected: int = mini(base_after + 1, max_level)
				assert_eq(int(item["level_after"]), expected, "carta do naipe da Hora: +1 nível, teto 3 (semente %d)" % seed_value)
				if expected > base_after:
					assert_eq(int(item.get("hour_bonus", 0)), 1, "e diz o bônus (semente %d)" % seed_value)
				else:
					assert_false(item.has("hour_bonus"), "no teto não há bônus a mostrar (semente %d)" % seed_value)
			else:
				assert_eq(int(item["level_after"]), base_after, "as outras cartas não mudam (semente %d)" % seed_value)
				assert_false(item.has("hour_bonus"), "e não têm bônus (semente %d)" % seed_value)
		assert_lte(trocas, 1, "no máximo 1 troca (semente %d)" % seed_value)
		for key: Variant in by_suit:
			assert_lte(int(by_suit[key]), 2, "no máximo 2 do mesmo naipe (semente %d)" % seed_value)
	assert_gt(guaranteed, OFFER_SEEDS / 2, "a conta de garantidas rodou")


func test_sem_garantia_so_o_bonus_vale_e_a_porta_e_a_primeira_oferta_nao_tem_hora() -> void:
	var deck: CardDeck = _deck([&"pausa_ataque"])
	var hour: Dictionary = {"suit": "pressa", "rng": _rng(1), "bonus_levels": 1, "guaranteed": false}
	var plain: Array[Dictionary] = CardOffer.roll(deck, _rng(4))
	var no_guarantee: Array[Dictionary] = CardOffer.roll(deck, _rng(4), [], false, false, 0, hour)
	assert_eq(no_guarantee.size(), plain.size(), "mesmo tamanho")
	for i: int in plain.size():
		assert_eq(no_guarantee[i]["id"], plain[i]["id"], "guaranteed falso: as mesmas cartas")
	var door: Array[Dictionary] = CardOffer.roll(deck, _rng(4), [], true, true, 0, hour)
	var door_plain: Array[Dictionary] = CardOffer.roll(deck, _rng(4), [], true, true)
	assert_eq(door, door_plain, "a Oferta da Porta ignora a Hora")
	var first: Array[Dictionary] = CardOffer.roll(deck, _rng(4), [], true, false, 0, hour)
	assert_eq(first, CardOffer.roll(deck, _rng(4), [], true, false), "a 1ª oferta ignora a Hora")
	for item: Dictionary in door + first:
		assert_false(item.has("hour_bonus"), "sem bônus da Hora")


func test_o_combo_fica_quando_cabe_e_cede_o_lugar_quando_e_a_unica_saida() -> void:
	_inject_combos()
	# Cabe: Estilhaço (nova) + garantia de Pressa por uma carta que não é troca.
	var roomy: CardDeck = _deck([&"pausa_ataque", &"ferrugem_especial"])
	for seed_value: int in range(1, 301):
		var offer: Array[Dictionary] = CardOffer.roll(roomy, _rng(seed_value), [], false, false, 1, {"suit": "pressa", "rng": _rng(seed_value), "bonus_levels": 1})
		assert_true(_has_combo(offer), "o combo fica quando cabe (semente %d)" % seed_value)
		assert_gte(_suit_count(offer, "pressa"), 1, "e a oferta tem Pressa (semente %d)" % seed_value)
		assert_eq(offer.size(), 3, "3 cartas (semente %d)" % seed_value)
	# Não cabe: o combo vem como Troca (outro combo na vaga) e toda carta de Pressa também é Troca: o combo cede.
	var packed: CardDeck = _deck([&"pausa_ataque", &"ferrugem_especial", &"eco_esquiva", &"combo_tempo_guardado"])
	var gave_way: int = 0
	for seed_value: int in range(1, 301):
		var plain: Array[Dictionary] = CardOffer.roll(packed, _rng(seed_value), [], false, false, 1)
		var offer: Array[Dictionary] = CardOffer.roll(packed, _rng(seed_value), [], false, false, 1, {"suit": "pressa", "rng": _rng(seed_value), "bonus_levels": 1})
		assert_true(_has_combo(plain), "sem Hora, a garantia traz o combo (semente %d)" % seed_value)
		assert_gte(_suit_count(offer, "pressa"), 1, "com Hora a oferta tem Pressa (semente %d)" % seed_value)
		assert_false(_has_combo(offer), "e o combo cedeu o lugar (semente %d)" % seed_value)
		assert_eq(offer.size(), 3, "3 cartas (semente %d)" % seed_value)
		var trocas: int = 0
		for item: Dictionary in offer:
			trocas += 1 if item["kind"] == &"troca" else 0
		assert_lte(trocas, 1, "no máximo 1 troca (semente %d)" % seed_value)
		gave_way += 1
	assert_eq(gave_way, 300, "cedeu em todas")


func test_o_combo_nao_tem_bonus_da_hora() -> void:
	_inject_combos()
	var deck: CardDeck = _deck([&"pausa_ataque", &"ferrugem_especial"])
	for seed_value: int in range(1, 201):
		var offer: Array[Dictionary] = CardOffer.roll(deck, _rng(seed_value), [], false, false, 1, {"suit": "pausa", "rng": _rng(seed_value), "bonus_levels": 1})
		for item: Dictionary in offer:
			if item["slot"] == CardDeck.COMBO_SLOT:
				assert_eq(int(item["level_after"]), 1, "o combo segue no nível único (semente %d)" % seed_value)
				assert_false(item.has("hour_bonus"), "sem bônus da Hora (semente %d)" % seed_value)


# ------------------------------------------------------------------ (e) a tentativa

func _run(seed_value: int = 40) -> TowerRun:
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = FakeInput.new()
	run.enable_offers()
	run.enable_draw(seed_value)
	add_child_autofree(run)
	return run


func test_cada_sala_recebe_a_hora_do_plano() -> void:
	for index: int in range(0, 4):
		var run: TowerRun = _run(40 + index)
		run.use_tower("vigia")
		run.start(index)
		var expected: StringName = run.plan.hour_at(index)
		assert_eq(run.room.hour_id, expected, "a sala da posição %d leva a Hora do plano" % (index + 1))
		if expected == &"":
			assert_true(run.room.hour_cfg.is_empty(), "sem Hora, sem dados")
		else:
			assert_eq(str(run.room.hour_cfg["suit"]), SUIT_OF_HOUR[String(expected)], "e os dados dela")
			assert_gt(index, 0, "a sala 1 nunca")
		assert_eq(run.room.par_seconds(), GameData.num(GameData.room(run.room.room_id), "par_seconds", 0.0) + GameData.num(run.room.hour_cfg, "par_add_seconds", 0.0), "a meta soma o par_add_seconds")


func _open_hour_offer(run: TowerRun, hour: StringName) -> void:
	run.room.hour_id = hour
	run.room.hour_cfg = RunPlan.hour_cfg(_hours_cfg(), hour)
	run._offers_opened = 1
	run._open_offer()


func _index_of_suit(offer: Array[Dictionary], suit: String) -> int:
	for i: int in offer.size():
		if offer[i]["slot"] != CardDeck.COMBO_SLOT and str(CardFactory.suit_of(offer[i]["id"])) == suit:
			return i
	return -1


func test_escolher_a_carta_da_hora_soma_1_nivel_e_soma_com_o_na_hora_ate_o_n3() -> void:
	var run: TowerRun = _run()
	run.start(1)
	_open_hour_offer(run, &"pesada")
	assert_eq(run.offer_hour(), &"pesada", "a oferta aberta diz a Hora")
	var index: int = _index_of_suit(run.offer, "ferrugem")
	assert_gte(index, 0, "a oferta traz uma carta de Ferrugem")
	assert_eq(int(run.offer[index].get("hour_bonus", 0)), 1, "com o selo da Hora")
	var taken: Dictionary = run.choose_card(index)
	assert_eq(int(taken["level"]), 2, "Nova de Ferrugem na Hora Pesada: N2")
	assert_eq(run.offer_hour(), &"", "escolhida, a Hora da oferta some")
	# Com o "Na hora" soma +1 e o teto é o N3.
	var second: TowerRun = _run()
	second.start(1)
	_open_hour_offer(second, &"surda")
	second._offer_on_time = true
	var pick: int = _index_of_suit(second.offer, "pausa")
	var both: Dictionary = second.choose_card(pick)
	assert_eq(int(both["level"]), 3, "Nova N1 + Hora + Na hora = N3")
	# Uma carta que não é do naipe só leva o "Na hora".
	var third: TowerRun = _run()
	third.start(1)
	_open_hour_offer(third, &"surda")
	third._offer_on_time = true
	var other: int = -1
	for i: int in third.offer.size():
		if third.offer[i]["slot"] != CardDeck.COMBO_SLOT and str(CardFactory.suit_of(third.offer[i]["id"])) != "pausa":
			other = i
	assert_gte(other, 0, "a oferta também traz uma carta de outro naipe")
	var plain: Dictionary = third.choose_card(other)
	assert_eq(int(plain["level"]), 2, "outro naipe: só o 'Na hora' (N2)")


func test_o_teto_do_baralho_segura_o_n3() -> void:
	var run: TowerRun = _run()
	run.start(1)
	run.deck.take(&"ferrugem_ataque", 1)  # N2
	_open_hour_offer(run, &"pesada")
	run._offer_on_time = true
	var index: int = _index_of_suit(run.offer, "ferrugem")
	var taken: Dictionary = run.choose_card(index)
	assert_lte(int(taken["level"]), CardFactory.max_level(), "nunca passa do N3")


func test_oferta_sem_hora_nao_traz_selo_nem_hora() -> void:
	var run: TowerRun = _run()
	run.start(1)
	run.room.hour_id = &""
	run.room.hour_cfg = {}
	run._offers_opened = 1
	run._open_offer()
	assert_eq(run.offer_hour(), &"", "sem Hora")
	for item: Dictionary in run.offer:
		assert_false(item.has("hour_bonus"), "sem selo")
