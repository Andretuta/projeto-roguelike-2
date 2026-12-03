extends SceneTree
## Conferência sem janela do áudio (lote 1b): o manifesto assets/data/audio_events.json do
## [2] Diretor de Áudio contra os arquivos e contra o jogo, e a ligação entre os sinais do jogo e
## os eventos de som (src/audio/audio_director.gd). Não ouve nada: confere dados, barramentos,
## que cada acontecimento do jogo dispara o evento certo e que os tempos dos anúncios do jogo
## batem com o tempo do som (o clique da trava, o "tum" do surgimento).
##
## Se uma conferência de TEMPO falhar, quem mudou o número (telegraph, aim_lock, warning) tem de
## avisar o [2] Diretor de Áudio: o som foi feito para aquele tempo e precisa ser refeito.
##
## Rodar, na raiz do projeto:
##   godot --headless --path . -s res://tests/smoke/audio_check.gd
## Sai com 0 se tudo passou e com 1 se algo falhou.

const STEP: float = 1.0 / 120.0
const ROOM_SCENE: String = "res://scenes/rooms/combat_room.tscn"
const SALAO_ID: String = "salao_andar_1"
const CASA_ID: String = "casa_pesos_1"
const DUMMY_HEALTH: float = 100000.0
## Quantas conferências este arquivo faz. Atualize ao acrescentar ou tirar uma.
const EXPECTED_CHECKS: int = 106
## Quanto o tempo do jogo pode diferir do tempo do som, em s (um quadro de simulação é 0,008 s).
const SYNC_TOLERANCE: float = 0.02
const TEST_ROOM: Dictionary = {
	"size_u": [20, 12],
	"hero_start": [10, 6],
	"attack_tokens": {"melee": 2, "ranged": 1},
	"token_rest": 0.0,
	"waves": [],
}
const WARN_DIRECTOR: String = "AVISE O DIRETOR DE ÁUDIO: "


class FakeInput extends HeroInputSource:
	var next: HeroInput = HeroInput.new()

	func read(_hero: Hero) -> HeroInput:
		var current: HeroInput = next
		next = HeroInput.new()
		next.move = current.move
		next.aim = current.aim
		next.attack_held = current.attack_held
		return current

	func cursor_ground_offset(_hero: Hero) -> Vector2:
		return Vector2.INF


var _failures: int = 0
var _passed: int = 0
var _cfg: Dictionary = {}
var _enemies_cfg: Dictionary = {}
var _room: CombatRoom = null
var _input: FakeInput = null
var _director: AudioDirector = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_cfg = GameData.audio()
	_enemies_cfg = GameData.load_json(GameData.ENEMIES_PATH)
	# Os bonecos de teste nascem com espera de 9999 s (ficam parados); a rede de segurança do nascimento (spawn_failsafe_seconds, 5 s)
	# os acordaria e eles bateriam no herói. Só neste processo de teste ela fica desligada.
	GameData._read(GameData.ENEMIES_PATH)["spawn_failsafe_seconds"] = 0.0
	_check_manifest()
	_check_buses()
	_check_web_audio()
	_check_timing_data()
	_check_hero_events()
	_check_telegraph_flow()
	_check_ranged_flow()
	_check_cancel_and_death()
	_check_hero_death()
	_check_time_stop()
	_check_vigia()
	await _check_waves_music_and_elevator()
	_check_ambience(SALAO_ID)
	_check_ambience(CASA_ID)
	await _check_music_timeline()
	await _check_ascent_audio()
	_cleanup()
	var complete: bool = _passed + _failures == EXPECTED_CHECKS
	var passed: bool = _failures == 0 and complete
	print("audio_check: %s (%d de %d conferências feitas, %d falhas)" % [
			"PASSOU" if passed else "FALHOU", _passed + _failures, EXPECTED_CHECKS, _failures])
	quit(0 if passed else 1)


