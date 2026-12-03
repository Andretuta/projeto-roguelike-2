class_name AudioBuses
extends RefCounted
## Os barramentos de áudio do jogo, montados a partir do bloco "buses" de
## assets/data/audio_events.json (design/direcao-de-audio.md, seção 2). Montar em código, pelo
## mesmo dado, evita um default_bus_layout.tres que pudesse sair diferente do manifesto.
##
## Ordem de montagem: Master (limitador no fim, teto em "limiter_ceiling_db"); Music e Ambience
## abaixam por código (AudioDirector, bloco "web_audio.duck_by_code"), não por compressor com
## sidechain: no navegador os efeitos curtos tocam como amostra e não passam pelo barramento SFX,
## então o compressor não os ouviria (decisão do [2] Diretor de Áudio, 01/12/2026; a versão antiga
## está em src/audio/antigo/audio_buses_antes_da_web_2026-12-01.gd.txt). Warnings vai para o SFX,
## não direto ao Master, e nunca leva efeito nem abaixamento; UI fica fora.
##
## NUNCA criar barramento com AudioServer.add_bus(): na exportação web (Godot 4.7.2) o espelho de
## barramentos que serve a voz de amostra (GodotAudio.Bus, em library_godot_audio.js) trata
## add_bus(-1) com um índice errado e embaralha a ordem; com os envios do manifesto o som de amostra
## entra num ciclo, que o navegador cala, e o Master deixa de ligar ao destino: nenhum efeito em
## amostra é ouvido (medida do Release Manager, 01/12/2026: 0 de 30 golpes). Daqui os barramentos
## nascem num AudioServer.bus_count só, que o espelho cria em ordem. tools/audio/sim_barramentos_web.py
## refaz a prova sobre o index.js de uma exportação. Cópia antiga (com add_bus): src/audio/antigo/.
##
## Chamar de novo é seguro: um barramento que já existe não é refeito.


## Monta os barramentos que faltam e acerta volume e envio de cada um. Devolve quantos criou.
static func build(cfg: Dictionary) -> int:
	var buses: Dictionary = cfg.get("buses", {})
	var missing: Array[String] = []
	for bus_name: String in buses:
		if bus_name != "Master" and AudioServer.get_bus_index(bus_name) == -1:
			missing.append(bus_name)
	var created: int = missing.size()
	if created > 0:
		var first: int = AudioServer.bus_count
		AudioServer.bus_count = first + created
		for i: int in created:
			AudioServer.set_bus_name(first + i, missing[i])
	for bus_name: String in buses:
		var index: int = AudioServer.get_bus_index(bus_name)
		var spec: Dictionary = buses[bus_name]
		AudioServer.set_bus_volume_db(index, GameData.num(spec, "volume_db", 0.0))
		if spec.has("send"):
			AudioServer.set_bus_send(index, StringName(str(spec["send"])))
	_limit_master(buses.get("Master", {}))
	return created


# Limitador no fim do Master: nenhum pico passa do teto.
static func _limit_master(spec: Dictionary) -> void:
	var master: int = AudioServer.get_bus_index("Master")
	for i: int in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter:
			return
	var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = GameData.num(spec, "limiter_ceiling_db", -1.0)
	AudioServer.add_bus_effect(master, limiter)
