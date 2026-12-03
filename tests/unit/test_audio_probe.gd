extends GutTest
## Modo de teste do som no navegador (src/audio/audio_probe.gd): a chave da página, o relógio fixo de
## 30 golpes a cada 1,0 s, a espera do registro das amostras, o modo de medida do diretor de áudio
## (primeiro arquivo, tom sem variação) e a garantia de que nada muda sem a chave.

const FRAME: float = 1.0 / 60.0

var _shots: int = 0
var _was_muted: bool = false


func before_each() -> void:
	_shots = 0
	_was_muted = AudioServer.is_bus_mute(0)


func after_each() -> void:
	AudioServer.set_bus_mute(0, _was_muted)


func _count_shot() -> Node:
	_shots += 1
	return null


func _new_probe() -> AudioProbe:
	var probe: AudioProbe = AudioProbe.new()
	probe.js = false
	probe.play_fn = _count_shot
	add_child_autofree(probe)
	return probe


# Anda o relógio da sonda por seconds de jogo, em quadros de 1/60 s.
func _run(probe: AudioProbe, seconds: float) -> void:
	var frames: int = int(round(seconds / FRAME))
	for i: int in frames:
		probe._process(FRAME)


func test_the_page_key_only_accepts_one() -> void:
	assert_true(AudioProbe.parse_key("1"))
	assert_true(AudioProbe.parse_key(" 1 "))
	assert_false(AudioProbe.parse_key(null), "sem a chave: desligado")
	assert_false(AudioProbe.parse_key("0"))
	assert_false(AudioProbe.parse_key("true"))
	assert_false(AudioProbe.parse_key(""))


func test_without_the_web_the_probe_is_never_wanted() -> void:
	assert_false(AudioProbe.wanted(), "fora da web a chave nem é lida")


func test_nothing_happens_before_the_title_click() -> void:
	var probe: AudioProbe = _new_probe()
	_run(probe, 5.0)
	assert_eq(_shots, 0, "sem begin() a sonda não toca nada")
	assert_eq(probe.state, AudioProbe.State.IDLE)


func test_waits_the_start_delay_then_30_shots_one_per_second() -> void:
	var probe: AudioProbe = _new_probe()
	probe.begin()
	_run(probe, AudioProbe.START_DELAY_S - 0.1)
	assert_eq(_shots, 0, "espera o som de começar do título acabar")
	_run(probe, 0.2)
	assert_eq(_shots, 1, "o primeiro golpe sai logo depois da espera")
	_run(probe, 29.0 * AudioProbe.INTERVAL_S + 2.0)
	assert_eq(_shots, AudioProbe.COUNT, "exatamente 30 golpes, nenhum a mais")
	assert_eq(probe.marks.size(), AudioProbe.COUNT, "um instante marcado por golpe")
	assert_eq(probe.state, AudioProbe.State.DONE, "pronto 1,0 s depois do último")


func test_the_shots_follow_a_fixed_clock_one_second_apart() -> void:
	var probe: AudioProbe = _new_probe()
	probe.begin()
	_run(probe, AudioProbe.START_DELAY_S + 29.0 * AudioProbe.INTERVAL_S + 1.5)
	assert_eq(probe.shot_times.size(), AudioProbe.COUNT)
	var worst: float = 0.0
	for i: int in range(1, probe.shot_times.size()):
		worst = maxf(worst, absf(probe.shot_times[i] - probe.shot_times[i - 1] - AudioProbe.INTERVAL_S))
	assert_lt(worst, FRAME + 0.0001, "cada golpe sai a 1,0 s do anterior, com erro de no máximo um quadro")
	var drift: float = probe.shot_times[AudioProbe.COUNT - 1] - probe.shot_times[0] - 29.0 * AudioProbe.INTERVAL_S
	assert_lt(absf(drift), FRAME + 0.0001, "o erro não se acumula: o 30º golpe sai a 29,0 s do primeiro")
	assert_eq(probe.late_frames, 0, "quadros normais não atrasam o relógio")


func test_a_long_frame_never_makes_two_shots_together() -> void:
	var probe: AudioProbe = _new_probe()
	probe.begin()
	_run(probe, AudioProbe.START_DELAY_S + 0.1)
	assert_eq(_shots, 1)
	probe._process(3.5)  # o navegador parou o quadro por 3,5 s
	assert_eq(_shots, 2, "um quadro longo toca um golpe só, não vários juntos")
	assert_eq(probe.late_frames, 1, "e conta o atraso")
	probe._process(FRAME)
	assert_eq(_shots, 2, "o quadro seguinte não toca de novo")


func test_the_probe_publishes_when_done_and_says_so() -> void:
	var probe: AudioProbe = _new_probe()
	watch_signals(probe)
	probe.begin()
	_run(probe, AudioProbe.START_DELAY_S + 29.0 * AudioProbe.INTERVAL_S + 1.5)
	assert_signal_emitted(probe, "finished")
	assert_signal_emit_count(probe, "finished", 1)


