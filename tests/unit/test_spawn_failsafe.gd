extends GutTest
## Rede de segurança do nascimento (02/12/2026, bloqueio "sala presa em SPAWNING"): um inimigo cujo relógio não anda
## (fator de tempo 0) ficaria em SPAWNING para sempre; com "spawn_failsafe_seconds" (combat_enemies.json, 5 s) ele termina de
## nascer. O normal não muda (nasce em 1 s), 0 desliga, a Hora Parada e a pausa não contam (o mundo não anda). 60 e 144 qps.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {"size_u": [32, 24], "hero_start": [10, 6], "attack_tokens": {"melee": 2, "ranged": 1}, "token_rest": 0.0, "waves": []}
const RATES: Array[float] = [60.0, 144.0]

var _world: CombatWorld = null
var _saved: Variant = null


func before_each() -> void:
	HoraParada.forget_run()
	_saved = GameData._read(GameData.ENEMIES_PATH).get("spawn_failsafe_seconds", null)


func after_each() -> void:
	if _saved != null:
		GameData._read(GameData.ENEMIES_PATH)["spawn_failsafe_seconds"] = _saved


func _make(factor: float) -> Enemy:
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	_world = room.world
	var cfg: Dictionary = (GameData.load_json(GameData.ENEMIES_PATH)["enemies"] as Dictionary)["corda_curta"]
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 1.0)
	_world.add_enemy(enemy, Vector2(25.0, 16.0))
	enemy.time_factor = factor
	return enemy


func _run(seconds: float, rate: float) -> void:
	for _i: int in int(round(seconds * rate)):
		_world.step(1.0 / rate)


func test_the_data_has_the_net_and_the_normal_spawn_is_untouched() -> void:
	assert_eq(GameData.num(GameData.load_json(GameData.ENEMIES_PATH), "spawn_failsafe_seconds", -1.0), 5.0, "dado: 5 s")
	for rate: float in RATES:
		var enemy: Enemy = _make(1.0)
		_run(0.9, rate)
		assert_eq(enemy.state, Enemy.State.SPAWNING, "%d qps: ainda nascendo aos 0,9 s" % int(rate))
		_run(0.2, rate)
		assert_ne(enemy.state, Enemy.State.SPAWNING, "%d qps: nasce em 1 s como sempre" % int(rate))


func test_a_clock_stopped_enemy_finishes_spawning_after_the_net_time() -> void:
	for rate: float in RATES:
		var enemy: Enemy = _make(0.0)
		_run(4.8, rate)
		assert_eq(enemy.state, Enemy.State.SPAWNING, "%d qps: com o relógio parado segue em SPAWNING até perto de 5 s" % int(rate))
		_run(0.5, rate)
		assert_ne(enemy.state, Enemy.State.SPAWNING, "%d qps: passados 5 s de jogo ele termina de nascer" % int(rate))


func test_zero_turns_the_net_off() -> void:
	GameData._read(GameData.ENEMIES_PATH)["spawn_failsafe_seconds"] = 0.0
	var enemy: Enemy = _make(0.0)
	_run(8.0, 60.0)
	assert_eq(enemy.state, Enemy.State.SPAWNING, "com 0 nos dados a rede está desligada")


func test_the_hora_parada_does_not_count_toward_the_net() -> void:
	var enemy: Enemy = _make(0.0)
	_world.time_stop.set_corda(_world.time_stop.corda_max())
	_run(3.0, 60.0)
	_world.time_stop.toggle()
	assert_true(_world.time_stop.is_stopped())
	_run(2.5, 60.0)
	assert_eq(enemy.state, Enemy.State.SPAWNING, "na parada o relógio do inimigo não anda: 3 s + 2,5 s de parada ainda não valem 5 s")
