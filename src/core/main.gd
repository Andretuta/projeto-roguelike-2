extends Node
## Cena inicial: monta a tentativa na torre (TowerRun) e o HUD, e cuida da pausa.
## É o único lugar que conhece ao mesmo tempo o jogo e o HUD.
##
## Argumentos depois de "--" na linha de comando:
##   --debug-ai          mostra o estado de cada inimigo e registra as transições
##   --start-floor=N     começa a tentativa no andar N (a partir de 1), para testes
##   --autoplay=<modo>   liga o robô de playtest (tests/playtest/autoplay_bot.gd)

## Uma sala nova começou: no começo, depois de cada recomeço e na troca de sala
## da cena de subida.
signal room_started(room: CombatRoom)

const HUD_SCENE: PackedScene = preload("res://scenes/ui/combat_hud.tscn")
const AUTOPLAY_SCRIPT: String = "res://tests/playtest/autoplay_bot.gd"
const AUTOPLAY_ARG: String = "--autoplay"
const START_FLOOR_ARG: String = "--start-floor="

var run: TowerRun = null
var room: CombatRoom = null
var hud: CombatHud = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Palette.NIGHT_DEEP)
	_start_autoplay_if_asked()
	run = TowerRun.new()
	run.name = "Run"
	run.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(run)
	var grade: ScreenGrade = ScreenGrade.new()
	grade.name = "ScreenGrade"
	grade.setup(GameData.screen_finish())
	add_child(grade)
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.bind_run(run)
	run.room_started.connect(_on_room_started)
	run.start(_start_floor())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_tree().paused = not get_tree().paused
		hud.set_paused(get_tree().paused)


func _on_room_started(new_room: CombatRoom) -> void:
	room = new_room
	hud.bind(new_room)
	room_started.emit(new_room)


func _start_floor() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(START_FLOOR_ARG):
			return maxi(0, int(argument.trim_prefix(START_FLOOR_ARG)) - 1)
	return 0


func _start_autoplay_if_asked() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with(AUTOPLAY_ARG):
			continue
		if not ResourceLoader.exists(AUTOPLAY_SCRIPT):
			push_warning("Main: robô de playtest não encontrado em %s" % AUTOPLAY_SCRIPT)
			return
		var script: GDScript = load(AUTOPLAY_SCRIPT)
		var bot: Node = script.new()
		bot.name = "AutoplayBot"
		add_child(bot)
		bot.call(&"begin", self, argument.trim_prefix(AUTOPLAY_ARG).trim_prefix("="))
		return
