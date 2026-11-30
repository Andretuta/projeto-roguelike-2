extends SceneTree
## PROVA (descartável) do [2] Diretor Técnico, 30/11/2026: acha os quadros lentos
## do jogo e diz em que momento eles acontecem. Não é usada pelo jogo.
##
## Roda a cena inicial com o robô de playtest e registra cada quadro acima de
## 20 ms, com o momento (carga da sala, foto do robô, luta, subida) e o que a
## engine mediu naquele quadro (processo, desenho na CPU e na GPU).
## Sempre pelo tools/run_hidden.py (render de verdade, sem janela na tela):
##   python tools/run_hidden.py --timeout 240 -- --windowed --resolution 1280x720 \
##       -s res://prototypes/perf_picos/picos.gd -- --autoplay=lights [--sem-luz] [--no-shots]
## --sem-luz esconde o RoomLightFx (fachos e poças) assim que ele entra na árvore.

const SLOW_MS: float = 20.0

var _no_light: bool = false
var _logger: Node = null
## --aquecer: carrega as cenas dos inimigos antes da sala (o que a sala faria na carga).
var _warm: Array[Resource] = []


func _initialize() -> void:
	_no_light = OS.get_cmdline_user_args().has("--sem-luz")
	node_added.connect(_on_node_added)
	if OS.get_cmdline_user_args().has("--aquecer"):
		var enemies: Dictionary = GameData.load_json(GameData.ENEMIES_PATH).get("enemies", {})
		for id: String in enemies:
			_warm.append(load(str(enemies[id].get("scene", ""))))
		print("[picos] aquecido: %d cenas de inimigo carregadas antes da sala" % _warm.size())
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	_logger = PicoLogger.new()
	_logger.name = "PicoLogger"
	root.add_child(_logger)
	root.add_child(main)
	current_scene = main
	_logger.call(&"bind", main, _no_light)


func _on_node_added(node: Node) -> void:
	if node.name == &"RoomLightFx" and node is CanvasItem:
		_logger.call(&"note", "RoomLightFx entrou na árvore%s" % (" (escondido: --sem-luz)" if _no_light else ""))
		if _no_light:
			(node as CanvasItem).visible = false


class PicoLogger:
	extends Node

	var _main: Node = null
	var _last: int = 0
	var _start: int = 0
	var _frames: int = 0
	var _slow: Array[String] = []
	var _worst: float = 0.0
	var _room_at: float = -100.0
	var _shots_before: int = 0
	var _sum: float = 0.0

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -1000

	func bind(main: Node, no_light: bool) -> void:
		_main = main
		_start = Time.get_ticks_usec()
		print("[picos] luz nova: %s, driver %s" % ["desligada" if no_light else "ligada",
				RenderingServer.get_current_rendering_driver_name()])
		main.connect(&"room_started", func(_room: Node) -> void:
				_room_at = _now()
				note("sala nova começou"))

	func note(text: String) -> void:
		print("[picos] t=%.2f s quadro %d: %s" % [_now(), _frames, text])

	func _ready() -> void:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

	func _now() -> float:
		return float(Time.get_ticks_usec() - _start) / 1000000.0

	func _process(_delta: float) -> void:
		var now: int = Time.get_ticks_usec()
		if _last > 0:
			var ms: float = float(now - _last) / 1000.0
			_frames += 1
			_sum += ms
			var bot: Node = _main.get_node_or_null("AutoplayBot") if _main != null else null
			if ms > SLOW_MS and bot != null and bool(bot.call(&"is_housekeeping")):
				# Quadro da foto ou do relatório do robô: não é do jogo (30/11/2026).
				print("[picos] robô (fora da conta) t=%.2f s quadro %d: %.1f ms" % [_now(), _frames, ms])
			elif ms > SLOW_MS:
				_worst = maxf(_worst, ms)
				var line: String = "t=%.2f s quadro %d: %.1f ms [%s] processo %.1f ms, desenho CPU %.2f ms, GPU %.2f ms, chamadas %d" % [
						_now(), _frames, ms, _moment(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
						RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()),
						RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()),
						int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
				_slow.append(line)
				print("[picos] LENTO " + line)
		_last = now

	# Em que momento do jogo o quadro caiu.
	func _moment() -> String:
		var parts: Array[String] = []
		if _now() - _room_at < 1.5:
			parts.append("carga da sala (%.2f s depois)" % (_now() - _room_at))
		var bot: Node = _main.get_node_or_null("AutoplayBot") if _main != null else null
		if bot != null:
			var shots: int = (bot.get(&"_shots_taken") as Dictionary).size()
			if shots != _shots_before:
				parts.append("foto do robô")
				_shots_before = shots
			if bool(bot.get(&"_ride_on")):
				parts.append("subida")
		var rooms: Array[Node] = get_tree().root.find_children("*", "CombatRoom", true, false)
		if not rooms.is_empty():
			var room: CombatRoom = rooms[0]
			var alive: int = room.world.enemies.size()
			parts.append("%d inimigos vivos" % alive)
		return ", ".join(parts)

	func _exit_tree() -> void:
		print("[picos] FIM: %d quadros, média %.2f ms, pior %.1f ms, %d acima de %d ms" % [
				_frames, _sum / maxf(1.0, float(_frames)), _worst, _slow.size(), int(SLOW_MS)])
