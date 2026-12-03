extends GutTest
## Integração da semente (T5, 01/12/2026). Mesma semente, mesma partida:
##   (a) duas rodadas do acaso da tentativa dão a mesma ordem de andares, as mesmas variantes
##       e as mesmas 4 ofertas de carta na mesma ordem (a 1ª oferta cumpre a regra da 1ª oferta);
##   (b) duas salas montadas pelo mesmo plano dão os mesmos pontos de surgimento na 1ª onda,
##       com o herói parado;
##   (c) a sala 4 em variante B tem o elite (marca corda_dupla) na onda 3, com vida 188.
## Usa RunPlan, CardOffer, CardDeck e CombatRoom reais; só lê os dados de combat_rooms.json.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const SEEDS: Array[int] = [1, 2, 4242]
const OFFERS: int = 4
const OFFER_SIZE: int = 3
# Índice da onda (0 = a 1ª) com o elite na sala 4 B.
const WAVE_ELITE: int = 2
const ELITE_HEALTH: float = 188.0


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


# Uma tentativa sorteada pela semente, como a torre faz.
func _plan(seed_value: int) -> RunPlan:
	return RunPlan.for_tower(GameData.tower(), seed_value)


# Uma rodada do acaso da tentativa: a ordem e as variantes do plano e as 4 ofertas.
# Depois de cada oferta, o jogador leva a 1ª carta oferecida (o baralho muda a oferta seguinte).
func _round(seed_value: int) -> Dictionary:
	var plan: RunPlan = _plan(seed_value)
	var deck: CardDeck = CardDeck.new()
	var offers: Array = []
	for index: int in OFFERS:
		var offer: Array[Dictionary] = CardOffer.roll(deck, plan.offers_rng, [], index == 0)
		offers.append(offer)
		if not offer.is_empty():
			deck.take(StringName(offer[0]["id"]), 0)
	return {
		"plano": plan.describe(),
		"andares": plan.floors,
		"variantes": plan.variants,
		"ofertas": offers,
	}


# Uma sala montada pelo plano na posição dada, com o acaso de surgimento do andar.
func _room_from_plan(plan: RunPlan, position: int) -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = plan.floors[position]
	room.wave_variant = plan.variant_at(position)
	room.floor_override = position + 1
	room.spawn_rng = plan.spawn_rng(position)
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


# Sala "casa_pesos_4" em variante dada, sem plano (só para a onda e o elite).
func _room_direct(variant: int) -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_id = "casa_pesos_4"
	room.wave_variant = variant
	room.floor_override = 4
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


# Pontos da 1ª onda: onde os avisos de surgimento vão aparecer e onde já estão os inimigos.
func _first_wave_points(plan: RunPlan, position: int) -> Array[Vector2]:
	var room: CombatRoom = _room_from_plan(plan, position)
	room._tick_spawns(0.0)
	var points: Array[Vector2] = []
	for mark: Dictionary in room.world.spawn_marks:
		points.append(mark["at"])
	for enemy: Enemy in room.world.enemies:
		points.append(enemy.ground_pos)
	return points


func test_mesma_semente_mesma_ordem_variantes_e_ofertas() -> void:
	for seed_value: int in SEEDS:
		var first: Dictionary = _round(seed_value)
		var second: Dictionary = _round(seed_value)
		assert_eq(first["plano"], second["plano"], "Semente %d: a ordem e as variantes saem iguais nas duas rodadas." % seed_value)
		assert_eq(first["andares"], second["andares"], "Semente %d: a ordem dos andares sai igual." % seed_value)
		assert_eq(first["variantes"], second["variantes"], "Semente %d: as variantes saem iguais." % seed_value)
		assert_eq(first["ofertas"], second["ofertas"], "Semente %d: as %d ofertas saem iguais, na mesma ordem." % [seed_value, OFFERS])


