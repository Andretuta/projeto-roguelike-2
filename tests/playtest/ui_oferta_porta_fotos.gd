extends Node
## Foto da Oferta da Porta (título "Ontem você aprendeu algo.") ([2] Programador de UI e HUD): abre o jogo de
## verdade e mostra a oferta com door=true (3 cartas Novas), sem a faixa "Na hora".
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/ui_oferta_porta_fotos.tscn -- --sem-titulo --seed=3 \
##       --shots=res://production/qa/evidence/oferta-cartas/rodada-9-porta

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/oferta-cartas/sonda-porta"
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
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	var run: TowerRun = _main.get(&"run")
	await _wait(2.0)
	var items: Array = []
	for id: String in ["pressa_ataque", "eco_especial", "pausa_especial"]:
		items.append({"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": "nova", "level_after": 1})
	screen.show_offer(items, run.deck, false, true)
	await _wait(1.0)
	print("[sonda] titulo=%s faixa_visivel=%s" % [(screen.get(&"_title") as Label).text, (screen.get(&"_banner") as Label).visible])
	_shot("01-oferta-da-porta")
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
