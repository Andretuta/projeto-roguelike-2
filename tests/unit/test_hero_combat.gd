extends GutTest
## Máquina de estados do herói de verdade (a sala de combate, com comandos falsos), sem janela:
## reproduz os achados da revisão de src/gameplay/hero.gd (production/qa/revisao-codigo/
## hero-golpes-2026-12-01.md, Programador de Gameplay) conferidos pelo Programador Líder em 01/12/2026.
## Cada teste abaixo FALHA no código de antes do conserto e passa depois dele. A numeração é a do
## resumo da revisão: achado 3 (pedido guardado), 4 (morte), 1 (saída da esquiva), 5 (cartas e dados).
## O mundo anda à mão em passos de 1/120 s, como o combat_sim_check.

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
## Sala pequena e vazia, a mesma do combat_sim_check.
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


## Carta de teste: a esquiva leva 0,9 s para voltar (como o Passo Duplo N1).
class SlowDodge extends CombatModifier:
	func modify_spec(kind: StringName, spec: Dictionary, _hero: Hero) -> void:
		if kind == Strike.KIND_DODGE:
			spec["cooldown"] = 0.9


var _room: CombatRoom = null
var _input: FakeInput = null
var _hero: Hero = null
var _sprite: ActorSprite = null
var _clock: float = 0.0
var _names: Array[String] = []
var _started: Array[int] = []


