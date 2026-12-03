extends Node
## Custo do anel da Esquiva (Instante Perfeito), do fio do combo (Pós-imagem) e da Hora da Sala (linha do HUD e faixa de chegada)
## ([2] Programador de UI e HUD): chamadas de desenho e tempo de quadro, cada um ligado contra desligado na mesma execução,
## 6 pares, mediana. Rodar com render de verdade e sem janela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 ##       res://tests/playtest/ui_custo_hora_anel_fio.tscn -- --sem-titulo --seed=3
## (e com --rendering-driver opengl3_angle). Imprime "[custo] ...".

const MAIN_SCENE: String = "res://scenes/main.tscn"
const PAIRS: int = 6
const FRAMES: int = 90

var _main: Node = null
var _rearm: Callable = Callable()


func _ready() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(85.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _process(_delta: float) -> void:
	if _rearm.is_valid():
		_rearm.call()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	var hud: CombatHud = _main.get(&"hud")
	await _wait_frames(240)
	var room: CombatRoom = run.room
	var hero: Hero = room.hero
	room.world.hold_enemies(9999.0)
	hero.max_health = 100000.0
	hero.health = 100000.0
	# Baralho: Instante Perfeito para o anel; depois Pressa + Eco + Pós-imagem para o fio.
	run.deck.take(&"pausa_esquiva")
	run.deck.bind(hero)
	await _wait_frames(30)
	var instant: CombatModifier = _mod(hero, &"cooldown_left")
	print("[custo] driver=%s" % RenderingServer.get_current_rendering_driver_name())
	# Anel: segura a recarga cheia (cooldown_left alto) para o anel ficar no meio.
	var ring_on: Callable = func() -> void:
		instant.set(&"_cooldown_left", 2.0)
		hud._recharge_mod = instant
		hud._recharge_total = 4.0
	var ring_off: Callable = func() -> void:
		instant.set(&"_cooldown_left", 0.0)
	await _pairs("anel da Esquiva", ring_on, ring_off)
	run.deck.take(&"pressa_esquiva")
	run.deck.take(&"eco_especial")
	run.deck.take(&"combo_pos_imagem")
	run.deck.bind(hero)
	await _wait_frames(30)
	var combo: CombatModifier = _mod(hero, &"window_left")
	var slots: CardSlots = hud.card_slots()
	var thread_on: Callable = func() -> void:
		combo.set(&"_window_left", 0.75)
		combo.on_dodge_started(hero, hero.ground_pos, Vector2.UP) if slots.window_fraction() <= 0.0 else null
		combo.set(&"_window_left", 0.75)
	var thread_off: Callable = func() -> void:
		combo.set(&"_window_left", 0.0)
	await _pairs("fio do combo", thread_on, thread_off)
	# Hora: a linha do HUD (fixa) e a faixa cheia (a pior hora, parada em opacidade 1).
	room.hour_id = &"pesada"
	room.hour_cfg = RunPlan.hour_cfg(GameData.tower().get("hours", {}), &"pesada")
	var hora: HoraDaSalaHud = hud.hour_hud()
	var line_on: Callable = func() -> void:
		hora.show_room(room)
	var line_off: Callable = func() -> void:
		hora._line.visible = false
	await _pairs("linha da Hora no HUD", line_on, line_off, false)
	var band_on: Callable = func() -> void:
		hora.show_room(room)
		hora._played_for = 0
		hora.play_banner(room)
		hora.set_process(false)
		hora._age = 1.0
		hora._band.modulate.a = 1.0
	var band_off: Callable = func() -> void:
		hora._band.visible = false
	await _pairs("faixa da Hora (cheia)", band_on, band_off, false)
	_finish("ok", 0)


func _mod(hero: Hero, method: StringName) -> CombatModifier:
	for modifier: CombatModifier in hero.modifiers():
		if modifier.has_method(method):
			return modifier
	return null


# Liga e desliga em 6 pares; chamadas e ms são a mediana das diferenças. each_frame: repete o "ligar" todo quadro.
func _pairs(label: String, on: Callable, off: Callable, each_frame: bool = true) -> void:
	var calls: Array = []
	var millis: Array = []
	for pair: int in PAIRS:
		on.call()
		_rearm = on if each_frame else Callable()
		await _wait_frames(20)
		var with: Dictionary = await _sample()
		_rearm = Callable()
		off.call()
		await _wait_frames(20)
		var without: Dictionary = await _sample()
		calls.append(float(with["calls"]) - float(without["calls"]))
		millis.append(float(with["ms"]) - float(without["ms"]))
	calls.sort()
	millis.sort()
	print("[custo] %s: delta chamadas=%.1f delta ms=%.2f (mediana de %d pares)" % [label, calls[calls.size() / 2], millis[millis.size() / 2], PAIRS])


func _sample() -> Dictionary:
	var calls: float = 0.0
	var ms: float = 0.0
	for i: int in FRAMES:
		await get_tree().process_frame
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		ms += get_process_delta_time() * 1000.0
	return {"calls": calls / FRAMES, "ms": ms / FRAMES}


func _wait_frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _finish(message: String, code: int) -> void:
	print("[custo] %s" % message)
	get_tree().quit(code)
