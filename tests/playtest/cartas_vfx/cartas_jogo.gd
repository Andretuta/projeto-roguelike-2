extends Node
## Efeitos das cartas no jogo ([2] Artista Técnico, 01/12/2026): grava quadros de 1 carta (ou sem carta) na sala
## casa_pesos_1, a 1x, para o GIF "sem carta x com carta". Nada muda em assets/ nem em src/.
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/cartas_vfx/cartas_jogo.tscn -- --room=casa_pesos_1 --sem-salvar \
##       --carta=<id do cards.json|nenhuma> --cena=mao|passo|dupla|lamina|muda --shots=res://<pasta nova>
## Cada quadro: f_NNNN.png (recorte 640x400 em volta do herói, 1x), h_NNNN.png (as vagas do HUD) e o tempo de jogo.

const MAIN_SCENE: String = "res://scenes/main.tscn"
const STEP: float = 1.0 / 45.0
const SPEED: float = 0.25

class AimInput:
	extends HeroInputSource
	var aim_dir: Vector2 = Vector2.RIGHT
	var trigger_attack: bool = false
	var trigger_special: bool = false
	var trigger_dodge: bool = false

	func read(_hero: Hero) -> HeroInput:
		var inp: HeroInput = HeroInput.new()
		inp.aim = aim_dir
		if trigger_attack:
			inp.attack_pressed = true
			trigger_attack = false
		if trigger_special:
			inp.special_pressed = true
			trigger_special = false
		if trigger_dodge:
			inp.dodge_pressed = true
			trigger_dodge = false
		return inp

# cena -> {carta padrão, fim (s de jogo), eventos [t, ação]}
const SCENES: Dictionary = {
	"mao": {"card": "pressa_ataque", "end": 2.0, "events": [[0.3, "attack"], [0.75, "attack"], [1.2, "attack"]]},
	"passo": {"card": "pressa_esquiva", "end": 1.8, "events": [[0.3, "dodge"], [0.62, "dodge"]]},
	"dupla": {"card": "eco_especial", "end": 1.9, "events": [[0.3, "special"]]},
	"lamina": {"card": "ferrugem_ataque", "end": 3.6, "events": [[0.3, "attack"], [0.75, "attack"]]},
	"muda": {"card": "pausa_especial", "end": 3.2, "events": [[0.3, "special"]]},
	# o anel do Lento (Golpe Arrastado): 2 golpes, sem o 3º (que deixaria Parado e tira o anel)
	"lento": {"card": "pausa_ataque", "end": 3.4, "events": [[0.3, "attack"], [0.75, "attack"]]},
	# a faixa do Rastro de Ferrugem: 2 esquivas (2 faixas), os inimigos ficam em cima de uma delas; vive até sumir (nível 2: 3,5 s)
	"rastro": {"card": "ferrugem_esquiva", "end": 5.2, "events": [[0.3, "dodge"], [0.75, "dodge"], [1.2, "dodge"]]},
	# inimigos soltos: o aviso vermelho cruza o anel roxo do eco (o aviso tem de ficar por cima)
	"aviso": {"card": "eco_especial", "end": 3.0, "events": [[0.85, "special"]], "solta": true, "longe": true},
	# o rastro laranja do Passo Duplo passa por dentro do aviso vermelho de um inimigo (o aviso fica por cima)
	"aviso_passo": {"card": "pressa_esquiva", "end": 2.6, "events": [[1.62, "dodge"], [1.8, "dodge"]], "solta": true, "longe": true},
	# a tela de oferta: a carta escolhida brilha na cor do naipe e a vaga do HUD acende depois
	"oferta": {"card": "nenhuma", "end": 1.6, "events": []},
}

