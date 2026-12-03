extends SceneTree
## SONDA (só medida; não é usada pelo jogo) do Programador Líder, 02/12/2026: em que MOMENTO da torre caem os quadros
## lentos do robô (carga inicial, troca de sala, entrada na arena, recomeço depois da morte). Parte de
## prototypes/perf_picos/picos.gd (Diretor Técnico), com o estado da torre (andar, fase da subida, sala) em cada quadro lento
## e uma linha de linha do tempo a cada mudança de andar, de fase ou de sala.
##
## Sem janela, só a lógica:
##   godot --headless --path . -s res://tests/playtest/picos_torre.gd -- --autoplay=fight --runs=2 --ate-o-fim --seed=3 --com-oferta --torre=vigia
## Com o desenho de verdade e sem janela na tela:
##   python tools/run_hidden.py --timeout 420 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       -s res://tests/playtest/picos_torre.gd -- --autoplay=fight --runs=2 --ate-o-fim --seed=3 --com-oferta --torre=vigia

const SLOW_MS: float = 20.0
const BIG_MS: float = 100.0

var _logger: Node = null


func _initialize() -> void:
	var main: Node = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	_logger = TowerPicoLogger.new()
	_logger.name = "TowerPicoLogger"
	root.add_child(_logger)
	root.add_child(main)
	current_scene = main
	_logger.call(&"bind", main)


class TowerPicoLogger:
	extends Node

	var _main: Node = null
	var _last: int = 0
	var _start: int = 0
	var _frames: int = 0
	var _sum: float = 0.0
	var _worst: float = 0.0
	var _slow_count: int = 0
	var _big: Array[String] = []
	var _tower_key: String = ""
	var _room_at: float = -100.0

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -1000

	func bind(main: Node) -> void:
		_main = main
		_start = Time.get_ticks_usec()
		print("[torre-picos] driver %s" % RenderingServer.get_current_rendering_driver_name())
		main.connect(&"room_started", func(_room: Node) -> void:
				_room_at = _now())

	func _now() -> float:
		return float(Time.get_ticks_usec() - _start) / 1000000.0

	func _tower() -> TowerRun:
		var found: Array[Node] = get_tree().root.find_children("*", "TowerRun", true, false)
		return found[0] as TowerRun if not found.is_empty() else null

	# andar | fase da subida | sala | inimigos vivos
	func _state() -> String:
		var run: TowerRun = _tower()
		if run == null:
			return "sem torre (carga inicial)"
		var room_id: String = str(run.room.room_id) if run.room != null else "?"
		var alive: int = run.room.world.enemies.size() if run.room != null else -1
		return "andar %d | %s | sala %s | %d inimigos" % [run.floor_index + 1, TowerRun.Stage.keys()[run.stage], room_id, alive]

	func _process(_delta: float) -> void:
		var now: int = Time.get_ticks_usec()
		var state: String = _state()
		if state != _tower_key:
			_tower_key = state
			print("[torre-picos] t=%.2f s quadro %d: %s" % [_now(), _frames, state])
		if _last > 0:
			var ms: float = float(now - _last) / 1000.0
			_frames += 1
			_sum += ms
			var bot: Node = _main.get_node_or_null("AutoplayBot") if _main != null else null
			var housekeeping: bool = bot != null and bool(bot.call(&"is_housekeeping"))
			if ms > SLOW_MS and not housekeeping:
				_slow_count += 1
				_worst = maxf(_worst, ms)
				var line: String = "t=%.2f s quadro %d: %.1f ms [%s] (%.2f s depois de a sala começar) desenho CPU %.2f ms GPU %.2f ms; a engine mediu processo %.1f ms + física %.1f ms (o resto do quadro foi tempo fora do jogo)" % [
						_now(), _frames, ms, state, _now() - _room_at,
						RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()),
						RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()),
						Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
						Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]
				if ms >= BIG_MS:
					_big.append(line)
					print("[torre-picos] GRANDE " + line)
		_last = now

	func _exit_tree() -> void:
		print("[torre-picos] FIM: %d quadros, média %.2f ms, pior %.1f ms, %d acima de %d ms, %d acima de %d ms" % [
				_frames, _sum / maxf(1.0, float(_frames)), _worst, _slow_count, int(SLOW_MS), _big.size(), int(BIG_MS)])
		for line: String in _big:
			print("[torre-picos]   " + line)
