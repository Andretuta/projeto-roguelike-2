extends GutTest
## VOLTA AO 2D (02/12/2026): as funções _3d_test_* conferiam a arte 3D (atlas do herói, Atirador ou Tique) e estão desligadas (o GUT não roda função que começa com _); para religar com a arte 3D, tire o prefixo _3d_. Lista em tests/unit/antigo/LEIA_ME_volta_ao_2d.md.
## O ponteiro sai da PONTA DA BESTA (Programador de Inimigos e Projéteis, 02/12/2026): só o desenho muda. O ponto de voo real
## (ground_pos), o alcance, o acerto e o fim do voo são os de sempre; o deslocamento do desenho começa com a cabeça do ponteiro na
## ponta da besta (actor_sprites.json "muzzle_px" do Atirador, enemy_projectiles.json "muzzle") e some ao longo de blend_u U de voo.
## Sala de combate de verdade, sem janela, a 60 e a 144 quadros por segundo.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const RATES: Array[float] = [60.0, 144.0]
const TIP_SE: Vector2 = Vector2(51.8, -6.6)  # a ponta da besta (se) em relação ao ponto de voo: (51,8; -90,6) e a altura de voo 84

var _room: CombatRoom = null
var _world: CombatWorld = null
var _hero: Hero = null


func _make_room() -> void:
	HoraParada.forget_run()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = TEST_ROOM
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0


func _shoot(from: Vector2, velocity: Vector2, muzzle: Vector2) -> Projectile:
	var shot: Projectile = Projectile.new()
	shot.setup(velocity, 0.25, 8.0, 14.0, 84.0, null)
	assert_true(shot.configure(&"ponteiro"))
	if muzzle != Vector2.ZERO:
		shot.set_muzzle(muzzle)
	_world.add_projectile(shot, from)
	return shot


func _3d_test_the_data_has_the_tip_of_the_crossbow_and_the_blend() -> void:
	var table: Dictionary = GameData.actor_sprite("atirador_ponteiros").get("muzzle_px", {})
	assert_eq(table["se"], [51.8, -90.6])
	assert_eq(table["ne"], [40.4, -88.5])
	var kind: Dictionary = Projectile.kind_data(&"ponteiro")
	assert_eq(GameData.num(kind["muzzle"], "inset_px"), 30.0)
	assert_eq(GameData.num(kind["muzzle"], "blend_u"), 2.0)


func test_without_a_muzzle_the_drawing_is_where_it_always_was() -> void:
	_make_room()
	var shot: Projectile = _shoot(Vector2(5.0, 6.0), Vector2(10.0, 0.0), Vector2.ZERO)
	assert_eq(shot.muzzle_now(), Vector2.ZERO)
	_world.step(0.1)
	assert_eq(shot.muzzle_now(), Vector2.ZERO)


func test_the_head_of_the_bolt_starts_on_the_tip_and_the_offset_fades_to_zero_in_two_units() -> void:
	_make_room()
	var velocity: Vector2 = Vector2(10.0, 0.0)
	var shot: Projectile = _shoot(Vector2(5.0, 6.0), velocity, TIP_SE)
	var back: Vector2 = Iso.ground_dir_to_screen(velocity).normalized() * 30.0
	# No nascimento: o centro do desenho fica a 30 px atrás da ponta (a cabeça dele, meio comprimento adiante, fica na ponta).
	assert_almost_eq(shot.muzzle_now().x, (TIP_SE - back).x, 0.001)
	assert_almost_eq(shot.muzzle_now().y, (TIP_SE - back).y, 0.001)
	var last: float = shot.muzzle_now().length()
	var zero_at: float = -1.0
	for index: int in 40:
		_world.step(1.0 / 60.0)
		var now: float = shot.muzzle_now().length()
		assert_true(now <= last + 0.0001, "o deslocamento só diminui")
		last = now
		if now <= 0.0 and zero_at < 0.0:
			zero_at = _world.sim_time
	# 2 U a 10 U/s = 0,2 s: no quadro seguinte já é zero.
	assert_true(zero_at > 0.0 and zero_at <= 0.2 + 1.0 / 60.0 + 0.0001, "sumiu em ~0,2 s (%f)" % zero_at)


func _fly(rate: float, muzzle: Vector2) -> Dictionary:
	_make_room()
	_hero.ground_pos = Vector2(14.0, 6.0)
	var shot: Projectile = _shoot(Vector2(5.0, 6.0), Vector2(10.0, 0.0), muzzle)
	var positions: Array[Vector2] = []
	var hit: Dictionary = {"time": -1.0}
	var reasons: Array[StringName] = []
	shot.hit_hero.connect(func(_p: Projectile, _s: Strike) -> void: hit["time"] = _world.sim_time)
	shot.expired.connect(func(_p: Projectile, _at: Vector2, reason: StringName) -> void: reasons.append(reason))
	for _i: int in int(rate * 2.0):
		_world.step(1.0 / rate)
		positions.append(shot.ground_pos)
	return {"positions": positions, "hit_time": float(hit["time"]), "reasons": reasons}


