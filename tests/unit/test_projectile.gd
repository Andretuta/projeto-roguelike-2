extends GutTest
## O projétil de inimigo (src/gameplay/projectile.gd, tipos em assets/data/enemy_projectiles.json,
## design/inimigos-tiros.md seção 2.3): estado único (só o voo fere), cravar no pilar por 0,5 s, cair
## no fim do alcance em 0,3 s, rastro de até 1 U e 0,2 s, sinais, Hora Parada. Sala de combate de
## verdade, comandos falsos e sem janela, a 60 e a 144 quadros por segundo.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const RATES: Array[float] = [60.0, 144.0]

var _room: CombatRoom = null
var _world: CombatWorld = null
var _hero: Hero = null
var _stuck: int = 0
var _landed: int = 0
var _hits: int = 0
var _expired: Array[StringName] = []
var _stuck_at_time: float = -1.0
var _expired_at_time: float = -1.0


func _make_room(extra: Dictionary = {}) -> void:
	HoraParada.forget_run()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = GameData.merged(TEST_ROOM, extra)
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_stuck = 0
	_landed = 0
	_hits = 0
	_expired.clear()
	_stuck_at_time = -1.0
	_expired_at_time = -1.0


# Um tiro do tipo dado, saindo de from com a velocidade e o alcance dados.
func _shoot(kind: StringName, from: Vector2, velocity: Vector2, max_range: float) -> Projectile:
	var shot: Projectile = Projectile.new()
	shot.setup(velocity, 0.25, 8.0, max_range, 84.0, null)
	if kind != &"":
		assert_true(shot.configure(kind), "o tipo %s existe" % kind)
	shot.stuck.connect(func(_p: Projectile, _at: Vector2) -> void:
		_stuck += 1
		_stuck_at_time = _world.sim_time)
	shot.landed.connect(func(_p: Projectile, _at: Vector2) -> void: _landed += 1)
	shot.hit_hero.connect(func(_p: Projectile, _s: Strike) -> void: _hits += 1)
	shot.expired.connect(func(_p: Projectile, _at: Vector2, reason: StringName) -> void:
		_expired.append(reason)
		_expired_at_time = _world.sim_time)
	_world.add_projectile(shot, from)
	return shot


func _run(seconds: float, rate: float) -> void:
	var step: float = 1.0 / rate
	for _i: int in int(round(seconds * rate)):
		_world.step(step)


func test_the_kinds_file_has_the_pointer_with_the_design_numbers() -> void:
	var kind: Dictionary = Projectile.kind_data(&"ponteiro")
	assert_false(kind.is_empty())
	assert_eq(GameData.num(kind, "height_px"), 84.0)
	assert_eq(GameData.num(kind["on_pillar"], "seconds"), 0.5)
	assert_eq(str((kind["on_pillar"] as Dictionary)["action"]), "stick")
	assert_eq(GameData.num(kind["on_range_end"], "seconds"), 0.3)
	assert_eq(str((kind["on_range_end"] as Dictionary)["action"]), "fall")
	assert_eq(GameData.num(kind["trail"], "length_u"), 1.0)
	assert_eq(GameData.num(kind["trail"], "max_seconds"), 0.2)
	assert_true(Projectile.kind_data(&"nao_existe").is_empty())


func test_sticks_in_a_pillar_for_half_a_second_and_does_not_hurt_while_stuck() -> void:
	for rate: float in RATES:
		_make_room({"pillars": [[13, 2]]})
		var shot: Projectile = _shoot(&"ponteiro", Vector2(18.0, 2.0), Vector2(-10.0, 0.0), 14.0)
		assert_true(shot.is_dangerous(), "%d qps: voando fere" % int(rate))
		_run(0.6, rate)
		assert_eq(_stuck, 1, "%d qps: cravou uma vez" % int(rate))
		assert_eq(shot.phase, Projectile.Phase.STUCK)
		assert_false(shot.is_dangerous(), "cravado não fere")
		assert_false(shot.finished)
		# O herói em cima do cravado não leva nada.
		var health: float = _hero.health
		_hero.ground_pos = shot.ground_pos
		_run(0.1, rate)
		assert_eq(_hero.health, health, "%d qps: cravado não fere" % int(rate))
		_run(0.5, rate)
		assert_true(shot.finished, "%d qps: sumiu depois de 0,5 s cravado" % int(rate))
		assert_eq(_expired, [Projectile.REASON_PILLAR] as Array[StringName])
		var stuck_for: float = _expired_at_time - _stuck_at_time
		assert_between(stuck_for, 0.5 - 0.0001, 0.5 + 1.0 / rate + 0.0001, "%d qps: ficou cravado %.4f s" % [int(rate), stuck_for])
		assert_true(_world.projectiles.is_empty(), "o mundo tirou o projétil")
		_room.queue_free()
		await get_tree().process_frame


