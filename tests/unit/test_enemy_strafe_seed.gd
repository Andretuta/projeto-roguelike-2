extends GutTest
## O sorteio do lado de strafe (MeleeEnemy e RangedEnemy) usa RNG próprio, nunca o randf() global:
## a mesma semente/posição repete a luta e não gasta o fluxo global do motor.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"


func _enemies_cfg() -> Dictionary:
	return (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)


func _make_room() -> CombatRoom:
	HoraParada.forget_run()
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.room_override = {
		"size_u": [20, 12],
		"hero_start": [10, 6],
		"attack_tokens": {"melee": 2, "ranged": 1},
		"token_rest": 0.0,
		"waves": [],
	}
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	return room


func test_melee_and_ranged_do_not_consume_global_rng() -> void:
	seed(20261201)
	var expected_next: int = randi()
	var room: CombatRoom = _make_room()
	var enemies: Dictionary = _enemies_cfg()
	seed(20261201)
	var melee: MeleeEnemy = (load(str((enemies["corda_curta"] as Dictionary)["scene"])) as PackedScene).instantiate()
	melee.setup(&"corda_curta", enemies["corda_curta"], 0.0)
	room.world.add_enemy(melee, Vector2(14.0, 6.0))
	var ranged: RangedEnemy = (load(str((enemies["atirador_ponteiros"] as Dictionary)["scene"])) as PackedScene).instantiate()
	ranged.setup(&"atirador_ponteiros", enemies["atirador_ponteiros"], 0.0)
	room.world.add_enemy(ranged, Vector2(16.0, 4.0))
	assert_eq(randi(), expected_next, "o RNG global não foi tocado ao criar inimigos")


func test_same_position_and_reseed_repeat_the_same_strafe_side() -> void:
	var room: CombatRoom = _make_room()
	var enemies: Dictionary = _enemies_cfg()
	var m1: MeleeEnemy = (load(str((enemies["corda_curta"] as Dictionary)["scene"])) as PackedScene).instantiate()
	m1.setup(&"corda_curta", enemies["corda_curta"], 0.0)
	room.world.add_enemy(m1, Vector2(14.5, 5.25))
	var m2: MeleeEnemy = (load(str((enemies["corda_curta"] as Dictionary)["scene"])) as PackedScene).instantiate()
	m2.setup(&"corda_curta", enemies["corda_curta"], 0.0)
	room.world.add_enemy(m2, Vector2(14.5, 5.25))
	assert_eq(m1._strafe_sign, m2._strafe_sign, "mesma posição repete o lado do Corda-Curta")

	var r1: RangedEnemy = (load(str((enemies["atirador_ponteiros"] as Dictionary)["scene"])) as PackedScene).instantiate()
	r1.setup(&"atirador_ponteiros", enemies["atirador_ponteiros"], 0.0)
	r1.reseed(777)
	room.world.add_enemy(r1, Vector2(16.0, 3.0))
	var r2: RangedEnemy = (load(str((enemies["atirador_ponteiros"] as Dictionary)["scene"])) as PackedScene).instantiate()
	r2.setup(&"atirador_ponteiros", enemies["atirador_ponteiros"], 0.0)
	r2.reseed(777)
	room.world.add_enemy(r2, Vector2(4.0, 9.0))
	assert_eq(r1._side_sign, r2._side_sign, "mesmo reseed repete o lado do Atirador")