func test_the_real_flight_hit_time_and_end_are_the_same_with_and_without_the_muzzle() -> void:
	for rate: float in RATES:
		var plain: Dictionary = _fly(rate, Vector2.ZERO)
		var tipped: Dictionary = _fly(rate, TIP_SE)
		assert_eq((plain["positions"] as Array).size(), (tipped["positions"] as Array).size())
		assert_eq(plain["positions"], tipped["positions"], "%d qps: a mesma trajetória, quadro a quadro" % int(rate))
		assert_eq(plain["hit_time"], tipped["hit_time"], "%d qps: acerta no mesmo instante" % int(rate))
		assert_true(float(tipped["hit_time"]) > 0.0, "o tiro acertou o herói parado")
		assert_eq(plain["reasons"], tipped["reasons"])


func test_a_range_end_flight_has_the_same_length_with_the_muzzle() -> void:
	for rate: float in RATES:
		var ends: Array[Vector2] = []
		for muzzle: Vector2 in [Vector2.ZERO, TIP_SE]:
			_make_room()
			_hero.ground_pos = Vector2(1.0, 1.0)
			var shot: Projectile = _shoot(Vector2(3.0, 6.0), Vector2(10.0, 0.0), muzzle)
			for _i: int in int(rate * 3.0):
				_world.step(1.0 / rate)
			ends.append(shot.ground_pos)
		assert_eq(ends[0], ends[1], "%d qps: cai no mesmo ponto do chão" % int(rate))


func test_the_trail_follows_the_drawn_bolt() -> void:
	_make_room()
	var shot: Projectile = _shoot(Vector2(5.0, 6.0), Vector2(10.0, 0.0), TIP_SE)
	_world.step(1.0 / 60.0)
	_world.step(1.0 / 60.0)
	assert_true(shot._trail.size() >= 2)
	var newest: Dictionary = shot._trail[shot._trail.size() - 1]
	assert_eq(newest["off"], shot.muzzle_now(), "o ponto novo do rastro leva o mesmo deslocamento do desenho")
	for _i: int in 30:
		_world.step(1.0 / 60.0)
	assert_eq(shot.muzzle_now(), Vector2.ZERO)


func _atirador() -> RangedEnemy:
	_make_room()
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["atirador_ponteiros"]
	var enemy: RangedEnemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"atirador_ponteiros", cfg, 0.0)
	_world.add_enemy(enemy, Vector2(17.0, 6.0))
	return enemy


func _3d_test_the_shooter_gives_the_tip_by_view_and_mirrors_it_with_the_flip() -> void:
	var enemy: RangedEnemy = _atirador()
	var sprite: ActorSprite = enemy.get_node_or_null(^"Sprite") as ActorSprite
	assert_not_null(sprite, "o Atirador tem o desenho 3D")
	sprite.flip_h = false
	sprite._side_now = "se"
	assert_true(enemy._muzzle_tip_px().is_equal_approx(Vector2(51.8, -6.6)), str(enemy._muzzle_tip_px()))
	sprite.flip_h = true
	assert_true(enemy._muzzle_tip_px().is_equal_approx(Vector2(-51.8, -6.6)), str(enemy._muzzle_tip_px()))
	sprite._side_now = "ne"
	sprite.flip_h = false
	assert_true(enemy._muzzle_tip_px().is_equal_approx(Vector2(40.4, -4.5)), str(enemy._muzzle_tip_px()))
	sprite._side_now = "nada"
	assert_eq(enemy._muzzle_tip_px(), Vector2.ZERO, "vista sem dado: o tiro nasce no eixo, como antes")


func _3d_test_the_shot_of_a_real_shooter_carries_the_tip_and_the_same_range() -> void:
	var enemy: RangedEnemy = _atirador()
	var fired: Array[Projectile] = []
	enemy.projectile_fired.connect(func(p: Projectile) -> void: fired.append(p))
	for _i: int in 600:
		_world.step(1.0 / 60.0)
		if not fired.is_empty():
			break
	assert_eq(fired.size(), 1)
	assert_ne(fired[0]._muzzle_px, Vector2.ZERO, "o tiro saiu com a ponta da besta")
	assert_almost_eq(fired[0]._range_left + fired[0]._travelled_u, 14.0, 0.001, "o alcance de combat_enemies.json (14 U) não mudou")
	assert_almost_eq(fired[0].ground_pos.distance_to(enemy.ground_pos), fired[0]._travelled_u, 0.001,
			"o tiro nasce no ponto real de sempre (o pé do Atirador) e só andou o que voou")
