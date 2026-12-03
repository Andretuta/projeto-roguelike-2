extends GutTest
## Efeitos visuais das cartas (CardFx, 01/12/2026), sem janela:
##   (a) o CardFx entra no desenho do chão depois do herói e antes dos inimigos e do CombatFx;
##   (b) o efeito não gasta o randi() global que o jogo usa (inimigos, sala): com e sem carta, o sorteio é o mesmo;
##   (c) a poça da esquiva ganha a cor do naipe só com carta na vaga da esquiva;
##   (d) o eco da Badalada Dupla é desenhado pelo CardFx e o CombatFx não repete o desenho;
##   (e) "enabled": false no bloco "cartas" desliga tudo e o jogo segue sem o CardFx.
## As cartas pedidas são as de cards.json (pressa_ataque, pressa_esquiva, eco_especial).

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}


class FakeInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _room_with(cards: Array) -> CombatRoom:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = FakeInput.new()
	room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	room.world.hold_enemies(9999.0)
	var deck: CardDeck = CardDeck.new()
	for pair: Array in cards:
		deck.take(StringName(pair[0]), int(pair[1]) - 1)
	deck.bind(room.hero)
	return room


func _strike(kind: StringName, is_echo: bool) -> Strike:
	var strike: Strike = Strike.new()
	strike.kind = kind
	strike.origin = Vector2(10.0, 6.0)
	strike.direction = Vector2.RIGHT
	strike.reach = 1.6
	strike.arc_degrees = 120.0
	strike.is_echo = is_echo
	return strike


func test_o_cardfx_desenha_depois_do_heroi_e_antes_dos_inimigos() -> void:
	var room: CombatRoom = _room_with([["pressa_ataque", 1]])
	var cards: CardFx = room.world.fx.cards
	assert_not_null(cards, "Regra: com o bloco 'cartas' ligado, o CombatFx cria o CardFx.")
	if cards == null:
		return
	var list: Array[Node2D] = room.world.ground_drawables()
	var at: int = list.find(cards)
	assert_gt(at, list.find(room.hero), "Regra: o CardFx desenha depois do herói.")
	assert_lt(at, list.find(room.world.fx), "Regra: e antes do CombatFx.")
	assert_eq(cards.get_parent(), room.world.fx, "Regra: o CardFx é filho do CombatFx.")


func test_o_efeito_nao_gasta_o_sorteio_global_do_jogo() -> void:
	var room: CombatRoom = _room_with([["pressa_ataque", 1], ["eco_especial", 1], ["pressa_esquiva", 1]])
	var cards: CardFx = room.world.fx.cards
	assert_not_null(cards)
	if cards == null:
		return
	seed(4242)
	var expected: Array[int] = [randi(), randi(), randi()]
	seed(4242)
	for i: int in 6:
		room.world.fx.strike_shape(_strike(Strike.KIND_ATTACK, false))
		room.world.fx.strike_shape(_strike(Strike.KIND_SPECIAL, false))
		room.world.fx.strike_shape(_strike(Strike.KIND_SPECIAL, true))
	assert_gt(cards._items.size(), 0, "Regra: os golpes criaram efeitos (senão o teste não prova nada).")
	var got: Array[int] = [randi(), randi(), randi()]
	assert_eq(got, expected, "Regra: o CardFx sorteia num fluxo próprio; o randi() do jogo segue o mesmo.")


func test_a_poca_da_esquiva_ganha_o_naipe_so_com_carta_na_vaga() -> void:
	var plain: CombatRoom = _room_with([])
	plain.world.fx.cards.tick(0.016)
	assert_eq(plain.hero.trail_color, Palette.TIME_CYAN, "Regra: sem carta na esquiva a poça continua ciano.")
	var with_card: CombatRoom = _room_with([["pressa_esquiva", 1]])
	with_card.world.fx.cards.tick(0.016)
	assert_eq(with_card.hero.trail_color, Palette.suit("pressa"), "Regra: com Passo Duplo a poça vai na cor da Pressa.")
	var attack_only: CombatRoom = _room_with([["pressa_ataque", 1]])
	attack_only.world.fx.cards.tick(0.016)
	assert_eq(attack_only.hero.trail_color, Palette.TIME_CYAN, "Regra: carta de ataque não pinta a esquiva.")