func before_each() -> void:
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(TEST_ROOM, {})
	add_child_autofree(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_hero = _room.hero
	_hero.max_health = 100000.0
	_hero.health = 100000.0
	_sprite = _hero.get_node_or_null(^"Sprite") as ActorSprite
	_clock = 0.0
	_names.clear()
	_started.clear()
	_hero.attack_started.connect(func(index: int) -> void: _started.append(index))
	_input.next.aim = Vector2.RIGHT


# Anda a simulação por seconds. events: lista de [instante em s, Callable]; cada um roda no primeiro passo
# em que o relógio chega ao instante (os comandos falsos entram no passo seguinte). O nome da animação
# do herói a cada passo fica em _names.
func _play(seconds: float, events: Array = []) -> void:
	var pending: Array = events.duplicate()
	var end: float = _clock + seconds
	while _clock < end - 0.0001:
		while not pending.is_empty() and _clock >= float(pending[0][0]) - 0.0001:
			(pending[0][1] as Callable).call()
			pending.pop_front()
		_room.world.step(STEP)
		_clock += STEP
		if _sprite != null:
			_names.append(_sprite.animation_name())


func _dedupe(names: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for name: String in names:
		if result.is_empty() or result[-1] != name:
			result.append(name)
	return result


func _lethal_blow() -> Strike:
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = _hero.ground_pos
	blow.reach = 1.0
	blow.damage = 999999.0
	return blow


# ------------------------------------------------------------------ achado 3: pedido guardado

func test_special_on_cooldown_does_not_erase_a_buffered_attack() -> void:
	_hero._special_cd_left = 2.0
	_hero._special_cd_total = 4.0
	_play(0.0, [])
	_input.next.attack_pressed = true
	_play(0.50, [
		[0.20, func() -> void: _input.next.attack_pressed = true],
		[0.21, func() -> void: _input.next.special_pressed = true],
	])
	assert_eq(_started, [0, 1], "o ataque guardado vira o golpe 2; o especial em recarga não o apaga (%s)" % str(_dedupe(_names)))


func test_dodge_without_a_charge_does_not_erase_a_buffered_attack() -> void:
	_hero._dodge_charges = 0
	_hero._dodge_recharge_left = 2.0
	_input.next.attack_pressed = true
	_play(0.50, [
		[0.20, func() -> void: _input.next.attack_pressed = true],
		[0.21, func() -> void: _input.next.dodge_pressed = true],
	])
	assert_eq(_started, [0, 1], "a esquiva sem carga não apaga o ataque guardado (%s)" % str(_dedupe(_names)))


func test_a_late_dodge_charge_does_not_cut_a_new_attack() -> void:
	# O pedido de esquiva sem carga, dado 0,06 s antes de a carga voltar, é trocado pelo ataque que vem em
	# seguida: quando a carga volta, ninguém corta o golpe com uma esquiva que o jogador não pediu mais.
	_hero._dodge_charges = 0
	_hero._dodge_recharge_left = 0.06
	_input.next.dodge_pressed = true
	_play(0.02, [[0.01, func() -> void: _input.next.attack_pressed = true]])
	_play(0.25)
	assert_ne(_hero.state, Hero.State.DODGE, "nenhuma esquiva sai por cima do ataque (%s)" % str(_dedupe(_names)))
	assert_eq(_started.size(), 1, "o ataque saiu uma vez")


func test_special_almost_ready_is_buffered_and_fires_when_ready() -> void:
	var fired: Array[int] = [0]
	_hero.special_started.connect(func() -> void: fired[0] += 1)
	_hero._special_cd_left = 0.05
	_hero._special_cd_total = 4.0
	_input.next.special_pressed = true
	_play(0.10)
	assert_eq(fired[0], 1, "especial que fica pronto em 0,05 s entra no buffer e sai assim que zera a recarga")
	assert_eq(_hero.state, Hero.State.SPECIAL)


func test_dodge_charge_almost_ready_is_buffered_and_fires_when_ready() -> void:
	var dodged_count: Array[int] = [0]
	_hero.dodged.connect(func(_o: Vector2, _d: Vector2) -> void: dodged_count[0] += 1)
	_hero._dodge_charges = 0
	_hero._dodge_recharge_left = 0.05
	_input.next.dodge_pressed = true
	_play(0.10)
	assert_eq(dodged_count[0], 1, "esquiva cuja carga volta em 0,05 s entra no buffer e sai assim que a carga volta")
	assert_eq(_hero.state, Hero.State.DODGE)


# ------------------------------------------------------------------ achado 4: morte

func test_a_dead_hero_is_opaque_and_not_invulnerable() -> void:
	_play(0.05)
	assert_true(_hero.take_hit(_lethal_blow()), "o golpe grande derruba o herói")
	_play(0.1)
	assert_false(_hero.is_alive())
	assert_false(_hero.is_invulnerable(), "um herói caído não fica 'invencível' por causa do dano que o derrubou")
	assert_almost_eq(_hero._hurt_opacity(), 1.0, 0.0001, "e cai inteiro, sem a opacidade do pulso do dano (era 0,84)")


func test_death_clears_the_buffer_and_the_motion() -> void:
	_input.next.attack_pressed = true
	_play(0.12, [[0.10, func() -> void: _input.next.attack_pressed = true]])
	assert_eq(_hero._buffer, &"attack", "o próximo golpe estava guardado")
	_input.next.move = Vector2.RIGHT
	assert_true(_hero.take_hit(_lethal_blow()))
	_play(0.05)
	assert_eq(_hero._buffer, &"", "morrer limpa o pedido guardado")
	assert_false(_hero._is_moving, "e o movimento")


# ------------------------------------------------------------------ achado 1: saída da esquiva

func test_dodge_end_without_moving_does_not_flash_a_run_frame() -> void:
	_input.next.move = Vector2.RIGHT
	_play(0.1)
	_input.next.dodge_pressed = true
	_play(0.02)
	_input.next.move = Vector2.ZERO
	_play(0.5)
	assert_eq(_dedupe(_names), ["corrida", "esquiva", "idle"] as Array[String],
			"correndo, esquiva e solta a tecla: da esquiva vai direto ao idle, sem 1 passo de corrida parada")


func test_dodge_end_holding_move_goes_straight_to_the_run() -> void:
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_play(0.5)
	assert_eq(_dedupe(_names), ["esquiva", "corrida"] as Array[String],
			"esquivando parado e segurando andar: da esquiva vai direto à corrida, sem 1 passo de idle")


func test_dodge_end_with_a_buffered_attack_goes_straight_to_the_swing() -> void:
	_input.next.dodge_pressed = true
	_play(0.17, [[0.15, func() -> void: _input.next.attack_pressed = true]])
	_play(0.6)
	assert_eq(_dedupe(_names), ["esquiva", "ataque1", "idle"] as Array[String],
			"o ataque guardado na esquiva começa no passo em que ela acaba, sem 1 passo de idle")


func test_transition_step_to_run_does_not_advance_run_clock() -> void:
	_input.next.move = Vector2.RIGHT
	_input.next.attack_pressed = true
	_room.world.step(STEP)
	assert_eq(_hero.state, Hero.State.ATTACK)
	var guard: int = 0
	while _hero.state == Hero.State.ATTACK and guard < 200:
		_room.world.step(STEP)
		guard += 1
	assert_eq(_hero.state, Hero.State.FREE, "ataque1 acabou")
	assert_eq(_sprite.animation_name(), "corrida", "a corrida já começa no passo de transição")
	assert_almost_eq(_hero._run_clock, 0.0, 0.0001, "o passo de transição sem deslocamento não adianta _run_clock")


# ------------------------------------------------------------------ achado 5: cartas e dados

func test_dodge_recharge_follows_the_current_cards_after_the_charges_refill() -> void:
	_hero.equip_modifier(CombatModifier.SLOT_DODGE, SlowDodge.new())
	_input.next.dodge_pressed = true
	_play(1.6)
	assert_eq(_hero.dodge_charges(), 1, "a carga voltou depois de 0,9 s")
	_hero.clear_modifiers()
	_input.next.dodge_pressed = true
	_play(0.25)
	assert_lte(_hero.dodge_recharge_left(), 0.56, "sem a carta a recarga é a dos dados (0,55 s), não a 0,9 s da carta de antes")


func test_death_animation_follows_the_sprite_data() -> void:
	if _sprite == null or not _sprite.has("morte"):
		pending("o herói não tem a animação 'morte'")
		return
	# Uma cópia funda: o dicionário dos dados é compartilhado com os outros testes.
	_sprite._animations = _sprite._animations.duplicate(true)
	(_sprite._animations["morte"] as Dictionary)["seconds"] = 1.6
	_play(0.05)
	assert_true(_hero.take_hit(_lethal_blow()))
	_play(0.8)
	assert_lt(_sprite.frame_index(), 14, "aos 0,8 s de uma queda de 1,6 s o herói está no meio dela, não no último quadro")


func test_vfx_numbers_read_combat_fx_suave_and_keep_real_file_unchanged() -> void:
	var custom: Dictionary = Hero.parse_vfx_numbers({
		"combat_fx_suave": {
			"dust": {"step_seconds": 0.4},
			"hero_hurt_pulse": {"enabled": false, "hz": 5.0, "min_opacity": 0.3},
		},
	})
	assert_true(bool(custom["step_from_data"]), "lê step_seconds dentro de combat_fx_suave.dust")
	assert_almost_eq(float(custom["step_seconds"]), 0.4, 0.0001)
	assert_false(bool(custom["pulse_enabled"]), "lê hero_hurt_pulse dentro de combat_fx_suave")
	assert_almost_eq(float(custom["pulse_hz"]), 5.0, 0.0001)
	assert_almost_eq(float(custom["pulse_min"]), 0.3, 0.0001)
	var real: Dictionary = Hero.parse_vfx_numbers(GameData.load_json("res://assets/data/vfx_jam.json"))
	assert_false(bool(real["step_from_data"]), "no vfx_jam.json real, sem step_seconds, o ciclo da corrida continua mandando")
	assert_true(bool(real["pulse_enabled"]))
	assert_almost_eq(float(real["pulse_hz"]), 7.0, 0.0001)
	assert_almost_eq(float(real["pulse_min"]), 0.55, 0.0001)


func test_attack_step_lunge_distance_overrides_attack_default() -> void:
	_hero._attack_cfg = _hero._attack_cfg.duplicate(true)
	var steps: Array = _hero._attack_cfg["steps"]
	(steps[0] as Dictionary)["lunge_distance"] = 0.9
	var origin: Vector2 = _hero.ground_pos
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_pressed = true
	_play(0.20)
	assert_almost_eq(_hero.ground_pos.distance_to(origin), 0.9, 0.02,
			"lunge_distance próprio do golpe vence o attack.lunge_distance global")


# ------------------------------------------------------------------ A5: combo só avança no ativo

func test_cancel_attack1_during_windup_keeps_combo_at_attack1() -> void:
	_input.next.attack_pressed = true
	_play(0.03)
	assert_eq(_hero.state, Hero.State.ATTACK)
	assert_null(_hero._strike, "ainda no preparo")
	_input.next.dodge_pressed = true
	_play(0.24)
	_input.next.attack_pressed = true
	_play(0.05)
	assert_eq(_started, [0, 0], "cancelar ataque1 no preparo e atacar de novo dispara ataque1 (0), nunca ataque2")


func test_repeated_windup_dodge_cancels_never_reach_attack3() -> void:
	_hero._dodge_charges = 2
	_input.next.attack_pressed = true
	_play(0.03)
	_input.next.dodge_pressed = true
	_play(0.24)
	_input.next.attack_pressed = true
	_play(0.03)
	_input.next.dodge_pressed = true
	_play(0.24)
	_input.next.attack_pressed = true
	_play(0.05)
	assert_eq(_started, [0, 0, 0], "repetir ataque(preparo) -> esquiva nunca avança ao ataque3")
	assert_false(2 in _started)


func test_cancel_attack1_after_active_advances_combo_to_attack2() -> void:
	_input.next.attack_pressed = true
	_play(0.10)
	assert_not_null(_hero._strike, "já entrou no ativo")
	_input.next.dodge_pressed = true
	_play(0.24)
	_input.next.attack_pressed = true
	_play(0.05)
	assert_eq(_started, [0, 1], "cancelar ataque1 depois de entrar no ativo e atacar dentro de combo_window dispara ataque2")


func test_cancel_attack2_during_windup_neither_advances_nor_renews_window() -> void:
	# Ataque 1 chega ao ativo e termina -> abre combo_window (0,4 s) apontando para ataque 2.
	_input.next.attack_pressed = true
	_play(0.32)
	assert_eq(_hero.state, Hero.State.FREE)
	# Caso A: ainda resta bastante janela (> 0,22 s da esquiva) -> tentar de novo repete ataque2 (nunca ataque3).
	_input.next.attack_pressed = true
	_play(0.03)
	assert_null(_hero._strike, "ataque2 ainda no preparo")
	var window_before: float = _hero._combo_left
	_input.next.dodge_pressed = true
	_play(0.24)
	assert_lt(_hero._combo_left, window_before, "cancelar no preparo não renovou _combo_left")
	_input.next.attack_pressed = true
	_play(0.03)
	assert_eq(_started, [0, 1, 1], "com janela sobrando tenta ataque2 de novo, nunca ataque3")
	# Caso B: cancelar novamente no preparo já perto do fim da janela original -> janela expira durante a esquiva e volta a ataque1.
	_hero._dodge_charges = 1
	_input.next.dodge_pressed = true
	_play(0.24)
	_input.next.attack_pressed = true
	_play(0.05)
	assert_eq(_started, [0, 1, 1, 0], "acabando a janela original do ataque1, volta para ataque1 (0)")


# ------------------------------------------------------------------ A6: especial com origem fixa no ativo

func _spawn_dummy(at: Vector2) -> Enemy:
	var enemies_cfg: Dictionary = GameData.load_json(GameData.ENEMIES_PATH)
	var cfg: Dictionary = GameData.merged((enemies_cfg["enemies"] as Dictionary)["corda_curta"], {"max_health": 100000.0})
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(&"corda_curta", cfg, 9999.0)
	_room.world.add_enemy(enemy, at)
	return enemy


func test_special_still_lunges_0_4_u_across_windup_and_active() -> void:
	var origin: Vector2 = _hero.ground_pos
	_input.next.aim = Vector2.RIGHT
	_input.next.special_pressed = true
	_play(0.30)
	assert_almost_eq(_hero.ground_pos.distance_to(origin), 0.4, 0.02,
			"o herói continua avançando 0,4 U ao longo de preparo + ativo do especial")


func test_special_strike_origin_stays_fixed_at_active_start() -> void:
	_input.next.aim = Vector2.RIGHT
	_input.next.special_pressed = true
	var guard: int = 0
	while _hero._strike == null and guard < 200:
		_room.world.step(STEP)
		guard += 1
	assert_not_null(_hero._strike, "especial entrou no ativo")
	var start_origin: Vector2 = _hero._strike.origin
	assert_eq(start_origin, _hero.ground_pos, "ao entrar no ativo, _strike.origin é a ground_pos daquele passo")
	var hero_moved_during_active: bool = false
	var active_steps: int = 0
	while _hero.state == Hero.State.SPECIAL and _hero._strike != null and guard < 400:
		_room.world.step(STEP)
		guard += 1
		if _hero._strike != null:
			assert_eq(_hero._strike.origin, start_origin, "_strike.origin do especial não muda nos passos seguintes do ativo")
			if _hero.ground_pos.x > start_origin.x + 0.05:
				hero_moved_during_active = true
			active_steps += 1
	assert_gt(active_steps, 5)
	assert_true(hero_moved_during_active, "o herói seguiu avançando durante o ativo enquanto o anel ficou parado")


func test_special_hits_inside_fixed_ring_and_misses_just_outside_in_lunge_direction() -> void:
	var inside: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(2.0, 0.0))
	var outside: Enemy = _spawn_dummy(_hero.ground_pos + Vector2(8.0, 0.0))
	_input.next.aim = Vector2.RIGHT
	_input.next.special_pressed = true
	var guard: int = 0
	while _hero._strike == null and guard < 200:
		_room.world.step(STEP)
		guard += 1
	assert_not_null(_hero._strike)
	var ring_origin: Vector2 = _hero._strike.origin
	# Logo fora da borda do anel fixo, na direção do impulso: se a caixa andasse com o herói (+0,14 U), acertaria.
	outside.ground_pos = ring_origin + Vector2(2.4 + outside.body_radius + 0.05, 0.0)
	_play(0.40)
	assert_almost_eq(100000.0 - inside.health, 40.0, 0.01, "inimigo dentro do anel fixo leva 40 de dano")
	assert_almost_eq(100000.0 - outside.health, 0.0, 0.01, "inimigo a origem_do_ativo + 2,4 + raio + 0,05 não leva dano nos quadros finais do ativo")


# ------------------------------------------------------------------ achado 2: 60 x 144 qps

func test_combo_and_active_window_stay_within_one_step_across_frame_rates() -> void:
	for rate: int in [30, 60, 120, 144]:
		var step: float = 1.0 / float(rate)
		var input: FakeInput = FakeInput.new()
		var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
		room.hero_input_source = input
		room.room_override = GameData.merged(TEST_ROOM, {})
		add_child_autofree(room)
		room.set_process(false)
		room.world.set_process(false)
		var hero: Hero = room.hero
		hero.max_health = 100000.0
		hero.health = 100000.0
		var starts: Array[int] = []
		var tick: Array[int] = [0]
		hero.attack_started.connect(func(_index: int) -> void: starts.append(tick[0]))
		input.next.aim = Vector2.RIGHT
		input.next.attack_held = true
		var active_ticks: int = 0
		while starts.size() < 4 and tick[0] < 4000:
			var swing: int = starts.size()
			room.world.step(step)
			if swing == 1 and hero.state == Hero.State.ATTACK and starts.size() == 1 and hero.is_strike_active():
				active_ticks += 1
			tick[0] += 1
		assert_eq(starts.size(), 4, "%d qps: completou o combo de 3 e abriu o 4º golpe" % rate)
		var combo_s: float = float(starts[3] - starts[0]) * step
		var active_s: float = float(active_ticks) * step
		assert_almost_eq(combo_s, 1.15, step + 0.0001,
				"%d qps: combo em %.4f s (esperado 1,150 s ± 1 passo %.4f)" % [rate, combo_s, step])
		assert_almost_eq(active_s, 0.08, step + 0.0001,
				"%d qps: janela ativa do golpe 1 em %.4f s / %d passos (esperado 0,080 s ± 1 passo %.4f)" % [rate, active_s, active_ticks, step])
		room.free()


func test_overshoot_carries_into_run_after_dodge_and_keeps_clock_synced() -> void:
	# Esquiva dura 0,22 s; a 60 qps (14 passos = 0,2333 s) sobram 0,0133 s que vão para a corrida e _run_clock.
	var step: float = 1.0 / 60.0
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	var guard: int = 0
	var dodge_end_pos: Array[Vector2] = []
	_hero.dodge_ended.connect(func(origin: Vector2, _d: Vector2) -> void: dodge_end_pos.append(origin))
	while dodge_end_pos.is_empty() and guard < 100:
		_room.world.step(step)
		guard += 1
	assert_eq(dodge_end_pos.size(), 1)
	assert_eq(_hero.state, Hero.State.FREE)
	assert_eq(_sprite.animation_name(), "corrida")
	var expected_leftover: float = float(guard) * step - 0.22
	assert_almost_eq(_hero._run_clock, expected_leftover, 0.0005, "_run_clock recebe exatamente a sobra da esquiva")
	var run_distance: float = _hero.ground_pos.distance_to(dodge_end_pos[0])
	assert_almost_eq(run_distance, expected_leftover * 5.5, 0.005, "o deslocamento da corrida bate com a sobra carregada")
