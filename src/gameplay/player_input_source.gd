class_name PlayerInputSource
extends HeroInputSource
## Comandos do jogador pelas ações de entrada do projeto (production/TIME.md,
## item "Entrada"). Lê sempre as ações, nunca a tecla direto.
##
## Mira: o mouse, convertido para o chão; se o analógico direito for usado, ele
## passa a valer até o mouse se mexer de novo.

const AIM_STICK_DEADZONE: float = 0.3
const MOUSE_MOVE_THRESHOLD_PX: float = 2.0

var _stick_aim: bool = false
var _last_mouse: Vector2 = Vector2.INF
var _cursor_offset: Vector2 = Vector2.INF
var _stick_dir: Vector2 = Vector2.ZERO


func read(hero: Hero) -> HeroInput:
	var result: HeroInput = HeroInput.new()
	var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	result.move = Iso.input_to_ground(move)
	result.aim = _read_aim(hero)
	result.attack_pressed = Input.is_action_just_pressed(&"attack")
	result.attack_held = Input.is_action_pressed(&"attack")
	result.special_pressed = Input.is_action_just_pressed(&"special")
	result.dodge_pressed = Input.is_action_just_pressed(&"dodge")
	return result


func cursor_ground_offset(_hero: Hero) -> Vector2:
	return _cursor_offset


func stick_aim(_hero: Hero) -> Vector2:
	return _stick_dir


# O mouse é comparado na tela (px da janela), não no mundo: com a câmera andando,
# o cursor parado aponta para outro ponto do mundo a cada quadro.
func _read_aim(hero: Hero) -> Vector2:
	var stick: Vector2 = Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	var mouse: Vector2 = hero.world.mouse_screen()
	var on_view: Vector2 = hero.world.mouse_view()
	_cursor_offset = Vector2.INF
	_stick_dir = Vector2.ZERO
	if stick.length() >= AIM_STICK_DEADZONE:
		_stick_aim = true
		_last_mouse = on_view
		_stick_dir = Iso.screen_dir_to_ground(stick)
		return _stick_dir
	if _last_mouse == Vector2.INF or on_view.distance_to(_last_mouse) > MOUSE_MOVE_THRESHOLD_PX:
		if _last_mouse != Vector2.INF:
			_stick_aim = false
		_last_mouse = on_view
	if _stick_aim:
		return Vector2.ZERO
	_cursor_offset = Iso.to_ground(mouse - hero.position)
	return Iso.screen_dir_to_ground(mouse - hero.position)