func test_o_eco_da_badalada_dupla_e_desenhado_pelo_cardfx() -> void:
	var room: CombatRoom = _room_with([["eco_especial", 1]])
	var cards: CardFx = room.world.fx.cards
	assert_not_null(cards)
	if cards == null:
		return
	assert_false(cards.on_strike(_strike(Strike.KIND_SPECIAL, false)), "Regra: o golpe de verdade segue no desenho de sempre.")
	assert_true(cards.on_strike(_strike(Strike.KIND_SPECIAL, true)), "Regra: o eco é desenhado pelo CardFx.")
	var before: int = room.world.fx._items.size()
	room.world.fx.strike_shape(_strike(Strike.KIND_SPECIAL, true))
	assert_eq(room.world.fx._items.size(), before, "Regra: o CombatFx não repete o desenho do eco.")


func _count(cards: CardFx, kind: int) -> int:
	return cards._items.filter(func(item: Dictionary) -> bool: return int(item["kind"]) == kind).size()


func _enemy(room: CombatRoom) -> Enemy:
	var all: Dictionary = GameData.load_json("res://assets/data/combat_enemies.json")["enemies"]
	var cfg: Dictionary = (all["tique"] as Dictionary).duplicate(true)
	cfg["max_health"] = 100000.0
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"tique", cfg, 0.0)
	room.world.add_enemy(enemy, Vector2(12.0, 6.0))
	return enemy


# [02/12] Leitura nova: Hero.card_effect e EnemyStatus (Programador Líder), no lugar do estado guardado nas cartas.
func test_o_anel_do_eco_nasce_do_card_effect_e_para_na_hora_parada() -> void:
	var room: CombatRoom = _room_with([["eco_especial", 1]])
	var cards: CardFx = room.world.fx.cards
	room.hero.card_effect.emit(&"eco_especial", Hero.EFFECT_ECO_SCHEDULED, Vector2(10.0, 6.0),
			{"delay": 0.8, "seconds": 0.8, "shape": &"circle", "radius": 1.8})
	assert_eq(_count(cards, CardFx.Kind.ECO_FECHA), 1, "Regra: eco_agendado cria o anel que se fecha.")
	var ring: Dictionary = cards._items.filter(func(item: Dictionary) -> bool:
		return int(item["kind"]) == CardFx.Kind.ECO_FECHA)[0]
	assert_almost_eq(float(ring["reach"]), 1.8, 0.001, "Regra: o raio vem do data (radius no círculo).")
	cards.tick(0.1)
	assert_almost_eq(float(ring["age"]), 0.1, 0.001)
	room.world.time_stop.set_corda(room.world.time_stop.corda_max())
	room.world.time_stop.toggle()
	assert_true(room.world.time_stop.is_stopped(), "a Hora Parada ligou (senão o teste não prova nada)")
	cards.tick(0.3)
	assert_almost_eq(float(ring["age"]), 0.1, 0.001, "Regra: na Hora Parada o anel para, como o eco que espera.")


func test_o_pulso_da_ferrugem_vem_do_enemy_status_sem_carta_de_lamina() -> void:
	var room: CombatRoom = _room_with([])
	var cards: CardFx = room.world.fx.cards
	var enemy: Enemy = _enemy(room)
	cards.tick(0.016)
	enemy.status.pulsed.emit(3, 4.5)
	assert_eq(_count(cards, CardFx.Kind.CLARAO), 1, "Regra: todo pulso de Ferrugem pisca, de qualquer carta.")
	assert_eq(_count(cards, CardFx.Kind.MANCHA), 1)
	assert_eq(_count(cards, CardFx.Kind.NUMERO), 0, "Regra: o número do pulso é do DamageNumbers, não do CardFx.")


func test_o_verniz_do_parado_le_o_enemy_status() -> void:
	var room: CombatRoom = _room_with([])
	var cards: CardFx = room.world.fx.cards
	var enemy: Enemy = _enemy(room)
	assert_true(enemy.status.apply_stop(2.0), "o Parado pegou (senão o teste não prova nada)")
	cards.tick(0.016)
	assert_true(cards._rim_enemies.has(enemy.get_instance_id()), "Regra: inimigo Parado ganha o verniz.")
	enemy.status.clear(EnemyStatus.PARADO)
	cards.tick(0.016)
	assert_false(cards._rim_enemies.has(enemy.get_instance_id()), "Regra: o verniz sai quando o Parado acaba.")


