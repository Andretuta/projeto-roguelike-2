extends Node
## Sonda do [2] Artista Técnico (30/11/2026), pedido do [2] Diretor de Arte:
## testa no jogo as cópias mais claras e menos saturadas dos pisos (feitas por
## tools/arte_conserta.py em production/qa/arte-qc/consertos/environment/),
## sem trocar nada em assets: as texturas tomam o lugar das do kit só nesta
## execução (take_over_path), antes de a sala carregar. Depois liga o jogo
## normal; os argumentos do jogo (por exemplo --autoplay=lights) seguem valendo.
##
##   --pisos=laje,chapa,madeira   quais pisos trocar (padrão: esses três)
##   --fonte=<pasta>              de onde vêm os pisos (padrão consertos/environment/)
##   --paredes[=<pasta>]          troca também as paredes altas a e b
##   --trocar=<pasta>             troca toda arte do kit com o mesmo nome de uma .png da pasta
##   --ambiente=1.0 --ambiente-cor=ffffff   luz ambiente do chão nesta execução
## Sem --pisos-novos, nada é trocado (a foto de antes, no mesmo caminho).
##
## Rodar sempre escondido (tools/run_hidden.py), com tempo limite:
##   python tools/run_hidden.py --timeout 200 -- --windowed --resolution 1280x720 \
##       --rendering-driver opengl3 res://tests/playtest/pisos_teste_probe.tscn -- \
##       --pisos-novos --autoplay=lights --shots=res://production/qa/arte-qc/pisos/depois-opengl3

const MAIN_SCENE: String = "res://scenes/main.tscn"
const KIT_DIR: String = "res://assets/art/environment/"

var _swapped: Array[Texture2D] = []


func _ready() -> void:
	var pieces: PackedStringArray = PackedStringArray(["laje", "chapa", "madeira"])
	var source: String = "res://production/qa/arte-qc/consertos/environment/"
	var swap: bool = false
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--pisos-novos":
			swap = true
		elif argument.begins_with("--pisos="):
			pieces = argument.trim_prefix("--pisos=").split(",")
		elif argument.begins_with("--fonte="):
			source = argument.trim_prefix("--fonte=")
	if swap:
		for piece: String in pieces:
			var file: String = "env_torre01_piso_%s_tile_1024.png" % piece
			var image: Image = Image.load_from_file(ProjectSettings.globalize_path(source.path_join(file)))
			image.generate_mipmaps()
			var texture: ImageTexture = ImageTexture.create_from_image(image)
			texture.take_over_path(KIT_DIR + file)
			_swapped.append(texture)
		print("[pisos] trocados só nesta execução: %s (de %s)" % [", ".join(pieces), source])
	else:
		print("[pisos] sem troca (pisos de hoje)")
	# --paredes[=<pasta>]: troca também as paredes altas (a e b) pelas cópias da
	# pasta (padrão consertos/environment_paredes/), só nesta execução.
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--paredes" or argument.begins_with("--paredes="):
			var wall_source: String = "res://production/qa/arte-qc/consertos/environment_paredes/"
			if argument.begins_with("--paredes="):
				wall_source = argument.trim_prefix("--paredes=")
			for piece: String in ["a", "b"]:
				var wall_file: String = "env_torre01_parede_alta_%s_tile_1152x1152.png" % piece
				var wall_image: Image = Image.load_from_file(ProjectSettings.globalize_path(wall_source.path_join(wall_file)))
				wall_image.generate_mipmaps()
				var wall_texture: ImageTexture = ImageTexture.create_from_image(wall_image)
				wall_texture.take_over_path(KIT_DIR + wall_file)
				_swapped.append(wall_texture)
			print("[pisos] paredes altas trocadas só nesta execução (de %s)" % wall_source)
		elif argument.begins_with("--trocar="):
			# Toda .png da pasta com o mesmo nome de uma arte do kit toma o lugar
			# dela, só nesta execução (ex.: consertos/environment_parapeito/).
			var swap_source: String = argument.trim_prefix("--trocar=")
			var swapped_names: PackedStringArray = PackedStringArray()
			for swap_file: String in DirAccess.get_files_at(swap_source):
				if not swap_file.ends_with(".png") or not FileAccess.file_exists(KIT_DIR + swap_file):
					continue
				var swap_image: Image = Image.load_from_file(ProjectSettings.globalize_path(swap_source.path_join(swap_file)))
				swap_image.generate_mipmaps()
				var swap_texture: ImageTexture = ImageTexture.create_from_image(swap_image)
				swap_texture.take_over_path(KIT_DIR + swap_file)
				_swapped.append(swap_texture)
				swapped_names.append(swap_file)
			print("[pisos] trocadas só nesta execução (de %s): %s" % [swap_source, ", ".join(swapped_names)])
	# Luz ambiente do chão (interior.light_map: "ambient" e "ambient_color"), só
	# nesta execução: muda o dado já lido, antes de a sala carregar.
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--ambiente=") or argument.begins_with("--ambiente-cor="):
			var light_map: Dictionary = GameData._read(GameData.KITS_PATH)["kits"]["torre01"]["interior"]["light_map"]
			if argument.begins_with("--ambiente="):
				light_map["ambient"] = float(argument.trim_prefix("--ambiente="))
			else:
				light_map["ambient_color"] = argument.trim_prefix("--ambiente-cor=")
			print("[pisos] luz ambiente do chão nesta execução: %s %s" % [str(light_map["ambient"]), str(light_map["ambient_color"])])
	add_child((load(MAIN_SCENE) as PackedScene).instantiate())
