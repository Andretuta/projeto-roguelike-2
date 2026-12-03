extends Node2D
## Prova do mipmap sem o ruído da sala (luz que pisca, poeira): o herói (idle e preparo) e o Atirador sozinhos, sobre fundo liso,
## no tamanho do jogo (1x) e a 0,5x (para forçar a minificação, onde um mipmap apareceria). O ActorSprite é o do jogo, com
## o mesmo shader. Duas rodadas (antes/depois de tirar os mipmaps do .import) têm de dar a mesma imagem, pixel a pixel.
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 --rendering-driver opengl3 \
##       res://tests/playtest/mipmaps_isolado.tscn -- --shots=res://production/qa/evidence/mipmaps-bonecos/isolado-antes


func _ready() -> void:
	var shots: String = "res://production/qa/evidence/mipmaps-bonecos/isolado"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			shots = argument.trim_prefix("--shots=")
	if ShotGuard.refuses(shots):
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.17, 0.2, 0.3)
	back.size = Vector2(1920.0, 1080.0)
	add_child(back)
	var toward: Vector2 = Iso.to_ground(Vector2(1.0, 1.0) * 100.0).normalized()
	var places: Array[Dictionary] = [
		{"actor": "heroi", "anim": "idle", "at": Vector2(300.0, 420.0), "scale": 1.0},
		{"actor": "atirador_ponteiros", "anim": "idle", "at": Vector2(700.0, 420.0), "scale": 1.0},
		{"actor": "heroi", "anim": "idle", "at": Vector2(1100.0, 420.0), "scale": 0.5},
		{"actor": "atirador_ponteiros", "anim": "idle", "at": Vector2(1400.0, 420.0), "scale": 0.5},
		{"actor": "heroi", "anim": "ataque1", "at": Vector2(300.0, 900.0), "scale": 1.0},
		{"actor": "heroi", "anim": "ataque1", "at": Vector2(700.0, 900.0), "scale": 0.5},
	]
	for place: Dictionary in places:
		var sprite: ActorSprite = ActorSprite.make(str(place["actor"]))
		sprite.position = place["at"] as Vector2
		sprite.scale = Vector2.ONE * float(place["scale"])
		add_child(sprite)
		if str(place["anim"]) == "ataque1":
			sprite.play_phases("ataque1", 0.12, 0.10, 0.14, 0.0, toward)
		else:
			sprite.play_clock(str(place["anim"]), 0.0, toward)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("%s/isolado.png" % shots))
	print("[sonda] isolado: %d bonecos, imagem %s" % [places.size(), str(image.get_size())])
	get_tree().quit(0)
