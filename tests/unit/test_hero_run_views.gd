extends GutTest
## A corrida do herói 2D em todas as direções, sem patinar (Chefe, 02/12/2026; pedido do usuário:
## "quero que ele consiga andar em todas as direções sem errar o movimento, ele desliza" e
## "movimentação do boneco é prioridade, pixel por pixel, frame por frame").
## Duas peças: a RODA de vistas (ActorSprite._wheel_pick: perfil, frente, costas e as tiras antigas,
## por setor de 45° de onde ele anda) e a corrida pela DISTÂNCIA (Hero._advance_run_phase +
## ActorSprite.play_phase: a fase do ciclo anda o que o herói andou na tela). Sem janela.

const FRAME: float = 1.0 / 60.0

# Teclas (como o jogador vê) -> vista e espelho esperados com as tiras de hoje.
const WHEEL: Array[Dictionary] = [
	{"keys": Vector2(1, 0), "side": "l", "flip": false},
	{"keys": Vector2(1, 1), "side": "se", "flip": false},
	{"keys": Vector2(0, 1), "side": "s", "flip": false},
	{"keys": Vector2(-1, 1), "side": "se", "flip": true},
	{"keys": Vector2(-1, 0), "side": "l", "flip": true},
	{"keys": Vector2(-1, -1), "side": "ne", "flip": true},
	{"keys": Vector2(0, -1), "side": "norte", "flip": false},
	{"keys": Vector2(1, -1), "side": "ne", "flip": false},
]


func _ground(keys: Vector2) -> Vector2:
	return Iso.input_to_ground(keys.normalized())


# O desenho do herói, ou null (teste pendente) se a máquina não tem a arte ou a roda nos dados.
func _sprite() -> ActorSprite:
	var cfg: Dictionary = GameData.actor_sprite("heroi")
	if not cfg.has("roda") or not ActorSprite.art_available("heroi"):
		return null
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	if sprite == null or sprite.view_spec("corrida", "l").is_empty():
		return null
	return sprite


func _hero() -> Hero:
	var hero: Hero = autofree(Hero.new())
	hero.setup({"hero": {"move_speed": 5.5, "corpo_segue": "movimento"}})
	hero.facing = Iso.input_to_ground(Vector2.RIGHT)
	hero._ready()
	return hero


func _command(keys: Vector2) -> HeroInput:
	var command: HeroInput = HeroInput.new()
	command.move = _ground(keys) if keys != Vector2.ZERO else Vector2.ZERO
	command.aim = Iso.screen_dir_to_ground(Vector2.RIGHT)
	return command


# Corre `seconds` com passos de `step` s, como o jogo: anda, avança a corrida, desenha.
func _run(hero: Hero, keys: Vector2, seconds: float, step: float) -> void:
	var command: HeroInput = _command(keys)
	var left: float = seconds
	while left > step * 0.5:
		hero._tick_free(command, step)
		hero._advance_run_clock(step)
		hero._update_sprite()
		left -= step


func test_the_eight_keyboard_directions_pick_their_view() -> void:
	var sprite: ActorSprite = _sprite()
	if sprite == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	for row: Dictionary in WHEEL:
		sprite.play_phase("corrida", 0.0, _ground(row["keys"]))
		assert_eq(sprite.shown_side(), row["side"], "teclas %s: vista" % row["keys"])
		assert_eq(sprite.flip_h, row["flip"], "teclas %s: espelho" % row["keys"])
		assert_eq(sprite.shown_animation(), "corrida")


func test_the_view_only_changes_past_the_margin() -> void:
	var sprite: ActorSprite = _sprite()
	if sprite == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	# De baixo (frente) girando para a esquerda-baixo: a borda fica a 22,5° e a margem é de 6°.
	sprite.play_phase("corrida", 0.0, _ground(Vector2(0, 1)))
	assert_eq(sprite.shown_side(), "s")
	sprite.play_phase("corrida", 0.0, Iso.input_to_ground(Vector2.DOWN.rotated(deg_to_rad(26.0))))
	assert_eq(sprite.shown_side(), "s", "26° além do centro: ainda dentro da margem, não troca")
	sprite.play_phase("corrida", 0.0, Iso.input_to_ground(Vector2.DOWN.rotated(deg_to_rad(31.0))))
	assert_eq(sprite.shown_side(), "se", "31°: passou da borda mais a margem, troca")
	assert_true(sprite.flip_h, "esquerda-baixo: a diagonal 3/4 espelhada")
	sprite.play_phase("corrida", 0.0, Iso.input_to_ground(Vector2.DOWN.rotated(deg_to_rad(19.0))))
	assert_eq(sprite.shown_side(), "se", "voltando: fica na diagonal até passar a margem do outro lado")
	sprite.play_phase("corrida", 0.0, Iso.input_to_ground(Vector2.DOWN.rotated(deg_to_rad(14.0))))
	assert_eq(sprite.shown_side(), "s")