func test_waits_for_the_samples_to_register() -> void:
	var director: AudioDirector = AudioDirector.new()
	director.web = true
	director.sample_by_default = true  # o padrão do pacote: o manifesto manda (amostras a registrar)
	add_child_autofree(director)
	var pending: int = director.samples_pending()
	assert_gt(pending, 0, "na web simulada, com a amostra ligada, há amostras por registrar")
	var probe: AudioProbe = _new_probe()
	probe.bind(director)
	probe.begin()
	_run(probe, AudioProbe.START_DELAY_S + 3.0)
	assert_eq(_shots, 0, "enquanto faltam amostras por registrar a sonda espera")
	var frames: int = 0
	while director.samples_pending() > 0 and frames < 1000:
		frames += 1
		director._process(FRAME)
	_run(probe, 0.1)
	assert_eq(_shots, 1, "registro pronto: o primeiro golpe sai")


func test_begin_turns_the_master_mute_off() -> void:
	AudioServer.set_bus_mute(0, true)
	var probe: AudioProbe = _new_probe()
	probe.begin()
	assert_false(AudioServer.is_bus_mute(0), "medida muda não mede")


func test_begin_twice_does_nothing() -> void:
	var probe: AudioProbe = _new_probe()
	probe.begin()
	_run(probe, AudioProbe.START_DELAY_S + 0.2)
	probe.begin()
	_run(probe, 0.1)
	assert_eq(_shots, 1, "um segundo begin() não recomeça a contagem")


func test_the_mode_name_follows_the_page_key_of_the_director() -> void:
	var director: AudioDirector = AudioDirector.new()
	add_child_autofree(director)
	var probe: AudioProbe = _new_probe()
	probe.bind(director)
	assert_eq(probe.mode_name(), "padrao")
	director.forced_playback = "stream"
	assert_eq(probe.mode_name(), "stream")
	director.forced_playback = "sample"
	assert_eq(probe.mode_name(), "sample")


func test_the_real_event_plays_the_first_file_with_no_pitch_jitter_in_measurement_mode() -> void:
	var director: AudioDirector = AudioDirector.new()
	add_child_autofree(director)
	var spec: Dictionary = GameData.audio()["events"][String(AudioProbe.EVENT)]
	var files: Array = spec["files"]
	assert_gt(files.size(), 1, "o evento do golpe tem mais de um arquivo (senão o teste não prova nada)")
	assert_gt(float(spec.get("pitch_jitter", 0.0)), 0.0, "e tem variação de tom")
	var probe: AudioProbe = AudioProbe.new()
	probe.js = false
	add_child_autofree(probe)
	probe.bind(director)
	assert_true(director.measurement, "bind() liga o modo de medida")
	var first: String = str(files[0])
	for i: int in 12:
		director._last_start.clear()
		var voice: Node = director.play(AudioProbe.EVENT)
		assert_not_null(voice)
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		assert_eq(player.stream.resource_path, first, "sempre o primeiro arquivo")
		assert_eq(player.pitch_scale, 1.0, "sem variação de tom")
		director.release(voice, 0.01)


func test_without_the_probe_the_director_still_varies_files_and_pitch() -> void:
	var director: AudioDirector = AudioDirector.new()
	add_child_autofree(director)
	assert_false(director.measurement, "o modo de medida nasce desligado")
	var spec: Dictionary = GameData.audio()["events"][String(AudioProbe.EVENT)]
	var seen: Dictionary = {}
	var pitches: Dictionary = {}
	for i: int in 40:
		director._last_start.clear()
		var voice: Node = director.play(AudioProbe.EVENT)
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		seen[player.stream.resource_path] = true
		pitches[snappedf(player.pitch_scale, 0.0001)] = true
		director.release(voice, 0.01)
	assert_gt(seen.size(), 1, "sem a sonda o golpe sorteia entre os arquivos (%d de %d)" % [seen.size(), (spec["files"] as Array).size()])
	assert_gt(pitches.size(), 1, "e varia o tom")


func test_the_volume_key_only_takes_db_values_in_range() -> void:
	assert_eq(AudioProbe.parse_volume("-16"), -16.0)
	assert_eq(AudioProbe.parse_volume(" -3.5 "), -3.5)
	assert_eq(AudioProbe.parse_volume("0"), 0.0)
	assert_true(is_nan(AudioProbe.parse_volume(null)), "sem a chave: nada")
	assert_true(is_nan(AudioProbe.parse_volume("")))
	assert_true(is_nan(AudioProbe.parse_volume("alto")))
	assert_true(is_nan(AudioProbe.parse_volume("-200")), "fora de -80..+6")
	assert_true(is_nan(AudioProbe.parse_volume("20")))
	assert_true(is_nan(AudioProbe.page_volume()), "fora da web a chave nem é lida")


