extends Node
## Sonda de fotos da tela de oferta de cartas e das vagas no HUD (L3, Programador Líder, 01/12/2026).
## Abre o jogo de verdade (Main), dá a sala 1 como vencida e fotografa: a oferta, as vagas com 1 carta,
## a oferta "Na hora" (com melhoria ou troca) e as vagas com 2 cartas. Escolhe pela própria tela
## (CardOfferScreen.choose), como o robô vai fazer.
##
## Sempre sem janela na tela (production/TIME.md, "Rodar sem aparecer na tela"):
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/oferta_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/oferta-cartas/rodada-1
## Argumentos depois do segundo "--": --shots=<pasta> (pasta nova; a trava de fotos vale),
## --sem-titulo e --seed=N (os da Main).

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/oferta-cartas/sonda"
var _main: Node = null
var _count: int = 0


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
	get_tree().create_timer(100.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	await _wait(2.0)
	# Oferta 1: sala vencida sem "Na hora".
	await _offer(run, screen, false)
	_shot("01-oferta-1")
	await _wait(0.9)
	screen.choose(0)
	await _wait(0.8)
	_shot("02-vagas-1-carta")
	# Oferta 2: "Na hora" (mais 1 nível na carta escolhida).
	await _offer(run, screen, true)
	_shot("03-oferta-2-na-hora")
	await _wait(0.9)
	screen.choose(1)
	await _wait(0.8)
	_shot("04-vagas-2-cartas")
	# Oferta 3, para ver melhoria ou troca com baralho cheio.
	await _offer(run, screen, false)
	_shot("05-oferta-3")
	await _wait(0.9)
	screen.choose(2)
	await _wait(0.8)
	_shot("06-vagas-3-cartas")
	_finish("fotos: %d | janelas e ofertas ok" % _count, 0)


# Dá a sala como vencida e espera a tela abrir inteira.
func _offer(run: TowerRun, screen: CardOfferScreen, on_time: bool) -> void:
	run.room.room_cleared.emit({"on_time": on_time})
	var waited: float = 0.0
	while not screen.is_open() and waited < 4.0:
		await _wait(0.1)
		waited += 0.1
	if not screen.is_open():
		_finish("A TELA NAO ABRIU", 3)
		return
	await _wait(0.6)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("%s/%s.png" % [_shots, label])
	image.save_png(path)
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