var _main: Node = null
var _room: CombatRoom = null
var _shots: String = ""
var _card: String = ""
var _scene: String = "mao"
var _level: int = 2
## --medir: não grava imagem nenhuma (só o custo por quadro, sem o peso da captura)
var _measure: bool = false
var _input: AimInput = AimInput.new()
var _sim: float = 0.0
var _frames: Array = []
var _report: Dictionary = {}


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
		elif arg.begins_with("--carta="):
			_card = arg.trim_prefix("--carta=")
		elif arg.begins_with("--cena="):
			_scene = arg.trim_prefix("--cena=")
		elif arg == "--medir":
			_measure = true
		elif arg.begins_with("--nivel="):
			_level = int(arg.trim_prefix("--nivel="))
	if _shots == "" or not SCENES.has(_scene) or ShotGuard.refuses(_shots):
		print("[cartas_vfx] RECUSADO: falta --shots, cena desconhecida ou a pasta já tem PNG")
		get_tree().quit(2)
		return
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
	world.hold_enemies(9999.0 if not bool(SCENES[_scene].get("solta", false)) else 0.0)
	var scenery: RoomScenery = world.kit_scenery()
	if scenery != null:
		scenery.finish_light()
	await get_tree().create_timer(4.2).timeout
	var hero: Hero = world.hero
	hero.input_source = _input
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	var plan: Dictionary = SCENES[_scene]
	var card_id: String = String(plan["card"]) if _card == "" else _card
	if card_id != "nenhuma":
		var run: TowerRun = _main.get(&"run")
		run.deck.take(StringName(card_id), _level - 1)
		run.deck.bind(hero)
	# cena: herói de frente para gx, 1 inimigo ao alcance e outro por perto
	var dir: Vector2 = Vector2.RIGHT
	var spot: Vector2 = world.clamp_to_floor(Vector2(17.0, 15.0), 1.5)
	hero.ground_pos = spot
	_input.aim_dir = dir
	for i: int in world.enemies.size():
		var enemy: Enemy = world.enemies[i]
		var near: Vector2 = dir * (2.6 if bool(plan.get("longe", false)) else 1.25)
		var at: Vector2 = spot + (near if i == 0 else (Vector2(1.8, 1.6) * (1.5 if bool(plan.get("longe", false)) else 1.0) if i == 1 else Vector2(20.0, 12.0)))
		enemy.ground_pos = world.clamp_to_floor(at, 0.6)
		# vida alta: o inimigo fica de pé a cena toda (a ferrugem e o Parado precisam dele vivo)
		enemy.max_health = 900.0
		enemy.health = 900.0
	world.camera.snap_to(hero.position)
	await get_tree().create_timer(0.6).timeout
	world.camera.snap_to(hero.position)
	await RenderingServer.frame_post_draw
	_report["carta"] = card_id
	_report["cena"] = _scene
	_report["nivel"] = _level
	_report["driver"] = RenderingServer.get_current_rendering_driver_name()
	_report["inimigos"] = world.enemies.size()
	if _scene == "oferta":
		await _offer_scene(hero)
		return
	Engine.time_scale = SPEED
	_sim = 0.0
	var events: Array = (plan["events"] as Array).duplicate(true)
	var last: float = -1.0
	var t_real0: int = Time.get_ticks_usec()
	var draw_calls: Array = []
	var guard: int = Time.get_ticks_msec()
	while _sim < float(plan["end"]) and Time.get_ticks_msec() - guard < 90000:
		await RenderingServer.frame_post_draw
		while not events.is_empty() and _sim >= float(events[0][0]):
			var action: String = events.pop_front()[1]
			_input.trigger_attack = action == "attack"
			_input.trigger_special = action == "special"
			_input.trigger_dodge = action == "dodge"
		if _sim - last >= STEP:
			last = _sim
			_grab(hero)
			draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	Engine.time_scale = 1.0
	var real_ms: float = float(Time.get_ticks_usec() - t_real0) / 1000.0
	_report["quadros"] = _frames.size()
	_report["draw_calls_max"] = 0 if draw_calls.is_empty() else int(draw_calls.max())
	_report["draw_calls_medio"] = 0.0 if draw_calls.is_empty() else snappedf(float(_sum(draw_calls)) / float(draw_calls.size()), 0.1)
	_report["memoria_texturas_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.01)
	_report["memoria_video_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.01)
	_report["inimigos_vivos"] = world.enemies.size()
	_report["tempo_real_ms"] = snappedf(real_ms, 1.0)
	_report["quadros_lista"] = _frames
	_finish("OK")


# A tela de oferta de verdade (Main.offer_screen) com 3 cartas sorteadas; escolhe a do meio depois de 1 s.
func _offer_scene(hero: Hero) -> void:
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var offer: Array[Dictionary] = CardOffer.roll(run.deck, rng, [], true)
	_report["oferta"] = offer.map(func(o: Dictionary) -> String: return str(o.get("id", "")))
	Engine.time_scale = SPEED
	_sim = 0.0
	screen.show_offer(offer, run.deck, false)
	var chosen: bool = false
	var last: float = -1.0
	var guard: int = Time.get_ticks_msec()
	while _sim < 1.6 and Time.get_ticks_msec() - guard < 60000:
		await RenderingServer.frame_post_draw
		if not chosen and _sim >= 0.9 and screen.can_choose():
			chosen = true
			_report["escolhida"] = _report["oferta"][1]
			screen.choose(1)
		if _sim - last >= STEP:
			last = _sim
			var img: Image = get_viewport().get_texture().get_image()
			var n: int = _frames.size()
			img.save_png(ProjectSettings.globalize_path(_shots).path_join("tela_%04d.png" % n))
			_frames.append({"n": n, "t": snappedf(_sim, 0.001), "escolhida": chosen})
	Engine.time_scale = 1.0
	_report["quadros_lista"] = _frames
	_finish("OK")


func _sum(values: Array) -> int:
	var total: int = 0
	for v: int in values:
		total += v
	return total


func _grab(hero: Hero) -> void:
	if _measure:
		_frames.append({"n": _frames.size(), "t": snappedf(_sim, 0.001), "estado": int(hero.state),
				"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
				"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				"cardfx_usec": CardFx.cost_usec, "quadro_jogo": Engine.get_frames_drawn()})
		return
	var img: Image = get_viewport().get_texture().get_image()
	var ct: Transform2D = get_viewport().get_canvas_transform()
	# a transformação dá a tela-base (1920 x 1080); a imagem tem o tamanho da janela (1280 x 720)
	var f: float = float(img.get_width()) / get_viewport().get_visible_rect().size.x
	var at: Vector2 = (ct * hero.global_position) * f
	var box: Rect2i = Rect2i(int(at.x) - 300, int(at.y) - 250, 640, 400)
	box.position.x = clampi(box.position.x, 0, img.get_width() - box.size.x)
	box.position.y = clampi(box.position.y, 0, img.get_height() - box.size.y)
	var n: int = _frames.size()
	var dir: String = ProjectSettings.globalize_path(_shots)
	img.get_region(box).save_png(dir.path_join("f_%04d.png" % n))
	img.get_region(Rect2i(0, int(130.0 * f / 0.6667), 360, 190)).save_png(dir.path_join("h_%04d.png" % n))
	if n % 8 == 4:
		img.save_png(dir.path_join("tela_%04d.png" % n))  # tela cheia, para o arte_qc --tela
	_frames.append({"n": n, "t": snappedf(_sim, 0.001), "caixa": [box.position.x, box.position.y],
			"hero_px": [snappedf(at.x, 0.1), snappedf(at.y, 0.1)], "estado": int(hero.state),
			"process_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"cardfx_usec": CardFx.cost_usec, "quadro_jogo": Engine.get_frames_drawn()})


func _finish(reason: String) -> void:
	Engine.time_scale = 1.0
	_report["fim"] = reason
	var file: FileAccess = FileAccess.open(ProjectSettings.globalize_path(_shots).path_join("cartas_jogo.json"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_report, " "))
	print("[cartas_vfx] fim: %s (%d quadros)" % [reason, _frames.size()])
	get_tree().quit(0 if reason == "OK" else 1)