func test_the_measurement_volume_replaces_the_manifest_in_both_modes() -> void:
	var spec: Dictionary = GameData.audio()["events"][String(AudioProbe.EVENT)]
	var manifest_db: float = float(spec["volume_db"])
	var sample_db: float = float(spec["sample_volume_db"])
	assert_ne(manifest_db, -16.0)
	assert_ne(sample_db, -16.0)
	for forced: String in ["stream", "sample"]:
		var director: AudioDirector = AudioDirector.new()
		director.web = true
		director.forced_playback = forced
		add_child_autofree(director)
		director.measurement = true
		# Só monta a voz (sem tocar): na área de trabalho o motor reclama de amostra tocada.
		var stream: AudioStream = director._pick_stream(AudioProbe.EVENT, spec)
		director.measurement_volume_db = -16.0
		var voice: Node = director._build_player(AudioProbe.EVENT, spec, stream, AudioDirector.NOWHERE)
		assert_eq(float(voice.get("volume_db")), -16.0, "%s: o volume pedido vale no lugar do manifesto" % forced)
		voice.free()
		director.measurement_volume_db = NAN
		voice = director._build_player(AudioProbe.EVENT, spec, stream, AudioDirector.NOWHERE)
		var expected: float = sample_db if forced == "sample" else manifest_db
		assert_eq(float(voice.get("volume_db")), expected, "%s: sem o volume pedido vale o manifesto do modo" % forced)
		voice.free()


func test_without_measurement_mode_the_volume_override_does_nothing() -> void:
	var director: AudioDirector = AudioDirector.new()
	add_child_autofree(director)
	director.measurement_volume_db = -16.0  # sem measurement: o jogo normal ignora
	var voice: Node = director.play(AudioProbe.EVENT)
	var spec: Dictionary = GameData.audio()["events"][String(AudioProbe.EVENT)]
	assert_eq(float(voice.get("volume_db")), float(spec["volume_db"]))
	director.release(voice, 0.01)


func test_the_probe_records_the_volume_of_each_voice() -> void:
	var director: AudioDirector = AudioDirector.new()
	add_child_autofree(director)
	var probe: AudioProbe = AudioProbe.new()
	probe.js = false
	add_child_autofree(probe)
	probe.bind(director)
	director.measurement_volume_db = -16.0
	probe.begin()
	probe._process(AudioProbe.START_DELAY_S + 0.1)
	assert_eq(probe.voice_volumes.size(), 1, "um volume registrado por golpe")
	assert_eq(probe.voice_volumes[0], -16.0, "o volume que a voz tinha ao tocar")
	assert_eq(probe.voice_types[0], AudioServer.PLAYBACK_TYPE_DEFAULT, "na área de trabalho o tipo é o padrão")


# ---------------------------------------------------------------- chaves extras (evento, ponto, abaixamento)

func test_the_event_key_only_takes_manifest_style_names() -> void:
	assert_eq(AudioProbe.parse_event("ui_click"), &"ui_click")
	assert_eq(AudioProbe.parse_event(" Enemy_CordaCurta_Telegraph "), &"enemy_cordacurta_telegraph")
	assert_eq(AudioProbe.parse_event(null), &"")
	assert_eq(AudioProbe.parse_event(""), &"")
	assert_eq(AudioProbe.parse_event("../x"), &"", "nada de caminho vindo da página")
	assert_eq(AudioProbe.parse_event("ui click"), &"")
	assert_eq(AudioProbe.parse_event("a".repeat(65)), &"", "tamanho limitado")


func test_the_mode_key_only_accepts_abaixa() -> void:
	assert_true(AudioProbe.parse_mode("abaixa"))
	assert_true(AudioProbe.parse_mode(" Abaixa "))
	assert_false(AudioProbe.parse_mode(null))
	assert_false(AudioProbe.parse_mode("1"))
	assert_false(AudioProbe.parse_mode("duck"))


func test_the_offset_key_takes_two_numbers_in_range() -> void:
	assert_eq(AudioProbe.parse_offset("300,0"), Vector2(300.0, 0.0))
	assert_eq(AudioProbe.parse_offset(" -120 , 40.5 "), Vector2(-120.0, 40.5))
	assert_eq(AudioProbe.parse_offset(null), AudioDirector.NOWHERE)
	assert_eq(AudioProbe.parse_offset("300"), AudioDirector.NOWHERE)
	assert_eq(AudioProbe.parse_offset("1,2,3"), AudioDirector.NOWHERE)
	assert_eq(AudioProbe.parse_offset("a,b"), AudioDirector.NOWHERE)
	assert_eq(AudioProbe.parse_offset("9000,0"), AudioDirector.NOWHERE, "fora de ±4000 px")


