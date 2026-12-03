extends GutTest
## O sinal circle_stab_falling do Vigia (02/12/2026, pedido do Programador de Gameplay para o som boss_vigia_stab_land): a lâmina de cada
## círculo da Estocada (D) começa a cair stab_fall_s (boss_vigia.json, 0,15 s) antes do circle_struck. Um sinal por círculo, na ordem,
## a 60 e a 144 quadros por segundo; o tempo vem dos dados, não do código. Sala de combate de verdade, sem janela, mundo andado à mão.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ARENA: Dictionary = {
	"size_u": [36, 36],
	"hero_start": [18, 32],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const RATES: Array[float] = [60.0, 144.0]

var _room: CombatRoom = null
var _world: CombatWorld = null
var _boss: Vigia = null


func _make_boss() -> void:
	HoraParada.forget_run()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = GameData.merged(ARENA, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world
	_room.hero.max_health = 100000.0
	_room.hero.health = 100000.0
	_world.feel["hitstop_hero_hurt"] = 0.0
	var entry: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary).get("vigia", {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"})
	_boss = (load("res://scenes/actors/boss_vigia.tscn") as PackedScene).instantiate()
	_boss.setup(&"vigia", entry, 0.0)
	_world.add_enemy(_boss, Vector2(18.0, 18.0))
	for _i: int in 250:
		_world.step(1.0 / 120.0)
	_boss._pause_left = 1000.0
	_boss.enter_phase(1)
	_boss._pause_left = 1000.0


# Roda uma Estocada inteira a `rate` qps e devolve {"fall": [tempos], "struck": [tempos], "fall_index": [...], "struck_index": [...]}.
func _estocada(rate: float, fall_override: float = -1.0) -> Dictionary:
	_make_boss()
	_room.hero.ground_pos = Vector2(18.0, 26.0)
	if fall_override >= 0.0:
		(_boss._attacks["D"] as VigiaAttack).stab_fall_s = fall_override
	var log: Dictionary = {"fall": [], "struck": [], "fall_index": [], "struck_index": []}
	var clock: Array[float] = [0.0]
	_boss.circle_stab_falling.connect(func(index: int) -> void:
		(log["fall"] as Array).append(clock[0])
		(log["fall_index"] as Array).append(index))
	_boss.circle_struck.connect(func(index: int) -> void:
		(log["struck"] as Array).append(clock[0])
		(log["struck_index"] as Array).append(index))
	_boss.begin_attack("D")
	var step: float = 1.0 / rate
	var guard: int = 0
	while _boss.current_attack != null and guard < 20000:
		_world.step(step)
		clock[0] += step
		guard += 1
	return log


func test_the_data_has_the_fall_time_of_the_stab() -> void:
	var data: Dictionary = GameData.load_json("res://assets/data/boss_vigia.json")
	var attack: VigiaAttack = VigiaAttack.from_data("D", ((data["vigia"] as Dictionary)["attacks"] as Dictionary)["D"])
	assert_almost_eq(attack.stab_fall_s, 0.15, 0.0001, "stab_fall_s vem de boss_vigia.json")
	assert_almost_eq(attack.circle_hit(2) - attack.circle_fall(2), 0.15, 0.0001)
	attack.stab_fall_s = 5.0
	assert_almost_eq(attack.circle_fall(2), attack.circle_start(2), 0.0001, "nunca antes do começo do aviso do círculo")


func test_one_signal_per_circle_in_order_0_15_s_before_each_strike_at_60_and_144_fps() -> void:
	for rate: float in RATES:
		var log: Dictionary = await _estocada(rate)
		var count: int = ((_boss._attacks["D"] as VigiaAttack).count)
		assert_eq((log["fall"] as Array).size(), count, "%d qps: 1 sinal por círculo" % int(rate))
		assert_eq((log["struck"] as Array).size(), count, "%d qps: 1 batida por círculo" % int(rate))
		assert_eq(log["fall_index"], log["struck_index"], "%d qps: na mesma ordem 0, 1, 2…" % int(rate))
		for i: int in mini((log["fall"] as Array).size(), (log["struck"] as Array).size()):
			var gap: float = float(log["struck"][i]) - float(log["fall"][i])
			assert_almost_eq(gap, 0.15, 1.0 / rate + 0.001, "%d qps, círculo %d: o sinal sai 0,15 s antes da batida (%.4f)" % [int(rate), i, gap])
			assert_true(float(log["fall"][i]) <= float(log["struck"][i]), "o sinal nunca vem depois da batida")


func test_the_time_comes_from_the_data_not_the_code() -> void:
	for rate: float in RATES:
		var log: Dictionary = await _estocada(rate, 0.3)
		assert_eq((log["fall"] as Array).size(), (_boss._attacks["D"] as VigiaAttack).count)
		for i: int in (log["fall"] as Array).size():
			assert_almost_eq(float(log["struck"][i]) - float(log["fall"][i]), 0.3, 1.0 / rate + 0.001, "%d qps: com 0,3 s nos dados, o sinal sai 0,3 s antes" % int(rate))