func _expect(condition: bool, label: String, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("  ok    %s %s" % [label, detail])
	else:
		_failures += 1
		print("  FALHA %s %s" % [label, detail])


func _near(a: float, b: float, tolerance: float) -> bool:
	return absf(a - b) <= tolerance


func _events() -> Dictionary:
	return _cfg.get("events", {})


func _count(event: String) -> int:
	return int(_director.play_counts.get(StringName(event), 0))


# ---------------------------------------------------------------- dados

func _check_manifest() -> void:
	print("Manifesto de eventos (assets/data/audio_events.json)")
	var events: Dictionary = _events()
	var buses: Dictionary = _cfg.get("buses", {})
	var missing: Array[String] = []
	var no_bus: Array[String] = []
	var no_distance: Array[String] = []
	var loud: Array[String] = []
	var no_loop: Array[String] = []
	for name: Variant in events:
		var spec: Dictionary = events[name]
		var files: Array = spec.get("files", [])
		if files.is_empty():
			missing.append("%s (sem arquivos)" % name)
		for path: Variant in files:
			var stream: AudioStream = load(str(path)) as AudioStream if ResourceLoader.exists(str(path)) else null
			if stream == null:
				missing.append(str(path))
			elif bool(spec.get("loop", false)) and "loop" in stream and not bool(stream.get("loop")):
				no_loop.append(str(path))
		if not buses.has(str(spec.get("bus", ""))):
			no_bus.append(str(name))
		if bool(spec.get("positional", false)) and not spec.has("max_distance_px"):
			no_distance.append(str(name))
		if GameData.num(spec, "volume_db", 0.0) > 0.0 and name != "elevator_ascent":
			loud.append(str(name))
	_expect(missing.is_empty(), "todo arquivo de som do manifesto existe e foi importado (%d eventos)" % events.size(),
			str(missing))
	_expect(no_bus.is_empty(), "todo evento usa um barramento que existe", str(no_bus))
	_expect(no_distance.is_empty(), "todo evento posicional tem distância máxima", str(no_distance))
	_expect(loud.is_empty(), "nenhum evento passa de 0 dB (só a subida, que vai num barramento de -12 dB)", str(loud))
	_expect(no_loop.is_empty(), "os laços do manifesto têm o laço ligado no import", str(no_loop))
	var timed: Array[String] = []
	for name: Variant in events:
		var spec: Dictionary = events[name]
		if str(spec.get("bus", "")) == "Warnings" and str(name).ends_with("_telegraph") \
				and GameData.num(spec, "pitch_jitter", 0.0) != 0.0:
			timed.append(str(name))
	_expect(timed.is_empty(), "anúncios de golpe não têm variação de tom (mudaria o tempo)", str(timed))
	var keys: Dictionary = _cfg.get("enemy_keys", {})
	var broken: Array[String] = []
	var known: Dictionary = _enemies_cfg["enemies"]
	for id: Variant in keys:
		if str(id).begins_with("_"):
			continue
		if not known.has(id):
			broken.append("inimigo %s não existe" % id)
		if not events.has("enemy_%s_telegraph" % keys[id]) or not events.has("enemy_%s_death" % keys[id]):
			broken.append("faltam eventos de %s" % id)
	_expect(broken.is_empty(), "enemy_keys liga cada inimigo aos eventos dele", str(broken))
	# Web (design/direcao-de-audio.md, seção 10): todo evento diz como toca; laço e ambiente são
	# stream; todo evento em amostra traz sample_volume_db = volume + barramento + folga.
	var web_cfg: Dictionary = _cfg.get("web_audio", {})
	var ignored: Dictionary = web_cfg.get("bus_ignorado_no_sample_db", {})
	var headroom: Dictionary = web_cfg.get("headroom_db", {})
	var no_playback: Array[String] = []
	var wrong_volume: Array[String] = []
	var loop_samples: Array[String] = []
	for name: Variant in events:
		var spec: Dictionary = events[name]
		var mode: String = str(spec.get("playback", ""))
		if mode != "sample" and mode != "stream":
			no_playback.append(str(name))
		if mode == "sample" and (bool(spec.get("loop", false)) or str(spec.get("bus", "")) == "Ambience"):
			loop_samples.append(str(name))
		if mode != "sample":
			continue
		var bus: String = str(spec.get("bus", ""))
		var expected: float = GameData.num(spec, "volume_db") + GameData.num(ignored, bus) + GameData.num(headroom, bus)
		if not spec.has("sample_volume_db") or not _near(GameData.num(spec, "sample_volume_db"), expected, 0.05):
			wrong_volume.append("%s (%s, esperado %.1f)" % [name, str(spec.get("sample_volume_db", "faltando")), expected])
	_expect(no_playback.is_empty() and loop_samples.is_empty(),
			"todo evento diz como toca (sample ou stream); laço e ambiente são stream",
			str(no_playback + loop_samples))
	_expect(wrong_volume.is_empty(), "todo evento em amostra tem sample_volume_db = volume + barramento + folga",
			str(wrong_volume))


func _check_buses() -> void:
	print("Barramentos (design/direcao-de-audio.md, seção 2)")
	_new_director()
	var wanted: Array[String] = ["Master", "Music", "Ambience", "SFX", "Warnings", "UI"]
	var all_there: bool = true
	for name: String in wanted:
		if AudioServer.get_bus_index(name) == -1:
			all_there = false
	_expect(all_there, "os 6 barramentos existem")
	var order: Array[String] = []
	for i: int in AudioServer.bus_count:
		order.append(str(AudioServer.get_bus_name(i)))
	_expect(order == wanted, "os barramentos nascem na ordem do manifesto (o espelho da web depende da ordem)", str(order))
	var warnings: int = AudioServer.get_bus_index("Warnings")
	_expect(AudioServer.get_bus_send(warnings) == &"SFX" and AudioServer.get_bus_effect_count(warnings) == 0,
			"Warnings vai para o SFX e nunca leva efeito (nem abaixamento, nem filtro)")
	# O abaixamento é por código (AudioDirector, "web_audio.duck_by_code"): sem compressor com
	# sidechain, que não ouviria os efeitos em amostra da web. Music e Ambience ficam sem efeito
	# (o único efeito permitido neles é o passa-baixas da Hora Parada, desligado fora da parada).
	var plain: bool = true
	for name: String in ["Music", "Ambience"]:
		var bus: int = AudioServer.get_bus_index(name)
		for i: int in AudioServer.get_bus_effect_count(bus):
			plain = plain and AudioServer.get_bus_effect(bus, i) is AudioEffectLowPassFilter
	_expect(plain, "Music e Ambience não levam compressor: o abaixamento é por código")
	var untouched: bool = AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")) == 0 \
			and AudioServer.get_bus_effect_count(AudioServer.get_bus_index("UI")) == 0
	_expect(untouched, "SFX e UI não levam efeito")
	var master: int = AudioServer.get_bus_index("Master")
	var limiter: AudioEffectHardLimiter = null
	for i: int in AudioServer.get_bus_effect_count(master):
		if AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter:
			limiter = AudioServer.get_bus_effect(master, i)
	_expect(limiter != null and _near(limiter.ceiling_db, -1.0, 0.01), "o Master termina num limitador de -1 dB")
	var before: int = AudioServer.get_bus_effect_count(master) + AudioServer.bus_count
	AudioBuses.build(_cfg)
	_expect(AudioServer.get_bus_effect_count(master) + AudioServer.bus_count == before,
			"montar os barramentos de novo não duplica nada")
	_expect(_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), -10.0, 0.01)
			and _near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience")), -12.0, 0.01),
			"Music em -10 dB e Ambience em -12 dB")


# ---------------------------------------------------------------- web

# Diretor de áudio que se comporta como na exportação para o navegador (web = true antes de entrar
# na árvore). Na área de trabalho o motor avisa que o driver não toca amostra, a cada voz de
# amostra, e toca como stream: o que se confere aqui é o que o jogo PEDE ao motor.
func _new_web_director(forced: String = "", by_manifest: bool = true) -> void:
	if _director != null and is_instance_valid(_director):
		_director.free()
	_director = AudioDirector.new()
	_director.web = true
	_director.forced_playback = forced
	# Padrão do pacote (decisão do chefe, 01/12/2026): o campo "playback" do manifesto manda (efeitos
	# curtos em amostra). by_manifest = false liga o interruptor de código (tudo stream).
	_director.sample_by_default = by_manifest
	root.add_child(_director)


func _bus_db(name: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(name))


