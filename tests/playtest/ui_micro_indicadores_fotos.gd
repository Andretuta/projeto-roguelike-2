extends Node
## Fotos dos 2 micro-indicadores do HUD ([2] Programador de UI e HUD): o jogo de verdade, cartas de verdade.
##  1) anel ciano da recarga do Instante Perfeito em volta do ponto da Esquiva;
##  2) fio âmbar-violeta + pulso na vaga do Combo (Pós-imagem) com a janela armada;
##  3) a oferta com a carta de combo de verdade (o círculo com o ícone da vaga Combo).
## Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_micro_indicadores_fotos.tscn -- --sem-titulo --seed=3 ##       --shots=res://production/qa/evidence/micro-indicadores/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/micro-indicadores/sonda"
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


func _mod(hero: Hero, method: StringName) -> CombatModifier:
	for modifier: CombatModifier in hero.modifiers():
		if modifier.has_method(method):
			return modifier
	return null


func _play() -> void:
	var run: TowerRun = _main.get(&"run")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	await _wait(2.5)
	var room: CombatRoom = _main.get(&"room")
	var hud: CombatHud = _main.get(&"hud")
	var hero: Hero = room.hero
	room.world.hold_enemies(9999.0)
	hero.max_health = 100000.0
	hero.health = 100000.0
	# 1) Instante Perfeito: esquivou de um golpe, a recarga de 4 s corre; foto na metade.
	run.deck.take(&"pausa_esquiva")
	run.deck.bind(hero)
	await _wait(0.5)
	var instant: CombatModifier = _mod(hero, &"cooldown_left")
	instant.on_hit_avoided(hero, Strike.new())
	await _wait(2.0)
	print("[sonda] anel progresso=%.2f" % hud.recharge_progress())
	_shot("01-anel-instante-perfeito-na-metade")
	await _wait(2.5)
	print("[sonda] anel progresso=%.2f (1 = some)" % hud.recharge_progress())
	_shot("02-anel-pronto-sumiu")
	# 2) Pós-imagem: Pressa + Eco + o combo; a esquiva arma a janela de 0,8 s.
	run.deck.take(&"pressa_esquiva")
	run.deck.take(&"eco_especial")
	run.deck.take(&"combo_pos_imagem")
	run.deck.bind(hero)
	await _wait(0.8)
	var combo: CombatModifier = _mod(hero, &"window_left")
	var slots: CardSlots = hud.card_slots()
	combo.on_dodge_started(hero, hero.ground_pos, Vector2.UP)
	await get_tree().process_frame
	print("[sonda] fio fracao=%.2f pulso=%.2f" % [slots.window_fraction(), slots.lit_left(CardSlots.COMBO_INDEX)])
	_shot("03-fio-e-pulso-janela-recem-armada")
	await _wait(0.7)
	print("[sonda] fio fracao=%.2f" % slots.window_fraction())
	_shot("04-fio-pela-metade")
	await _wait(1.3)
	print("[sonda] fio fracao=%.2f (0 = sumiu)" % slots.window_fraction())
	_shot("05-janela-fechada-sem-fio")
	# 3) A oferta com o combo de verdade: o círculo da carta com o ícone da vaga Combo.
	var items: Array = []
	for id: String in ["pressa_ataque", "eco_esquiva", "combo_pos_imagem"]:
		items.append({"id": id, "slot": str(CardFactory.card_cfg(StringName(id)).get("slot", "")), "kind": "nova", "level_after": 1})
	screen.show_offer(items, run.deck, false)
	await _wait(1.0)
	_shot("06-oferta-com-o-combo-e-o-icone-da-vaga")
	_finish("fotos: %d" % _count, 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	var k: float = float(image.get_width()) / 1920.0
	var crop: Image = image.get_region(Rect2i(0, int(60.0 * k), int(640.0 * k), int(520.0 * k)))
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	crop.save_png(ProjectSettings.globalize_path("%s/%s_recorte.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
