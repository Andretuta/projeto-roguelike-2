extends GutTest
## Ganchos visuais do herói para os efeitos fluidos (Artista Técnico, 01/12/2026;
## Programador Líder): sinal "stepped" a cada passo da corrida, "dodge_ended" no fim
## da esquiva e o pulso suave da invencibilidade do dano. Sem janela e sem cena: o
## herói é criado só com o script e o relógio anda à mão.

const FRAME: float = 1.0 / 60.0

var _hero: Hero = null
var _steps: Array[Vector2] = []
var _ends: Array[Vector2] = []


func before_each() -> void:
	_steps.clear()
	_ends.clear()
	_hero = autofree(Hero.new())
	_hero.ground_pos = Vector2(3.0, 4.0)
	_hero.facing = Vector2.RIGHT
	_hero.stepped.connect(func(origin: Vector2, _direction: Vector2) -> void: _steps.append(origin))
	_hero.dodge_ended.connect(func(origin: Vector2, _direction: Vector2) -> void: _ends.append(origin))


func _run(seconds: float, frame: float = FRAME) -> void:
	var left: float = seconds
	while left > 0.0:
		_hero._is_moving = true
		_hero._advance_run_clock(minf(frame, left))
		left -= frame


func test_no_step_before_the_first_interval() -> void:
	_run(0.20)
	assert_eq(_steps.size(), 0)


func test_two_steps_per_cycle_of_the_run_strip() -> void:
	# 10 quadros a 20 qps = 0,5 s por ciclo, 2 passos: um a cada 0,25 s (o padrão, sem arte).
	_run(0.60)
	assert_eq(_steps.size(), 2)
	assert_eq(_steps[0], Vector2(3.0, 4.0), "o passo leva o lugar onde o herói pisou")


func test_standing_still_resets_the_run_clock() -> void:
	_run(0.20)
	_hero._is_moving = false
	_hero._advance_run_clock(FRAME)
	assert_eq(_hero._run_clock, 0.0)
	_run(0.20)
	assert_eq(_steps.size(), 0, "parar zera a conta: 0,20 + 0,20 não vira um passo")


func test_not_free_does_not_step() -> void:
	_hero.state = Hero.State.ATTACK
	_run(1.0)
	assert_eq(_steps.size(), 0)


func test_a_long_frame_emits_one_step_at_most() -> void:
	_run(1.0, 1.0)
	assert_eq(_steps.size(), 1)


func test_step_interval_defaults_to_half_a_run_cycle() -> void:
	# Sem arte e sem "dust.step_seconds" no vfx_jam.json vale o padrão de 0,25 s, fase 0.
	assert_almost_eq(_hero._step_seconds, 0.25, 0.0001)
	assert_eq(_hero._step_phase, 0.0)


# O herói de verdade: o _ready monta o desenho com a arte (atlas) e acerta o passo pelo ciclo.
func _hero_with_art() -> Hero:
	var hero: Hero = autofree(Hero.new())
	hero.facing = Vector2.RIGHT
	hero._ready()
	return hero


func test_step_follows_the_run_cycle_of_the_art() -> void:
	var hero: Hero = _hero_with_art()
	assert_not_null(hero._sprite, "o herói tem arte")
	var cycle: float = hero._sprite.cycle_seconds("corrida")
	assert_gt(cycle, 0.0)
	assert_almost_eq(hero._step_seconds, cycle * 0.5, 0.0001, "um passo a cada meio ciclo: dois pés por ciclo")
	var frames: int = hero._sprite.frame_count("corrida")
	var contact: float = hero._sprite.spec_num("corrida", "contact_frame", 0.0)
	assert_almost_eq(hero._step_phase, contact * cycle / float(frames), 0.0001, "o primeiro passo cai no quadro de contato")
	assert_lt(hero._step_phase, hero._step_seconds)


# [Chefe 02/12] Com "por_distancia" na corrida (actor_sprites.json) o passo sai da distância andada:
# o herói precisa andar de verdade. Um passo a cada meio ciclo de passada, no quadro de contato da vista.
func _check_steps_by_distance(hero: Hero) -> void:
	hero.setup({"hero": {"move_speed": 5.5}})
	var command: HeroInput = HeroInput.new()
	command.move = Iso.input_to_ground(Vector2.RIGHT)
	command.aim = command.move
	for tick: float in [1.0 / 60.0, 1.0 / 144.0, 1.0 / 30.0]:
		var from: float = hero._run_phase
		var landed: Array[int] = []
		var seen: Array = [0]
		hero.stepped.connect(func(_o: Vector2, _d: Vector2) -> void: seen[0] += 1)
		var clock: float = 0.0
		while clock < 3.0:
			var before: int = seen[0]
			hero._tick_free(command, tick)
			hero._advance_run_clock(tick)
			hero._update_sprite()
			if seen[0] > before:
				landed.append(hero._sprite.frame_index())
			clock += tick
		assert_eq(hero._sprite.shown_side(), "l", "para a direita: perfil")
		assert_eq(landed.size(), floori(hero._run_phase * 2.0) - floori(from * 2.0), "um passo a cada meio ciclo andado (tick %.4f)" % tick)
		assert_gte(landed.size(), 9, "3 s a 352 px/s com passada de 200 px: uns 10 passos (tick %.4f)" % tick)
		for frame: int in landed:
			assert_true(frame == 0 or frame == 5, "passo no quadro %d; contato nos quadros 0 e 5 (tick %.4f)" % [frame, tick])
		for connection: Dictionary in hero.stepped.get_connections():
			hero.stepped.disconnect(connection["callable"])


