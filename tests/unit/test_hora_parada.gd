extends GutTest
## A Hora Parada (production/hora-parada-e-vigia-espec.md, seção 1.5), numa sala de combate de
## verdade com comandos falsos e sem janela. O mundo anda à mão: o relógio do visual também
## (o HoraParada liga manual_clock), então o Estalo sai nos mesmos passos do teste.
## Testes da especificação: 1 (sem Corda), 2 (tempo parado), 3 (caderno e Estalo), 4 (teto),
## 5 (a volta e a ordem dos sinais), 6 (Corda por morte), 7 (alvo que morre antes do reached),
## 8 (visual desligado).

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}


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
var _input: FakeInput = null
var _hero: Hero = null
var _time_stop: HoraParada = null
var _enemies_cfg: Dictionary = {}
var _denied: int = 0
var _started: int = 0
var _ended: int = 0
var _log: Array[String] = []


func before_each() -> void:
	HoraParada.forget_run()
	_make_room(STEP)


func _make_room(_step: float) -> void:
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_world = _room.world
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_time_stop = _world.time_stop
	_enemies_cfg = GameData.load_json("res://assets/data/combat_enemies.json")
	_denied = 0
	_started = 0
	_ended = 0
	_log.clear()
	_time_stop.denied.connect(func() -> void: _denied += 1)
	_time_stop.started.connect(func() -> void: _started += 1)
	_time_stop.ended.connect(func() -> void: _ended += 1)
	_input.next.aim = Vector2.RIGHT


func _spawn(id: String, at: Vector2, health: float = -1.0, spawn_delay: float = 0.0, overrides: Dictionary = {}) -> Enemy:
	var cfg: Dictionary = GameData.merged((_enemies_cfg["enemies"] as Dictionary)[id], overrides)
	if health > 0.0:
		cfg["max_health"] = health
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(id), cfg, spawn_delay)
	_world.add_enemy(enemy, at)
	return enemy


func _run(seconds: float, step: float = STEP) -> void:
	var count: int = int(round(seconds / step))
	for _i: int in count:
		_world.step(step)


func _kill(enemy: Enemy) -> void:
	var strike: Strike = Strike.new()
	strike.shape = Strike.Shape.CIRCLE
	strike.origin = enemy.ground_pos
	strike.reach = 1.0
	strike.damage = 100000.0
	enemy.take_hit(strike)


# ------------------------------------------------------------------ teste 1: sem Corda cheia

func test_toggle_without_full_corda_is_denied_and_nothing_stops() -> void:
	_time_stop.set_corda(60.0)
	var enemy: Enemy = _spawn("corda_curta", Vector2(17.0, 6.0))
	_run(0.3)
	var before: Vector2 = enemy.ground_pos
	_time_stop.toggle()
	assert_eq(_denied, 1, "emitiu denied uma vez")
	assert_eq(_started, 0, "não começou")
	assert_false(_time_stop.is_stopped(), "o tempo não parou")
	assert_eq(_time_stop.corda, 60.0, "a Corda não foi gasta")
	_run(0.3)
	assert_gt(enemy.ground_pos.distance_to(before), 0.3, "o inimigo seguiu andando")


# ------------------------------------------------------------------ teste 2: o tempo para por 3,0 s

