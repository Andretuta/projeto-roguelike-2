extends Node
## Efeitos com arte livre no jogo ([2] Artista Técnico, 02/12/2026): grava quadros de uma cena (corte e impacto, passo,
## esquiva, morte) com a fonte escolhida, na sala casa_pesos_1, para a prova lado a lado codigo x kenney x pvfx.
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/vfx_livres/vfx_livres_fotos.tscn -- --room=casa_pesos_1 --sem-salvar \
##       --cena=corte|passo|esquiva|morte --fonte=codigo|kenney|pvfx --shots=<pasta nova do disco> [--medir]
## Cada quadro: f_NNNN.png (recorte 640x400 em volta do herói, 1x) e o tempo de jogo; vfx_livres.json com o custo.
## --fonte troca a fonte de TODOS os efeitos só em memória (SpriteFx.fonte_override); "codigo" é o desenho de antes.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const STEP: float = 1.0 / 45.0
const SPEED: float = 0.25
## Direção na tela para a direita, no chão.
const AIM: Vector2 = Vector2(0.70710678, -0.70710678)

class AimInput:
	extends HeroInputSource
	var aim_dir: Vector2 = AIM
	var move: Vector2 = Vector2.ZERO
	var trigger_attack: bool = false
	var trigger_dodge: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.aim = aim_dir
		inp.move = move
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		if trigger_dodge:
			inp.dodge_pressed = true
			trigger_dodge = false
		return inp

# cena -> {fim (s de jogo), eventos [t, ação], morre: o inimigo 0 cai com 1 de vida, longe: inimigos fora do alcance}
const SCENES: Dictionary = {
	"corte": {"end": 2.2, "events": [[0.3, "attack"], [0.85, "attack"], [1.4, "attack"]]},
	"passo": {"end": 1.8, "events": [[0.2, "run"], [1.4, "stop"]], "longe": true},
	"esquiva": {"end": 1.8, "events": [[0.3, "dodge"], [1.0, "dodge"]], "longe": true},
	"morte": {"end": 1.8, "events": [[0.3, "attack"]], "morre": true},
}

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _scene: String = "corte"
var _fonte: String = ""
var _measure: bool = false
var _input: AimInput = AimInput.new()
var _sim: float = 0.0
var _frames: Array = []
var _report: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--cena="):
			_scene = arg.trim_prefix("--cena=")
		elif arg.begins_with("--fonte="):
			_fonte = arg.trim_prefix("--fonte=")
		elif arg == "--medir":
			_measure = true
	if _shots == "" or not SCENES.has(_scene) or ShotGuard.refuses(_shots):
		print("[vfx_livres] RECUSADO: falta --shots, cena desconhecida ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	if _fonte != "":
		SpriteFx.fonte_override = {"*": _fonte}
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(150.0, true, false, true).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO"))
	var first: CombatRoom = _main.get(&"room")
	if first != null:
		_on_room.call_deferred(first)
	else:
		_main.connect(&"room_started", _on_room)


func _process(delta: float) -> void:
	_sim += delta


func _on_room(room: CombatRoom) -> void:
	if _room != null:
		return
	_room = room
	var world: CombatWorld = room.world
	world.hold_enemies(9999.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(4.2).timeout
	var hero: Hero = world.hero
	hero.input_source = _input
	DirAccess.make_dir_recursive_absolute(_shots)
	var plan: Dictionary = SCENES[_scene]
	var spot: Vector2 = world.clamp_to_floor(Vector2(17.0, 15.0), 1.5)
	hero.ground_pos = spot
	for i: int in world.enemies.size():
		var enemy: Enemy = world.enemies[i]
		var near: Vector2 = AIM * (4.0 if bool(plan.get("longe", false)) else 1.25)
		var at: Vector2 = spot + (near if i == 0 else (Vector2(1.8, 1.6) * 1.5 if i == 1 else Vector2(20.0, 12.0)))
		enemy.ground_pos = world.clamp_to_floor(at, 0.6)
		enemy.max_health = 900.0
		enemy.health = 900.0
		if i == 0 and bool(plan.get("morre", false)):
			enemy.max_health = 1.0
			enemy.health = 1.0
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(0.6).timeout
	world.camera.snap_to(hero.position)
	await RenderingServer.frame_post_draw
	_report["cena"] = _scene
	_report["fonte"] = _fonte if _fonte != "" else "dado"
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	Engine.time_scale = SPEED
	_sim = 0.0
	var events: Array = (plan["events"] as Array).duplicate(true)
	var last: float = -1.0
	var draw_calls: Array = []
	var guard: int = Time.get_ticks_msec()
	while _sim < float(plan["end"]) and Time.get_ticks_msec() - guard < 90000:
		await RenderingServer.frame_post_draw
		while not events.is_empty() and _sim >= float(events[0][0]):
			var action: String = events.pop_front()[1]
			_input.trigger_attack = action == "attack"
			_input.trigger_dodge = action == "dodge"
			if action == "run":
				_input.move = AIM
			elif action == "stop":
				_input.move = Vector2.ZERO
		if _sim - last >= STEP:
			last = _sim
			_grab(hero)
			draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	Engine.time_scale = 1.0
	_report["quadros"] = _frames.size()
	_report["draw_calls_max"] = 0 if draw_calls.is_empty() else int(draw_calls.max())
	var total: int = 0
	for v: int in draw_calls:
		total += v
	_report["draw_calls_medio"] = 0.0 if draw_calls.is_empty() else snappedf(float(total) / float(draw_calls.size()), 0.1)
	_report["memoria_texturas_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.01)
	_report["inimigos_vivos"] = world.enemies.size()
	_report["quadros_lista"] = _frames
	_finish("OK")


func _grab(hero: Hero) -> void:
	var entry: Dictionary = {"n": _frames.size(), "t": snappedf(_sim, 0.001), "estado": int(hero.state),
			"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"spritefx_usec": SpriteFx.cost_usec, "quadro_jogo": Engine.get_frames_drawn()}
	if _measure:
		_frames.append(entry)
		return
	var img: Image = get_viewport().get_texture().get_image()
	var ct: Transform2D = get_viewport().get_canvas_transform()
	var f: float = float(img.get_width()) / get_viewport().get_visible_rect().size.x
	var at: Vector2 = (ct * hero.global_position) * f
	var box: Rect2i = Rect2i(int(at.x) - 300, int(at.y) - 250, 640, 400)
	box.position.x = clampi(box.position.x, 0, img.get_width() - box.size.x)
	box.position.y = clampi(box.position.y, 0, img.get_height() - box.size.y)
	img.get_region(box).save_png(_shots.path_join("f_%04d.png" % _frames.size()))
	entry["caixa"] = [box.position.x, box.position.y]
	_frames.append(entry)


func _finish(reason: String) -> void:
	Engine.time_scale = 1.0
	_report["fim"] = reason
	var file: FileAccess = FileAccess.open(_shots.path_join("vfx_livres.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))
	print("[vfx_livres] fim: %s (%d quadros)" % [reason, _frames.size()])
	get_tree().quit(0 if reason == "OK" else 1)
