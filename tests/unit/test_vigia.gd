extends GutTest
## O Vigia (production/hora-parada-e-vigia-espec.md, seção 2.4): sorteio dos golpes, distâncias, o anel,
## a virada de fase, a Hora Parada nele e a duração de cada golpe a 60 e 144 qps. Sala de combate de
## verdade, com comandos falsos e sem janela; o mundo anda à mão. Arena de 36 x 36 U como a
## mostrador_iv (design/versao-jam-dados.md, seção 4): o corpo em (18, 18), o herói em (18, 32).

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const ARENA: Dictionary = {
	"size_u": [36, 36],
	"hero_start": [18, 32],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const BODY_AT: Vector2 = Vector2(18.0, 18.0)


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current


var _room: CombatRoom = null
var _world: CombatWorld = null
var _hero: Hero = null
var _input: FakeInput = null
var _boss: Vigia = null
var _enemies_cfg: Dictionary = {}


func before_each() -> void:
	HoraParada.forget_run()
	_make_room()


func _make_room() -> void:
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(ARENA, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_enemies_cfg = GameData.load_json("res://assets/data/combat_enemies.json")
	# A pausa curta de quando o herói leva dano congela o mundo todo (regra de todos os inimigos): fora
	# dos testes que a medem, ela só atrasaria a conta dos tempos.
	_world.feel["hitstop_hero_hurt"] = 0.0
	_boss = _spawn_boss(0.0)


func _spawn_boss(spawn_delay: float) -> Vigia:
	var entry: Dictionary = (_enemies_cfg["enemies"] as Dictionary).get("vigia", {"scene": "res://scenes/actors/boss_vigia.tscn", "token": "none"})
	var boss: Vigia = (load("res://scenes/actors/boss_vigia.tscn") as PackedScene).instantiate()
	boss.setup(&"vigia", entry, spawn_delay)
	_world.add_enemy(boss, BODY_AT)
	return boss


func _run(seconds: float, step: float = STEP) -> void:
	for _i: int in int(round(seconds / step)):
		_world.step(step)


# Anda até o Vigia sair do golpe (volta a MOVING) e devolve quantos segundos levou.
func _time_of_attack(step: float) -> float:
	var clock: float = 0.0
	var guard: int = 0
	while _boss.current_attack != null and guard < 20000:
		_world.step(step)
		clock += step
		guard += 1
	return clock


func _hero_to(at: Vector2) -> void:
	_hero.ground_pos = at


func _wake() -> void:
	# O Vigia nasce com a espera de 2,0 s; o teste acorda ele e tira a pausa para controlar o golpe à mão.
	_run(2.05)
	_boss._pause_left = 1000.0


# ------------------------------------------------------------------ teste 1: o sorteio

func _picks(count: int, distance: float) -> Array[String]:
	var list: Array[String] = []
	for _i: int in count:
		list.append(_boss.pick_attack(distance))
	return list


func test_phase_one_picks_only_a_b_c_phase_two_adds_d_and_never_repeats() -> void:
	_boss.reseed(1234)
	var one: Array[String] = _picks(1000, 5.0)
	var seen_one: Dictionary = {}
	for i: int in one.size():
		seen_one[one[i]] = true
		if i > 0:
			assert_ne(one[i], one[i - 1], "a fase 1 repetiu o golpe %s no sorteio %d" % [one[i], i])
	assert_eq(seen_one.keys().size(), 3, "a fase 1 usa A, B e C: %s" % str(seen_one.keys()))
	assert_false(seen_one.has("D"), "a fase 1 nunca sorteia D")
	_boss.enter_phase(1)
	var two: Array[String] = _picks(1000, 5.0)
	var seen_two: Dictionary = {}
	for i: int in two.size():
		seen_two[two[i]] = true
		if i > 0:
			assert_ne(two[i], two[i - 1], "a fase 2 repetiu o golpe %s no sorteio %d" % [two[i], i])
	assert_eq(seen_two.keys().size(), 4, "a fase 2 usa A, B, C e D: %s" % str(seen_two.keys()))


func test_the_same_seed_gives_the_same_sequence_and_the_global_rng_is_not_used() -> void:
	_boss.reseed(99)
	var first: Array[String] = _picks(50, 5.0)
	seed(5)
	_boss.reseed(99)
	var second: Array[String] = _picks(50, 5.0)
	seed(777)
	_boss.last_attack = ""
	_boss.reseed(99)
	var third: Array[String] = _picks(50, 5.0)
	assert_eq(second, first, "a mesma semente repete a sequência")
	assert_eq(third, first, "mudar o RNG global não muda o sorteio do Vigia")


# ------------------------------------------------------------------ teste 2: as distâncias

func test_a_and_b_are_only_picked_with_the_hero_within_8_5_and_7_5_u() -> void:
	_boss.reseed(7)
	var far: Array[String] = _picks(300, 9.0)
	assert_false(far.has("A") or far.has("B"), "a 9 U só C serve na fase 1: %s" % str(far.slice(0, 6)))
	assert_true(far.has("C"))
	_boss.last_attack = ""
	var mid: Array[String] = _picks(300, 8.0)
	assert_true(mid.has("A"), "a 8 U a Varredura serve")
	assert_false(mid.has("B"), "a 8 U o Pêndulo (7,5 U) não serve")
	_boss.last_attack = ""
	var near: Array[String] = _picks(300, 7.0)
	assert_true(near.has("A") and near.has("B") and near.has("C"), "a 7 U os três servem")


func test_with_nothing_eligible_the_boss_keeps_walking() -> void:
	_boss.enter_phase(0)
	_boss.last_attack = "C"
	assert_eq(_boss.pick_attack(9.0), "", "a 9 U, e C acabou de sair: nenhum serve")


# ------------------------------------------------------------------ teste 3: o anel

func test_the_ring_hits_the_hero_once_as_it_passes_and_never_from_inside() -> void:
	_wake()
	_hero_to(Vector2(18.0, 28.0))
	var before: float = _hero.health
	var hits: Array[float] = []
	_hero.damaged.connect(func(_actor: Actor, strike: Strike) -> void: hits.append(strike.damage))
	_boss.begin_attack("C")
	_time_of_attack(STEP)
	assert_eq(hits, [_attack_damage("C")] as Array[float], "o anel acerta o herói uma vez (o dano de C dos dados)")
	assert_eq(before - _hero.health, _attack_damage("C"))


func test_a_hero_inside_the_inner_radius_is_not_hit_by_the_ring() -> void:
	var attack: VigiaAttack = VigiaAttack.from_data("C", ((GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"] as Dictionary)["C"])
	var ring: Strike = attack.ring_strike(_boss, BODY_AT, 8.0)
	assert_eq(ring.inner_reach, 7.0, "o anel tem 1,0 de largura")
	assert_false(ring.contains(Vector2(18.0, 22.0), 0.1), "a 4 U, dentro do raio de dentro: não acerta")
	assert_true(ring.contains(Vector2(18.0, 25.5), 0.1), "a 7,5 U, na faixa: acerta")
	assert_false(ring.contains(Vector2(18.0, 27.0), 0.1), "a 9 U, já fora: não acerta")


func test_a_hero_dodging_through_the_ring_is_not_hurt() -> void:
	_wake()
	_hero_to(Vector2(18.0, 28.0))
	_boss.begin_attack("C")
	# O anel chega ao herói a 10 U: (1,2 s de aviso) + (10 - 1) / 7 s de anel.
	var arrival: float = 1.2 + 9.0 / 7.0
	_run(arrival - 0.12)
	_input.next.dodge_pressed = true
	_run(0.3)
	assert_eq(_hero.health, 100000.0, "a esquiva no instante certo atravessa o anel")


# ------------------------------------------------------------------ teste 4: a virada de fase

func test_the_phase_turn_at_half_life_idles_for_2_seconds_and_still_takes_damage() -> void:
	_wake()
	var starts: Array[String] = []
	_boss.attack_started.connect(func(letter: String) -> void: starts.append(letter))
	var turns: Array[int] = [0]
	_boss.phase_changed.connect(func(_index: int) -> void: turns[0] += 1)
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = BODY_AT
	blow.reach = 4.0
	var full: float = _boss.max_health  # lida dos dados (boss_vigia.json); o teste vale para qualquer vida
	blow.damage = full * 0.55
	_boss.take_hit(blow)
	assert_almost_eq(_boss.health, full * 0.45, 0.01, "a vida cai o dano cheio")
	_boss._pause_left = 0.0
	_run(0.05)
	assert_true(_boss.is_turning(), "a vida chegou a 50%: começa a virada")
	assert_eq(_boss.phase_index, 1)
	assert_eq(_boss.glass, &"trincado", "o vidro troca de imagem")
	assert_eq(turns[0], 1)
	var more: Strike = blow.duplicate_strike()
	more.damage = 100.0
	_boss.take_hit(more)
	assert_almost_eq(_boss.health, full * 0.45 - 100.0, 0.01, "leva dano normal durante a virada")
	_run(1.9)
	assert_true(_boss.is_turning(), "ainda parado aos 1,95 s")
	assert_eq(starts.size(), 0, "nenhum golpe começa na virada")
	_run(0.12)
	assert_false(_boss.is_turning(), "passados 2,0 s a virada acaba")
	assert_eq(starts.size(), 0, "e ele ainda espera a pausa de 1,5 s da fase 2")
	_boss._pause_left = 0.0
	_run(0.05)
	assert_eq(starts.size(), 1, "depois da pausa, o primeiro golpe da fase 2")


# ------------------------------------------------------------------ teste 5: a Hora Parada

func test_the_hora_parada_freezes_the_boss_for_3_seconds_and_the_estalo_is_capped_at_12_percent() -> void:
	_wake()
	_boss._pause_left = 0.0
	_boss.reseed(3)
	_hero_to(Vector2(18.0, 24.0))
	_run(0.1)
	assert_not_null(_boss.current_attack, "ele já está em um golpe")
	var clock_before: float = _boss.attack_clock()
	var at: Vector2 = _boss.ground_pos
	var stop: HoraParada = _world.time_stop
	stop.toggle()
	assert_true(stop.is_stopped())
	_run(2.9)
	assert_eq(_boss.attack_clock(), clock_before, "o relógio do golpe não anda parado")
	assert_eq(_boss.ground_pos, at)
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = _boss.ground_pos
	blow.reach = 4.0
	blow.damage = 1000.0
	_world.strike_enemies(blow, [] as Array[Actor])
	var full: float = _boss.max_health
	assert_eq(_boss.health, full, "o dano fica guardado")
	var ended: Array[int] = [0]
	stop.ended.connect(func() -> void: ended[0] += 1)
	var guard: int = 0
	while ended[0] == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_almost_eq(full - _boss.health, full * 0.12, 0.001, "o Estalo no Vigia não passa de 12%% da vida: %.0f" % (full * 0.12))


# ------------------------------------------------------------------ duração de cada golpe a 60 e 144 qps

func test_each_attack_lasts_its_data_time_at_60_and_144_fps() -> void:
	var attacks: Dictionary = (GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"]
	for rate: int in [60, 144]:
		var step: float = 1.0 / float(rate)
		for letter: String in ["A", "B", "C", "D"]:
			_room.free()
			HoraParada.forget_run()
			_make_room()
			_run(2.05, step)
			_boss._pause_left = 1000.0
			_hero_to(Vector2(18.0, 24.0))
			var data: VigiaAttack = VigiaAttack.from_data(letter, attacks[letter])
			_boss.begin_attack(letter)
			var seconds: float = _time_of_attack(step)
			assert_almost_eq(seconds, data.total_time(), step + 0.0001,
					"golpe %s a %d qps: %.4f s (dado %.4f s ± 1 passo)" % [letter, rate, seconds, data.total_time()])


func test_the_pendulum_hits_twice_22_then_14_nine_tenths_of_a_second_apart() -> void:
	_wake()
	_hero_to(Vector2(18.0, 22.0))
	var log: Array[Array] = []
	var clock: Array[float] = [0.0]
	_hero.damaged.connect(func(_actor: Actor, strike: Strike) -> void: log.append([clock[0], strike.damage]))
	_boss.begin_attack("B")
	var guard: int = 0
	while _boss.current_attack != null and guard < 5000:
		_world.step(STEP)
		clock[0] += STEP
		guard += 1
	assert_eq(log.size(), 2, "duas batidas: %s" % str(log))
	assert_eq(log[0][1], _hit_damage("B", 0))
	assert_eq(log[1][1], _hit_damage("B", 1))
	assert_almost_eq(float(log[0][0]), 1.1, STEP + 0.001, "a ida sai no fim do aviso (1,1 s)")
	assert_almost_eq(float(log[1][0]) - float(log[0][0]), 0.9, STEP + 0.001, "a volta, 0,9 s depois")


func test_the_estocada_hits_where_the_hero_was_and_the_circles_come_every_0_4_seconds() -> void:
	_wake()
	_boss.enter_phase(1)
	_boss._pause_left = 1000.0
	var spot: Vector2 = Vector2(18.0, 26.0)
	_hero_to(spot)
	var before: float = _hero.health
	_boss.begin_attack("D")
	_run(0.66)
	_hero_to(Vector2(30.0, 10.0))
	_run(0.35)
	assert_eq(_hero.health, before, "o 1º círculo (0,9 s) bate onde o herói estava aos 0,55 s (trava 0,35 s antes), não nele")
	assert_eq((_boss._circles[0]["pos"] as Vector2), spot, "o círculo travou no lugar de antes")
	assert_eq(bool(_boss._circles[0]["hit"]), true)
	_run(1.5)
	assert_lt(_hero.health, before, "os círculos seguintes travam onde ele parou e batem nele")


# Quantos dos `strikes` golpes D acertam um herói que anda reto, na velocidade do herói, em direção sorteada.
# O herói parte do centro (18, 18): em 2,5 s (até o último círculo) anda uns 14 U e fica dentro da arena.
func _walking_hero_hits(strikes: int, seed_value: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var speed: float = GameData.num((GameData.load_json("res://assets/data/combat_hero.json")["hero"] as Dictionary), "move_speed")
	var step: float = 1.0 / 60.0
	var hits: int = 0
	for _n: int in strikes:
		var direction: Vector2 = Vector2.from_angle(rng.randf() * TAU)
		_hero_to(Vector2(18.0, 18.0))
		_hero.health = _hero.max_health
		_hero._hurt_invulnerable_left = 0.0
		_boss.begin_attack("D")
		var before: float = _hero.health
		for _i: int in int(round(2.6 / step)):
			_hero.ground_pos += direction * speed * step
			_world.step(step)
			if _hero.health < before:
				hits += 1
				break
	return hits


func test_a_hero_walking_straight_escapes_every_estocada_but_not_with_the_old_0_25_lock() -> void:
	_wake()
	_boss.enter_phase(1)
	_boss._pause_left = 1000.0
	assert_eq(_walking_hero_hits(200, 7), 0, "200 estocadas com a trava de 0,35 s: o herói que anda sem parar não é atingido")
	# Prova de que o teste mede: com a trava antiga (0,25 s) o herói que anda reto é atingido.
	var attack: VigiaAttack = _boss._attacks["D"]
	assert_almost_eq(attack.aim_lock, 0.35, 0.0001, "o dado da trava de D é 0,35 s")
	attack.aim_lock = 0.25
	assert_gt(_walking_hero_hits(20, 7), 0, "com 0,25 s o mesmo robô é atingido: o teste distingue as duas travas")


func test_the_pendulum_keeps_its_warning_on_the_ground_between_the_two_hits() -> void:
	_wake()
	_hero_to(Vector2(18.0, 22.0))
	_boss.begin_attack("B")
	var attack: VigiaAttack = _boss.current_attack
	var first: float = attack.telegraph
	var second: float = attack.telegraph + float(attack.hits[1]["at"])
	var clock: float = 0.0
	var empty_frames: int = 0
	var checked: int = 0
	var guard: int = 0
	while _boss.current_attack != null and clock < second and guard < 5000:
		_world.step(STEP)
		clock += STEP
		guard += 1
		if clock > first + STEP and clock < second - STEP:
			checked += 1
			if _boss.warning_points().is_empty():
				empty_frames += 1
	assert_gt(checked, 50, "o teste olhou os quadros entre a ida e a volta")
	assert_eq(empty_frames, 0, "entre a ida e a volta o aviso do setor continua no chão (quadros sem aviso: %d de %d)" % [empty_frames, checked])


# ------------------------------------------------------------------ o corpo

func test_the_boss_is_not_cancelled_pushed_or_shaken() -> void:
	_wake()
	_boss._pause_left = 0.0
	_hero_to(Vector2(18.0, 24.0))
	_boss.begin_attack("A")
	_run(0.2)
	assert_eq(_boss.state, Enemy.State.TELEGRAPH)
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = Vector2(18.0, 24.0)
	blow.reach = 10.0
	blow.damage = 50.0
	blow.knockback = 3.0
	blow.cancels_telegraph = true
	var at: Vector2 = _boss.ground_pos
	_boss.take_hit(blow)
	_run(0.2)
	assert_eq(_boss.state, Enemy.State.TELEGRAPH, "o golpe do herói não cancela o aviso")
	assert_eq(_boss.ground_pos, at, "nem empurra")
	assert_eq(_boss.health, _boss.max_health - 50.0, "só tira vida")


func test_the_boss_does_not_give_way_to_the_hero_when_bodies_overlap() -> void:
	_wake()
	var at: Vector2 = _boss.ground_pos
	_hero_to(at + Vector2(0.5, 0.0))
	_run(0.1)
	assert_almost_eq(_boss.ground_pos.x, at.x, 0.01, "o chefe não é empurrado pelo herói")
	assert_gt(_hero.ground_pos.distance_to(_boss.ground_pos), 1.4, "o herói é que sai de dentro dele")


func test_the_boss_stays_within_9_u_of_the_center_when_the_hero_is_far() -> void:
	_wake()
	_boss._pause_left = 1000.0
	_hero_to(Vector2(18.0, 35.0))
	_run(12.0)
	assert_lte(_boss.ground_pos.distance_to(Vector2(18.0, 18.0)), 9.0 + 0.001, "o Vigia fica a até 9 U do centro")
	assert_gt(_boss.ground_pos.y, 24.0, "e anda até o limite, rumo ao herói")


func test_the_boss_wakes_after_2_seconds_and_the_bar_appears_then() -> void:
	var boss: Vigia = _boss
	_run(1.9)
	assert_eq(boss.state, Enemy.State.SPAWNING, "aos 1,9 s ainda está chegando")
	assert_false((boss.get_node("BossBar") as BossBar).is_shown(), "sem barra de vida ainda")
	_run(0.2)
	assert_ne(boss.state, Enemy.State.SPAWNING, "aos 2,1 s acordou")
	assert_true((boss.get_node("BossBar") as BossBar).is_shown(), "a barra de vida aparece")


func test_the_boss_defeat_breaks_the_glass_once_and_announces_the_win() -> void:
	_wake()
	var wins: Array[int] = [0]
	_boss.boss_defeated.connect(func() -> void: wins[0] += 1)
	var glass: Array[StringName] = []
	_boss.glass_changed.connect(func(value: StringName) -> void: glass.append(value))
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = BODY_AT
	blow.reach = 4.0
	blow.damage = 100000.0
	_boss.take_hit(blow)
	assert_eq(wins[0], 1, "boss_defeated uma vez")
	assert_eq(_boss.glass, &"quebrado")
	assert_eq(glass, [&"quebrado"] as Array[StringName])
	assert_false(_world.enemies.has(_boss), "o Vigia saiu da lista (a sala pode limpar)")


func test_every_telegraph_is_at_least_0_7_seconds_in_the_data() -> void:
	var attacks: Dictionary = (GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"]
	for letter: Variant in attacks:
		var data: VigiaAttack = VigiaAttack.from_data(str(letter), attacks[letter])
		assert_gte(data.telegraph, 0.7, "aviso do golpe %s" % str(letter))


func test_the_mostrador_iv_room_spawns_the_boss_through_the_wave_and_the_room_clears_when_he_falls() -> void:
	var input: FakeInput = FakeInput.new()
	var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
	room.hero_input_source = input
	room.room_id = "mostrador_iv"
	add_child_autofree(room)
	room.set_process(false)
	room.world.set_process(false)
	room.hero.max_health = 100000.0
	room.hero.health = 100000.0
	var guard: int = 0
	var boss: Vigia = null
	while boss == null and guard < 1200:
		room.world.step(STEP)
		room._process(STEP)
		for enemy: Enemy in room.world.enemies:
			if enemy is Vigia:
				boss = enemy
		guard += 1
	assert_not_null(boss, "a onda da sala nasce o Vigia")
	if boss == null:
		return
	assert_eq(boss.max_health, 5000.0, "a vida do Vigia vem de boss_vigia.json (5000 na v3 do corte do jam)")
	assert_eq(room.world.size, Vector2(36.0, 36.0))
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = boss.ground_pos
	blow.reach = 4.0
	blow.damage = 100000.0
	boss.take_hit(blow)
	for _i: int in 120:
		room.world.step(STEP)
		room._process(STEP)
	assert_eq(room.phase, CombatRoom.Phase.CLEARED, "derrotado o Vigia, a sala está limpa")


func test_a_large_frame_step_cannot_skip_the_ring_over_the_hero() -> void:
	var attack: VigiaAttack = VigiaAttack.from_data("C", ((GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"] as Dictionary)["C"])
	var normal: Strike = attack.ring_strike(_boss, BODY_AT, 8.0, 7.88)
	assert_eq(normal.inner_reach, 7.0, "passo curto não alarga o anel")
	var swept: Strike = attack.ring_strike(_boss, BODY_AT, 8.0, 5.0)
	assert_eq(swept.inner_reach, 5.0, "passo longo cobre a faixa varrida desde o raio anterior")
	_wake()
	_hero_to(Vector2(18.0, 28.0))
	var before: float = _hero.health
	_boss.begin_attack("C")
	# Avança até o anel estar em 8,0 U (2,0 U antes do herói).
	_run(1.2 + 8.0 / 7.0)
	assert_eq(_hero.health, before, "aos 8 U ainda não chegou no herói a 10 U")
	# Um passo único de 0,5 s (3,5 U) leva o anel de 8,0 a 11,5 U (bordo interno em 10,5 U):
	# sem a faixa varrida, pularia o herói em 10,0 U.
	_world.step(0.5)
	assert_eq(before - _hero.health, _attack_damage("C"), "o passo longo acerta o herói na faixa varrida")


func test_the_ring_does_not_hit_during_recovery_after_reaching_max_radius() -> void:
	_wake()
	_hero_to(Vector2(0.5, 0.5))
	var before: float = _hero.health
	_boss.begin_attack("C")
	# Passa do aviso (1,2 s) e do anel inteiro (18 / 7 = 2,571 s) até entrar na brecha.
	_run(1.2 + 18.0 / 7.0 + 0.1)
	assert_eq(_boss.state, Enemy.State.RECOVERING)
	_hero_to(Vector2(18.0, 35.5))
	_run(0.5)
	assert_eq(_hero.health, before, "na brecha depois do anel acabar, não há mais anel na borda")


# O dano de um golpe do Vigia, lido dos dados (boss_vigia.json): os testes valem para qualquer balanceamento.
func _attack_damage(letter: String) -> float:
	var attacks: Dictionary = (GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"]
	return float((attacks[letter] as Dictionary)["damage"])


func _hit_damage(letter: String, index: int) -> float:
	var attacks: Dictionary = (GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"]
	return float(((attacks[letter] as Dictionary)["hits"] as Array)[index]["damage"])
