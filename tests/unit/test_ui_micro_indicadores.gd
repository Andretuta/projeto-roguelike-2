extends GutTest
## Os dois micro-indicadores do HUD ([2] Programador de UI e HUD; pedido do chefe, 02/12/2026):
##   1) anel ciano da recarga do Instante Perfeito em volta do ponto da Esquiva;
##   2) fio âmbar-violeta + pulso na vaga do Combo enquanto a janela da Pós-imagem está armada.
## Só mostram: leem cooldown_left() / window_left() dos mods de verdade e os eventos Hero.card_effect (um canal por fato:
## "recarga" do Instante Perfeito com data.seconds; "janela_armada" da Pós-imagem com data.seconds). Cada aceite com tempo
## roda a 60 e a 144 qps. Sem janela: só --headless.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {"size_u": [20, 12], "hero_start": [10, 6], "attack_tokens": {"melee": 2, "ranged": 1}, "token_rest": 0.0, "waves": []}
const RATES: Array[int] = [60, 144]
const COMBO_DECK: Array = [&"pressa_esquiva", &"eco_especial", &"combo_pos_imagem"]


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		return current


var _room: CombatRoom = null
var _hero: Hero = null


func _room_with(ids: Array) -> CardDeck:
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = FakeInput.new()
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_room.world.hold_enemies(9999.0)
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	var deck: CardDeck = CardDeck.new()
	for id: StringName in ids:
		deck.take(id)
	deck.bind(_hero)
	return deck


func _hud() -> CombatHud:
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	hud.bind(_room)
	return hud


func _slots(deck: CardDeck) -> CardSlots:
	var slots: CardSlots = CardSlots.new()
	add_child_autofree(slots)
	slots.bind(deck)
	slots.bind_hero(_hero)
	return slots


func _mod_with(method: StringName) -> CombatModifier:
	for modifier: CombatModifier in _hero.modifiers():
		if modifier.has_method(method):
			return modifier
	return null


func _run(seconds: float, rate: int) -> void:
	for i: int in roundi(seconds * float(rate)):
		_room.world.step(1.0 / float(rate))


func _avoid(modifier: CombatModifier) -> void:
	modifier.on_hit_avoided(_hero, Strike.new())


# ------------------------------------------------------------------------------------- Anel do Instante Perfeito

func test_o_anel_nao_aparece_antes_do_instante_perfeito_disparar() -> void:
	_room_with([&"pausa_esquiva"])
	var hud: CombatHud = _hud()
	assert_eq(hud.recharge_progress(), 1.0, "Regra: sem recarga em andamento o anel não existe (progresso cheio).")


func test_o_anel_enche_com_a_recarga_do_mod_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		_room_with([&"pausa_esquiva"])
		var hud: CombatHud = _hud()
		var mod: CombatModifier = _mod_with(&"cooldown_left")
		assert_not_null(mod, "Regra: o mod do Instante Perfeito tem cooldown_left() (%d qps)." % rate)
		_avoid(mod)
		var total: float = float(mod.call(&"cooldown_left"))
		assert_gt(total, 0.0)
		assert_almost_eq(hud.recharge_progress(), 0.0, 0.001, "Regra: recém disparado = anel vazio (%d qps)." % rate)
		_run(total * 0.5, rate)
		assert_almost_eq(hud.recharge_progress(), 0.5, 0.03, "Regra: na metade da recarga o anel está pela metade (%d qps)." % rate)
		_run(total, rate)
		assert_eq(hud.recharge_progress(), 1.0, "Regra: recarga pronta = anel some (%d qps)." % rate)
		_room.free()


func test_a_recarga_de_outra_vaga_nao_apaga_nem_troca_o_anel() -> void:
	_room_with([&"pausa_esquiva"])
	var hud: CombatHud = _hud()
	var mod: CombatModifier = _mod_with(&"cooldown_left")
	_avoid(mod)
	_run(0.5, 60)
	var before: float = hud.recharge_progress()
	# A Badalada Rápida (vaga do Especial) também emite "recarga", com outro sentido (segundos tirados): não é o anel.
	_hero.card_effect.emit(&"pressa_especial", Hero.EFFECT_RECHARGE, _hero.ground_pos, {"seconds": 1.4, "cooldown_left": 2.0})
	assert_almost_eq(hud.recharge_progress(), before, 0.03, "Regra: 'recarga' de carta que não é da Esquiva não mexe no anel.")
	# E o aviso velho (janela_armada com cooldown) não vale mais: um canal por fato.
	_hero.card_effect.emit(&"pausa_esquiva", Hero.EFFECT_WINDOW_ARMED, _hero.ground_pos, {"seconds": 2.0, "cooldown": 9.0})
	assert_almost_eq(hud.recharge_progress(), before, 0.03, "Regra: o anel só segue o canal 'recarga' (data.seconds).")