func test_falls_at_the_end_of_the_range_in_0_3_s_and_does_not_hurt_while_falling() -> void:
	for rate: float in RATES:
		_make_room()
		var shot: Projectile = _shoot(&"ponteiro", Vector2(4.0, 2.0), Vector2(10.0, 0.0), 5.0)
		_run(0.55, rate)
		assert_eq(_landed, 1, "%d qps: caiu uma vez" % int(rate))
		assert_eq(shot.phase, Projectile.Phase.FALLING)
		assert_false(shot.is_dangerous(), "caído não fere")
		var health: float = _hero.health
		_hero.ground_pos = shot.ground_pos
		_run(0.1, rate)
		assert_eq(_hero.health, health, "%d qps: caindo não fere" % int(rate))
		assert_lt(shot.modulate.a, 1.0, "vai sumindo")
		_run(0.4, rate)
		assert_true(shot.finished)
		assert_eq(_expired, [Projectile.REASON_RANGE] as Array[StringName])
		assert_eq(_stuck, 0)
		_room.queue_free()
		await get_tree().process_frame


func test_hitting_the_hero_hurts_once_and_emits_hit_and_expired() -> void:
	for rate: float in RATES:
		_make_room()
		var health: float = _hero.health
		var shot: Projectile = _shoot(&"ponteiro", Vector2(16.0, 6.0), Vector2(-10.0, 0.0), 14.0)
		_run(1.0, rate)
		assert_eq(_hits, 1, "%d qps: acertou uma vez" % int(rate))
		assert_gt(health - _hero.health, 0.0, "o herói levou o dano do tiro")
		assert_eq(_expired, [Projectile.REASON_HIT] as Array[StringName])
		assert_true(shot.finished)
		_room.queue_free()
		await get_tree().process_frame


func test_a_shot_without_kind_vanishes_at_once_like_before() -> void:
	_make_room({"pillars": [[13, 2]]})
	var shot: Projectile = _shoot(&"", Vector2(18.0, 2.0), Vector2(-10.0, 0.0), 14.0)
	_run(0.6, 60.0)
	assert_true(shot.finished, "sem tipo: some no pilar na hora")
	assert_eq(_stuck, 0)
	assert_eq(_expired, [Projectile.REASON_PILLAR] as Array[StringName])


func test_the_trail_never_passes_one_unit_nor_two_tenths_of_a_second() -> void:
	for rate: float in RATES:
		_make_room()
		var shot: Projectile = _shoot(&"ponteiro", Vector2(1.0, 2.0), Vector2(10.0, 0.0), 30.0)
		var biggest: float = 0.0
		var oldest: float = 0.0
		for _i: int in int(0.7 * rate):
			_world.step(1.0 / rate)
			var length: float = 0.0
			for i: int in range(1, shot._trail.size()):
				length += (shot._trail[i]["at"] as Vector2).distance_to(shot._trail[i - 1]["at"])
			biggest = maxf(biggest, length)
			for point: Dictionary in shot._trail:
				oldest = maxf(oldest, float(point["age"]))
		assert_gt(biggest, 0.5, "%d qps: o rastro aparece" % int(rate))
		assert_lte(biggest, 1.0 + 0.0001, "%d qps: no máximo 1 U" % int(rate))
		assert_lte(oldest, 0.2 + 0.0001, "%d qps: no máximo 0,2 s de vida" % int(rate))
		_room.queue_free()
		await get_tree().process_frame


func test_time_stop_freezes_the_flight_the_stuck_time_and_the_trail() -> void:
	_make_room({"pillars": [[13, 2]]})
	var flying: Projectile = _shoot(&"ponteiro", Vector2(18.0, 2.0), Vector2(-10.0, 0.0), 14.0)
	_run(0.1, 60.0)
	_world.time_stop.set_corda(100.0)
	_world.time_stop.toggle()
	assert_true(_world.time_stop.is_stopped())
	var at: Vector2 = flying.ground_pos
	var trail: int = flying._trail.size()
	var ages: float = 0.0
	for point: Dictionary in flying._trail:
		ages += float(point["age"])
	for _i: int in 30:
		_world.step(1.0 / 60.0)
		assert_eq(flying.ground_pos, at, "parado no ar")
	var after: float = 0.0
	for point: Dictionary in flying._trail:
		after += float(point["age"])
	assert_eq(flying._trail.size(), trail, "o rastro não anda")
	assert_eq(after, ages, "o rastro não envelhece")


func test_a_ranged_enemy_shoots_the_pointer_kind() -> void:
	_make_room()
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["atirador_ponteiros"]
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"atirador_ponteiros", cfg, 0.0)
	_world.add_enemy(enemy, Vector2(17.0, 6.0))
	var fired: Array[Projectile] = []
	enemy.projectile_fired.connect(func(p: Projectile) -> void: fired.append(p))
	for _i: int in 600:
		_world.step(1.0 / 60.0)
		if not fired.is_empty():
			break
	assert_eq(fired.size(), 1, "o Atirador atirou")
	assert_false(fired[0]._kind.is_empty(), "com o tipo ponteiro (rastro, cravar, cair)")
	assert_eq(GameData.num(fired[0]._kind, "height_px"), 84.0)


