extends GutTest
## O corpo do herói segue o MOVIMENTO, não a mira (Chefe, 02/12/2026; pedido do usuário:
## "quero que ele consiga andar em todas as direções sem errar o movimento, ele desliza").
## Antes a corrida era desenhada olhando para o mouse: com o mouse à direita e o herói
## andando para a esquerda, ele corria de costas. A mira ("facing") continua mandando nos
## golpes. Sem janela e sem cena: o herói é criado só com o script.

const FRAME: float = 1.0 / 60.0

# As 8 direções do teclado, como o jogador as vê (direita = +x, baixo = +y).
const KEYS: Array[Vector2] = [
	Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1),
	Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1),
]


func _hero(follows: String = "movimento") -> Hero:
	var hero: Hero = autofree(Hero.new())
	hero.setup({"hero": {"move_speed": 5.5, "corpo_segue": follows}})
	hero.facing = Iso.input_to_ground(Vector2.RIGHT)
	return hero


# Um comando: teclas (como o jogador vê) e mouse (direção na tela a partir do herói).
func _command(keys: Vector2, mouse: Vector2) -> HeroInput:
	var command: HeroInput = HeroInput.new()
	command.move = Iso.input_to_ground(keys.normalized()) if keys != Vector2.ZERO else Vector2.ZERO
	command.aim = Iso.screen_dir_to_ground(mouse)
	return command


func test_running_draws_the_body_toward_the_movement_not_the_mouse() -> void:
	var hero: Hero = _hero()
	hero._tick_free(_command(Vector2.LEFT, Vector2.RIGHT), FRAME)
	var body: Vector2 = Iso.ground_dir_to_screen(hero.look_dir())
	var aim: Vector2 = Iso.ground_dir_to_screen(hero.facing)
	assert_lt(body.x, -0.9, "mouse à direita, andando para a esquerda: o corpo olha para a esquerda")
	assert_gt(aim.x, 0.9, "a mira continua no mouse (golpes e triângulo não mudam)")


func test_the_eight_keyboard_directions_give_eight_body_directions() -> void:
	var hero: Hero = _hero()
	var seen: Array[int] = []
	for keys: Vector2 in KEYS:
		hero._tick_free(_command(keys, Vector2.RIGHT), FRAME)
		var on_screen: Vector2 = Iso.ground_dir_to_screen(hero.look_dir())
		var wanted: Vector2 = Vector2(keys.x, keys.y * 0.5).normalized()
		assert_gt(on_screen.dot(wanted), 0.999, "tecla %s: o corpo aponta para onde ele anda na tela" % keys)
		var sector: int = posmod(roundi(keys.angle() / (PI / 4.0)), 8)
		assert_false(seen.has(sector), "cada tecla dá um setor diferente")
		seen.append(sector)
	assert_eq(seen.size(), 8)


func test_stopping_keeps_the_last_body_direction() -> void:
	var hero: Hero = _hero()
	hero._tick_free(_command(Vector2.UP, Vector2.RIGHT), FRAME)
	var moving: Vector2 = hero.look_dir()
	hero._tick_free(_command(Vector2.ZERO, Vector2.DOWN), FRAME)
	assert_eq(hero.look_dir(), moving, "parado, o corpo não passa a seguir o mouse")


func test_an_attack_turns_the_body_to_the_aim_and_it_stays() -> void:
	var hero: Hero = _hero()
	hero._tick_free(_command(Vector2.LEFT, Vector2.RIGHT), FRAME)
	hero._begin_action(Hero.State.ATTACK)
	assert_eq(hero.look_dir(), hero.facing, "o golpe vira o corpo para a mira")
	hero.state = Hero.State.FREE
	hero._tick_free(_command(Vector2.ZERO, Vector2.RIGHT), FRAME)
	assert_eq(hero.look_dir(), hero.facing, "depois do golpe, parado, ele continua virado para onde bateu")
	hero._tick_free(_command(Vector2.DOWN, Vector2.RIGHT), FRAME)
	assert_gt(Iso.ground_dir_to_screen(hero.look_dir()).y, 0.9, "andou de novo: volta a seguir o movimento")


func test_before_any_move_the_body_uses_the_aim() -> void:
	var hero: Hero = _hero()
	assert_eq(hero.look_dir(), hero.facing)


func test_the_data_key_brings_back_the_old_behaviour() -> void:
	var hero: Hero = _hero("mira")
	hero._tick_free(_command(Vector2.LEFT, Vector2.RIGHT), FRAME)
	assert_eq(hero.look_dir(), hero.facing, "\"corpo_segue\": \"mira\" = o corpo olha para o mouse, como antes")


func test_the_step_signal_carries_the_body_direction() -> void:
	var hero: Hero = _hero()
	var seen: Array[Vector2] = []
	hero.stepped.connect(func(_origin: Vector2, direction: Vector2) -> void: seen.append(direction))
	var command: HeroInput = _command(Vector2.LEFT, Vector2.RIGHT)
	var left: float = 0.6
	while left > 0.0:
		hero._tick_free(command, FRAME)
		hero._advance_run_clock(FRAME)
		left -= FRAME
	assert_gt(seen.size(), 0, "correu 0,6 s: deu passo")
	if not seen.is_empty():
		assert_lt(Iso.ground_dir_to_screen(seen[0]).x, -0.9, "a poeira sai para trás de quem anda, não do mouse")


# Com a arte de verdade: o espelho do desenho segue o movimento.
func test_with_art_the_sprite_mirrors_with_the_movement() -> void:
	var hero: Hero = _hero()
	hero._ready()
	if hero._sprite == null:
		pending("sem arte do herói nesta máquina")
		return
	hero._tick_free(_command(Vector2.LEFT, Vector2.RIGHT), FRAME)
	hero._advance_run_clock(FRAME)
	hero._update_sprite()
	assert_true(hero._sprite.flip_h, "andando para a esquerda com o mouse à direita: desenho espelhado")
	hero._tick_free(_command(Vector2.RIGHT, Vector2.LEFT), FRAME)
	hero._advance_run_clock(FRAME)
	hero._update_sprite()
	assert_false(hero._sprite.flip_h, "andando para a direita com o mouse à esquerda: desenho normal")
