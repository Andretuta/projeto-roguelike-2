extends Node
## Fotos da Hora da Sala ([2] Programador de UI e HUD): o jogo de verdade começa no andar 2 (--start-floor=2, a semente 3 dá a
## Hora Surda lá): faixa de chegada, linha pequena do HUD e a oferta depois da sala vencida com o selo "+1 nível" da Hora
## (e, no fim, com o "Na hora" também). Sempre sem janela na tela:
##   python tools/run_hidden.py --timeout 100 -- --windowed --resolution 1280x720 --rendering-driver opengl3 ##       res://tests/playtest/ui_hora_da_sala_fotos.tscn -- --sem-titulo --seed=3 --start-floor=2 ##       --shots=res://production/qa/evidence/hora-da-sala/rodada-1

const MAIN_SCENE: String = "res://scenes/main.tscn"

var _shots: String = "res://production/qa/evidence/hora-da-sala/sonda"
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
	var hud: CombatHud = _main.get(&"hud")
	var screen: CardOfferScreen = _main.get(&"offer_screen")
	var room: CombatRoom = _main.get(&"room")
	print("[sonda] andar=%d hora=%s naipe=%s par=%.0f" % [run.floor_index + 1, room.hour_id, room.hour_suit(), room.par_seconds()])
	await _wait(0.9)
	print("[sonda] faixa visivel=%s alfa=%.2f" % [hud.hour_hud().is_banner_visible(), hud.hour_hud()._band.modulate.a])
	_shot("01-faixa-de-chegada")
	await _wait(3.0)
	print("[sonda] faixa visivel=%s linha=%s" % [hud.hour_hud().is_banner_visible(), hud.hour_hud().is_line_visible()])
	_shot("02-so-a-linha-do-hud")
	room.world.hold_enemies(9999.0)
	run.enable_offers()
	room.room_cleared.emit({"on_time": false})
	await _wait(2.0)
	# A 1ª oferta da tentativa ignora a Hora (regra do GD): escolhe uma e vence a sala de novo para ver a oferta com a Hora.
	print("[sonda] 1a oferta aberta=%s (ignora a Hora)" % screen.is_open())
	screen._try_choose(0)
	await _wait(0.6)
	run.begin_ascent()
	# A subida de verdade ao andar 3 (Hora Pesada): a linha já aparece na subida e a faixa só na chegada.
	var waited: float = 0.0
	while run.floor_index < 2 and waited < 30.0:
		await _wait(0.25)
		waited += 0.25
	print("[sonda] subindo: andar=%d estagio=%d faixa=%s linha=%s" % [run.floor_index + 1, run.stage, hud.hour_hud().is_banner_visible(), hud.hour_hud().is_line_visible()])
	_shot("03-subindo-linha-sem-faixa")
	waited = 0.0
	while run.stage != TowerRun.Stage.NONE and waited < 30.0:
		await _wait(0.1)
		waited += 0.1
	await _wait(0.9)
	print("[sonda] chegou: hora=%s faixa=%s" % [run.room.hour_id, hud.hour_hud().is_banner_visible()])
	_shot("04-chegada-faixa-da-hora-pesada")
	await _wait(3.2)
	room = run.room
	room.world.hold_enemies(9999.0)
	room.room_cleared.emit({"on_time": false})
	await _wait(2.0)
	print("[sonda] 2a oferta aberta=%s hora=%s" % [screen.is_open(), run.offer_hour()])
	var items: Array = run.offer.duplicate(true)
	for item: Dictionary in items:
		print("[sonda]   carta %s kind=%s nivel=%s hour_bonus=%s" % [item["id"], item["kind"], item["level_after"], item.get("hour_bonus", 0)])
	_shot("05-oferta-com-selo-da-hora")
	screen.show_offer(items, run.deck, true, false, run.offer_hour())
	await _wait(1.2)
	_shot("06-oferta-com-hora-e-na-hora")
	_finish("fotos: %d" % _count, 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	var k: float = float(image.get_width()) / 1920.0
	var crop: Image = image.get_region(Rect2i(int(1300.0 * k), int(20.0 * k), int(620.0 * k), int(240.0 * k)))
	crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	crop.save_png(ProjectSettings.globalize_path("%s/%s_recorte_canto.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().paused = false
	get_tree().quit(code)
