extends Node
## Custo dos ícones de estado (P7a; aceite do Diretor Técnico em production/ordem-de-edicao-mecanica.md): chamadas de
## desenho e tempo de quadro com 14 inimigos x 3 ícones (Parado, Lento, Ferrugem 5), contra a mesma cena sem eles.
## Usa um dublê do EnemyStatus. Rodar com render de verdade e sem janela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/ui_estados_custo.tscn -- --sem-titulo --seed=3
## (e com --rendering-driver opengl3_angle). Imprime "[custo] ..." com as médias.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const WARM_FRAMES: int = 90
const SAMPLE_FRAMES: int = 240
const STRIPS: int = 14

var _main: Node = null


func _ready() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(80.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	await _wait_frames(240)
	var base: Dictionary = await _sample()
	var layer: EnemyStatusLayer = EnemyStatusLayer.new()
	run.room.world.add_child(layer)
	var center: Vector2 = run.room.hero.position
	var statuses: Array = []
	for index: int in STRIPS:
		var holder: Node2D = (preload("res://tests/unit/enemy_with_status_double.gd") as GDScript).new()
		holder.position = center + Vector2(float((index % 5) - 2) * 150.0, float(index / 5 - 1) * 110.0)
		run.room.world.add_child(holder)
		layer.watch(holder)
		var status: RefCounted = holder.get(&"status")
		status.apply(&"parado", 1, 1.5)
		status.apply(&"lento", 1, 3.0)
		status.apply(&"ferrugem", 5, 4.0)
		status.tick(0.5)
		statuses.append(status)
	await _wait_frames(WARM_FRAMES)
	# Alterna camada ligada/desligada várias vezes na mesma execução, para o ruído da máquina cair nos dois lados.
	var on_runs: Array[Dictionary] = []
	var off_runs: Array[Dictionary] = []
	for round_index: int in 6:
		layer.visible = true
		await _wait_frames(20)
		on_runs.append(await _sample(120))
		layer.visible = false
		await _wait_frames(20)
		off_runs.append(await _sample(120))
	var with_icons: Dictionary = _median(on_runs)
	var base_same: Dictionary = _median(off_runs)
	print("[custo] driver=%s sem(1a)=%s sem=%s com=%s" % [RenderingServer.get_current_rendering_driver_name(), _fmt(base), _fmt(base_same), _fmt(with_icons)])
	print("[custo] delta chamadas=%.1f delta ms (mediana de 6 pares)=%.2f (meta: +40 e +1,5 ms para ícones+números+faixa juntos)" % [
			float(with_icons["calls"]) - float(base_same["calls"]), float(with_icons["ms"]) - float(base_same["ms"])])
	_finish("ok", 0)


func _sample(frames: int = SAMPLE_FRAMES) -> Dictionary:
	var calls: float = 0.0
	var ms: float = 0.0
	var worst: float = 0.0
	for i: int in frames:
		await get_tree().process_frame
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var frame_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		ms += get_process_delta_time() * 1000.0
		worst = maxf(worst, get_process_delta_time() * 1000.0)
	return {"calls": calls / frames, "ms": ms / frames, "worst": worst}


func _median(runs: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["calls", "ms", "worst"]:
		var values: Array = []
		for run: Dictionary in runs:
			values.append(float(run[key]))
		values.sort()
		out[key] = values[values.size() / 2]
	return out


func _fmt(d: Dictionary) -> String:
	return "{chamadas %.1f, quadro %.2f ms, pior %.1f ms}" % [d["calls"], d["ms"], d["worst"]]


func _wait_frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _finish(message: String, code: int) -> void:
	print("[custo] %s" % message)
	get_tree().quit(code)
