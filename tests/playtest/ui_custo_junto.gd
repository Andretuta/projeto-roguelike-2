extends Node
## Custo JUNTO dos ícones de estado e dos números de dano flutuantes (P7a + 05/12; aceite do Diretor Técnico em production/ordem-de-edicao-mecanica.md): chamadas de
## desenho e tempo de quadro com 14 inimigos x 3 ícones (Parado, Lento, Ferrugem 5), contra a mesma cena sem eles.
## Usa um dublê do EnemyStatus. Rodar com render de verdade e sem janela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/ui_custo_junto.tscn -- --sem-titulo --seed=3
## (e com --rendering-driver opengl3_angle). Imprime "[custo] ..." com as médias.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const WARM_FRAMES: int = 90
const SAMPLE_FRAMES: int = 240
const STRIPS: int = 14

var _main: Node = null
var _numbers: DamageNumbers = null
var _layer: EnemyStatusLayer = null
var _usec_icons: Array[int] = []
var _usec_numbers: Array[int] = []
var _spawn_clock: float = 0.0
var _spots: Array[Vector2] = []
var _styles: Array[String] = ["golpe", "golpe_forte", "ferrugem", "eco", "estilhaco", "tempo_guardado", "estalo"]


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
	_layer = layer
	_numbers = DamageNumbers.new()
	run.room.world.add_child(_numbers)
	var center: Vector2 = run.room.hero.position
	var statuses: Array = []
	for index: int in STRIPS:
		var holder: Node2D = (preload("res://tests/unit/enemy_with_status_double.gd") as GDScript).new()
		holder.position = center + Vector2(float((index % 5) - 2) * 150.0, float(index / 5 - 1) * 110.0)
		run.room.world.add_child(holder)
		layer.watch(holder)
		_spots.append(holder.position + Vector2(0.0, -70.0))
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
		_numbers.visible = true
		await _wait_frames(20)
		on_runs.append(await _sample(120))
		layer.visible = false
		_numbers.visible = false
		await _wait_frames(20)
		off_runs.append(await _sample(120))
	var with_icons: Dictionary = _median(on_runs)
	var base_same: Dictionary = _median(off_runs)
	print("[custo] driver=%s sem(1a)=%s sem=%s com=%s" % [RenderingServer.get_current_rendering_driver_name(), _fmt(base), _fmt(base_same), _fmt(with_icons)])
	_usec_icons.sort()
	_usec_numbers.sort()
	if not _usec_icons.is_empty():
		print("[custo] script do _draw (mediana por quadro): icones=%d us, numeros=%d us (atlas pronto=%s)" % [_usec_icons[_usec_icons.size() / 2], _usec_numbers[_usec_numbers.size() / 2], DigitAtlas.is_baked()])
	print("[custo] delta chamadas=%.1f delta ms (mediana de 6 pares)=%.2f (meta: +40 e +1,5 ms para ícones+números+faixa juntos)" % [
			float(with_icons["calls"]) - float(base_same["calls"]), float(with_icons["ms"]) - float(base_same["ms"])])
	_finish("ok", 0)


func _process(delta: float) -> void:
	if _numbers != null and _numbers.visible and _layer != null and _layer.last_draw_usec > 0:
		_usec_icons.append(_layer.last_draw_usec)
		_usec_numbers.append(_numbers.last_draw_usec)
	# Chuva de números: um novo a cada 0,045 s, de todos os estilos, de modo que haja sempre uns 12 vivos.
	if _numbers == null or _spots.is_empty():
		return
	_spawn_clock += delta
	while _spawn_clock >= 0.045:
		_spawn_clock -= 0.045
		var key: String = _styles[_numbers.spawned_total % _styles.size()]
		_numbers.spawn_text(_spots[_numbers.spawned_total % _spots.size()], str(10 + _numbers.spawned_total % 90), DamageNumbers.style_named(key))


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