func test_the_frame_comes_from_the_phase_centres() -> void:
	var sprite: ActorSprite = _sprite()
	if sprite == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var right: Vector2 = _ground(Vector2.RIGHT)
	var centers: Array = sprite.view_spec("corrida", "l")["centros"]
	assert_eq(centers.size(), 10, "o perfil tem 10 quadros e um centro por quadro")
	for i: int in centers.size():
		sprite.play_phase("corrida", float(centers[i]), right)
		assert_eq(sprite.frame_index(), i, "no centro do quadro %d aparece o quadro %d" % [i, i])
	sprite.play_phase("corrida", 3.0 + float(centers[5]), right)
	assert_eq(sprite.frame_index(), 5, "só a parte fracionária da fase conta")
	sprite.play_phase("corrida", 0.985, right)
	assert_eq(sprite.frame_index(), 0, "perto do fim do ciclo já é o contato do quadro 0")
	# [Chefe 02/12] A frente também tem um centro por quadro (tira nova, pé recuando na vertical).
	var front_centers: Array = sprite.view_spec("corrida", "s")["centros"]
	assert_eq(front_centers.size(), 10)
	sprite.play_phase("corrida", float(front_centers[5]), _ground(Vector2.DOWN))
	assert_eq(sprite.frame_index(), 5)


func test_the_foot_lock_pulls_the_drawing_back_while_a_support_frame_lasts() -> void:
	var sprite: ActorSprite = _sprite()
	if sprite == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var view: Dictionary = sprite.view_spec("corrida", "l")
	var pivot: Vector2 = GameData.vec2(GameData.actor_sprite("heroi"), "pivot_px", Vector2(128, 224))
	var limit: float = GameData.num(view, "trava_max_px", 5.0)
	sprite.play_phase("corrida", 0.0, _ground(Vector2.RIGHT))
	assert_eq(sprite.offset, -pivot, "no centro do quadro o desenho fica no lugar")
	sprite.play_phase("corrida", 0.03, _ground(Vector2.RIGHT))
	assert_eq(sprite.frame_index(), 0)
	assert_lt(sprite.offset.x, -pivot.x, "andando para a direita, passado o centro: o desenho recua (esquerda)")
	assert_true(-pivot.x - sprite.offset.x <= limit + 0.01, "nunca mais que trava_max_px")
	sprite.play_phase("corrida", 0.03, _ground(Vector2.LEFT))
	assert_gt(sprite.offset.x, -pivot.x, "andando para a esquerda o recuo é para a direita")
	sprite.play_phase("corrida", 0.335, _ground(Vector2.RIGHT))
	assert_eq(sprite.offset, -pivot, "quadro no ar não tem trava")
	sprite.play_clock("idle", 0.0, _ground(Vector2.RIGHT))
	assert_eq(sprite.offset, -pivot, "outra animação: o ajuste some")


func test_the_stride_is_measured_on_the_view_axis() -> void:
	var sprite: ActorSprite = _sprite()
	if sprite == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var side: float = GameData.num(sprite.view_spec("corrida", "l"), "passada_px")
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2.RIGHT), Vector2(side * 0.1, 0.0)), 0.1, 0.0001)
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2.LEFT), Vector2(-side * 0.1, 0.0)), 0.1, 0.0001,
			"espelhado vale igual")
	var front: float = GameData.num(sprite.view_spec("corrida", "s"), "passada_px")
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2.DOWN), Vector2(0.0, front * 0.1)), 0.1, 0.0001)
	# [Chefe 02/12] A diagonal de baixo tem a tira 3/4 própria (se), com o eixo do movimento na tela (2 para o
	# lado, 1 para baixo): andando no eixo conta tudo; espelhada (baixo-esquerda) o eixo espelha junto.
	var diagonal: Vector2 = Vector2(40.0, 20.0)
	var quarter: float = GameData.num(sprite.view_spec("corrida", "se"), "passada_px")
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2(1, 1)), diagonal), diagonal.length() / quarter, 0.0001)
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2(-1, 1)), Vector2(-40.0, 20.0)), diagonal.length() / quarter, 0.0001,
			"espelhada vale igual")
	# A frente tem eixo vertical: andar de lado quase não conta, mas nunca menos de 60% (não congela).
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2.DOWN), Vector2(10.0, 0.0)), 6.0 / front, 0.0001)
	# [Chefe 02/12] A diagonal de cima também tem a tira 3/4 própria (ne), com o eixo 2 para o lado, 1 para cima.
	var back_quarter: float = GameData.num(sprite.view_spec("corrida", "ne"), "passada_px")
	var up: Vector2 = Vector2(40.0, -20.0)
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2(1, -1)), up), up.length() / back_quarter, 0.0001)
	assert_almost_eq(sprite.stride_cycles("corrida", _ground(Vector2(-1, -1)), Vector2(-40.0, -20.0)), up.length() / back_quarter, 0.0001,
			"espelhada (cima-esquerda) vale igual")


