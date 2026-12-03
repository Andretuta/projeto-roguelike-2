extends SceneTree
## Grava em arquivo a saída do barramento Master (a mistura final, depois do limitador) enquanto o robô
## de playtest luta de verdade no jogo. Sem janela e sem som no computador: o motor usa o driver de áudio
## Dummy, que mixa em tempo real sem tocar em placa de som.
##
## Rodar, na raiz do projeto (sempre com tempo limite):
##   timeout 120 godot --headless --path . -s res://tools/audio/gravar_luta.gd -- --out=<arquivo.wav> --seconds=30
## O jogo é aberto como sempre (res://scenes/main.tscn), com o robô em modo fight; a gravação começa quando
## a primeira sala começa e dura --seconds (padrão 30). Outros argumentos depois de "--" vão para o robô
## (por exemplo --dodge=0.6, --runs=1). Além do Master, grava um arquivo por barramento (<saida>_stem_<barramento>.wav).

var _record: AudioEffectRecord = null
var _stems: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_path: String = "res://production/qa/evidence/audio-luta-real/luta_30s.wav"
	var seconds: float = 30.0
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out_path = argument.trim_prefix("--out=")
		elif argument.begins_with("--seconds="):
			seconds = maxf(1.0, float(argument.trim_prefix("--seconds=")))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.has("--autoplay=fight"):
		push_warning("gravar_luta: sem --autoplay=fight a sala fica parada; só há ambiente na gravação")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var guard: int = 0
	while main.get(&"room") == null and guard < 600:
		await process_frame
		guard += 1
	await create_timer(0.3).timeout  # deixa o AudioDirector montar os barramentos e ligar a sala
	var master: int = AudioServer.get_bus_index("Master")
	_record = AudioEffectRecord.new()
	_record.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(master, _record)  # no fim da cadeia: depois do limitador
	_record.set_recording_active(true)
	# um gravador no fim de cada barramento, para medir o equilíbrio (stems); só a saída é o Master acima
	for bus_name: String in ["Music", "Ambience", "SFX", "Warnings", "UI"]:
		var stem: AudioEffectRecord = AudioEffectRecord.new()
		stem.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus_name), stem)
		stem.set_recording_active(true)
		_stems[bus_name] = stem
	print("gravar_luta: gravando %.0f s do Master (driver %s, %d Hz)" % [seconds, AudioServer.get_driver_name(), int(AudioServer.get_mix_rate())])
	var started: int = Time.get_ticks_msec()
	# amostra o abaixamento por código (AudioDirector.duck_db) a cada 0,05 s, para saber quanto tempo a música ficou abaixada
	var directors: Array[Node] = root.find_children("*", "AudioDirector", true, false)
	var duck_log: PackedFloat32Array = PackedFloat32Array()
	var end_ms: int = started + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		await create_timer(0.05).timeout
		if not directors.is_empty():
			duck_log.append(float(directors[0].call(&"duck_db")))
	_record.set_recording_active(false)
	for bus_name: String in _stems:
		var stem: AudioEffectRecord = _stems[bus_name]
		stem.set_recording_active(false)
	var wav: AudioStreamWAV = _record.get_recording()
	var absolute: String = ProjectSettings.globalize_path(out_path) if out_path.begins_with("res://") else out_path
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var error: int = wav.save_to_wav(absolute)
	var base: String = absolute.get_basename()
	for bus_name: String in _stems:
		var stem_wav: AudioStreamWAV = (_stems[bus_name] as AudioEffectRecord).get_recording()
		stem_wav.save_to_wav("%s_stem_%s.wav" % [base, bus_name.to_lower()])
	print("gravar_luta: %s (erro %d); %.1f s gravados em %.1f s de relógio" % [absolute, error,
			float(wav.data.size()) / 4.0 / float(wav.mix_rate), float(Time.get_ticks_msec() - started) / 1000.0])
	if not duck_log.is_empty():
		var total: float = 0.0
		var below1: int = 0
		var below3: int = 0
		var deepest: float = 0.0
		for d: float in duck_log:
			total += d
			deepest = minf(deepest, d)
			if d < -1.0:
				below1 += 1
			if d < -3.0:
				below3 += 1
		print("gravar_luta: abaixamento da música: média %.2f dB, mais fundo %.1f dB, abaixo de -1 dB em %.0f%% do tempo, abaixo de -3 dB em %.0f%%" % [
				total / duck_log.size(), deepest, 100.0 * below1 / duck_log.size(), 100.0 * below3 / duck_log.size()])
		var csv: FileAccess = FileAccess.open("%s_duck.csv" % base, FileAccess.WRITE)
		if csv != null:
			csv.store_line("t_s;duck_db")
			for i: int in duck_log.size():
				csv.store_line("%.2f;%.2f" % [0.05 * (i + 1), duck_log[i]])
	quit(0 if error == OK else 1)