func test_steps_land_on_the_contact_frames_of_the_run() -> void:
	var hero: Hero = _hero_with_art()
	if hero._run_by_distance:
		_check_steps_by_distance(hero)
		return
	var frames: int = hero._sprite.frame_count("corrida")
	var contact: int = int(hero._sprite.spec_num("corrida", "contact_frame", 0.0))
	var wanted: Array[int] = [contact % (frames / 2), contact % (frames / 2) + frames / 2]
	for tick: float in [1.0 / 60.0, 1.0 / 144.0, 1.0 / 30.0]:
		hero._run_clock = 0.0
		var landed: Array[int] = []
		var seen: Array = [0]
		hero.stepped.connect(func(_o: Vector2, _d: Vector2) -> void: seen[0] += 1)
		var clock: float = 0.0
		while clock < 3.0:
			var before: int = seen[0]
			hero._is_moving = true
			hero._advance_run_clock(tick)
			hero._update_sprite()
			if seen[0] > before:
				landed.append(hero._sprite.frame_index())
			clock += tick
		# 2D (02/12/2026): corrida de 8 quadros a 12 qps = ciclo de 0,667 s, 3 passos por segundo (no 3D eram 4).
		var expected_steps: int = int(3.0 / hero._step_seconds) - 1
		assert_gte(landed.size(), expected_steps, "um passo a cada %.3f s durante 3 s (tick %.4f)" % [hero._step_seconds, tick])
		for frame: int in landed:
			# Com o tick de 1/30 s o quadro mostrado pode já ser o seguinte ao do contato.
			var fps: float = float(frames) / hero._sprite.cycle_seconds("corrida")
			var late: int = int(ceil(tick * fps)) - 1
			var ok: bool = false
			for want: int in wanted:
				# Um quadro antes também vale: com 12 qps o limite do quadro cai na fronteira do relógio (erro de ponto flutuante).
				if frame >= want - 1 and frame <= want + late:
					ok = true
			assert_true(ok, "passo no quadro %d, contato em %s (tick %.4f)" % [frame, wanted, tick])
		for connection: Dictionary in hero.stepped.get_connections():
			hero.stepped.disconnect(connection["callable"])


func test_the_data_interval_beats_the_run_cycle() -> void:
	# Como se o vfx_jam.json dissesse "dust.step_seconds": 0.4 (hoje o bloco "dust" não existe).
	var hero: Hero = _hero_with_art()
	hero._step_from_data = true
	hero._step_seconds = 0.4
	hero._step_phase = 0.0
	hero._sync_step_with_run_cycle()
	assert_almost_eq(hero._step_seconds, 0.4, 0.0001, "dust.step_seconds do vfx_jam.json manda")
	assert_eq(hero._step_phase, 0.0)


func test_dodge_end_fires_once_when_the_dodge_finishes() -> void:
	_hero.state = Hero.State.DODGE
	_hero._action = {"duration": 0.2, "distance": 2.0, "cooldown": 0.5}
	_hero._dodge_dir = Vector2.RIGHT
	_hero._tick_dodge(0.1)
	assert_eq(_ends.size(), 0, "no meio da esquiva nada dispara")
	_hero._tick_dodge(0.15)
	assert_eq(_ends.size(), 1)
	assert_eq(_hero.state, Hero.State.FREE)
	assert_eq(_ends[0], _hero.ground_pos, "o fim leva a posição final, depois do deslocamento")


func test_opacity_is_one_without_invulnerability() -> void:
	_hero._hurt_invulnerable_left = 0.0
	assert_eq(_hero._hurt_opacity(), 1.0)


func test_pulse_never_goes_below_the_minimum_and_has_no_hard_jump() -> void:
	var low: float = 1.0
	var high: float = 0.0
	var biggest_jump: float = 0.0
	var previous: float = -1.0
	var left: float = 0.4
	while left > 0.0:
		_hero._hurt_invulnerable_left = left
		var opacity: float = _hero._hurt_opacity()
		low = minf(low, opacity)
		high = maxf(high, opacity)
		if previous >= 0.0:
			biggest_jump = maxf(biggest_jump, absf(opacity - previous))
		previous = opacity
		left -= FRAME
	assert_gte(low, 0.55 - 0.0001, "nunca some por inteiro")
	assert_lte(high, 1.0)
	assert_gt(high - low, 0.3, "o pulso se vê")
	assert_lt(biggest_jump, 0.2, "de um quadro para o outro a mudança é suave")


func test_pulse_off_goes_back_to_the_hard_blink() -> void:
	_hero._pulse_enabled = false
	var seen: Dictionary = {}
	var left: float = 0.4
	while left > 0.0:
		_hero._hurt_invulnerable_left = left
		seen[snappedf(_hero._hurt_opacity(), 0.001)] = true
		left -= 0.01
	assert_eq(seen.keys().size(), 2, "só dois valores: 0,45 e 1")
	assert_true(seen.has(0.45) and seen.has(1.0))
