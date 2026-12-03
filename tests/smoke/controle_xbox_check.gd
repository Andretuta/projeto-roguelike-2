extends SceneTree
## Conferência sem janela do controle de Xbox: injeta InputEventJoypadButton e
## InputEventJoypadMotion de verdade (Input.parse_input_event) e vê o herói reagir.
## Usa o PlayerInputSource real (o do jogo), sem comandos falsos.
##
## Rodar, na raiz do projeto:
##   godot --headless --path . -s res://tests/smoke/controle_xbox_check.gd
## Sai com 0 se tudo passou e com 1 se algo falhou. Não grava imagem.

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const MAIN_SCENE: String = "res://scenes/main.tscn"
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
# Botões do controle no Godot (JoyButton).
const BTN_A: int = 0
const BTN_X: int = 2
const BTN_Y: int = 3
const BTN_START: int = 6
const BTN_RB: int = 10
# Eixos (JoyAxis).
const AXIS_LX: int = 0
const AXIS_LY: int = 1
const AXIS_RX: int = 2
const AXIS_RY: int = 3

var _passed: int = 0
var _failures: int = 0
var _room: CombatRoom = null
var _events: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _expect(condition: bool, label: String, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("  ok    %s %s" % [label, detail])
	else:
		_failures += 1
		print("  FALHA %s %s" % [label, detail])


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _button(index: int, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = 0
	event.button_index = index as JoyButton
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _axis(axis: int, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis as JoyAxis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(index: int, hold_frames: int = 3) -> void:
	_button(index, true)
	await _frames(hold_frames)
	_button(index, false)


func _release_all() -> void:
	for axis: int in [AXIS_LX, AXIS_LY, AXIS_RX, AXIS_RY]:
		_axis(axis, 0.0)
	for index: int in [BTN_A, BTN_X, BTN_Y, BTN_START, BTN_RB]:
		_button(index, false)


func _new_room() -> void:
	if _room != null and is_instance_valid(_room):
		_room.free()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.room_override = TEST_ROOM
	root.add_child(_room)
	await _frames(5)
	_events.clear()
	_room.hero.attack_started.connect(func(_i: int) -> void: _events["attack"] = int(_events.get("attack", 0)) + 1)
	_room.hero.special_started.connect(func() -> void: _events["special"] = int(_events.get("special", 0)) + 1)
	_room.hero.dodged.connect(func(_o: Vector2, _d: Vector2) -> void: _events["dodge"] = int(_events.get("dodge", 0)) + 1)


func _run() -> void:
	await process_frame
	_check_map()
	await _check_move()
	await _check_aim()
	await _check_buttons()
	await _check_pause()
	await _check_interact()
	var passed: bool = _failures == 0
	print("controle_xbox_check: %s (%d ok, %d falhas)" % ["PASSOU" if passed else "FALHOU", _passed, _failures])
	quit(0 if passed else 1)


func _has_joy(action: StringName, button: int = -1, axis: int = -1, value: float = 0.0) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if button >= 0 and event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == button:
			return true
		if axis >= 0 and event is InputEventJoypadMotion:
			var motion: InputEventJoypadMotion = event
			if motion.axis == axis and signf(motion.axis_value) == signf(value):
				return true
	return false


func _check_map() -> void:
	print("Mapa de entradas (project.godot)")
	_expect(_has_joy(&"move_left", -1, AXIS_LX, -1.0) and _has_joy(&"move_right", -1, AXIS_LX, 1.0), "analógico esquerdo X move")
	_expect(_has_joy(&"move_up", -1, AXIS_LY, -1.0) and _has_joy(&"move_down", -1, AXIS_LY, 1.0), "analógico esquerdo Y move")
	_expect(_has_joy(&"aim_left", -1, AXIS_RX, -1.0) and _has_joy(&"aim_right", -1, AXIS_RX, 1.0), "analógico direito X mira")
	_expect(_has_joy(&"aim_up", -1, AXIS_RY, -1.0) and _has_joy(&"aim_down", -1, AXIS_RY, 1.0), "analógico direito Y mira")
	_expect(_has_joy(&"attack", BTN_X), "X ataca")
	_expect(_has_joy(&"special", BTN_Y), "Y Badalada")
	_expect(_has_joy(&"dodge", BTN_A), "A esquiva")
	_expect(_has_joy(&"interact", BTN_RB), "RB elevador/interagir")
	_expect(_has_joy(&"pause", BTN_START), "Start pausa")


func _check_move() -> void:
	print("Analógico esquerdo move o herói")
	await _new_room()
	var hero: Hero = _room.hero
	var start: Vector2 = hero.ground_pos
	_axis(AXIS_LX, 0.1)
	await _frames(20)
	_expect(hero.ground_pos.distance_to(start) < 0.001, "analógico dentro da zona morta (0,1) não move")
	_axis(AXIS_LX, 1.0)
	await _frames(30)
	var moved: Vector2 = hero.ground_pos - start
	_expect(moved.length() > 0.5, "empurrar à direita move o herói", "(andou %.2f U)" % moved.length())
	var expected: Vector2 = Iso.input_to_ground(Vector2.RIGHT).normalized()
	_expect(moved.normalized().dot(expected) > 0.95, "direção igual à do teclado D", str(moved.normalized()))
	_axis(AXIS_LX, 0.0)
	await _frames(10)
	var stopped_at: Vector2 = hero.ground_pos
	await _frames(10)
	_expect(hero.ground_pos.distance_to(stopped_at) < 0.001, "soltar o analógico para o herói")
	var before_y: Vector2 = hero.ground_pos
	_axis(AXIS_LY, 1.0)
	await _frames(30)
	var moved_y: Vector2 = hero.ground_pos - before_y
	_expect(moved_y.length() > 0.5 and moved_y.normalized().dot(Iso.input_to_ground(Vector2.DOWN).normalized()) > 0.95,
			"empurrar para baixo anda como o S", "(%.2f U)" % moved_y.length())
	_release_all()
	await _frames(5)


func _check_aim() -> void:
	print("Analógico direito mira")
	await _new_room()
	var hero: Hero = _room.hero
	_axis(AXIS_RX, 1.0)
	await _frames(10)
	var right_aim: Vector2 = hero.facing
	_expect(right_aim.dot(Iso.screen_dir_to_ground(Vector2.RIGHT).normalized()) > 0.95,
			"direito à direita: herói olha para a direita da tela", str(right_aim))
	_axis(AXIS_RX, 0.0)
	_axis(AXIS_RY, -1.0)
	await _frames(10)
	var up_aim: Vector2 = hero.facing
	_expect(up_aim.dot(Iso.screen_dir_to_ground(Vector2.UP).normalized()) > 0.95,
			"direito para cima: herói olha para cima da tela", str(up_aim))
	_expect(up_aim.dot(right_aim) < 0.5, "a mira muda com o analógico")
	var source: PlayerInputSource = hero.input_source as PlayerInputSource
	_expect(source != null and source.stick_aim(hero).length() > 0.5, "o jogo registra mira pelo analógico")
	_release_all()
	await _frames(5)


func _check_buttons() -> void:
	print("Botões X, Y, A")
	await _new_room()
	await _tap(BTN_X)
	await _frames(5)
	_expect(int(_events.get("attack", 0)) >= 1, "X ataca (golpe começou)", str(_events))
	await _frames(60)
	await _tap(BTN_Y)
	await _frames(5)
	_expect(int(_events.get("special", 0)) >= 1, "Y usa a Badalada", str(_events))
	await _frames(120)
	_axis(AXIS_LX, 1.0)
	await _frames(3)
	await _tap(BTN_A)
	await _frames(5)
	_expect(int(_events.get("dodge", 0)) >= 1, "A esquiva", str(_events))
	_release_all()
	await _frames(5)


func _check_pause() -> void:
	print("Start pausa (cena principal)")
	var main: Node = (load(MAIN_SCENE) as PackedScene).instantiate()
	root.add_child(main)
	await _frames(10)
	_expect(not paused, "começa sem pausa")
	await _tap(BTN_START)
	await _frames(3)
	_expect(paused, "Start pausa o jogo")
	await _tap(BTN_START)
	await _frames(3)
	_expect(not paused, "Start de novo tira a pausa")
	paused = false
	main.free()
	await _frames(3)


func _check_interact() -> void:
	print("RB (interagir) na sala vencida, último andar")
	await _new_room()
	var restarts: Array[int] = [0]
	_room.restart_requested.connect(func() -> void: restarts[0] += 1)
	# A sala de teste não tem ondas e não se vence sozinha: força a fase, para ver só o RB.
	_room.phase = CombatRoom.Phase.CLEARED
	await _frames(5)
	_expect(restarts[0] == 0, "sem apertar RB, não recomeça")
	await _tap(BTN_RB)
	await _frames(5)
	_expect(restarts[0] >= 1, "RB recomeça a tentativa na sala vencida do último andar", str(restarts))