func test_full_corda_stops_enemy_and_projectile_for_three_seconds_while_the_hero_moves() -> void:
	var enemy: Enemy = _spawn("corda_curta", Vector2(17.0, 6.0))
	_run(0.4)
	assert_gt(enemy.ground_pos.distance_to(Vector2(17.0, 6.0)), 0.3, "controle: o inimigo andava antes da parada")
	var shot: Projectile = Projectile.new()
	shot.setup(Vector2(6.0, 0.0), 0.25, 5.0, 14.0, 80.0, enemy)
	_world.add_projectile(shot, Vector2(11.0, 10.0))
	var enemy_at: Vector2 = enemy.ground_pos
	var shot_at: Vector2 = shot.ground_pos
	var hero_at: Vector2 = _hero.ground_pos
	_time_stop.toggle()
	assert_eq(_started, 1, "emitiu started")
	assert_true(_time_stop.is_stopped())
	assert_eq(_time_stop.corda, 0.0, "ligar gasta a Corda toda")
	_input.next.move = Vector2.LEFT
	var steps: int = 0
	while _time_stop.is_stopped() and steps < 1000:
		_world.step(STEP)
		_input.next.move = Vector2.LEFT
		steps += 1
		if _time_stop.is_stopped():
			assert_eq(enemy.ground_pos, enemy_at, "inimigo parado no passo %d" % steps)
			assert_eq(shot.ground_pos, shot_at, "projétil parado no passo %d" % steps)
	assert_almost_eq(float(steps) * STEP, 3.0, STEP + 0.0001, "a parada dura 3,0 s (±1 passo): %d passos" % steps)
	assert_lt(_hero.ground_pos.x, hero_at.x - 1.0, "o herói andou durante a parada")
	assert_eq(_time_stop.corda, 0.0, "a Corda segue em 0")
	assert_eq(_ended, 1, "sem golpes guardados, ended sai logo")
	_run(0.5)
	assert_ne(enemy.ground_pos, enemy_at, "depois da parada o inimigo volta a andar")
	assert_ne(shot.ground_pos, shot_at, "e o projétil também")


# ------------------------------------------------------------------ teste 6: a Corda sobe com as mortes

func test_a_common_corda_curta_death_gives_5_2_and_an_elite_gives_15_6() -> void:
	_time_stop.set_corda(0.0)
	var changes: Array[float] = []
	_time_stop.corda_changed.connect(func(value: float, _maximum: float) -> void: changes.append(value))
	var common: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0))
	_kill(common)
	assert_almost_eq(_time_stop.corda, 5.2, 0.0001, "Corda-Curta comum: 1,3 × 4")
	var elite: Enemy = _spawn("corda_curta", Vector2(15.0, 8.0))
	elite.is_elite = true
	_kill(elite)
	assert_almost_eq(_time_stop.corda, 5.2 + 15.6, 0.0001, "elite: 1,3 × 4 × 3")
	assert_eq(changes.size(), 2, "corda_changed a cada ganho")
	var tique: Enemy = _spawn("tique", Vector2(15.0, 4.0))
	_kill(tique)
	assert_almost_eq(_time_stop.corda, 5.2 + 15.6 + 1.3, 0.0001, "Tique: 1,3 × 1")


func test_corda_does_not_rise_with_deaths_while_the_time_is_stopped() -> void:
	var enemy: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0))
	_time_stop.toggle()
	assert_true(_time_stop.is_stopped())
	assert_eq(_time_stop.corda, 0.0)
	_kill(enemy)
	assert_eq(_time_stop.corda, 0.0, "morte durante a parada: +0")


func test_corda_fills_once_to_the_max_and_emits_corda_full() -> void:
	_time_stop.set_corda(99.0)
	var fulls: Array[int] = [0]
	_time_stop.corda_full.connect(func() -> void: fulls[0] += 1)
	var enemy: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0))
	_kill(enemy)
	assert_eq(_time_stop.corda, 100.0, "a Corda não passa de 100")
	assert_eq(fulls[0], 1, "corda_full uma vez")


func test_the_corda_survives_the_room_and_reset_run_restores_it() -> void:
	_time_stop.set_corda(37.0)
	_room.queue_free()
	await get_tree().process_frame
	_make_room(STEP)
	assert_eq(_time_stop.corda, 37.0, "a Corda da partida passa para a sala nova")
	_time_stop.reset_run()
	assert_eq(_time_stop.corda, 100.0, "reset_run volta a Corda ao começo")
	_time_stop.set_corda(10.0)
	HoraParada.forget_run()
	_room.queue_free()
	await get_tree().process_frame
	_make_room(STEP)
	assert_eq(_time_stop.corda, 100.0, "sem partida guardada a sala começa com a Corda cheia")


# ------------------------------------------------------------------ testes 3, 4, 7 e 8: caderno e Estalo

# Troca a sala por outra nova (outro passo de tempo, estado limpo).
func _fresh_room() -> void:
	_room.free()
	HoraParada.forget_run()
	_make_room(STEP)


func _strike_of(damage: float) -> Strike:
	var strike: Strike = Strike.new()
	strike.shape = Strike.Shape.CIRCLE
	strike.reach = 1.0
	strike.damage = damage
	strike.source = _hero
	return strike


