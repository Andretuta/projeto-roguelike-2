extends Node
## Peso do golpe no jogo ([2] Artista Técnico, 02/12/2026, pedido 4c506df4): grava quadros na sala de verdade, a 1/4
## da velocidade, para as folhas e GIFs "antes x depois". Nada muda em assets/ nem em src/.
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/impacto/impacto_jogo.tscn -- --cena=combo|matar|apanha --shots=<pasta nova> [--antes] [--medir]
## --naipe=pressa|pausa|eco|ferrugem (cena aura).
## --antes: sem o ImpactFx e com os números de sensação de antes (hitstop 0,04/0,07/0,06; tremor 3/9/12 px).
## Cada quadro: f_NNNN.png (recorte fixo 800x480, o mesmo do 1º quadro: o tremor e o zoom aparecem) e o tempo de jogo.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const STEP: float = 1.0 / 60.0
const SPEED: float = 0.25
const OLD_FEEL: Dictionary = {"hitstop": 0.04, "hitstop_heavy": 0.07, "hitstop_hero_hurt": 0.06,
		"screen_shake_light_px": 3.0, "screen_shake_heavy_px": 9.0, "screen_shake_hurt_px": 12.0}

class AimInput:
	extends HeroInputSource
	var aim_dir: Vector2 = Vector2.RIGHT
	var trigger_attack: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.aim = aim_dir
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		return inp

# cena -> {fim (s de jogo), eventos [t, ação], vida do inimigo da frente, matar os outros antes}
const SCENES: Dictionary = {
	"combo": {"end": 1.9, "events": [[0.2, "attack"], [0.62, "attack"], [1.04, "attack"]], "vida": 900.0, "sozinho": false},
	"matar": {"end": 1.3, "events": [[0.2, "attack"]], "vida": 4.0, "sozinho": true},
	"apanha": {"end": 1.0, "events": [[0.2, "hurt"]], "vida": 900.0, "sozinho": false},
	# parte B: a luz da carta chega no herói (a UI chama CardFx.aura_da_escolha com a cor do naipe de --naipe)
	"aura": {"end": 1.6, "events": [[0.2, "aura"]], "vida": 900.0, "sozinho": false, "longe": true},
}