func _check_web_audio() -> void:
	print("Web: amostra e stream por evento, ?audio=, teto de vozes, pré-registro, abaixamento por código")
	print("  (os avisos de driver sem amostra deste bloco são esperados: ele simula a web)")
	var events: Dictionary = _events()
	var hit: Dictionary = events["hero_hit_enemy"]
	var warning: Dictionary = events["enemy_cordacurta_telegraph"]
	var sample_type: int = AudioServer.PLAYBACK_TYPE_SAMPLE
	var stream_type: int = AudioServer.PLAYBACK_TYPE_STREAM
	# Cada evento toca no modo do manifesto, com o volume certo para o modo.
	_new_web_director("", true)
	var voice: Node = _director.play(&"hero_hit_enemy")
	_expect(voice != null and int(voice.get("playback_type")) == sample_type
			and _near(float(voice.get("volume_db")), GameData.num(hit, "sample_volume_db"), 0.001),
			"web: o acerto do herói toca como amostra, com o sample_volume_db do manifesto",
			"(%.1f dB)" % float(voice.get("volume_db")) if voice != null else "(nada tocou)")
	var alert: Node = _director.play(&"enemy_cordacurta_telegraph", Vector2(100.0, 100.0))
	_expect(alert is AudioStreamPlayer2D and int(alert.get("playback_type")) == sample_type
			and _near(float(alert.get("volume_db")), GameData.num(warning, "sample_volume_db"), 0.001),
			"web: o aviso de perigo (posicional) toca como amostra, sem perder nível")
	var loop: Node = _director.start_loop(&"amb_room_base", null, AudioDirector.NOWHERE, 0.0, false)
	_expect(loop != null and int(loop.get("playback_type")) == stream_type
			and _near(float(loop.get("volume_db")), GameData.num(events["amb_room_base"], "volume_db"), 0.001),
			"web: o laço de ambiente toca como stream, com o volume_db do manifesto")
	_new_director()
	voice = _director.play(&"hero_hit_enemy")
	_expect(voice != null and int(voice.get("playback_type")) == AudioServer.PLAYBACK_TYPE_DEFAULT
			and _near(float(voice.get("volume_db")), GameData.num(hit, "volume_db"), 0.001),
			"fora da web nada muda: tipo padrão e volume_db do manifesto")
	# Padrão do pacote web (decisão do chefe, 01/12/2026): sem chave na página, cada evento toca no modo
	# do manifesto (efeitos curtos em amostra; música, ambiente e laços em stream), e as amostras vão
	# para a fila de registro.
	_new_web_director()
	var wrong_mode: Array[String] = []
	var samples_seen: int = 0
	var streams_seen: int = 0
	for name: Variant in events:
		var spec_of: Dictionary = events[name]
		var mode_now: String = _director._mode_of(spec_of)
		if mode_now != str(spec_of.get("playback", "stream")):
			wrong_mode.append(str(name))
		if mode_now == "sample":
			samples_seen += 1
		else:
			streams_seen += 1
	voice = _director.play(&"hero_hit_enemy")
	_expect(wrong_mode.is_empty() and samples_seen > 0 and streams_seen > 0 and voice != null
			and int(voice.get("playback_type")) == sample_type
			and _near(float(voice.get("volume_db")), GameData.num(hit, "sample_volume_db"), 0.001),
			"padrão do pacote web: cada evento toca no modo do manifesto; o golpe é amostra com o sample_volume_db",
			"(%d amostra, %d stream, fora do manifesto: %s)" % [samples_seen, streams_seen, str(wrong_mode)])
	_expect(_director.samples_pending() > 0, "padrão do pacote web: os arquivos das amostras esperam o pré-registro")
	# Interruptor de código: sample_by_default falso leva tudo a stream, nada a registrar.
	_new_web_director("", false)
	var any_sample: Array[String] = []
	for name: Variant in events:
		if _director._mode_of(events[name]) == "sample":
			any_sample.append(str(name))
	_expect(any_sample.is_empty() and _director.samples_pending() == 0,
			"sample_by_default falso: nenhum evento toca como amostra e nada a registrar", str(any_sample))
	# Chave de teste ?audio= (e saída de emergência: ?audio=stream volta tudo a stream sem novo pacote).
	_new_web_director("stream")
	voice = _director.play(&"hero_hit_enemy")
	_expect(voice != null and int(voice.get("playback_type")) == stream_type
			and _near(float(voice.get("volume_db")), GameData.num(hit, "volume_db"), 0.001),
			"?audio=stream (saída de emergência): o efeito curto toca como stream, com o volume_db")
	_new_web_director("sample")
	voice = _director.start_loop(&"elevator_ascent", null, AudioDirector.NOWHERE, 0.0, false)
	var click: Node = _director.play(&"ui_click")
	_expect(voice != null and int(voice.get("playback_type")) == stream_type and click != null
			and int(click.get("playback_type")) == sample_type,
			"?audio=sample: o efeito curto vai para amostra e o laço continua em stream")
	_expect(AudioDirector.parse_audio_key("Sample") == "sample" and AudioDirector.parse_audio_key(" stream ") == "stream"
			and AudioDirector.parse_audio_key(null) == "" and AudioDirector.parse_audio_key("outro") == "",
			"a chave ?audio= só aceita stream ou sample")
	# Teto de vozes de amostra: a mais velha sai, e um aviso de perigo nunca é a escolhida.
	_new_web_director("", true)
	var limit: int = int(GameData.num(_cfg.get("web_audio", {}), "max_vozes_amostra_total", 16.0))
	var danger: Node = _director.play(&"enemy_cordacurta_telegraph")
	var names: Array[String] = []
	for name: Variant in events:
		var spec: Dictionary = events[name]
		if str(spec.get("playback", "")) == "sample" and str(spec.get("bus", "")) != "Warnings" \
				and not bool(spec.get("loop", false)):
			names.append(str(name))
	names.sort()
	var oldest: Node = null
	for i: int in limit + 8:
		var played: Node = _director.play(StringName(names[i]))
		if oldest == null:
			oldest = played
	_expect(_director.sample_voice_count() == limit and oldest != null
			and (not is_instance_valid(oldest) or oldest.is_queued_for_deletion()),
			"teto de %d vozes de amostra: a mais velha sai" % limit, "(%d vozes)" % _director.sample_voice_count())
	_expect(is_instance_valid(danger) and not danger.is_queued_for_deletion(),
			"o aviso de perigo não é a voz que sai no teto")
	var plain: Node = _director.play(&"ui_click")
	_director.release(plain)
	_expect(plain != null and plain.is_queued_for_deletion(),
			"voz de amostra liberada para na hora (sem depender de fade de volume)")
	# Pré-registro: um arquivo por quadro, na tela de título.
	var files: Dictionary = {}
	for name: Variant in events:
		var spec: Dictionary = events[name]
		if str(spec.get("playback", "")) == "sample":
			for path: Variant in spec.get("files", []):
				files[str(path)] = true
	_new_web_director("", true)
	var pending: int = _director.samples_pending()
	var frames: int = 0
	while _director.samples_pending() > 0 and frames < 1000:
		frames += 1
		_director._process(1.0 / 60.0)
	_expect(pending == files.size() and frames == pending,
			"web: os %d arquivos de amostra se registram um por quadro" % files.size(),
			"(%d em %d quadros)" % [pending, frames])
	_new_director()
	_expect(_director.samples_pending() == 0, "fora da web nada fica para registrar")
	# Abaixamento por código (vale também fora da web): rampa no volume de Music e Ambience.
	var duck: Dictionary = (_cfg.get("web_audio", {}) as Dictionary).get("duck_by_code", {})
	var table: Dictionary = duck.get("eventos", {})
	var special_db: float = GameData.num(table, "hero_special")
	var hit_db: float = GameData.num(table, "hero_hit_enemy")
	var base_music: float = _bus_db("Music")
	var base_ambience: float = _bus_db("Ambience")
	var base_sfx: float = _bus_db("SFX")
	_director.play(&"hero_special")
	_director._process(0.01)
	var half: float = _director.duck_db()
	_director._process(0.01)
	_expect(half < -1.0 and half > special_db + 0.5 and _near(_director.duck_db(), special_db, 0.01)
			and _near(_bus_db("Music"), base_music + special_db, 0.01)
			and _near(_bus_db("Ambience"), base_ambience + special_db, 0.01)
			and _near(_bus_db("SFX"), base_sfx, 0.001),
			"a Badalada abaixa Music e Ambience em %.1f dB em 0,02 s e não mexe no SFX" % special_db,
			"(%.1f dB a meio caminho)" % half)
	_director.play(&"hero_hit_enemy")
	_director._process(0.01)
	_expect(_near(_director.duck_db(), special_db, 0.01) and hit_db > special_db,
			"vale o maior abaixamento, não a soma (%.1f e %.1f dB)" % [special_db, hit_db])
	for i: int in 30:
		_director._process(0.01)
	var rising: float = _director.duck_db()
	for i: int in 60:
		_director._process(0.01)
	_expect(rising > special_db + 0.4 and rising < -0.5 and _near(_director.duck_db(), 0.0, 0.001)
			and _near(_bus_db("Music"), base_music, 0.001) and _near(_bus_db("Ambience"), base_ambience, 0.001),
			"depois de 0,25 s a música sobe e logo volta ao volume de base", "(%.1f dB aos 0,3 s)" % rising)
	# Atraso do navegador nos avisos em amostra (0,0 até a medida; o gancho já existe).
	_new_web_director("", true)
	_director._web_cfg = (_director._web_cfg as Dictionary).duplicate()
	_expect(_near(_director._start_offset(warning), 0.0, 0.0001), "latency_comp_s está em 0,0 até a medida do navegador")
	_director._web_cfg["latency_comp_s"] = 0.04
	_expect(_near(_director._start_offset(warning), 0.04, 0.0001) and _near(_director._start_offset(hit), 0.0, 0.0001),
			"só os avisos em amostra começam adiantados por latency_comp_s")