# --------------------------------------------------------------------------------- Fio e pulso do combo

func _arm_window(rate: int) -> Array:
	var deck: CardDeck = _room_with(COMBO_DECK)
	var slots: CardSlots = _slots(deck)
	var combo: CombatModifier = _mod_with(&"window_left")
	assert_not_null(combo, "Regra: a Pós-imagem está equipada (%d qps)." % rate)
	combo.on_dodge_started(_hero, _hero.ground_pos, Vector2.UP)
	return [slots, combo]


func test_o_fio_nasce_cheio_e_o_pulso_acende_a_vaga_do_combo() -> void:
	var pair: Array = _arm_window(60)
	var slots: CardSlots = pair[0]
	assert_almost_eq(slots.window_fraction(), 1.0, 0.001, "Regra: janela recém armada = fio cheio.")
	assert_gt(slots.lit_left(CardSlots.COMBO_INDEX), 0.0, "Regra: armar a janela pulsa a vaga do combo.")
	var thread: Control = slots._rows[CardSlots.COMBO_INDEX]["thread"]
	assert_true(thread.visible)
	assert_almost_eq(thread.size.x, CardSlots.THUMB_SIZE.x, 0.5, "Regra: fio cheio = largura da miniatura.")


func test_o_fio_acompanha_a_janela_e_some_ao_fechar_a_60_e_a_144_qps() -> void:
	for rate: int in RATES:
		var pair: Array = _arm_window(rate)
		var slots: CardSlots = pair[0]
		var combo: CombatModifier = pair[1]
		var total: float = float(combo.call(&"window_left"))
		_run(total * 0.5, rate)
		slots._process(0.0)
		assert_almost_eq(slots.window_fraction(), 0.5, 0.03, "Regra: na metade da janela o fio está pela metade (%d qps)." % rate)
		_run(total, rate)
		slots._process(0.0)
		assert_eq(slots.window_fraction(), 0.0, "Regra: janela fechada = sem fio (%d qps)." % rate)
		assert_false((slots._rows[CardSlots.COMBO_INDEX]["thread"] as Control).visible)
		slots.free()
		_room.free()


func test_o_golpe_que_usa_a_janela_apaga_o_fio_na_hora() -> void:
	var pair: Array = _arm_window(60)
	var slots: CardSlots = pair[0]
	var combo: CombatModifier = pair[1]
	var strike: Strike = Strike.new()
	strike.kind = Strike.KIND_ATTACK
	strike.source = _hero
	strike.damage = 10.0
	combo.on_strike_started(_hero, strike)
	slots._process(0.0)
	assert_eq(float(combo.call(&"window_left")), 0.0, "Regra: o mod gastou a janela.")
	assert_eq(slots.window_fraction(), 0.0, "Regra: janela gasta = fio some (lido do mod, sem evento novo).")


func test_o_fio_para_na_hora_parada_porque_le_o_mod() -> void:
	var pair: Array = _arm_window(60)
	var slots: CardSlots = pair[0]
	var combo: CombatModifier = pair[1]
	_run(0.2, 60)
	slots._process(0.0)
	var before: float = slots.window_fraction()
	var stop: HoraParada = _room.world.time_stop
	if stop == null:
		pending("sem Hora Parada nesta sala")
		return
	stop.set_corda(stop.corda_max())
	stop.toggle()
	var frozen: float = float(combo.call(&"window_left"))
	_run(0.3, 60)
	slots._process(0.0)
	assert_almost_eq(float(combo.call(&"window_left")), frozen, 0.001, "Regra: o mod congela a janela na Hora Parada.")
	assert_almost_eq(slots.window_fraction(), before, 0.001, "Regra: o fio fica parado junto.")
