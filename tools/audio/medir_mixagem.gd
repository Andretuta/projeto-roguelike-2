extends SceneTree
## Mede a mixagem de verdade, sem ouvir: põe um AudioEffectCapture no fim de cada barramento e
## lê o nível (RMS e pico, em dBFS) enquanto o AudioDirector toca. Mostra o que o ouvido não
## confere sozinho: o quanto a música abaixa quando um efeito toca (alvo do Diretor de Áudio:
## uns 4 dB), se o Warnings passa sem mudar, se o limitador segura o Master em -1 dB e se o
## volume das camadas da música muda ao vivo.
##
## É medida, não ouvido: o nível de cada trecho de música muda com o ponto do laço, então os
## números valem por ordem de grandeza (1 a 2 dB de folga). Quem decide se a mistura soa bem é
## quem ouve.
##
## Rodar, na raiz do projeto (sem janela; o motor usa o driver de áudio Dummy, que mixa de
## verdade em tempo real, sem tocar em placa de som):
##   godot --headless --path . -s res://tools/audio/medir_mixagem.gd
## Leva uns 15 s.

var _caps: Dictionary = {}
var _director: AudioDirector = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	AudioBuses.build(GameData.audio())
	for bus_name: String in ["Master", "Music", "SFX", "Warnings", "Ambience", "UI"]:
		var capture: AudioEffectCapture = AudioEffectCapture.new()
		capture.buffer_length = 0.25
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus_name), capture)
		_caps[bus_name] = capture
	_director = AudioDirector.new()
	_director.measurement = true  # arquivo e tom fixos: sem sorteio entre as rodadas (o item 4 comparava dois sorteios)
	root.add_child(_director)
	print("Mixagem medida (driver %s, %d Hz)" % [AudioServer.get_driver_name(), int(AudioServer.get_mix_rate())])
	# 1. música de luta, só a camada base
	_director._fight_enter()
	await create_timer(2.0).timeout
	var alone: Dictionary = await _measure("Music", 1.0)
	print("1. música (só a base): %s" % _show(alone))
	# 2. a camada de tensão ligada ao vivo
	_director._set_layer(0.0, 1)
	var both: Dictionary = await _measure("Music", 1.0)
	print("2. música com a tensão ligada ao vivo: %s (%+.1f dB)" % [_show(both), float(both["rms_db"]) - float(alone["rms_db"])])
	_director._set_layer(-80.0, 1)
	# 3. abaixamento: o mesmo trecho da música com a Badalada (o efeito mais forte) tocando
	_director._fight_enter()
	await create_timer(1.8).timeout
	_director.play(&"hero_special")
	# desde 01/12/2026 o abaixamento é por código (volume do barramento, depois dos efeitos): o capture do Music não o vê,
	# então lê-se o desvio do próprio AudioDirector e o volume real do barramento
	await create_timer(0.1).timeout
	var duck_now: float = _director.duck_db()
	var bus_now: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	print("3. Badalada tocando: música abaixada %.1f dB por código (volume do barramento %.1f dB; alvo -4,5 dB)" % [duck_now, bus_now])
	# 4. o Warnings passa igual com e sem música
	await create_timer(2.5).timeout
	_director.play(&"enemy_cordacurta_telegraph", Vector2(960.0, 540.0))
	var with_music: Dictionary = await _measure("Warnings", 0.6)
	_director._fight_to(&"hero_defeated", &"off")
	await create_timer(1.0).timeout
	_director.play(&"enemy_cordacurta_telegraph", Vector2(960.0, 540.0))
	var without_music: Dictionary = await _measure("Warnings", 0.6)
	# o critério é o PICO: o rms depende de onde a janela de 0,6 s cai sobre o aviso e variou até 0,7 dB com arquivo e tom fixos
	print("4. Warnings com música: %s; sem música: %s (diferença de pico %+.1f dB, de rms %+.1f dB; o pico tem de dar 0)" % [
			_show(with_music), _show(without_music), float(with_music["peak_db"]) - float(without_music["peak_db"]),
			float(with_music["rms_db"]) - float(without_music["rms_db"])])
	# 5. tudo junto no Master: o limitador segura em -1 dB
	_director._fight_enter()
	_director._set_layer(0.0, 1)
	_director.flush()
	await create_timer(0.5).timeout
	for round_index: int in 6:
		_director.play(&"hero_special")
		_director.play(&"hero_hit_enemy_heavy")
		_director.play(&"enemy_cordacurta_telegraph", Vector2(960.0, 540.0))
		_director.play(&"enemy_cordacurta_death", Vector2(960.0, 540.0))
		_director.play(&"hero_hurt")
		_director._last_start.clear()
	var master: Dictionary = await _measure("Master", 1.5)
	print("5. tudo junto no Master: %s (o teto é -1,0 dB)" % _show(master))
	_director.free()
	quit()


func _measure(bus_name: String, seconds: float) -> Dictionary:
	var capture: AudioEffectCapture = _caps[bus_name]
	capture.clear_buffer()
	var sum: float = 0.0
	var count: int = 0
	var peak: float = 0.0
	var end_ms: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		await process_frame
		var available: int = capture.get_frames_available()
		if available > 0:
			for frame: Vector2 in capture.get_buffer(available):
				sum += (frame.x * frame.x + frame.y * frame.y) * 0.5
				peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
				count += 1
	var rms: float = sqrt(sum / maxf(float(count), 1.0))
	return {"rms_db": linear_to_db(maxf(rms, 0.000000001)), "peak_db": linear_to_db(maxf(peak, 0.000000001))}


func _show(measure: Dictionary) -> String:
	return "rms %.1f dB, pico %.1f dB" % [float(measure["rms_db"]), float(measure["peak_db"])]