# O som do anúncio é feito para o tempo do anúncio: os números do jogo têm de bater com os do
# manifesto e com o tamanho do arquivo.
func _check_timing_data() -> void:
	print("Tempos dos anúncios: jogo contra som")
	var events: Dictionary = _events()
	var enemies: Dictionary = _enemies_cfg["enemies"]
	var checked: int = 0
	for name: Variant in events:
		var spec: Dictionary = events[name]
		if not spec.has("sync_check"):
			continue
		var sync: Dictionary = spec["sync_check"]
		var files: Array = spec.get("files", [])
		var stream: AudioStream = load(str(files[0])) as AudioStream
		var length: float = stream.get_length() if stream != null else -1.0
		if sync.has("enemy"):
			var enemy: Dictionary = enemies[str(sync["enemy"])]
			var telegraph: float = GameData.num(enemy, "telegraph")
			var lock_click: float = telegraph - GameData.num(enemy, "aim_lock")
			_expect(_near(telegraph, GameData.num(sync, "duration_s"), 0.0001)
					and _near(lock_click, GameData.num(sync, "lock_click_s"), 0.0001),
					"%s: anúncio de %s s e trava em %s s no jogo, igual ao som" % [name, telegraph, lock_click],
					WARN_DIRECTOR + "o tempo do anúncio de %s mudou (jogo %.2f s com trava em %.2f s; som %.2f s com clique em %.2f s)" % [
							sync["enemy"], telegraph, lock_click, GameData.num(sync, "duration_s"),
							GameData.num(sync, "lock_click_s")])
			_expect(_near(length, telegraph, 0.06), "%s: o arquivo dura quase o anúncio" % name,
					"(arquivo %.3f s, anúncio %.2f s)" % [length, telegraph])
		else:
			var warning: float = GameData.num(GameData.load_json(GameData.ROOMS_PATH).get("defaults", {}).get("spawn", {}), "warning", 0.8)
			_expect(_near(warning, GameData.num(sync, "thump_s"), 0.0001),
					"%s: o 'tum' do surgimento cai em %s s, igual ao aviso do jogo" % [name, warning],
					WARN_DIRECTOR + "o aviso de surgimento mudou para %.2f s; o som tem o 'tum' em %.2f s" % [
							warning, GameData.num(sync, "thump_s")])
			_expect(length >= warning - 0.001, "%s: o arquivo cobre o aviso inteiro" % name,
					"(arquivo %.3f s, aviso %.2f s)" % [length, warning])
		checked += 1
	_expect(checked == 3, "os 3 anúncios do manifesto têm conferência de tempo", "(%d)" % checked)


# ---------------------------------------------------------------- jogo -> som

