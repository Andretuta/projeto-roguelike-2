extends GutTest
## O som no navegador (01/12/2026): o padrão do pacote é o manifesto (efeitos curtos em amostra; decisão
## do chefe depois da medida do Release Manager), e os barramentos nunca nascem de
## AudioServer.add_bus() (na exportação web a ordem do espelho de amostras sai errada e o som de
## amostra fica mudo; ver src/audio/audio_buses.gd e tools/audio/sim_barramentos_web.py).


func _gd_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return files
	for sub: String in dir.get_directories():
		if sub == "antigo":
			continue
		files.append_array(_gd_files(dir_path.path_join(sub)))
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			files.append(dir_path.path_join(file_name))
	return files


func test_the_web_default_is_the_manifest_with_short_effects_as_samples() -> void:
	var director: AudioDirector = AudioDirector.new()
	assert_true(director.sample_by_default, "o padrão do pacote web é o manifesto: efeitos curtos em amostra (decisão do chefe, 01/12/2026)")
	director.free()


func test_the_manifest_keeps_music_ambience_and_loops_as_stream() -> void:
	# A decisão é só para os efeitos curtos: laço, ambiente e música não podem virar amostra.
	var offenders: Array[String] = []
	var events: Dictionary = GameData.audio()["events"]
	for event_name: Variant in events:
		var spec: Dictionary = events[event_name]
		var is_sample: bool = str(spec.get("playback", "stream")) == "sample"
		if is_sample and (bool(spec.get("loop", false)) or str(spec.get("bus", "")) in ["Music", "Ambience"]):
			offenders.append(str(event_name))
	assert_eq(offenders, [], "laços e eventos de Music/Ambience ficam em stream")


func test_no_game_code_adds_buses_with_add_bus() -> void:
	var offenders: Array[String] = []
	for path: String in _gd_files("res://src"):
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			var line: String = lines[i].strip_edges()
			if line.begins_with("#"):
				continue
			if line.contains("add_bus("):
				offenders.append("%s:%d" % [path, i + 1])
	assert_eq(offenders, [], "AudioServer.add_bus() embaralha o espelho de barramentos da web: use bus_count")


func test_buses_are_built_in_manifest_order_with_one_bus_count() -> void:
	AudioBuses.build(GameData.audio())
	var wanted: Array[String] = []
	for bus_name: Variant in (GameData.audio()["buses"] as Dictionary):
		wanted.append(str(bus_name))
	var actual: Array[String] = []
	for i: int in AudioServer.bus_count:
		actual.append(str(AudioServer.get_bus_name(i)))
	# Outros testes podem ter criado mais barramentos; os do manifesto vêm primeiro, na ordem dele.
	assert_eq(actual.slice(0, wanted.size()), wanted, "a ordem dos barramentos é a do manifesto")
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index("Warnings")), &"SFX")
	assert_eq(AudioServer.get_bus_send(AudioServer.get_bus_index("Music")), &"Master")
