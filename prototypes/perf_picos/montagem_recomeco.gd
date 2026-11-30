extends SceneTree
## PROVA (descartável) do [2] Programador Líder, 30/11/2026: quadro a quadro do recomeço
## da tentativa (cortina, montar, ligar, sair), no jogo de verdade, sem o robô. Sempre por
## tools/run_hidden.py:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 \
##       -s res://prototypes/perf_picos/montagem_recomeco.gd

var _main: Node = null
var _frame: int = 0
var _last: int = 0
var _pre: int = 0
var _post: int = 0
var _requested_at: int = -1
var _log: Array[String] = []


func _initialize() -> void:
	_main = (load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene).instantiate()
	root.add_child(_main)
	current_scene = _main
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _post = Time.get_ticks_usec())
	print("[recomeco] driver %s" % RenderingServer.get_current_rendering_driver_name())


func _process(_delta: float) -> bool:
	var now: int = Time.get_ticks_usec()
	var run: TowerRun = _main.get(&"run") as TowerRun
	var ms: float = float(now - _last) / 1000.0
	if _frame > 200 and _requested_at < 0 and run != null and run.room != null:
		_requested_at = _frame
		print("[recomeco] pedido no quadro %d" % _frame)
		run.room.restart_requested.emit()
	if _requested_at >= 0 and _frame >= _requested_at and _last > 0 and (ms > 12.0 or _frame - _requested_at < 3):
		print("[recomeco] quadro %d (+%d): %.1f ms; passo %d, montar custou %.2f ms; desenho do quadro anterior %.1f ms" % [
				_frame, _frame - _requested_at, ms, int(run.get(&"_restart_step")), run.last_mount_ms,
				float(_post - _pre) / 1000.0])
	_last = now
	_frame += 1
	if _requested_at >= 0 and _frame > _requested_at + 160:
		quit()
	return false