func _check_hero_events() -> void:
	print("Herói: golpes, Badalada, esquiva, dano")
	_start(TEST_ROOM)
	var hero: Hero = _make_dummy_hero()
	var dummy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.2, 0.0), DUMMY_HEALTH, 9999.0)
	_input.next.aim = Vector2.RIGHT
	_input.next.attack_held = true
	# O golpe seguinte começa no mesmo passo em que o anterior acaba (o herói não sai de ATTACK entre
	# eles), então o fim do combo não se vê pela saída de ATTACK: solta-se o botão quando o 3º golpe
	# começa e espera-se ele acabar.
	var started: Array[int] = [0]
	hero.attack_started.connect(func(_index: int) -> void: started[0] += 1)
	var guard: int = 0
	while guard < 2000:
		guard += 1
		_room.world.step(STEP)
		if started[0] >= 3:
			_input.next.attack_held = false
			if hero.state != Hero.State.ATTACK:
				break
	_input.next.attack_held = false
	_expect(_count("hero_attack_light") == 2 and _count("hero_attack_heavy") == 1,
			"combo de 3 golpes: 2 leves e 1 forte", "(%d e %d)" % [_count("hero_attack_light"), _count("hero_attack_heavy")])
	_expect(_count("hero_hit_enemy") >= 1 and _count("hero_hit_enemy_heavy") >= 1,
			"acertos: o comum e o pesado (golpe 3)", "(%d e %d)" % [_count("hero_hit_enemy"), _count("hero_hit_enemy_heavy")])
	_expect(dummy.health < DUMMY_HEALTH, "o inimigo de teste apanhou de verdade")
	_advance(1.0)
	_input.next.special_pressed = true
	_advance(0.7)
	_expect(_count("hero_special") == 1, "a Badalada toca ao começar")
	_expect(_count("hero_special_ready") == 0, "a Badalada pronta não toca durante a recarga")
	_advance(4.0)
	_expect(_count("hero_special_ready") == 1, "a Badalada pronta toca uma vez quando a recarga acaba")
	_input.next.move = Vector2.RIGHT
	_input.next.dodge_pressed = true
	_advance(0.3)
	_expect(_count("hero_dodge") == 1, "a esquiva toca ao começar")
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = hero.ground_pos
	blow.reach = 3.0
	blow.damage = 5.0
	_advance(0.5)
	hero.take_hit(blow)
	hero.take_hit(blow)
	_expect(_count("hero_hurt") == 1, "sofrer dano toca uma vez (o golpe seguinte, durante a invencibilidade, não)", "(%d)" % _count("hero_hurt"))


func _check_telegraph_flow() -> void:
	print("Corda-Curta: anúncio, trava, golpe (tempo do jogo contra o som)")
	_start(TEST_ROOM)
	var hero: Hero = _make_dummy_hero()
	var enemy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), DUMMY_HEALTH, 0.0)
	var marks: Dictionary = {"start": -1.0, "lock": -1.0, "strike": -1.0}
	enemy.telegraph_started.connect(func() -> void: marks["start"] = _room.world.sim_time)
	enemy.aim_locked.connect(func() -> void: marks["lock"] = _room.world.sim_time)
	enemy.struck.connect(func() -> void: marks["strike"] = _room.world.sim_time)
	var in_flight: int = 0
	var guard: int = 0
	while float(marks["strike"]) < 0.0 and guard < 600:
		guard += 1
		_room.world.step(STEP)
		if float(marks["start"]) >= 0.0 and float(marks["lock"]) < 0.0:
			in_flight = maxi(in_flight, _director.active_telegraphs())
	var sync: Dictionary = (_events()["enemy_cordacurta_telegraph"] as Dictionary)["sync_check"]
	var lock: float = float(marks["lock"]) - float(marks["start"])
	var strike: float = float(marks["strike"]) - float(marks["start"])
	_expect(_count("enemy_cordacurta_telegraph") == 1 and in_flight == 1, "o anúncio toca ao começar e fica ativo até o golpe")
	_expect(_near(lock, GameData.num(sync, "lock_click_s"), SYNC_TOLERANCE),
			"a direção trava no tempo do clique do som", WARN_DIRECTOR + "trava em %.3f s; o clique do som cai em %.2f s" % [
					lock, GameData.num(sync, "lock_click_s")] if not _near(lock, GameData.num(sync, "lock_click_s"), SYNC_TOLERANCE) else "(%.3f s)" % lock)
	_expect(_near(strike, GameData.num(sync, "duration_s"), SYNC_TOLERANCE),
			"o golpe sai no fim do anúncio do som", WARN_DIRECTOR + "golpe em %.3f s; o som dura %.2f s" % [
					strike, GameData.num(sync, "duration_s")] if not _near(strike, GameData.num(sync, "duration_s"), SYNC_TOLERANCE) else "(%.3f s)" % strike)
	_expect(_count("enemy_cordacurta_strike") == 1 and _director.active_telegraphs() == 0,
			"o golpe toca quando sai e o anúncio deixa de contar como ativo")


func _check_ranged_flow() -> void:
	print("Atirador de Ponteiros: anúncio, trava, tiro, projétil")
	_start(TEST_ROOM)
	var hero: Hero = _make_dummy_hero()
	var enemy: Enemy = _spawn("atirador_ponteiros", hero.ground_pos + Vector2(6.0, 0.0), DUMMY_HEALTH, 0.0)
	var marks: Dictionary = {"start": -1.0, "lock": -1.0, "strike": -1.0, "loop": false}
	enemy.telegraph_started.connect(func() -> void: marks["start"] = _room.world.sim_time)
	enemy.aim_locked.connect(func() -> void: marks["lock"] = _room.world.sim_time)
	enemy.struck.connect(func() -> void: marks["strike"] = _room.world.sim_time)
	enemy.projectile_fired.connect(func(projectile: Projectile) -> void:
		for child: Node in projectile.get_children():
			if child is AudioStreamPlayer2D:
				marks["loop"] = true)
	var guard: int = 0
	while float(marks["strike"]) < 0.0 and guard < 1500:
		guard += 1
		_room.world.step(STEP)
	var sync: Dictionary = (_events()["enemy_atirador_telegraph"] as Dictionary)["sync_check"]
	var lock: float = float(marks["lock"]) - float(marks["start"])
	var strike: float = float(marks["strike"]) - float(marks["start"])
	_expect(_count("enemy_atirador_telegraph") == 1 and float(marks["start"]) >= 0.0, "o anúncio do Atirador toca ao começar")
	_expect(_near(lock, GameData.num(sync, "lock_click_s"), SYNC_TOLERANCE),
			"a mira trava no tempo do clique do som", WARN_DIRECTOR + "trava em %.3f s; o clique do som cai em %.2f s" % [
					lock, GameData.num(sync, "lock_click_s")] if not _near(lock, GameData.num(sync, "lock_click_s"), SYNC_TOLERANCE) else "(%.3f s)" % lock)
	_expect(_near(strike, GameData.num(sync, "duration_s"), SYNC_TOLERANCE),
			"o tiro sai no fim do anúncio do som", WARN_DIRECTOR + "tiro em %.3f s; o som dura %.2f s" % [
					strike, GameData.num(sync, "duration_s")] if not _near(strike, GameData.num(sync, "duration_s"), SYNC_TOLERANCE) else "(%.3f s)" % strike)
	_expect(_count("enemy_atirador_shot") == 1, "o tiro toca quando o projétil sai")
	_expect(bool(marks["loop"]) and _count("enemy_atirador_projectile") == 1,
			"o projétil carrega o zumbido dele (o som anda junto e some com ele)")