func test_the_run_phase_follows_the_distance_at_any_frame_rate() -> void:
	if _sprite() == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var stride: float = GameData.num(_sprite().view_spec("corrida", "l"), "passada_px")
	var wanted: float = Iso.to_screen(_ground(Vector2.RIGHT) * 5.5).length() / stride
	for rate: float in [30.0, 60.0, 144.0]:
		var hero: Hero = _hero()
		_run(hero, Vector2.RIGHT, 1.0, 1.0 / rate)
		assert_almost_eq(hero._run_phase, wanted, 0.03, "1 s para a direita a %d qps" % int(rate))


func test_blocked_by_a_wall_the_legs_stop() -> void:
	if _sprite() == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var hero: Hero = _hero()
	var wall: Vector2 = hero.ground_pos
	var command: HeroInput = _command(Vector2.RIGHT)
	for i: int in 60:
		hero._tick_free(command, FRAME)
		hero._advance_run_clock(FRAME)
		hero._update_sprite()
		hero.ground_pos = wall  # a sala devolve o herói para antes da parede
	assert_lt(hero._run_phase, 0.06, "1 s empurrando a parede: a fase quase não anda (antes dava 2,5 ciclos)")


func test_steps_come_from_foot_contacts_and_stopping_restarts_the_cycle() -> void:
	if _sprite() == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var hero: Hero = _hero()
	var steps: Array[Vector2] = []
	hero.stepped.connect(func(_origin: Vector2, direction: Vector2) -> void: steps.append(direction))
	_run(hero, Vector2.RIGHT, 1.0, FRAME)
	assert_eq(steps.size(), floori(hero._run_phase * 2.0), "um passo a cada meio ciclo andado")
	assert_gt(steps.size(), 1)
	hero._tick_free(_command(Vector2.ZERO), FRAME)
	hero._advance_run_clock(FRAME)
	assert_eq(hero._run_phase, 0.0, "parou: a próxima corrida começa no contato")
	_run(hero, Vector2.LEFT, FRAME * 2.0, FRAME)
	assert_eq(hero._sprite.frame_index(), 0)
	assert_true(hero._sprite.flip_h)


func test_uncalibrated_diagonal_stops_at_a_wall_without_emitting_steps() -> void:
	var hero: Hero = _hero()
	var keys: Vector2 = Vector2(1, -1)
	_run(hero, keys, 0.2, FRAME)
	assert_eq(hero._sprite.shown_side(), "ne")
	assert_gt(hero._run_phase, 0.0)
	var wall: Vector2 = hero.ground_pos
	hero._advance_run_clock(FRAME)
	var phase: float = hero._run_phase
	var frame: int = hero._sprite.frame_index()
	watch_signals(hero)
	for i: int in 60:
		hero._tick_free(_command(keys), FRAME)
		hero.ground_pos = wall
		hero._advance_run_clock(FRAME)
		hero._update_sprite()
	assert_eq(hero._run_phase, phase)
	assert_eq(hero._sprite.frame_index(), frame)
	assert_signal_not_emitted(hero, "stepped")


func test_the_eight_directions_run_with_the_right_view_in_the_hero() -> void:
	if _sprite() == null:
		pending("sem a arte ou a roda do herói nesta máquina")
		return
	var hero: Hero = _hero()
	for row: Dictionary in WHEEL:
		_run(hero, row["keys"], 0.3, FRAME)
		assert_eq(hero._sprite.animation_name(), "corrida")
		assert_eq(hero._sprite.shown_side(), row["side"], "teclas %s" % row["keys"])
		assert_eq(hero._sprite.flip_h, row["flip"], "teclas %s" % row["keys"])
		assert_gt(hero._run_phase, 0.2, "teclas %s: as pernas andam" % row["keys"])
