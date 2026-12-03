extends Node
## Fotos da 4ª vaga, do combo ([2] Programador de UI e HUD): o jogo de verdade com um combo de teste em memória (nada vai
## para o cards.json): vagas com o combo apagado (falta um naipe), ativo, e a oferta com o combo como 3ª carta.
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_combo_vaga_fotos.tscn -- --sem-titulo --seed=3 ##       --shots=res://production/qa/evidence/combo-vaga/rodada-2

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/combo-vaga/sonda"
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
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	var data: Dictionary = CardFactory.data()
	var cards: Dictionary = data["cards"]
	cards["combo_estilhaco"] = {"mod": "res://tests/unit/combo_probe.gd", "name_key": "card.badalada_muda", "slot": "combo", "suits": ["pausa", "ferrugem"]}
	await _wait(2.5)
	run.deck.take(&"ferrugem_ataque")
	run.deck.take(&"combo_estilhaco")
	await _wait(0.8)
	print("[sonda] combo ativo=%s" % run.deck.combo_active())
	_shot("01-combo-apagado-falta-um-naipe")
	run.deck.take(&"pausa_especial")
	await _wait(0.8)
	print("[sonda] combo ativo=%s" % run.deck.combo_active())
	_shot("02-combo-ativo")
	var items: Array = []
	for id: String in ["pressa_ataque", "eco_esquiva", "combo_estilhaco"]:
		items.append({"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": "nova", "level_after": 1})
	screen.show_offer(items, run.deck, true)
	await _wait(1.0)
	_shot("03-oferta-na-hora-com-combo-sem-selo")
	_finish("fotos: %d" % _count, 0)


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