# O herói segura o ataque durante a parada (8 golpes de combo num boneco de 5000 de vida) e a
# parada acaba sozinha. Devolve o que a especificação mede: o dano guardado, o dano que caiu em
# cada passo do Estalo, a duração da parada e a ordem dos sinais.
func _combo_scenario(step: float) -> Dictionary:
	var enemy: Enemy = _spawn("corda_curta", Vector2(11.3, 6.0), 5000.0, 99.0)
	var order: Array[String] = []
	# O combo avança o herói 0,4 U por golpe; o boneco parado não anda. Cada golpe começa do
	# mesmo ponto, para os 8 golpes alcançarem o boneco.
	_hero.attack_started.connect(func(_index: int) -> void: _hero.ground_pos = Vector2(10.0, 6.0))
	_time_stop.estalo_pulse.connect(func(_e: Variant) -> void: order.append("pulse"))
	_time_stop.estalo_done.connect(func() -> void: order.append("done"))
	_time_stop.ended.connect(func() -> void: order.append("ended"))
	_time_stop.toggle()
	var clock: float = 0.0
	var stored: float = 0.0
	var health_during: float = enemy.health
	while _time_stop.is_stopped() and clock < 5.0:
		_input.next.attack_held = clock < 2.7
		_world.step(step)
		clock += step
		stored = _time_stop.noted_damage(enemy)
		health_during = minf(health_during, enemy.health)
	var stop_seconds: float = clock
	var drops: Array[float] = []
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		var before: float = enemy.health
		_world.step(step)
		if enemy.health < before:
			drops.append(before - enemy.health)
		guard += 1
	return {"enemy": enemy, "stored": stored, "health_during": health_during, "stop_seconds": stop_seconds,
			"drops": drops, "order": order}


func test_eight_combo_hits_on_a_stopped_enemy_do_no_damage_and_the_estalo_drops_190_at_once() -> void:
	var result: Dictionary = _combo_scenario(STEP)
	var enemy: Enemy = result["enemy"]
	assert_eq(result["health_during"], 5000.0, "0 de dano durante a parada")
	assert_eq(result["stored"], 190.0, "8 golpes guardados: 20+20+35+20+20+35+20+20")
	assert_eq(result["drops"].size(), 1, "o dano cai de uma vez, em um passo só: %s" % str(result["drops"]))
	assert_eq(5000.0 - enemy.health, 190.0, "o Estalo solta 190")
	assert_eq(result["order"], ["pulse", "done", "ended"], "pulso, estalo_done, ended")


func test_a_stopped_hit_marks_the_enemy_and_never_asks_for_a_hitstop_or_a_push() -> void:
	var enemy: Enemy = _spawn("corda_curta", Vector2(11.3, 6.0), 5000.0, 99.0)
	var marks: Array[int] = [0]
	_time_stop.marked.connect(func(_e: Variant) -> void: marks[0] += 1)
	_time_stop.toggle()
	_input.next.attack_held = true
	var at: Vector2 = enemy.ground_pos
	for _i: int in 60:
		_world.step(STEP)
		assert_eq(_world._hitstop_left, 0.0, "a pausa de acerto não vale durante a parada")
	assert_gt(marks[0], 0, "marked a cada golpe guardado")
	assert_eq(enemy.ground_pos, at, "sem empurrão")
	assert_eq(enemy.health, 5000.0)
	assert_gt(_time_stop.vfx.hits_on(enemy), 0, "a Marca do visual existe")


func test_the_estalo_is_capped_by_the_estalo_cap_fraction_of_max_health() -> void:
	var guardian: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 2400.0, 99.0, {"estalo_cap_fraction": 0.12})
	var nested: Enemy = _spawn("corda_curta", Vector2(15.0, 8.0), 2400.0, 99.0,
			{"hora_parada": {"freezes": true, "estalo_cap_fraction_of_max_health": 0.12}})
	var plain: Enemy = _spawn("corda_curta", Vector2(15.0, 4.0), 2400.0, 99.0)
	_time_stop.toggle()
	for enemy: Enemy in [guardian, nested, plain]:
		_time_stop.note(enemy, _strike_of(1000.0))
	_time_stop.toggle()
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_almost_eq(2400.0 - guardian.health, 288.0, 0.001, "teto de 12% de 2400 = 288")
	assert_almost_eq(2400.0 - nested.health, 288.0, 0.001, "o dado do Vigia (estalo_cap_fraction_of_max_health) vale igual")
	assert_almost_eq(2400.0 - plain.health, 1000.0, 0.001, "sem teto no dado, o dano inteiro")