func _check_cancel_and_death() -> void:
	print("Anúncio cancelado e morte")
	_start(TEST_ROOM)
	var hero: Hero = _make_dummy_hero()
	var enemy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.4, 0.0), DUMMY_HEALTH, 0.0)
	_advance(0.2)
	_expect(enemy.state == Enemy.State.TELEGRAPH and _director.active_telegraphs() == 1,
			"anúncio no ar: o som do anúncio está ativo")
	var heavy: Strike = Strike.new()
	heavy.shape = Strike.Shape.CIRCLE
	heavy.origin = hero.ground_pos
	heavy.reach = 3.0
	heavy.damage = 1.0
	heavy.cancels_telegraph = true
	enemy.take_hit(heavy)
	_expect(_count("enemy_telegraph_cancelled") == 1 and _director.active_telegraphs() == 0,
			"golpe que cancela: toca o som de cancelado e o do anúncio para")
	var other: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(-1.4, 0.0), 5.0, 0.0)
	_advance(0.2)
	var before: int = _director.active_telegraphs()
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = other.ground_pos
	blow.reach = 1.0
	blow.damage = 100.0
	other.take_hit(blow)
	_expect(before >= 1 and _director.active_telegraphs() == 0 and _count("enemy_cordacurta_death") == 1,
			"inimigo que morre no meio do anúncio: toca a morte e o som do anúncio para")


func _check_hero_death() -> void:
	print("Morte do herói")
	_start(TEST_ROOM)
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = _room.hero.ground_pos
	blow.reach = 1.0
	blow.damage = 1000.0
	_room.hero.take_hit(blow)
	_expect(not _room.hero.is_alive() and _count("hero_death") == 1, "o herói cai: toca a morte uma vez")
	_expect(_director.fight_state == &"off", "a música de luta corta")


# [B] Hora Parada
func _check_time_stop() -> void:
	print("Hora Parada: sons, música e ambiente abafados, avisos")
	_start(TEST_ROOM)
	var hero: Hero = _make_dummy_hero()
	var stop: HoraParada = _room.world.time_stop
	stop.set_corda(0.0)
	stop.toggle()
	_expect(_count("time_stop_denied") == 1, "Q sem a Corda cheia toca o som de negado")
	stop.set_corda(99.0)
	stop.set_corda(100.0)
	_expect(_count("time_stop_ready") == 1, "a Corda cheia toca o som de pronta (uma vez)")
	var enemy: Enemy = _spawn("corda_curta", hero.ground_pos + Vector2(1.2, 0.0), DUMMY_HEALTH, 0.0)
	var guard: int = 0
	while guard < 600 and not (enemy.state == Enemy.State.TELEGRAPH and enemy.telegraph_left() <= 0.3):
		guard += 1
		_room.world.step(STEP)
	var voices_before: int = _director.active_telegraphs()
	stop.toggle()
	_expect(voices_before == 1 and _count("time_stop_start") == 1 and _director.active_telegraphs() == 0,
			"ligar toca o som de começo e o aviso de golpe para de soar",
			"(avisos antes %d, depois %d)" % [voices_before, _director.active_telegraphs()])
	_director._process(0.2)
	_expect(is_equal_approx(_director.time_frozen_mix(), 1.0)
			and _near(_director.time_lowpass_hz("Music"), 900.0, 1.0)
			and _near(_director.time_lowpass_hz("Ambience"), 900.0, 1.0),
			"música e ambiente abafados no tempo parado (passa-baixa de 900 Hz)",
			"(%.0f e %.0f Hz)" % [_director.time_lowpass_hz("Music"), _director.time_lowpass_hz("Ambience")])
	_expect(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Warnings")) == 0,
			"os avisos de perigo (Warnings) nunca são abafados")
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.reach = 1.0
	blow.damage = 10.0
	stop.note(enemy, blow)
	_expect(_count("time_stop_mark") == 1, "um golpe no inimigo parado toca o som da Marca")
	var ended: Array[int] = [0]
	stop.ended.connect(func() -> void: ended[0] += 1)
	stop.toggle()
	guard = 0
	while ended[0] == 0 and guard < 2000:
		guard += 1
		_room.world.step(STEP)
	_expect(_count("time_stop_estalo") == 1 and _count("time_stop_estalo_pulse") == 1 and _count("time_stop_end") == 1,
			"o Estalo toca o estalo, um pulso por alvo e o som de fim",
			"(%d, %d e %d)" % [_count("time_stop_estalo"), _count("time_stop_estalo_pulse"), _count("time_stop_end")])
	_director._process(0.2)
	_expect(is_equal_approx(_director.time_frozen_mix(), 0.0) and _director.time_lowpass_hz("Music") == 0.0,
			"no fim da parada o som volta ao normal (filtro desligado)")
	_expect(enemy.state == Enemy.State.TELEGRAPH and _director.active_telegraphs() == 1,
			"o aviso de golpe volta a soar, de onde parou",
			"(telegraph_left %.2f s)" % enemy.telegraph_left())


# [/B]


