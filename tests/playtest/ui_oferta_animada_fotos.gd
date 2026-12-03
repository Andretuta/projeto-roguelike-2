extends Node
## Fotos da oferta de cartas em movimento ([2] Programador de UI e HUD): o jogo de verdade (--start-floor=2, a semente 3),
## a oferta aberta pelo fluxo real (sala vencida), o tempo da tela andando na mão (passo fixo) para fotografar cada instante:
## a entrada em leque (cartas de costas), a virada uma a uma, o foco, a escolha (halo, a carta vira luz, voo com rastro, as
## outras descem) e a chegada no herói. Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_oferta_animada_fotos.tscn -- --sem-titulo --seed=3 --start-floor=2 ##       --shots=res://production/qa/evidence/oferta-animada/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"
const INTRO_AT: Array[float] = [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80, 0.85, 0.90]
const PICK_AT: Array[float] = [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80, 0.90, 1.00]

var _shots: String = "res://production/qa/evidence/oferta-animada/sonda"
var _main: Node = null
var _count: int = 0
var _events: Array[String] = []


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	var room: CombatRoom = _main.get(&"room")
	await _wait(1.0)
	room.world.hold_enemies(9999.0)
	run.enable_offers()
	# O tempo da tela passa a andar só na mão (passo fixo): foto de cada instante.
	screen.shown.connect(func() -> void: screen.set_process(false))
	screen.card_flipped.connect(func(i: int) -> void: _events.append("flip %d" % i))
	screen.card_light_started.connect(func(i: int, _c: Color) -> void: _events.append("luz saiu da carta %d" % i))
	screen.card_light_arrived.connect(func(_c: Color) -> void: _events.append("luz chegou"))
	run.room.room_cleared.emit({"on_time": false})
	var waited: float = 0.0
	while not screen.is_open() and waited < 5.0:
		await _wait(0.1)
		waited += 0.1
	print("[sonda] oferta aberta=%s intro=%s total=%.2f s" % [screen.is_open(), screen.is_intro_running(), OfferMotion.intro_seconds(3)])
	# A entrada e a virada: 12 instantes.
	await _stepped(screen, INTRO_AT, "a%02d-entrada-%03d-ms")
	print("[sonda] eventos da entrada: %s" % ", ".join(_events))
	print("[sonda] pode escolher=%s (travado ate a ultima carta virar)" % screen.can_choose())
	screen._process(0.6)
	screen._set_focus(1)
	screen._process(0.4)
	await RenderingServer.frame_post_draw
	_shot("b-foco-na-carta-do-meio", false)
	screen._set_focus(0)
	screen._process(0.4)
	await RenderingServer.frame_post_draw
	_shot("c-foco-na-primeira", false)
	# A escolha: halo, encolhe, luz voando, chegada.
	print("[sonda] herói na tela (alvo da luz)=%s" % [screen._hero_point()])
	screen.choose(0)
	await _stepped(screen, PICK_AT, "d%02d-escolha-%03d-ms")
	print("[sonda] eventos da escolha: %s" % ", ".join(_events))
	_finish("fotos: %d" % _count, 0)


# Anda a tela em passos de 1/60 s (como no jogo, o rastro depende disso) e fotografa nos instantes de times.
func _stepped(screen: CardOfferScreen, times: Array[float], pattern: String) -> void:
	var clock: float = 0.0
	var next: int = 0
	while next < times.size():
		screen._process(1.0 / 60.0)
		clock += 1.0 / 60.0
		if clock + 0.0001 >= times[next]:
			await RenderingServer.frame_post_draw
			_shot(pattern % [_count, roundi(times[next] * 1000.0)], false)
			next += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String, _crop: bool) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s chamadas=%d" % [label, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