func test_a_target_that_dies_before_its_reached_is_skipped_and_the_damage_goes_to_no_one_else() -> void:
	var first: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 500.0, 99.0)
	var second: Enemy = _spawn("corda_curta", Vector2(15.0, 8.0), 500.0, 99.0)
	var bystander: Enemy = _spawn("corda_curta", Vector2(15.0, 4.0), 500.0, 99.0)
	var pulses: Array[Enemy] = []
	_time_stop.estalo_pulse.connect(func(enemy: Variant) -> void: pulses.append(enemy))
	_time_stop.toggle()
	_time_stop.note(first, _strike_of(100.0))
	_time_stop.note(second, _strike_of(60.0))
	_time_stop.toggle()
	assert_true(_time_stop.is_estalo_running())
	_kill(second)
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_eq(_ended, 1, "o Estalo terminou")
	assert_eq(500.0 - first.health, 100.0, "o primeiro levou só o seu")
	assert_eq(bystander.health, 500.0, "quem não foi marcado não leva nada")
	assert_eq(pulses, [first], "só o alvo vivo recebeu o pulso")


func test_a_target_freed_before_its_reached_does_not_break_the_estalo() -> void:
	var first: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 500.0, 99.0)
	var second: Enemy = _spawn("corda_curta", Vector2(15.0, 8.0), 500.0, 99.0)
	_time_stop.toggle()
	_time_stop.note(first, _strike_of(100.0))
	_time_stop.note(second, _strike_of(60.0))
	_time_stop.toggle()
	_world.enemies.erase(second)
	second.free()
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_eq(_ended, 1)
	assert_eq(500.0 - first.health, 100.0)


func test_with_the_visual_disabled_the_estalo_damage_arrives_once() -> void:
	_time_stop.vfx.set(&"_enabled", false)
	var enemy: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 500.0, 99.0)
	var pulses: Array[int] = [0]
	_time_stop.estalo_pulse.connect(func(_e: Variant) -> void: pulses[0] += 1)
	_time_stop.toggle()
	_time_stop.note(enemy, _strike_of(120.0))
	_time_stop.toggle()
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_eq(500.0 - enemy.health, 120.0, "dano uma vez só")
	assert_eq(pulses[0], 1)


func test_without_a_visual_node_the_estalo_still_drops_the_damage_once() -> void:
	var enemy: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 500.0, 99.0)
	var visual: HoraParadaVfx = _time_stop.vfx
	_time_stop.vfx = null
	visual.free()
	_time_stop.toggle()
	_time_stop.note(enemy, _strike_of(75.0))
	_time_stop.toggle()
	assert_eq(_ended, 1, "sem visual, tudo cai no mesmo passo")
	assert_eq(500.0 - enemy.health, 75.0)


# ------------------------------------------------------------------ teste 5: a volta

# Põe um Corda-Curta para anunciar o golpe e anda até faltar left segundos de aviso.
func _enemy_with_warning_left(left: float) -> Enemy:
	var enemy: Enemy = _spawn("corda_curta", _hero.ground_pos + Vector2(1.2, 0.0), 500.0)
	var guard: int = 0
	while guard < 600 and not (enemy.state == Enemy.State.TELEGRAPH and enemy.telegraph_left() <= left):
		_world.step(STEP)
		guard += 1
	assert_eq(enemy.state, Enemy.State.TELEGRAPH, "o inimigo está anunciando o golpe")
	return enemy