# [B] Vigia
func _check_vigia() -> void:
	print("Vigia: entrada, avisos, golpes, anel, virada de fase e queda")
	_start({"size_u": [36, 36], "hero_start": [18, 24], "attack_tokens": {"melee": 2, "ranged": 1}, "token_rest": 0.0, "waves": []})
	var hero: Hero = _make_dummy_hero()
	_room.world.feel["hitstop_hero_hurt"] = 0.0
	var boss: Vigia = _spawn("vigia", Vector2(18.0, 18.0), -1.0, 0.0) as Vigia
	_advance(2.1)
	_expect(_count("boss_vigia_entrance") == 1, "o Vigia acorda e toca a entrada (as quatro batidas)")
	boss._pause_left = 1000.0
	boss.begin_attack("A")
	_advance(1.3)
	_expect(_count("boss_vigia_telegraph_sweep") == 1 and _count("boss_vigia_sweep") == 1,
			"a Varredura toca o aviso ao começar e o golpe quando sai",
			"(%d e %d)" % [_count("boss_vigia_telegraph_sweep"), _count("boss_vigia_sweep")])
	_advance(1.5)
	boss.begin_attack("C")
	_advance(1.4)
	_expect(_count("boss_vigia_telegraph_bell") == 1 and _count("boss_vigia_bell") == 1 and _count("boss_vigia_ring") == 1,
			"a Badalada toca o aviso, a batida e o anel",
			"(%d, %d e %d)" % [_count("boss_vigia_telegraph_bell"), _count("boss_vigia_bell"), _count("boss_vigia_ring")])
	_advance(4.0)
	boss.enter_phase(1)
	_expect(_count("boss_vigia_phase2") == 1, "a virada de fase toca o vidro que trinca")
	boss._pause_left = 1000.0
	boss.begin_attack("D")
	_advance(3.0)
	var circles: int = int(GameData.num(((GameData.load_json(Vigia.DATA_PATH)["vigia"] as Dictionary)["attacks"] as Dictionary)["D"], "count"))  # 3 desde o corte do jam v2
	_expect(_count("boss_vigia_telegraph_stab") == circles and _count("boss_vigia_stab") == circles,
			"a Estocada toca um aviso por círculo e uma batida por círculo",
			"(%d e %d)" % [_count("boss_vigia_telegraph_stab"), _count("boss_vigia_stab")])
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.origin = boss.ground_pos
	blow.reach = 4.0
	blow.damage = 100000.0
	boss.take_hit(blow)
	_expect(_count("boss_vigia_fall") == 1, "o Vigia cai: o som da queda toca uma vez")
	var attacks: Dictionary = ((GameData.load_json("res://assets/data/boss_vigia.json")["vigia"] as Dictionary)["attacks"] as Dictionary)
	var a: Dictionary = attacks["A"]
	_expect(_near(float(a["telegraph"]) - float(a["aim_lock"]), 0.75, SYNC_TOLERANCE),
			"a trava da Varredura cai em 0,75 s, como no som",
			WARN_DIRECTOR + "o Vigia mudou o aviso ou a trava; o som foi feito para 1,0 s e 0,75 s" if not _near(float(a["telegraph"]) - float(a["aim_lock"]), 0.75, SYNC_TOLERANCE) else "")
# [/B]


func _check_waves_music_and_elevator() -> void:
	print("Sala real: sentinela, ondas, aviso de surgimento, vitória e elevador")
	_start_real(SALAO_ID)
	_room.has_next_floor = true
	var hero: Hero = _make_dummy_hero()
	var world: CombatWorld = _room.world
	_expect(_director.fight_state == &"base" and _director.fight_playing(),
			"a sala começa com a música de luta só na camada base")
	# As sentinelas só percebem o herói depois de surgir (1 s).
	_advance(1.2, true)
	var a: Enemy = world.enemies[0]
	var b: Enemy = world.enemies[1]
	hero.ground_pos = b.ground_pos + (b.ground_pos - a.ground_pos).normalized() * 11.0
	_advance(0.1, true)
	_expect(_director.fight_state == &"tension", "a sentinela nota o herói: entra a camada de tensão")
	_expect(_count("ui_wave") == 0, "a onda 1 não toca o som de onda (já está na sala)")
	hero.ground_pos = Vector2(22.0, 15.0)
	_kill(1)
	_advance(0.5, true)
	_kill(1)
	_advance(0.1, true)
	_expect(_room.wave_index == 1 and world.spawn_marks.size() == 6, "a onda 2 abriu 6 avisos de surgimento")
	_expect(_count("enemy_spawn_warning") >= 1 and _count("enemy_spawn_warning") <= 6,
			"os avisos tocam (o intervalo de 0,12 s junta os do mesmo quadro)", "(%d)" % _count("enemy_spawn_warning"))
	_expect(_count("ui_wave") == 1, "a onda 2 toca o som de onda")
	var guard: int = 0
	while _room.phase == CombatRoom.Phase.FIGHT and guard < 30:
		guard += 1
		_kill(world.enemies.size())
		_advance(1.2, true)
	_expect(_room.phase == CombatRoom.Phase.CLEARED and _count("ui_room_cleared") == 1, "sala limpa: toca a vitória")
	_expect(_count("elevator_power_on") == 1, "o elevador acende com o som dele")
	_expect(_director.fight_state == &"off", "a música de luta se despede")
	await create_timer(1.8).timeout
	var layers: Array[float] = _director.fight_layers()
	_expect(layers[0] <= -79.0 and layers[1] <= -79.0 and not _director.fight_playing(),
			"1,5 s depois as duas camadas estão mudas e a música parou", "(%.1f e %.1f dB)" % [layers[0], layers[1]])


func _check_ambience(room_id: String) -> void:
	print("Ambiente de cenário: %s" % room_id)
	_start_real(room_id)
	var scenery: RoomScenery = _room.world.kit_scenery()
	var sources: Array[Dictionary] = scenery.ambience_sources()
	var kinds: Dictionary = {}
	for source: Dictionary in sources:
		kinds[source["kind"]] = int(kinds.get(source["kind"], 0)) + 1
	_expect(not sources.is_empty(), "o cenário informa as fontes de som", str(kinds))
	_director.refresh_ambience(0.25, 1000)
	_expect(_within_voice_limits(), "no começo da sala cada tipo toca no máximo as vozes do manifesto",
			"(%d laços de %d fontes)" % [_director.ambience_voices(), sources.size()])
	# Com a câmera em cima de uma lanterna a lanterna toca; ela é um laço posicional de 420 px.
	var lantern_at: Vector2 = Vector2.INF
	for source: Dictionary in sources:
		if source["kind"] == &"lantern":
			lantern_at = scenery.to_global(source["at"])
			break
	_room.world.camera.snap_to(lantern_at)
	_room.world.camera.force_update_scroll()
	_director.refresh_ambience(0.25, 1000)
	var lantern_cfg: Dictionary = _events()["amb_lantern"]
	_expect(_director.ambience_voices(&"lantern") >= 1 and _within_voice_limits(),
			"com a câmera junto de uma lanterna ela toca, e só até as vozes do manifesto",
			"(%d lanternas de %d fontes, teto %d)" % [_director.ambience_voices(&"lantern"), int(kinds.get(&"lantern", 0)),
					int(GameData.num(lantern_cfg, "max_voices", 4.0))])