func _bound_probe() -> Array:
	var director: AudioDirector = AudioDirector.new()
	add_child_autofree(director)
	var probe: AudioProbe = AudioProbe.new()
	probe.js = false
	add_child_autofree(probe)
	probe.bind(director)
	return [probe, director]


func test_a_known_event_replaces_the_default_and_an_unknown_one_is_ignored() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	assert_eq(probe.event, AudioProbe.EVENT, "sem a chave, o evento de sempre")
	probe.apply_page_keys("ui_click", null, null)
	assert_eq(probe.event, &"ui_click")
	probe.apply_page_keys("nao_existe_este_evento", null, null)
	assert_eq(probe.event, &"ui_click", "evento que não existe: fica o anterior")


func test_a_non_positional_event_plays_with_no_point_and_a_positional_one_at_the_listener() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	var director: AudioDirector = pair[1]
	probe.apply_page_keys("ui_click", null, null)
	assert_false(director.is_positional(&"ui_click"))
	assert_eq(probe.play_point(), AudioDirector.NOWHERE)
	probe.apply_page_keys("enemy_cordacurta_telegraph", null, null)
	assert_true(director.is_positional(&"enemy_cordacurta_telegraph"), "o aviso do Corda-Curta é posicional")
	assert_eq(probe.play_point(), director.listener_point(), "sem ?audio_em=: no ouvinte")
	probe.apply_page_keys("enemy_cordacurta_telegraph", null, "300,0")
	assert_eq(probe.play_point(), director.listener_point() + Vector2(300.0, 0.0))


func test_the_positional_event_really_plays_as_a_2d_player() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	var director: AudioDirector = pair[1]
	probe.apply_page_keys("enemy_cordacurta_telegraph", null, null)
	probe.begin()
	probe._process(AudioProbe.START_DELAY_S + 0.1)
	assert_eq(probe.marks.size(), 1)
	assert_eq(probe.failures, 0, "o aviso tocou")
	var found: Array = director.find_children("*", "AudioStreamPlayer2D", true, false)
	assert_eq(found.size(), 1, "um AudioStreamPlayer2D no ponto")
	director.release(found[0], 0.01)


func test_ui_click_plays_with_the_chosen_event_and_the_measurement_volume() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	var director: AudioDirector = pair[1]
	director.measurement_volume_db = -16.0
	probe.apply_page_keys("ui_click", null, null)
	probe.begin()
	probe._process(AudioProbe.START_DELAY_S + 0.1)
	assert_eq(int(director.play_counts.get(&"ui_click", 0)), 1)
	assert_eq(int(director.play_counts.get(AudioProbe.EVENT, 0)), 0, "o evento de sempre não tocou")
	assert_eq(probe.voice_volumes[0], -16.0)


func test_duck_only_mode_starts_the_music_waits_longer_and_plays_no_sound() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	var director: AudioDirector = pair[1]
	probe.apply_page_keys("hero_special", "abaixa", null)
	assert_true(probe.duck_only)
	assert_eq(probe.measure_name(), "abaixamento")
	probe.begin()
	assert_eq(director.fight_state, &"base", "a música de luta entrou sozinha")
	probe._process(AudioProbe.START_DELAY_S + 0.1)
	assert_eq(probe.marks.size(), 0, "com a música, espera mais que o normal")
	probe._process(AudioProbe.MUSIC_DELAY_S)
	assert_eq(probe.marks.size(), 1)
	assert_eq(probe.voice_types[0], AudioProbe.KIND_DUCK, "o golpe só abaixou, sem voz")
	assert_eq(probe.failures, 0, "abaixar sem som não é falha")
	assert_eq(int(director.play_counts.get(&"hero_special", 0)), 0, "o som da Badalada não tocou")
	for i: int in 30:
		director._process(0.01)
	assert_lt(director.duck_db(), -1.0, "a música e o ambiente abaixaram")


func test_duck_only_with_an_event_that_ducks_nothing_counts_as_a_failure() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	probe.apply_page_keys("ui_click", "abaixa", null)
	probe.begin()
	probe._process(AudioProbe.MUSIC_DELAY_S + 0.1)
	assert_eq(probe.failures, 1, "ui_click não abaixa nada: a página vê a falha")


func test_the_extra_keys_change_nothing_by_default() -> void:
	var pair: Array = _bound_probe()
	var probe: AudioProbe = pair[0]
	assert_eq(probe.event, AudioProbe.EVENT)
	assert_false(probe.duck_only)
	assert_eq(probe.event_offset, AudioDirector.NOWHERE)
	assert_eq(probe.measure_name(), "golpe")
	assert_eq(probe.play_point(), AudioDirector.NOWHERE, "hero_hit_enemy não é posicional")