func test_a_warning_with_0_2_seconds_left_goes_to_0_5_after_estalo_done_and_before_ended() -> void:
	var enemy: Enemy = _enemy_with_warning_left(0.2)
	var left_before: float = enemy.telegraph_left()
	assert_lte(left_before, 0.2 + 0.0001)
	var seen: Array[String] = []
	_time_stop.estalo_done.connect(func() -> void:
		seen.append("done %.3f" % enemy.telegraph_left()))
	_time_stop.ended.connect(func() -> void:
		seen.append("ended %.3f" % enemy.telegraph_left()))
	_time_stop.toggle()
	_run(1.0)
	assert_almost_eq(enemy.telegraph_left(), left_before, 0.0001, "o aviso pausa, não anda nem cancela")
	assert_eq(enemy.state, Enemy.State.TELEGRAPH)
	_time_stop.toggle()
	assert_eq(seen.size(), 2, "os dois sinais saíram: %s" % str(seen))
	assert_eq(seen[0], "done %.3f" % left_before, "no estalo_done o aviso ainda não foi ajustado")
	assert_eq(seen[1], "ended 0.500", "no ended o aviso já tem 0,5 s")
	assert_almost_eq(enemy.telegraph_left(), 0.5, 0.0001, "depois de ended, telegraph_left() = 0,5")
	assert_true(_world.enemies_held(), "nenhum inimigo começa aviso novo por 0,3 s")


func test_a_warning_with_more_than_0_5_seconds_left_is_not_touched_on_return() -> void:
	var enemy: Enemy = _enemy_with_warning_left(0.6)
	var left_before: float = enemy.telegraph_left()
	_time_stop.toggle()
	_time_stop.toggle()
	assert_almost_eq(enemy.telegraph_left(), left_before, 0.0001, "aviso com mais de 0,5 s sobrando fica como estava")


func test_the_signal_order_with_targets_is_pulse_then_done_then_ended() -> void:
	var enemy: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 500.0, 99.0)
	var order: Array[String] = []
	_time_stop.estalo_pulse.connect(func(_e: Variant) -> void: order.append("pulse"))
	_time_stop.estalo_done.connect(func() -> void: order.append("done"))
	_time_stop.ended.connect(func() -> void: order.append("ended"))
	_time_stop.toggle()
	_time_stop.note(enemy, _strike_of(50.0))
	_time_stop.toggle()
	assert_eq(order, [] as Array[String], "com alvo, o Estalo ainda está a caminho")
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_eq(order, ["pulse", "done", "ended"] as Array[String])


# ------------------------------------------------------------------ teste 9: 60 e 144 qps

func test_the_same_estalo_scenario_gives_the_same_damage_and_duration_at_60_and_144_fps() -> void:
	for rate: int in [60, 144]:
		_fresh_room()
		var step: float = 1.0 / float(rate)
		var result: Dictionary = _combo_scenario(step)
		var enemy: Enemy = result["enemy"]
		assert_eq(result["health_during"], 5000.0, "%d qps: 0 de dano durante a parada" % rate)
		assert_eq(result["stored"], 190.0, "%d qps: 190 guardados" % rate)
		assert_eq(result["drops"].size(), 1, "%d qps: o dano cai de uma vez (%s)" % [rate, str(result["drops"])])
		assert_eq(5000.0 - enemy.health, 190.0, "%d qps: o Estalo solta 190" % rate)
		assert_almost_eq(float(result["stop_seconds"]), 3.0, step + 0.0001,
				"%d qps: a parada dura 3,0 s ± 1 passo (%.4f)" % [rate, float(result["stop_seconds"])])
		assert_eq(result["order"], ["pulse", "done", "ended"] as Array[String], "%d qps: ordem dos sinais" % rate)


func test_the_estalo_hit_is_a_silent_dot_strike_so_only_the_pulse_sound_plays() -> void:
	var enemy: Enemy = _spawn("corda_curta", Vector2(15.0, 6.0), 500.0, 99.0)
	var kinds: Array[StringName] = []
	enemy.damaged.connect(func(_actor: Actor, strike: Strike) -> void: kinds.append(strike.kind))
	_time_stop.toggle()
	_time_stop.note(enemy, _strike_of(50.0))
	_time_stop.toggle()
	var guard: int = 0
	while _ended == 0 and guard < 2000:
		_world.step(STEP)
		guard += 1
	assert_eq(kinds, [Strike.KIND_DOT] as Array[StringName], "o dano do Estalo chega como KIND_DOT, uma vez")