func test_o_anel_do_lento_tem_12_tracos_e_some_no_parado() -> void:
	var room: CombatRoom = _room_with([])
	var cards: CardFx = room.world.fx.cards
	var enemy: Enemy = _enemy(room)
	cards._ground.clear()
	cards._g_lentos()
	assert_eq(cards._ground.points.size(), 0, "Regra: sem Lento, sem anel.")
	assert_true(enemy.status.apply_slow(0.5, 2.0), "o Lento pegou (senão o teste não prova nada)")
	enemy.status.tick(0.5)
	cards._ground.clear()
	cards._g_lentos()
	var one: int = cards._ground.points.size()
	assert_gt(one, 0, "Regra: inimigo Lento ganha o anel tracejado no chão.")
	assert_eq(one % 12, 0, "Regra: 12 traços iguais (marcas de relógio), nunca linha fechada.")
	assert_true(enemy.status.apply_stop(1.0))
	cards._ground.clear()
	cards._g_lentos()
	assert_eq(cards._ground.points.size(), 0, "Regra: Parado vence; sem anel no chão.")


func test_desligar_o_bloco_cartas_tira_o_cardfx_e_o_jogo_segue() -> void:
	var block: Dictionary = CardFx.load_cfg()
	assert_true(bool(block.get("enabled", false)), "Regra: o bloco 'cartas' vem ligado no vfx_jam.json.")
	block["enabled"] = false
	var off: CardFx = CardFx.create()
	var room: CombatRoom = _room_with([["pressa_ataque", 1]])
	block["enabled"] = true
	assert_null(off, "Regra: enabled false não cria o CardFx.")
	assert_null(room.world.fx.cards, "Regra: o CombatFx fica sem CardFx.")
	room.world.fx.strike_shape(_strike(Strike.KIND_ATTACK, false))
	room.world.step(1.0 / 60.0)
	assert_false(room.world.ground_drawables().has(null), "Regra: o desenho do chão segue sem o CardFx.")


# [02/12] Aura da escolha de carta (pedido 4c506df4): a UI chama aura_da_escolha(cor) quando a luz chega no herói.
func after_each() -> void:
	CardFx._aura_kept = Color(0, 0, 0, 0)


func test_a_aura_sobe_assenta_baixa_e_fica_atras_do_heroi() -> void:
	var room: CombatRoom = _room_with([["pressa_ataque", 1]])
	var cards: CardFx = room.world.fx.cards
	assert_true(cards.has_method(&"aura_da_escolha"), "Regra: a UI só chama se o método existir.")
	cards.draw_ground(room.world._decals)
	var without: int = cards._ground.points.size()
	cards.aura_da_escolha(Palette.suit("pressa"))
	for i: int in 15:
		room.world.step(1.0 / 60.0)
	assert_gt(cards.aura_level(), 0.95, "Regra: em 0,25 s a aura está no pico.")
	cards.draw_ground(room.world._decals)
	assert_gt(cards._ground.points.size(), without, "Regra: a aura é desenhada na camada do chão (atrás do corpo).")
	for i: int in 60:
		room.world.step(1.0 / 60.0)
	assert_almost_eq(cards.aura_level(), float(cards.cfg["aura"]["repouso_alfa"]), 0.001, "Regra: depois de ~0,8 s fica baixa (repouso).")
	assert_lt(room.world.ground_drawables().find(cards), room.world.ground_drawables().find(room.world.fx),
			"Regra: chão, abaixo dos bonecos.")


func test_a_aura_passa_para_a_sala_seguinte_so_com_carta() -> void:
	var room: CombatRoom = _room_with([["eco_especial", 1]])
	room.world.fx.cards.aura_da_escolha(Palette.suit("eco"))
	var next: CombatRoom = _room_with([["eco_especial", 1]])
	next.world.step(1.0 / 60.0)
	assert_almost_eq(next.world.fx.cards.aura_level(), float(next.world.fx.cards.cfg["aura"]["repouso_alfa"]), 0.001, "Regra: a sala nova já começa com a aura baixa.")
	var fresh: CombatRoom = _room_with([])
	fresh.world.step(1.0 / 60.0)
	assert_eq(fresh.world.fx.cards.aura_level(), 0.0, "Regra: tentativa nova sem carta, sem aura.")
