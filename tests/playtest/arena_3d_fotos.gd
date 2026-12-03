extends Node
## Foto da arena do Vigia (mostrador_iv) com a arte de hoje e com o mostrador 3D, na MESMA sala, sem janela na tela
## (Programador Líder, 01/12/2026): liga e desliga a chave "art_3d" do kit n1 só em memória e fotografa duas vezes.
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1920x1080 --rendering-driver opengl3 \
##       res://tests/playtest/arena_3d_fotos.tscn -- --shots=res://production/qa/evidence/arena-3d-no-jogo/rodada-1

const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const KIT: String = "n1"

var _shots: String = "res://production/qa/evidence/arena-3d-no-jogo/sonda"
## A sala a fotografar (padrão: a arena); --room=casa_pesos_1 serve para os pisos, o pilar e o peso.
var _room_id: String = "mostrador_iv"
var _count: int = 0


class QuietInput extends HeroInputSource:
	func read(_hero: Hero) -> HeroInput:
		return HeroInput.new()


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--room="):
			_room_id = argument.trim_prefix("--room=")
	if ShotGuard.refuses(_shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_shots))
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _finish("TEMPO ESGOTADO", 3))
	_play.call_deferred()


func _play() -> void:
	var kit: Dictionary = (GameData._read(GameData.KITS_PATH)["kits"] as Dictionary)[KIT]
	# A primeira montagem do processo paga o carregamento de tudo (aquecimento, sem foto); as outras são comparáveis.
	for mode: Array in [["aquecimento", false], ["hoje", false], ["3d", true], ["3d_de_novo", true], ["hoje_de_novo", false]]:
		(kit["art_3d"] as Dictionary)["enabled"] = bool(mode[1])
		var room: CombatRoom = (load(ROOM_SCENE) as PackedScene).instantiate()
		room.hero_input_source = QuietInput.new()
		room.room_id = _room_id
		var started: int = Time.get_ticks_usec()
		add_child(room)
		var built: float = float(Time.get_ticks_usec() - started) / 1000.0
		room.set_process(false)
		room.world.set_process(false)
		# Os 4 primeiros quadros depois de montar (o 1º desenha e sobe as texturas para a placa).
		var frames: Array[String] = []
		var last: int = Time.get_ticks_usec()
		for i: int in 4:
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			frames.append("%.1f" % (float(now - last) / 1000.0))
			last = now
		print("[sonda] %s: montar a sala %.1f ms; quadros seguintes (ms): %s" % [mode[0], built, ", ".join(frames)])
		await get_tree().create_timer(0.6, true).timeout
		var dial: Node = room.find_child("MostradorIV3D", true, false)
		print("[sonda] %s (%s): mostrador 3D na árvore = %s" % [mode[0], _room_id, dial != null])
		if mode[0] == "hoje" or mode[0] == "3d":
			_shot("arena_%s" % mode[0])
		room.queue_free()
		await get_tree().process_frame
	_finish("fotos: %d" % _count, 0)


func _shot(label: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [_shots, label]))
	_count += 1
	print("[sonda] foto %s (%dx%d)" % [label, image.get_width(), image.get_height()])


func _finish(message: String, code: int) -> void:
	print("[sonda] %s" % message)
	get_tree().quit(code)