func test_ordem_das_cartas_e_alfabetica_pelo_texto() -> void:
	# Regressão: StringName.sort() ordena pelo endereço na memória (muda entre execuções).
	var names: Array[String] = []
	for id: StringName in CardFactory.ids():
		names.append(str(id))
	var sorted: Array[String] = names.duplicate()
	sorted.sort()
	assert_eq(names, sorted, "Regra: a ordem das cartas (sorteio) é alfabética pelo texto, em qualquer execução.")


func test_primeira_oferta_cumpre_a_regra_com_a_semente() -> void:
	for seed_value: int in SEEDS:
		var first_offer: Array = _round(seed_value)["ofertas"][0]
		assert_eq(first_offer.size(), OFFER_SIZE, "Semente %d: a 1ª oferta tem %d cartas." % [seed_value, OFFER_SIZE])
		var suits: Dictionary = {}
		var has_attack: bool = false
		for item: Dictionary in first_offer:
			suits[CardFactory.suit_of(StringName(item["id"]))] = true
			if str(item["slot"]) == "attack":
				has_attack = true
		assert_eq(suits.size(), 3, "Semente %d: a 1ª oferta tem 3 naipes diferentes." % seed_value)
		assert_true(has_attack, "Semente %d: a 1ª oferta tem pelo menos 1 carta de Ataque." % seed_value)


func test_mesma_semente_mesmos_pontos_de_surgimento_na_primeira_onda() -> void:
	for seed_value: int in SEEDS:
		var plan: RunPlan = _plan(seed_value)
		for position: int in plan.floors.size():
			var first: Array[Vector2] = _first_wave_points(plan, position)
			var second: Array[Vector2] = _first_wave_points(plan, position)
			assert_gt(first.size(), 0, "Semente %d, andar %d (%s): a 1ª onda tem pontos." % [seed_value, position + 1, plan.floors[position]])
			assert_eq(first, second, "Semente %d, andar %d (%s): os pontos da 1ª onda saem iguais, com o herói parado." % [seed_value, position + 1, plan.floors[position]])


func test_sala_4_variante_b_tem_elite_na_onda_3_com_vida_188() -> void:
	var room_cfg: Dictionary = GameData.room("casa_pesos_4")
	assert_gt(RunPlan.variant_count(room_cfg), 0, "A sala 4 tem a variante B (wave_variants).")
	var wave: Dictionary = RunPlan.waves_for(room_cfg, 1)[WAVE_ELITE]
	var has_elite_group: bool = false
	for group: Variant in wave.get("groups", []):
		if str((group as Dictionary).get("mark", "")) == "corda_dupla":
			has_elite_group = true
	assert_true(has_elite_group, "Dados: a onda 3 da variante B tem o grupo com a marca corda_dupla.")

	var room: CombatRoom = _room_direct(1)
	# A fila da 1ª onda sai, para ver só a onda 3.
	room._queue.clear()
	room._start_wave(WAVE_ELITE)
	room._tick_spawns(0.0)
	var marks_found: int = 0
	for mark: Dictionary in room.world.spawn_marks:
		if str(mark["mark"]) == "corda_dupla":
			marks_found += 1
			assert_almost_eq(float(mark["health_scale"]), 2.5, 0.001, "Sala 4 B: o aviso do elite usa escala de vida 2,5.")
	assert_eq(marks_found, 1, "Sala 4 B: a onda 3 abre um aviso de elite (corda_dupla).")

	room._tick_spawns(10.0)
	var elites: Array[Enemy] = []
	for enemy: Enemy in room.world.enemies:
		if enemy.is_elite:
			elites.append(enemy)
	assert_eq(elites.size(), 1, "Sala 4 B: a onda 3 tem 1 elite em campo.")
	if elites.size() == 1:
		assert_almost_eq(elites[0].max_health, ELITE_HEALTH, 0.001, "Sala 4 B: o elite da onda 3 tem vida 188 (75 × 2,5).")
