extends Node
## Sonda de fotos da tela de oferta com a moldura e das vagas do HUD ([2] Programador de UI e HUD, 01/12/2026).
## Abre o jogo de verdade (Main), dá a sala 1 como vencida e fotografa a oferta, as vagas, a oferta "Na hora" e,
## no fim, uma oferta montada à mão (troca, melhoria no nível 3 e um combo de mentira em memória, só para ver a
## faixa bicolor; nada vai para o cards.json). A ilustração eco_especial vem da pasta de prova (CardArt.extra_dir),
## as outras caem na reserva.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 150 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/ui_oferta_moldura_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/oferta-cartas/rodada-4-moldura

const MAIN_SCENE: String = "res://scenes/main.tscn"
const PROVA_DIR: String = "res://assets/art/ui/prova-cartas"

var _shots: String = "res://production/qa/evidence/oferta-cartas/sonda-ui"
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
	CardArt.extra_dir = ProjectSettings.globalize_path(PROVA_DIR)
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	await _wait(2.0)
	await _offer(run, screen, false)
	_shot("01-oferta-1")
	await _wait(0.9)
	screen.choose(0)
	await _wait(0.8)
	_shot("02-vagas-1-carta")
	await _offer(run, screen, true)
	_shot("03-oferta-2-na-hora")
	await _wait(0.9)
	screen.choose(1)
	await _wait(0.8)
	_shot("04-vagas-2-cartas")
	await _offer(run, screen, false)
	_shot("05-oferta-3")
	await _wait(0.9)
	screen.choose(2)
	await _wait(0.8)
	_shot("06-vagas-3-cartas")
	# Oferta à mão: o baralho de agora tem 3 cartas, então uma "troca" mostra o "no lugar de".
	var cards: Dictionary = CardFactory.data()["cards"]
	cards["combo_mock"] = {"name_key": "card.badalada_muda", "slot": "especial", "suit": "pausa", "suits": ["pausa", "ferrugem"]}
	var offer: Array = [
		{"id": "eco_especial", "slot": "special", "kind": "troca", "level_after": 1},
		{"id": "combo_mock", "slot": "special", "kind": "nova", "level_after": 1},
		{"id": "lamina_mock", "slot": "attack", "kind": "melhoria", "level_after": 3},
	]
	cards["lamina_mock"] = (cards["ferrugem_ataque"] as Dictionary).duplicate()
	screen.show_offer(offer, run.deck, true)
	await _wait(1.0)
	_shot("07-oferta-a-mao-troca-combo-nivel3")
	cards.erase("combo_mock")
	cards.erase("lamina_mock")
	_finish("fotos: %d | janelas e ofertas ok" % _count, 0)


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
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