var _main: Node = null
var _shots: String = ""
var _scene: String = "combo"
var _old: bool = false
var _measure: bool = false
var _suit: String = "pressa"
var _input: AimInput = AimInput.new()
var _sim: float = 0.0
var _frames: Array = []
var _report: Dictionary = {}
var _box: Rect2i = Rect2i()
var _room: CombatRoom = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--cena="):
			_scene = arg.trim_prefix("--cena=")
		elif arg == "--antes":
			_old = true
		elif arg == "--medir":
			_measure = true
		elif arg.begins_with("--naipe="):
			_suit = arg.trim_prefix("--naipe=")
	if _shots == "" or not SCENES.has(_scene) or ShotGuard.refuses(_shots):
		print("[impacto] RECUSADO: falta --shots, cena desconhecida ou a pasta já tem PNG")
		get_tree().quit(2)
		return
	ImpactFx.force_off = _old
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
	if _old:
		for key: String in OLD_FEEL:
			world.feel[key] = OLD_FEEL[key]
	world.hold_enemies(9999.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(4.2).timeout
	var hero: Hero = world.hero
	hero.input_source = _input
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var plan: Dictionary = SCENES[_scene]
	var spot: Vector2 = world.clamp_to_floor(Vector2(17.0, 15.0), 1.5)
	hero.ground_pos = spot
	_input.aim_dir = Vector2.RIGHT
	var target: Enemy = null
	for i: int in world.enemies.size():
		var enemy: Enemy = world.enemies[i]
		var at: Vector2 = spot + (Vector2(1.25, 0.0) if i == 0 else (Vector2(1.8, 1.9) if i == 1 else Vector2(20.0, 12.0)))
		if bool(plan.get("longe", false)):
			at = spot + Vector2(3.5 + float(i), -2.5)  # a aura sozinha, sem inimigo nos pés do herói
		enemy.ground_pos = world.clamp_to_floor(at, 0.6)
		enemy.max_health = 900.0
		enemy.health = 900.0
		if i == 0:
			target = enemy
	target.health = float(plan["vida"])
	if bool(plan["sozinho"]):
		room.set_process(false)  # sem onda nova: o alvo fica o último inimigo da sala
		for enemy: Enemy in world.enemies.duplicate():
			if enemy != target:
				var kill: Strike = Strike.new()
				kill.kind = Strike.KIND_DOT  # sai sem efeito de impacto
				kill.damage = 99999.0
				enemy.take_hit(kill)
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(1.2).timeout
	world.camera.snap_to(hero.position)
	await RenderingServer.frame_post_draw
	_report["cena"] = _scene
	_report["antes"] = _old
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["inimigos"] = world.enemies.size()
	_report["feel"] = world.feel.duplicate()
	_report["impacto_ligado"] = world.fx.impact != null
	var hp0: float = target.health
	Engine.time_scale = SPEED
	_sim = 0.0
	var events: Array = (plan["events"] as Array).duplicate(true)
	var last: float = -1.0
	var guard: int = Time.get_ticks_msec()
	var process_ms: Array = []
	while _sim < float(plan["end"]) and Time.get_ticks_msec() - guard < 90000:
		await RenderingServer.frame_post_draw
		while not events.is_empty() and _sim >= float(events[0][0]):
			var action: String = events.pop_front()[1]
			if action == "attack":
				_input.trigger_attack = true
			elif action == "aura":
				if world.fx.cards != null and world.fx.cards.has_method(&"aura_da_escolha"):
					world.fx.cards.aura_da_escolha(Palette.suit(_suit))
					_report["aura"] = _suit
			elif action == "hurt":
				var hit: Strike = Strike.new()
				hit.kind = Strike.KIND_ENEMY_MELEE
				hit.origin = target.ground_pos
				hit.direction = (hero.ground_pos - target.ground_pos).normalized()
				hit.reach = 2.0
				hit.damage = 5.0
				hit.source = target
				_report["apanhou"] = hero.take_hit(hit)
		process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		if _sim - last >= STEP:
			last = _sim
			_grab(hero, world)
	Engine.time_scale = 1.0
	_report["dano_no_alvo"] = hp0 - target.health if is_instance_valid(target) else hp0
	_report["process_ms_medio"] = snappedf(_avg(process_ms), 0.001)
	_report["process_ms_max"] = snappedf(process_ms.max() if not process_ms.is_empty() else 0.0, 0.001)
	_report["quadros_lista"] = _frames
	_finish("OK")


func _avg(values: Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(1.0, float(values.size()))


func _grab(hero: Hero, world: CombatWorld) -> void:
	var row: Dictionary = {"n": _frames.size(), "t": snappedf(_sim, 0.001), "estado": int(hero.state),
			"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"impacto_usec": ImpactFx.cost_usec, "zoom": snappedf(world.camera.zoom.x, 0.0001),
			"desloc_px": [snappedf(world.camera.position.x - world.camera.center.x, 0.01),
					snappedf(world.camera.position.y - world.camera.center.y, 0.01)],
			"hitstop": snappedf(world._hitstop_left, 0.001), "sim_time": snappedf(world.sim_time, 0.001),
			"aura": snappedf(world.fx.cards.aura_level(), 0.001) if world.fx.cards != null else 0.0,
			"cardfx_usec": CardFx.cost_usec}
	if not _measure:
		var img: Image = get_viewport().get_texture().get_image()
		if _box.size == Vector2i.ZERO:
			var ct: Transform2D = get_viewport().get_canvas_transform()
			var f: float = float(img.get_width()) / get_viewport().get_visible_rect().size.x
			var at: Vector2 = (ct * hero.global_position) * f
			_box = Rect2i(int(at.x) - 330, int(at.y) - 300, 800, 480)
			_box.position.x = clampi(_box.position.x, 0, img.get_width() - _box.size.x)
			_box.position.y = clampi(_box.position.y, 0, img.get_height() - _box.size.y)
		if _scene == "apanha" and _frames.size() >= 6 and _frames.size() <= 14:
			img.save_png(ProjectSettings.globalize_path(_shots).path_join("tela_%04d.png" % _frames.size()))  # a vinheta mora nas bordas
		img.get_region(_box).save_png(ProjectSettings.globalize_path(_shots).path_join("f_%04d.png" % _frames.size()))
	_frames.append(row)


func _finish(reason: String) -> void:
	Engine.time_scale = 1.0
	_report["fim"] = reason
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("impacto_jogo.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))
	print("[impacto] fim: %s (%d quadros)" % [reason, _frames.size()])
	get_tree().quit(0 if reason == "OK" else 1)