# Aceite 3 do Game Designer (design/inimigos-tiros.md, seção 4): um passo de lado de 0,5 U depois da
# trava deixa o tiro passar (de 6 a 8 U de distância); parado, o tiro acerta. Teste que mede: o
# controle (sem o passo) tem de acertar.
func _atirador_duel(rate: float, dodge: bool, shots: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261201
	var cfg: Dictionary = (GameData.load_json("res://assets/data/combat_enemies.json")["enemies"] as Dictionary)["atirador_ponteiros"]
	var hurt: int = 0
	for _n: int in shots:
		_make_room()
		var angle: float = rng.randf_range(-0.8, 0.8) + (PI if rng.randf() < 0.5 else 0.0)
		var distance: float = rng.randf_range(6.0, 8.0)
		var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
		enemy.setup(&"atirador_ponteiros", cfg, 0.0)
		_world.add_enemy(enemy, _hero.ground_pos + Vector2.from_angle(angle) * distance)
		var health: float = _hero.health
		var state: Dictionary = {"locked": false, "fired": false}
		enemy.aim_locked.connect(func() -> void:
			state["locked"] = true
			if dodge:
				var side: Vector2 = (enemy.aim_dir).orthogonal()
				_hero.ground_pos += side * 0.5)
		enemy.projectile_fired.connect(func(_p: Projectile) -> void: state["fired"] = true)
		var steps: int = 0
		while steps < int(4.0 * rate) and not (bool(state["fired"]) and _world.projectiles.is_empty()):
			_world.step(1.0 / rate)
			steps += 1
		assert_true(bool(state["locked"]) and bool(state["fired"]), "o Atirador travou e atirou")
		if _hero.health < health:
			hurt += 1
		_room.queue_free()
		await get_tree().process_frame
	return hurt


func test_a_sidestep_of_half_a_unit_after_the_lock_dodges_the_pointer() -> void:
	for rate: float in RATES:
		assert_eq(await _atirador_duel(rate, true, 40), 0, "%d qps: 40 tiros, 0 acertos" % int(rate))


func test_standing_still_the_pointer_hits_so_the_dodge_test_measures() -> void:
	assert_eq(await _atirador_duel(60.0, false, 20), 20, "parado: 20 de 20 acertos")


# --- o desenho 3D em 16 direções (substituto aprovado, o render novo vem com o mesmo nome de arquivo) ---

func test_the_pointer_model_has_16_directions_and_the_shot_uses_it() -> void:
	var model: Dictionary = Projectile.model_of("proj_ponteiro_atlas_unico", "res://assets/art/projectiles/")
	assert_false(model.is_empty(), "o atlas do ponteiro carregou")
	assert_eq((model["frames"] as Dictionary).size(), 16)
	assert_eq(model["pivot"], Vector2(128.0, 128.0))
	var shot: Projectile = Projectile.new()
	autofree(shot)
	assert_true(shot.configure(&"ponteiro"))
	assert_false(shot._model.is_empty(), "o tiro do Atirador usa o desenho 3D")
	for i: int in 16:
		var rec: Dictionary = (model["frames"] as Dictionary)[i]
		var area: Rect2 = rec["region"]
		assert_true(Rect2(Vector2.ZERO, (model["color"] as Texture2D).get_size()).encloses(area), "d%02d dentro da imagem" % i)


func test_a_missing_model_file_keeps_the_red_dash() -> void:
	assert_true(Projectile.model_of("nao_existe", "res://assets/art/projectiles/").is_empty())


func test_the_frame_follows_the_ground_direction_in_steps_of_22_5_degrees() -> void:
	assert_eq(Projectile.model_frame(Vector2.RIGHT), 0, "0 graus: d00")
	assert_eq(Projectile.model_frame(Vector2.from_angle(deg_to_rad(45.0))), 2, "45: d02 (para a câmera)")
	assert_eq(Projectile.model_frame(Vector2.DOWN), 4, "+y do chão: d04")
	assert_eq(Projectile.model_frame(Vector2.LEFT), 8, "180: d08")
	assert_eq(Projectile.model_frame(Vector2.UP), 12, "-y do chão: d12")
	assert_eq(Projectile.model_frame(Vector2.from_angle(deg_to_rad(-15.0))), 15, "-15 graus: o mais perto é -22,5 = d15")
	assert_eq(Projectile.model_frame(Vector2.from_angle(deg_to_rad(-5.0))), 0, "-5 graus: d00")
	for i: int in 16:
		assert_eq(Projectile.model_frame(Vector2.from_angle(float(i) * TAU / 16.0)), i, "d%02d" % i)