func _within_voice_limits() -> bool:
	for kind: StringName in AudioDirector.LOOP_KINDS:
		var spec: Dictionary = _events()["amb_%s" % kind]
		if _director.ambience_voices(kind) > int(GameData.num(spec, "max_voices", 3.0)):
			return false
	return true


func _check_music_timeline() -> void:
	print("Música de luta: camadas ao longo do tempo")
	_start(TEST_ROOM)
	_make_dummy_hero()
	await create_timer(1.7).timeout
	var layers: Array[float] = _director.fight_layers()
	_expect(layers[0] >= -0.5 and layers[1] <= -79.0, "depois de 1,5 s a base está em 0 dB e a tensão calada",
			"(%.1f e %.1f dB)" % [layers[0], layers[1]])
	_spawn("corda_curta", _room.hero.ground_pos + Vector2(1.4, 0.0), DUMMY_HEALTH, 0.0)
	_advance(0.2)
	await create_timer(2.2).timeout
	layers = _director.fight_layers()
	_expect(_director.fight_state == &"tension" and layers[0] >= -0.5 and layers[1] >= -0.5,
			"o primeiro anúncio de golpe traz a tensão em 2 s", "(%.1f e %.1f dB)" % [layers[0], layers[1]])


func _check_ascent_audio() -> void:
	print("Subida: laço do elevador, música da subida, chegada, herói sem ligação repetida")
	_cleanup_room()
	_input = FakeInput.new()
	TowerRun.seen_ascent = false
	var run: TowerRun = TowerRun.new()
	run.hero_input_source = _input
	root.add_child(run)
	run.set_process(false)
	_new_director()
	_director.bind_run(run)
	run.room_started.connect(_director.bind_room)
	run.start(0)
	_director.flush()
	_room = run.room
	_room.set_process(false)
	_room.world.set_process(false)
	_make_dummy_hero()
	var guard: int = 0
	while run.room.phase == CombatRoom.Phase.FIGHT and guard < 12:
		guard += 1
		_kill(run.room.world.enemies.size())
		_advance_run(run, 1.2)
	await process_frame
	await process_frame
	var first: CombatRoom = run.room
	var hero: Hero = first.hero
	hero.ground_pos = first.world.elevator.center()
	_advance_run(run, 0.1)
	Input.action_press(&"interact")
	first._process(STEP)
	Input.action_release(&"interact")
	run._process(STEP)
	_expect(run.stage == TowerRun.Stage.LEAVING and _count("elevator_ascent") == 1,
			"a subida começa: toca o laço do elevador")
	_expect(_director._ascent_music != null and _director._ascent_music.playing, "e a música da subida")
	_expect(_director._ascent_music.playback_type == AudioServer.PLAYBACK_TYPE_STREAM
			and _director._fight_player.playback_type == AudioServer.PLAYBACK_TYPE_STREAM,
			"a música da subida e a de luta tocam como stream explícito (não dependem do padrão do projeto)")
	guard = 0
	while run.stage != TowerRun.Stage.NONE and guard < 2000:
		guard += 1
		_advance_run(run, STEP)
	_expect(run.room != first and _count("elevator_arrival") == 1, "a chegada toca o som de chegada, uma vez")
	_expect(_director.fight_state == &"base" and _director.fight_playing(),
			"na chegada a música de luta da sala nova começa")
	var linked: int = 0
	for connection: Dictionary in hero.attack_started.get_connections():
		var callable: Callable = connection["callable"]
		if callable.get_object() == _director:
			linked += 1
	_expect(linked == 1 and run.room.hero == hero, "o mesmo herói atravessou duas salas com 1 ligação só no áudio",
			"(%d)" % linked)
	run.free()


# ---------------------------------------------------------------- apoio

func _new_director() -> void:
	if _director != null and is_instance_valid(_director):
		_director.free()
	_director = AudioDirector.new()
	root.add_child(_director)


func _cleanup_room() -> void:
	if _room != null and is_instance_valid(_room):
		_room.free()
	_room = null


func _cleanup() -> void:
	_cleanup_room()
	if _director != null and is_instance_valid(_director):
		_director.free()
	_director = null


# Sala de teste (a de TEST_ROOM, com comandos falsos) e um diretor de áudio novo ligado a ela.
func _start(base: Dictionary) -> void:
	_cleanup_room()
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_override = GameData.merged(base, {})
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_new_director()
	_director.bind_room(_room)
	_director.flush()


func _start_real(room_id: String) -> void:
	_cleanup_room()
	_input = FakeInput.new()
	_room = (load(ROOM_SCENE) as PackedScene).instantiate()
	_room.hero_input_source = _input
	_room.room_id = room_id
	root.add_child(_room)
	_room.set_process(false)
	_room.world.set_process(false)
	_new_director()
	_director.bind_room(_room)
	_director.flush()


func _advance(seconds: float, with_room: bool = false) -> void:
	var steps: int = int(round(seconds / STEP))
	for i: int in steps:
		_room.world.step(STEP)
		if with_room:
			_room._process(STEP)


func _advance_run(run: TowerRun, seconds: float) -> void:
	var steps: int = maxi(1, int(round(seconds / STEP)))
	for i: int in steps:
		run.room.world.step(STEP)
		run.room._process(STEP)
		run._process(STEP)


func _spawn(id: String, at: Vector2, health: float = -1.0, spawn_delay: float = 0.0) -> Enemy:
	var all: Dictionary = _enemies_cfg["enemies"]
	var cfg: Dictionary = (all[id] as Dictionary).duplicate(true)
	if health > 0.0:
		cfg["max_health"] = health
	var enemy: Enemy = (load(str(cfg["scene"])) as PackedScene).instantiate()
	enemy.setup(StringName(id), cfg, spawn_delay)
	_room.world.add_enemy(enemy, at)
	return enemy


func _make_dummy_hero() -> Hero:
	var hero: Hero = _room.hero
	hero.max_health = DUMMY_HEALTH
	hero.health = DUMMY_HEALTH
	return hero


# Mata os primeiros count inimigos vivos da sala.
func _kill(count: int) -> void:
	var blow: Strike = Strike.new()
	blow.shape = Strike.Shape.CIRCLE
	blow.reach = 1000.0
	blow.damage = 100000.0
	var victims: Array[Enemy] = _room.world.enemies.duplicate()
	for i: int in mini(count, victims.size()):
		blow.origin = victims[i].ground_pos
		victims[i].take_hit(blow)
