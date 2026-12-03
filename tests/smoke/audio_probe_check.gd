extends SceneTree
## Conferência sem janela do modo de teste do som (AudioProbe, chave "?audio_teste=1" na página).
##
## Abre a cena principal de verdade, com a sonda ligada à força (AudioProbe.forced, no lugar da
## chave da página, que só existe no navegador), clica no título e deixa a sonda tocar os 30 golpes
## com o tempo acelerado. Confere que durante a medida não há sala, inimigo, música nem ambiente, que
## o único som além do começar do título é hero_hit_enemy, 30 vezes, e que a marca de cada golpe sai
## no mesmo quadro do play. A parte da página (window.timerush_audio_teste) só existe no navegador e
## não é conferida aqui.
##
## Rodar, na raiz do projeto:
##   godot --headless --path . -s res://tests/smoke/audio_probe_check.gd -- --sem-salvar
## Sai com 0 se tudo passou e com 1 se algo falhou. Não grava imagem.

const MAIN_SCENE: String = "res://scenes/main.tscn"
## O tempo do jogo anda assim mais depressa que o de parede (30 s de medida em uns 6 s).
const TIME_SCALE: float = 6.0
## Limite de parede para a medida inteira, em ms.
const WALL_LIMIT_MS: int = 60000

var _passed: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(condition: bool, label: String, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("  ok    %s %s" % [label, detail])
	else:
		_failures += 1
		print("  FALHA %s %s" % [label, detail])


# O arquivo de cada voz que toca agora (o nome do nó não serve: o motor renomeia irmãos de mesmo nome).
func _playing_now() -> Array[String]:
	var files: Array[String] = []
	for node: Node in root.find_children("*", "AudioStreamPlayer", true, false):
		var player: AudioStreamPlayer = node as AudioStreamPlayer
		if player.playing and player.stream != null:
			files.append(player.stream.resource_path)
	for node: Node in root.find_children("*", "AudioStreamPlayer2D", true, false):
		var player2d: AudioStreamPlayer2D = node as AudioStreamPlayer2D
		if player2d.playing and player2d.stream != null:
			files.append(player2d.stream.resource_path)
	return files


# Os arquivos que a medida pode tocar: o começar do título e o golpe do herói.
func _allowed_files() -> Array[String]:
	var allowed: Array[String] = []
	var events: Dictionary = GameData.audio()["events"]
	for event: String in ["ui_start", String(AudioProbe.EVENT)]:
		for path: Variant in (events[event] as Dictionary)["files"]:
			allowed.append(str(path))
	return allowed


func _click(pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = Vector2(960, 640)
	Input.parse_input_event(event)


func _run() -> void:
	AudioProbe.forced = true
	change_scene_to_file(MAIN_SCENE)
	for i: int in 90:
		await process_frame
	var main: Node = current_scene
	var probe: AudioProbe = main.get(&"probe") as AudioProbe
	var audio: AudioDirector = main.get(&"audio") as AudioDirector
	print("Modo de teste do som: título, silêncio, 30 golpes")
	_expect(probe != null and audio != null, "a Main liga a sonda quando a chave está ligada")
	_expect(probe.state == AudioProbe.State.IDLE and audio.measurement,
			"antes do clique a sonda espera, e o diretor de áudio já está em modo de medida")
	_expect(_playing_now().is_empty() and audio.play_counts.is_empty(), "nada toca antes do clique do título",
			str(_playing_now()))
	_click(true)
	for i: int in 5:
		await process_frame
	_expect(probe.state == AudioProbe.State.IDLE, "apertar o botão ainda não começa")
	_click(false)
	await process_frame
	await process_frame
	_expect(probe.state != AudioProbe.State.IDLE, "soltar o botão começa a sonda")
	_expect(main.get(&"room") == null, "a partida não começa: não há sala")
	Engine.time_scale = TIME_SCALE
	var started_ms: int = Time.get_ticks_msec()
	var room_seen: bool = false
	var other_voice: Array[String] = []
	var allowed: Array[String] = _allowed_files()
	var fight_seen: bool = false
	var ambience_seen: bool = false
	while probe.state != AudioProbe.State.DONE and Time.get_ticks_msec() - started_ms < WALL_LIMIT_MS:
		await process_frame
		room_seen = room_seen or main.get(&"room") != null
		fight_seen = fight_seen or audio.fight_playing()
		ambience_seen = ambience_seen or audio.ambience_voices() > 0
		for voice: String in _playing_now():
			if not allowed.has(voice) and not other_voice.has(voice):
				other_voice.append(voice)
	Engine.time_scale = 1.0
	_expect(probe.state == AudioProbe.State.DONE, "a sonda termina dentro do limite",
			"(%.1f s de parede)" % ((Time.get_ticks_msec() - started_ms) / 1000.0))
	_expect(not room_seen, "nenhuma sala nasce durante a medida (sem inimigos)")
	_expect(not fight_seen and not ambience_seen, "sem música de luta e sem ambiente")
	_expect(other_voice.is_empty(), "nenhum outro arquivo toca além do começar e do golpe (nem música nem ambiente)", str(other_voice))
	var keys: Array[String] = []
	for key: Variant in audio.play_counts.keys():
		keys.append(str(key))
	keys.sort()
	_expect(keys == ["hero_hit_enemy", "ui_start"], "só dois eventos tocaram no jogo todo", str(keys))
	_expect(int(audio.play_counts.get(&"hero_hit_enemy", 0)) == AudioProbe.COUNT,
			"hero_hit_enemy tocou 30 vezes", str(audio.play_counts.get(&"hero_hit_enemy", 0)))
	_expect(probe.marks.size() == AudioProbe.COUNT and probe.failures == 0 and probe.voice_types.size() == AudioProbe.COUNT,
			"30 marcas, uma por golpe, e nenhum golpe sem voz", "(%d marcas, %d falhas)" % [probe.marks.size(), probe.failures])
	var worst: float = 0.0
	for i: int in range(1, probe.shot_times.size()):
		worst = maxf(worst, absf(probe.shot_times[i] - probe.shot_times[i - 1] - AudioProbe.INTERVAL_S))
	_expect(probe.shot_times.size() == AudioProbe.COUNT and worst < 0.05,
			"um golpe a cada 1,0 s no relógio da sonda", "(pior erro %.1f ms de jogo)" % (worst * 1000.0))
	_expect(probe.late_frames == 0, "nenhum golpe saiu atrasado por quadro longo", str(probe.late_frames))
	_expect(not AudioServer.is_bus_mute(0), "o som geral não está mudo")
	AudioProbe.forced = false
	main.queue_free()
	for i: int in 10:
		await process_frame
	print("")
	if _failures == 0:
		print("PASSOU: %d conferências" % _passed)
	else:
		print("FALHOU: %d falhas em %d conferências" % [_failures, _passed + _failures])
	quit(1 if _failures > 0 else 0)
