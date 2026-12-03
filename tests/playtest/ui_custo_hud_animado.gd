extends Node
## Custo do HUD em movimento (ui_hud_animado.json, [2] Programador de UI e HUD, 02/12) medido pelo [2] Diretor Técnico:
## chamadas de desenho e tempo de quadro com todos os blocos ligados contra todos desligados (o desenho de antes), no
## mesmo jogo e na mesma execução, em pares alternados. Dois casos: "calmo" (vida cheia, Badalada pronta) e "pico" (vida
## a 20% pulsando, golpe a cada 0,15 s com tranco e clarão, cargas da Esquiva voltando a cada 0,3 s). Só mede, não muda dado.
## Rodar com render de verdade e sem janela:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/ui_custo_hud_animado.tscn -- --sem-titulo --seed=3 --start-floor=2

const MAIN_SCENE: String = "res://scenes/main.tscn"
const PAIRS: int = 6
const FRAMES: int = 120

var _main: Node = null
var _hud: CombatHud = null
var _hero: Hero = null
var _peak: bool = false
var _clock: float = 0.0
var _hit_clock: float = 0.0
var _pip_clock: float = 0.0
var _low: bool = false
var _on_cfg: Dictionary = {}
var _off_cfg: Dictionary = {}


func _ready() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(110.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var room: CombatRoom = _main.get(&"room")
	_hud = _main.get(&"hud")
	_hero = room.hero
	await _wait_frames(120)
	room.world.hold_enemies(9999.0)
	_hero.set_physics_process(false)
	_hero.set_process(false)
	_on_cfg = HudMotion.cfg().duplicate(true)
	_off_cfg = _on_cfg.duplicate(true)
	for key: String in ["vida", "especial", "cargas", "vagas"]:
		var block: Dictionary = _off_cfg.get(key, {})
		block["ligado"] = false
		block["moldura"] = false
		block["icones"] = false
		_off_cfg[key] = block
	_set_life(1.0)
	_set_special(1.0)
	for label: String in ["calmo", "pico"]:
		_peak = label == "pico"
		var on_runs: Array[Dictionary] = []
		var off_runs: Array[Dictionary] = []
		for pair: int in PAIRS:
			_use(_on_cfg)
			await _wait_frames(20)
			on_runs.append(await _sample())
			_use(_off_cfg)
			await _wait_frames(20)
			off_runs.append(await _sample())
		var on: Dictionary = _median(on_runs)
		var off: Dictionary = _median(off_runs)
		print("[custo-hud] driver=%s caso=%s desligado=%s ligado=%s delta chamadas=%.1f (pico %d) delta ms=%.2f" % [
				RenderingServer.get_current_rendering_driver_name(), label, _fmt(off), _fmt(on),
				float(on["calls"]) - float(off["calls"]), int(on["max_calls"]) - int(off["max_calls"]),
				float(on["ms"]) - float(off["ms"])])
	_use(_on_cfg)
	_finish("ok", 0)


func _process(delta: float) -> void:
	if not _peak or _hero == null:
		return
	_hit_clock += delta
	_pip_clock += delta
	if _hit_clock >= 0.15:
		_hit_clock = 0.0
		_low = not _low
		_set_life(0.2 if _low else 0.17)
	if _pip_clock >= 0.3:
		_pip_clock = 0.0
		var full: bool = _hero.dodge_charges() >= _hero.max_dodge_charges()
		_hero._dodge_charges = 0 if full else _hero.max_dodge_charges()
		_hero._dodge_recharge_left = 2.0 if full else 0.0


func _use(config: Dictionary) -> void:
	HudMotion._cfg = config
	_hud.refresh_layout()


func _set_life(ratio: float) -> void:
	_hero.health = _hero.max_health * ratio


func _set_special(charge: float) -> void:
	_hero._special_cd_total = 10.0
	_hero._special_cd_left = 10.0 * (1.0 - charge)


func _sample() -> Dictionary:
	var calls: float = 0.0
	var ms: float = 0.0
	var max_calls: int = 0
	for i: int in FRAMES:
		await get_tree().process_frame
		var now: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		calls += now
		max_calls = maxi(max_calls, now)
		ms += get_process_delta_time() * 1000.0
	return {"calls": calls / FRAMES, "ms": ms / FRAMES, "max_calls": max_calls}


func _median(runs: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for key: String in ["calls", "ms", "max_calls"]:
		var values: Array = []
		for run: Dictionary in runs:
			values.append(float(run[key]))
		values.sort()
		out[key] = values[values.size() / 2]
	return out


func _fmt(d: Dictionary) -> String:
	return "{chamadas %.1f, pico %d, quadro %.2f ms}" % [d["calls"], int(d["max_calls"]), d["ms"]]


func _wait_frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _finish(message: String, code: int) -> void:
	print("[custo-hud] %s" % message)
	HudMotion.clear_cache()
	get_tree().quit(code)
