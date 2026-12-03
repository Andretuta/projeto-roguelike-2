class_name AudioDirector
extends Node
## O áudio do jogo: ouve os sinais do jogo e toca os eventos de assets/data/audio_events.json
## (dono: [2] Diretor de Áudio; regras: design/direcao-de-audio.md).
##
## Nada aqui conhece sons: tudo vem do manifesto (arquivos, barramento, volume, variação de tom,
## vozes, intervalo, distância). O jogo só avisa o que aconteceu, por sinais; este nó traduz o
## aviso em um evento. Gameplay nunca chama o áudio, e o áudio nunca muda o gameplay.
##
## Quem liga o quê:
##   bind_run(run)    a subida (elevator_ascent, música de subida, chegada);
##   bind_room(room)  o herói, os inimigos, os avisos, o elevador, o cenário e a música de luta.
## A cada sala nova bind_room larga a sala velha. O herói passa de uma sala para outra: as
## ligações dele não se repetem.
##
## Música de luta: duas camadas no mesmo AudioStreamSynchronized (base e tensão); a tensão entra
## no primeiro anúncio de golpe, quando um inimigo nota o herói ou quando a onda 2 começa.
## Ambiente de cenário: cada engrenagem, guincho, lanterna e braseiro é um laço posicional, mas só
## os N mais próximos da câmera tocam (N é "max_voices" do evento); cada ralo solta um jato de
## vapor sorteado no "interval_s".
##
## O barramento Warnings nunca recebe efeito nem abaixamento (AudioBuses).
##
## Web (design/direcao-de-audio.md, seção 10; bloco "web_audio" do manifesto): o desenho é que os
## efeitos curtos toquem como AMOSTRA (atraso baixo e estável; o motor ignora volume de barramento
## e efeitos neles) e música, ambiente e laços como STREAM; cada evento diz qual em "playback".
## DECISÃO DO CHEFE (01/12/2026, depois da luta de 60 s do Release Manager com Master -3 dB e tap de
## 2 canais: amostra pico -3,04 dBFS, 0 estouros, 7 vozes, 0 erros; atraso de amostra uns 8 a 11 ms
## contra uns 51 a 56 ms do stream): o padrão do pacote Web é AMOSTRA nos efeitos curtos
## (sample_by_default = true); música, ambiente e laços ficam em STREAM. Antes, de 01/12 até essa
## medida, o padrão foi STREAM, porque a amostra saía muda: o motivo estava em AudioBuses (add_bus
## embaralhava o espelho de barramentos da Godot Web; consertado). Como amostra não passa pelos
## efeitos do barramento, a música e o ambiente abaixam por código (rampa no volume dos barramentos
## Music e Ambience durante os eventos da lista "duck_by_code"), no jogo todo, web ou não: um
## caminho só.
## Chave de teste da página: ?audio=stream ou ?audio=sample força todos os efeitos curtos a um dos
## dois modos. ?audio=stream é também a SAÍDA DE EMERGÊNCIA: se a amostra falhar num navegador,
## o jogador (ou o Release Manager) volta a stream só com essa chave, sem novo pacote.
## Modo de medida (measurement, ligado só pela sonda AudioProbe, chave ?audio_teste=1): cada evento
## toca sempre o primeiro arquivo e sem variação de tom, para a medida de atraso não variar com o
## arquivo sorteado. Desligado, nada muda.

## Os dois jeitos de tocar (o valor do campo "playback" do manifesto).
const PLAYBACK_SAMPLE: String = "sample"
const PLAYBACK_STREAM: String = "stream"
## Teto de vozes de amostra tocando juntas, se o manifesto não disser.
const DEFAULT_SAMPLE_VOICES: int = 16
## Barramento dos avisos de perigo: nunca perde voz para o teto de amostras e nunca é abaixado.
const WARNINGS_BUS: String = "Warnings"

## Sem posição: o som toca no ouvinte, sem distância.
const NOWHERE: Vector2 = Vector2(INF, INF)
const SILENT_DB: float = -80.0
## De quanto em quanto tempo o ambiente de cenário escolhe os mais próximos.
const AMBIENCE_REFRESH: float = 0.25
const AMBIENCE_FADE: float = 0.3
## Tipos de fonte de cenário que viram laço (o evento é amb_<tipo>).
const LOOP_KINDS: Array[StringName] = [&"gear", &"winch", &"lantern", &"brazier"]

## Quanto esperar ao sair, em ms, para a thread de áudio soltar as vozes paradas.
const SHUTDOWN_WAIT_MS: int = 80

## Quantas vezes cada evento tocou de verdade (testes e depuração).
var play_counts: Dictionary = {}
## Estado atual da música de luta: "off", "base" ou "tension".
var fight_state: StringName = &"off"
## Verdadeiro na exportação para o navegador. Os testes põem verdadeiro antes de entrar na árvore
## para simular a web (na área de trabalho o motor avisa que não toca amostra e toca como stream).
var web: bool = OS.has_feature("web")
## "stream" ou "sample": o modo de teste da página (?audio=); vazio, vale o padrão (sample_by_default).
var forced_playback: String = ""
## Verdadeiro (o padrão do pacote, decisão do chefe em 01/12/2026): na web o campo "playback" do
## manifesto manda (efeitos curtos em amostra; música, ambiente e laços em stream). Falso faz tudo tocar
## como STREAM; o mesmo efeito, sem mexer no código, vem da chave ?audio=stream na página.
var sample_by_default: bool = true
## Modo de medida (só a sonda AudioProbe liga): primeiro arquivo do evento e tom sem variação.
var measurement: bool = false
## Só no modo de medida: se não for NAN, é o volume (dB) de todo evento, no lugar do manifesto e nos
## dois modos. Serve ao teste "?audio_vol=-16": com o mesmo volume pedido, o pico tem de cair igual em
## stream e em amostra; se só o stream cair, o volume do player não chega à voz de amostra.
var measurement_volume_db: float = NAN

var _cfg: Dictionary = {}
var _web_cfg: Dictionary = {}
var _events: Dictionary = {}
# Vozes de amostra tocando (as mais velhas primeiro): o teto vem de "max_vozes_amostra_total".
var _sample_voices: Array = []
# Arquivos de efeito que ainda faltam registrar como amostra (um por quadro, na tela de título).
var _register_queue: Array[AudioStream] = []
# Abaixamento da música por código: dB de cada evento da lista, quanto falta de cada um e o desvio
# de agora, em dB, aplicado sobre o volume base de cada barramento alvo.
var _duck_events: Dictionary = {}
var _duck_hold: Dictionary = {}
var _duck_db: float = 0.0
var _duck_applied: float = 0.0
var _duck_base: Dictionary = {}
# O maior desvio da lista, em dB, e as velocidades da rampa (dB por segundo) para ele.
var _duck_span: float = 0.0
var _duck_attack_rate: float = 0.0
var _duck_release_rate: float = 0.0
var _streams: Dictionary = {}
# Quando cada evento começou, no relógio da sala (_now). Tempo de simulação, não de parede: o
# intervalo mínimo vale também com o jogo acelerado e some junto com a pausa.
var _last_start: Dictionary = {}
var _last_file: Dictionary = {}
var _voices: Dictionary = {}
var _warned: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _links: Array[Array] = []
var _run: TowerRun = null
var _room: CombatRoom = null
var _world: CombatWorld = null
var _hero: Hero = null
# Sons de carta (P9, 02/12/2026): cargas de esquiva vistas no último quadro (Passo Duplo) e os inimigos com ferrugem ou
# Parado agora (para tocar só no começo e no fim de cada estado, não a cada renovação).
var _seen_charges: int = -1
var _seen_max_charges: int = -1
var _rusty: Dictionary = {}
var _stopped: Dictionary = {}
# Qual arquivo tocar nos eventos com "pick": "por_progresso" (0, 1, 2); -1 = sorteio normal. Só vale durante um _play_progress.
var _pick_hint: int = -1
# O laço da tela de carregamento (ui_loading_loop), enquanto ela está na tela.
var _loading_loop: Node = null
# Inimigos que acabaram de golpear e esperam entrar na brecha (id -> Enemy), para os que têm "recover" no manifesto.
var _awaiting_recover: Dictionary = {}
var _scenery: RoomScenery = null
var _telegraphs: Dictionary = {}
# [B] Hora Parada
# Efeito de tempo "frozen" (audio_events.json, time_effects): 0 = som normal, 1 = abafado.
var _frozen_mix: float = 0.0
var _frozen_target: float = 0.0
# Passa-baixa de cada barramento do efeito: nome do barramento -> AudioEffectLowPassFilter.
var _time_filters: Dictionary = {}
# Quem anunciava o golpe quando o tempo parou: o som volta de onde parou, no fim da parada.
var _suspended_telegraphs: Array[Enemy] = []
# O som do Estalo já tocou neste Estalo (toca junto com o primeiro pulso).
var _estalo_sounded: bool = false
# [/B]
# Música de luta.
var _fight_player: AudioStreamPlayer = null
var _fight_sync: AudioStreamSynchronized = null
var _fight_layers_db: Array[float] = [SILENT_DB, SILENT_DB]
var _fight_tween: Tween = null
var _tense: bool = false
# Música da subida e laços de ambiente gerais.
var _ascent_music: AudioStreamPlayer = null
var _ascent_loop: Node = null
var _base_loop: Node = null
var _clock_loop: Node = null
var _pending_fight: bool = false
# Passos caros de entrar numa sala (cada laço de OGG custa de 0,6 a 1,7 ms para começar): um por
# quadro, para não somar tudo no quadro da troca de sala.
var _steps: Array[Callable] = []
# Verdadeiro enquanto faltam laços de cenário por começar (um por quadro).
var _ramp: bool = false
var _starts_left: int = 0
# Fontes de cenário da sala atual e os laços que tocam agora (índice da fonte -> player).
var _sources: Array[Dictionary] = []
var _ambience_players: Dictionary = {}
var _vent_left: Dictionary = {}
var _since_refresh: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.randomize()
	_cfg = GameData.audio()
	_web_cfg = _cfg.get("web_audio", {})
	_events = _cfg.get("events", {})
	if web and forced_playback == "":
		forced_playback = parse_audio_key(_read_page_key())
		if forced_playback != "":
			print("AudioDirector: modo de teste ?audio=%s (todos os efeitos curtos)" % forced_playback)
	AudioBuses.build(_cfg)
	_setup_duck()
	# [B] Hora Parada
	_setup_time_effects()
	# [/B]
	_load_streams()
	_build_music()


# Ao sair, todo som que ainda toca é parado, e a thread de áudio ganha uns quadros de mixagem
# para soltar as vozes: sem isso o motor reclama de objetos vazados ao fechar com voz tocando.
func _exit_tree() -> void:
	# [B] Hora Parada
	_remove_time_effects()
	# [/B]
	_restore_buses()
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var stopped: int = 0
	for node: Node in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		var player: AudioStreamPlayer = node as AudioStreamPlayer
		if player.playing:
			stopped += 1
		player.stop()
	for node: Node in tree.root.find_children("*", "AudioStreamPlayer2D", true, false):
		var player2d: AudioStreamPlayer2D = node as AudioStreamPlayer2D
		if player2d.playing:
			stopped += 1
		player2d.stop()
	# Os players deste nó já pararam sozinhos ao sair da árvore; as vozes deles também esperam a
	# thread de áudio, então a espera vale sempre que algo tocou.
	if stopped > 0 or not play_counts.is_empty() or fight_state != &"off":
		OS.delay_msec(SHUTDOWN_WAIT_MS)


func _process(delta: float) -> void:
	_watch_dodge_charges()
	_watch_recover()
	_duck_step(delta)
	# [B] Hora Parada
	_step_time_effects(delta)
	# [/B]
	if not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
		return
	if not _register_queue.is_empty():
		# Um arquivo por quadro (na web e sem threads a chamada pode dar tranco): na tela de título.
		AudioServer.register_stream_as_sample(_register_queue.pop_front())
		return
	_since_refresh += delta
	if _ramp or _since_refresh >= AMBIENCE_REFRESH:
		var elapsed: float = _since_refresh
		_since_refresh = 0.0
		refresh_ambience(elapsed)


## Toca o evento uma vez. at é o ponto da tela (coordenada global) de um evento posicional;
## sem ele o som toca no ouvinte. Devolve o player, ou null se o evento não existe, ainda está no
## intervalo mínimo ("cooldown_s") ou não tem arquivo.
func play(event: StringName, at: Vector2 = NOWHERE, from: float = 0.0) -> Node:
	var spec: Dictionary = _spec(event)
	if spec.is_empty():
		return null
	var now: float = _now()
	var cooldown: float = GameData.num(spec, "cooldown_s", 0.0)
	var since: float = now - float(_last_start.get(event, -1000000.0))
	if cooldown > 0.0 and since >= 0.0 and since < cooldown:
		return null
	var stream: AudioStream = _pick_stream(event, spec)
	if stream == null:
		return null
	_last_start[event] = now
	_make_room_for(event, spec)
	if _mode_of(spec) == PLAYBACK_SAMPLE:
		_trim_sample_voices()
	var player: Node = _build_player(event, spec, stream, at)
	add_child(player)
	_play_player(player, _start_offset(spec) + maxf(from, 0.0))
	_keep(event, player)
	if player.has_meta(&"sample"):
		_sample_voices.append(player)
	player.connect(&"finished", _on_voice_finished.bind(event, player), CONNECT_ONE_SHOT)
	play_counts[event] = int(play_counts.get(event, 0)) + 1
	_duck_note(event)
	return player


## Começa um laço (evento com "loop") como filho de parent (o próprio diretor, sem parent), no
## ponto local dado, com fade de entrada. Devolve o player, ou null.
func start_loop(event: StringName, parent: Node = null, local_at: Vector2 = NOWHERE,
		fade_in: float = 0.0, random_start: bool = true) -> Node:
	var spec: Dictionary = _spec(event)
	if spec.is_empty():
		return null
	var stream: AudioStream = _pick_stream(event, spec)
	if stream == null:
		return null
	if "loop" in stream:
		stream.set("loop", true)
	var player: Node = _build_player(event, spec, stream, local_at)
	var target_db: float = _volume_of(spec, _mode_of(spec))
	if fade_in > 0.0:
		player.set("volume_db", SILENT_DB)
	(parent if parent != null else self).add_child(player)
	_play_player(player, _rng.randf() * maxf(stream.get_length(), 0.01) if random_start else 0.0)
	if fade_in > 0.0:
		_fade(player, target_db, fade_in)
	play_counts[event] = int(play_counts.get(event, 0)) + 1
	return player


## Tira um player de cena com um fade de saída curto (nunca corta seco: seria um estalo).
func release(player: Variant, fade_out: float = 0.05) -> void:
	if not is_instance_valid(player):
		return
	var node: Node = player as Node
	for event: Variant in _voices:
		var list: Array = _voices[event]
		list.erase(node)
	_sample_voices.erase(node)
	if node.has_meta(&"sample"):
		# Voz de amostra: não dá para contar com o fade de volume (o motor não o garante nelas),
		# então para direto.
		_stop_now(node)
		return
	var tween: Tween = _fade(node, SILENT_DB, maxf(fade_out, 0.01))
	tween.finished.connect(node.queue_free)


## Liga a tentativa: a cena de subida.
func bind_run(run: TowerRun) -> void:
	if _run == run:
		return
	_run = run
	run.ascent_started.connect(_on_ascent_started)
	run.ascent_finished.connect(_on_ascent_finished)


## Liga a tela de oferta de cartas (sinais da CardOfferScreen): o som "Na hora" quando a oferta abre dentro da meta,
## e, quando o jogador escolhe, o de subir de nível e o da troca de vaga. Tocam com o jogo pausado (while_paused).
func bind_offer(screen: CardOfferScreen) -> void:
	screen.offer_shown.connect(func(on_time: bool, _count: int) -> void:
		if on_time:
			play(&"ui_card_na_hora"))
	# O clique de verdade na carta (a tela só emite card_chosen/card_picked na escolha; o clique que só revela as cartas não conta).
	screen.card_chosen.connect(func(_index: int) -> void: play(&"ui_card_pick"))
	screen.card_picked.connect(func(info: Dictionary) -> void:
		if info.get("kind", &"") == &"troca":
			play(&"ui_card_troca")
		if bool(info.get("leveled_up", false)):
			play(&"ui_card_sobe_nivel"))
	# A carta que vira (1 toque por carta; o tom muda porque o diretor não repete o arquivo anterior), a que vira luz e sai
	# rumo ao herói, e a luz que chega (a aura, com o tom do naipe quando a cor é a de um naipe).
	screen.card_flipped.connect(func(_index: int) -> void: play(&"ui_card_flip"))
	screen.card_light_started.connect(func(_index: int, _color: Color) -> void: play(&"ui_card_luz"))
	screen.card_light_arrived.connect(func(color: Color) -> void:
		play(&"ui_card_aura")
		var suit: String = _suit_of_color(color)
		if suit != "":
			play(StringName("ui_card_suit_" + suit)))


# O naipe (pressa, pausa, eco, ferrugem) que tem esta cor na paleta; "" se a cor não é a de nenhum (combo, latão).
func _suit_of_color(color: Color) -> String:
	for suit: String in ["pressa", "pausa", "eco", "ferrugem"]:
		if Palette.suit(suit).is_equal_approx(color):
			return suit
	return ""


## Liga as vagas de carta do HUD: a vaga que ganha carta, troca de carta ou sobe de nível acende com um "ting".
func bind_card_slots(slots: CardSlots) -> void:
	slots.slot_lit.connect(func(_slot: StringName, _card_id: StringName, _level: int) -> void:
		play(&"ui_vaga_acende"))


## Liga as telas da tentativa do jam (sinais run.* de audio_events.json): o sino de
## morte quando a tela escurece, o contador quando o dia sobe, o sino final na tela
## "Continua." e o clique do botão "Jogar de novo".
func bind_screens(screens: RunScreens) -> void:
	screens.death_shown.connect(func() -> void: play(&"ui_death_bell"))
	screens.day_changed.connect(func(_day: int) -> void: play(&"ui_day_counter"))
	screens.final_shown.connect(func() -> void: play(&"ui_final_bell"))
	screens.play_again_pressed.connect(func() -> void: play(&"ui_click"))
	# O botão "Mandar sugestão" (abre o formulário em outra aba): o mesmo clique.
	screens.feedback_pressed.connect(func() -> void: play(&"ui_click"))


## Liga o título (sinais ui.* de audio_events.json): o som de começar, tocado
## depois do clique que destrava o som no navegador, e o clique do botão de som.
func bind_title(title: TitleScreen) -> void:
	title.started.connect(func() -> void: play(&"ui_start"))
	title.mute_toggled.connect(func(_muted: bool) -> void: play(&"ui_click"))
	# O botão "Sugestões" do menu (abre o formulário em outra aba): o mesmo clique.
	title.feedback_pressed.connect(func() -> void: play(&"ui_click"))
	# O foco andou de botão no menu animado (setas ou mouse): o tique curto ui_menu_move.
	title.focus_moved.connect(func() -> void: play(&"ui_menu_move"))


## Liga a tela de carregamento (a Main chama depois de criá-la): o laço ui_loading_loop começa quando ela aparece de verdade
## (no caminho rápido o sinal nunca sai) e, ao terminar a espera, o laço para com fade e toca o "pronto" (ui_loading_done).
## Os dois sons têm "while_paused": a tela roda com o jogo pausado.
func bind_loading(loading: LoadingScreen) -> void:
	loading.loading_started.connect(_on_loading_started)
	loading.loading_done.connect(_on_loading_done)


func _on_loading_started() -> void:
	if is_instance_valid(_loading_loop):
		return
	var spec: Dictionary = _spec(&"ui_loading_loop")
	_loading_loop = start_loop(&"ui_loading_loop", null, NOWHERE, GameData.num(spec, "fade_in_s", 0.3), false)


func _on_loading_done() -> void:
	if is_instance_valid(_loading_loop):
		release(_loading_loop, GameData.num(_spec(&"ui_loading_loop"), "fade_out_s", 0.4))
	_loading_loop = null
	play(&"ui_loading_done")


## Liga a sala atual (e larga a anterior): herói, inimigos, avisos, elevador, cenário, música.
func bind_room(room: CombatRoom) -> void:
	if room == _room or room == null:
		return
	_unbind_room()
	_last_start.clear()
	_room = room
	_world = room.world
	_bind_hero(room.hero)
	_link(room.wave_started, _on_wave_started)
	_link(room.room_cleared, _on_room_cleared)
	_link(room.hero_defeated, _on_hero_defeated)
	_link(room.spawn_warning_started, _on_spawn_warning_started)
	_link(_world.enemy_added, _on_enemy_added)
	_link(_world.enemy_died, _on_enemy_died)
	# [B] Hora Parada
	if _world.time_stop != null:
		var stop: HoraParada = _world.time_stop
		_link(stop.started, _on_time_stop_started)
		_link(stop.ended, _on_time_stop_ended)
		_link(stop.marked, _on_time_stop_marked)
		_link(stop.estalo_pulse, _on_time_stop_pulse)
		_link(stop.corda_full, _on_time_stop_ready)
		_link(stop.denied, _on_time_stop_denied)
	# [/B]
	for enemy: Enemy in _world.enemies:
		_on_enemy_added(enemy)
	if _world.elevator != null:
		_link(_world.elevator.gate_opened, _on_gate_opened)
	_scenery = _world.kit_scenery()
	_sources = _scenery.ambience_sources() if _scenery != null else []
	_start_vents()
	_steps.clear()
	if _run != null and _run.stage != TowerRun.Stage.NONE:
		# Troca de sala no meio da subida: a música de luta espera a chegada.
		_pending_fight = true
	else:
		_steps.append(_fight_enter)
	_steps.append(_start_base_loop)
	_steps.append(_start_clock_loop)
	_ramp = true


## Faz agora os passos de entrada na sala que ficariam para os próximos quadros, e põe os laços
## de cenário todos de uma vez. Para testes e para quem precisa do som já.
func flush() -> void:
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
	refresh_ambience(AMBIENCE_REFRESH, 1000)


## Quantos laços de cenário tocam agora (de um tipo só, ou de todos sem o argumento).
func ambience_voices(kind: StringName = &"") -> int:
	var count: int = 0
	for index: Variant in _ambience_players:
		if is_instance_valid(_ambience_players[index])                 and (kind == &"" or _sources[int(index)]["kind"] == kind):
			count += 1
	return count


## Quantos anúncios de golpe estão tocando agora.
func active_telegraphs() -> int:
	var count: int = 0
	for id: Variant in _telegraphs:
		if is_instance_valid(_telegraphs[id]):
			count += 1
	return count


## Volume atual, em dB, das duas camadas da música de luta: [base, tensão].
func fight_layers() -> Array[float]:
	return _fight_layers_db.duplicate()


## Verdadeiro se a música de luta está tocando (mesmo que baixinho, num fade).
func fight_playing() -> bool:
	return _fight_player != null and _fight_player.playing


## Refaz a escolha das fontes de cenário mais próximas da câmera e solta os jatos de vapor
## vencidos. elapsed é o tempo desde a última chamada.
func refresh_ambience(elapsed: float, max_starts: int = 1) -> void:
	_ramp = false
	if _scenery == null or not is_instance_valid(_scenery) or not _scenery.is_inside_tree():
		return
	_starts_left = max_starts
	var listener: Vector2 = _listener()
	for kind: StringName in LOOP_KINDS:
		_refresh_kind(kind, listener)
	_tick_vents(elapsed, listener)


# ---------------------------------------------------------------- manifesto e vozes

# O relógio do intervalo mínimo: o tempo de simulação da sala (ou o de parede, sem sala).
func _now() -> float:
	if _world != null and is_instance_valid(_world):
		return _world.sim_time
	return float(Time.get_ticks_msec()) * 0.001

func _spec(event: StringName) -> Dictionary:
	var spec: Variant = _events.get(str(event), null)
	if spec is Dictionary:
		return spec
	if not _warned.has(event):
		_warned[event] = true
		push_warning("AudioDirector: evento '%s' não existe em audio_events.json" % event)
	return {}


# Carrega todos os arquivos do manifesto antes da primeira sala: o primeiro golpe não pode
# esperar o disco.
func _load_streams() -> void:
	for event: Variant in _events:
		var spec: Dictionary = _events[event]
		var files: Array = spec.get("files", [])
		for path: Variant in files:
			var stream: AudioStream = _stream(str(path))
			# Web: os arquivos dos efeitos em amostra são registrados antes do jogo (um por quadro,
			# em _process), para o tranco da conversão cair na tela de título e não no primeiro golpe.
			if web and stream != null and _mode_of(spec) == PLAYBACK_SAMPLE and not _register_queue.has(stream):
				_register_queue.append(stream)
	var music: Dictionary = _cfg.get("music", {})
	for key: Variant in music:
		var entry: Dictionary = music[key]
		if entry.has("file"):
			_stream(str(entry["file"]))
		if entry.has("fallback"):
			_stream(str(entry["fallback"]))
		var layers: Dictionary = entry.get("layers", {})
		for layer: Variant in layers:
			_stream(str(layers[layer]))


func _stream(path: String) -> AudioStream:
	if _streams.has(path):
		return _streams[path]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream == null and not _warned.has(path):
		_warned[path] = true
		push_warning("AudioDirector: arquivo de som não encontrado ou não importado: %s" % path)
	_streams[path] = stream
	return stream


# Sorteia um dos arquivos do evento sem repetir o último.
func _pick_stream(event: StringName, spec: Dictionary) -> AudioStream:
	var files: Array = spec.get("files", [])
	if files.is_empty():
		return null
	var index: int = 0
	if _pick_hint >= 0 and str(spec.get("pick", "")) == "por_progresso":
		index = mini(_pick_hint, files.size() - 1)
	elif files.size() > 1 and not measurement:
		index = _rng.randi() % files.size()
		if index == int(_last_file.get(event, -1)):
			index = (index + 1) % files.size()
	_last_file[event] = index
	return _stream(str(files[index]))


func _build_player(event: StringName, spec: Dictionary, stream: AudioStream, at: Vector2) -> Node:
	var jitter: float = GameData.num(spec, "pitch_jitter", 0.0)
	var pitch: float = 1.0 + _rng.randf_range(-jitter, jitter) if jitter > 0.0 and not measurement else 1.0
	var bus: StringName = StringName(str(spec.get("bus", "SFX")))
	var mode: String = _mode_of(spec)
	var volume: float = _volume_of(spec, mode)
	var player: Node = null
	if bool(spec.get("positional", false)) and at != NOWHERE:
		var player2d: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		player2d.stream = stream
		player2d.bus = bus
		player2d.volume_db = volume
		player2d.pitch_scale = pitch
		player2d.max_distance = GameData.num(spec, "max_distance_px", 1200.0)
		player2d.position = at
		if web:
			player2d.playback_type = _playback_type(mode)
		player = player2d
	else:
		var plain: AudioStreamPlayer = AudioStreamPlayer.new()
		plain.stream = stream
		plain.bus = bus
		plain.volume_db = volume
		plain.pitch_scale = pitch
		if web:
			plain.playback_type = _playback_type(mode)
		player = plain
	player.name = str(event)
	# Som de tela que toca com o jogo parado (a oferta de cartas abre com get_tree().paused ligado).
	if bool(spec.get("while_paused", false)):
		player.process_mode = Node.PROCESS_MODE_ALWAYS
	if web and mode == PLAYBACK_SAMPLE:
		player.set_meta(&"sample", true)
	return player


## Como o evento toca: "sample" ou "stream". Fora da web tudo toca como stream, como sempre. Na web
## vale o campo "playback" do manifesto, e a chave de teste da página (?audio=) troca o modo dos
## efeitos curtos (os que não são laço e vão para SFX, Warnings ou UI).
func _mode_of(spec: Dictionary) -> String:
	if not web:
		return PLAYBACK_STREAM
	var mode: String = str(spec.get("playback", PLAYBACK_STREAM)) if sample_by_default else PLAYBACK_STREAM
	if forced_playback != "" and _is_short_effect(spec):
		mode = forced_playback
	return PLAYBACK_SAMPLE if mode == PLAYBACK_SAMPLE else PLAYBACK_STREAM


## O volume do player: em amostra o motor ignora os EFEITOS do barramento (compressor, limitador), por
## isso o manifesto traz "sample_volume_db" (a conta do Diretor de Áudio: volume + folga). Se faltar,
## a mesma conta pelas tabelas do bloco "web_audio". No modo de medida (AudioProbe) com
## measurement_volume_db, vale esse volume para qualquer evento, nos dois modos (teste ?audio_vol=).
func _volume_of(spec: Dictionary, mode: String) -> float:
	if measurement and not is_nan(measurement_volume_db):
		return measurement_volume_db
	var volume: float = GameData.num(spec, "volume_db", 0.0)
	if mode != PLAYBACK_SAMPLE:
		return volume
	if spec.has("sample_volume_db"):
		return GameData.num(spec, "sample_volume_db", volume)
	var bus: String = str(spec.get("bus", "SFX"))
	var ignored: Dictionary = _web_cfg.get("bus_ignorado_no_sample_db", {})
	var headroom: Dictionary = _web_cfg.get("headroom_db", {})
	return volume + GameData.num(ignored, bus, 0.0) + GameData.num(headroom, bus, 0.0)


# Efeito curto: não é laço e vai para um dos barramentos que o bloco "web_audio" lista (SFX,
# Warnings e UI). O ambiente e a música não entram.
func _is_short_effect(spec: Dictionary) -> bool:
	var ignored: Dictionary = _web_cfg.get("bus_ignorado_no_sample_db", {})
	return not bool(spec.get("loop", false)) and ignored.has(str(spec.get("bus", "SFX")))


func _playback_type(mode: String) -> AudioServer.PlaybackType:
	return AudioServer.PLAYBACK_TYPE_SAMPLE if mode == PLAYBACK_SAMPLE else AudioServer.PLAYBACK_TYPE_STREAM


## O valor de "?audio=" da página: "stream" ou "sample"; qualquer outra coisa (ou nada) é vazio.
static func parse_audio_key(value: Variant) -> String:
	var text: String = str(value).strip_edges().to_lower() if value != null else ""
	return text if text == PLAYBACK_SAMPLE or text == PLAYBACK_STREAM else ""


func _read_page_key() -> Variant:
	if not OS.has_feature("web"):
		return null
	return JavaScriptBridge.eval("new URLSearchParams(location.search).get('audio')")


# Onde a voz começa no arquivo: avisos em amostra pulam "latency_comp_s" (o atraso medido no
# navegador, 0,0 até a medida), para o clique da trava cair no instante certo.
func _start_offset(spec: Dictionary) -> float:
	if web and _mode_of(spec) == PLAYBACK_SAMPLE and str(spec.get("bus", "")) == WARNINGS_BUS:
		return maxf(0.0, GameData.num(_web_cfg, "latency_comp_s", 0.0))
	return 0.0


# Antes de começar mais uma voz de amostra: no teto, a mais velha sai (nunca um aviso de perigo,
# se houver outra para sair).
func _trim_sample_voices() -> void:
	var limit: int = maxi(1, int(GameData.num(_web_cfg, "max_vozes_amostra_total", float(DEFAULT_SAMPLE_VOICES))))
	_sample_voices = _sample_voices.filter(func(voice: Variant) -> bool:
			return is_instance_valid(voice) and not (voice as Node).is_queued_for_deletion())
	while _sample_voices.size() >= limit:
		var victim: Node = _sample_voices[0]
		for voice: Variant in _sample_voices:
			if str((voice as Node).get("bus")) != WARNINGS_BUS:
				victim = voice
				break
		_sample_voices.erase(victim)
		for event: Variant in _voices:
			var list: Array = _voices[event]
			list.erase(victim)
		_stop_now(victim)


## Quantas vozes de amostra tocam agora (testes e depuração).
func sample_voice_count() -> int:
	_sample_voices = _sample_voices.filter(func(voice: Variant) -> bool:
			return is_instance_valid(voice) and not (voice as Node).is_queued_for_deletion())
	return _sample_voices.size()


## Quantos arquivos faltam registrar como amostra (na web, um por quadro depois que o jogo abre).
func samples_pending() -> int:
	return _register_queue.size()


func _stop_now(node: Node) -> void:
	node.call(&"stop")
	node.queue_free()


func _play_player(player: Node, from: float) -> void:
	if player is AudioStreamPlayer2D:
		(player as AudioStreamPlayer2D).play(from)
	elif player is AudioStreamPlayer:
		(player as AudioStreamPlayer).play(from)


# Antes de tocar mais um: se o evento já está no teto de vozes, a mais velha sai.
func _make_room_for(event: StringName, spec: Dictionary) -> void:
	var list: Array = _live_voices(event)
	var limit: int = maxi(1, int(GameData.num(spec, "max_voices", 4.0)))
	while list.size() >= limit:
		var oldest: Node = list.pop_front()
		release(oldest, 0.03)


func _live_voices(event: StringName) -> Array:
	var list: Array = _voices.get(event, [])
	var live: Array = list.filter(func(voice: Variant) -> bool: return is_instance_valid(voice))
	_voices[event] = live
	return live


func _keep(event: StringName, player: Node) -> void:
	var list: Array = _live_voices(event)
	list.append(player)


func _on_voice_finished(event: StringName, player: Node) -> void:
	var list: Array = _voices.get(event, [])
	list.erase(player)
	if is_instance_valid(player):
		player.queue_free()


# Leva o volume do player a to_db em seconds. Um fade novo cancela o anterior do mesmo player
# (a música que cala o tique-taque não briga com o fade de entrada dele).
func _fade(player: Node, to_db: float, seconds: float) -> Tween:
	if player.has_meta(&"fade"):
		var old: Variant = player.get_meta(&"fade")
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_db", to_db, seconds)
	player.set_meta(&"fade", tween)
	return tween


# Ouvinte: o centro da tela, em coordenadas globais (é onde o AudioStreamPlayer2D escuta).
func _listener() -> Vector2:
	var view: Viewport = get_viewport()
	return view.get_canvas_transform().affine_inverse() * (view.get_visible_rect().size * 0.5)


# ---------------------------------------------------------------- abaixamento por código

# Lê o bloco "duck_by_code" e guarda o volume base de cada barramento alvo (Music e Ambience).
func _setup_duck() -> void:
	var duck: Dictionary = _web_cfg.get("duck_by_code", {})
	_duck_events = duck.get("eventos", {})
	_duck_base.clear()
	for bus_name: Variant in duck.get("alvos", []):
		var index: int = AudioServer.get_bus_index(str(bus_name))
		if index >= 0:
			_duck_base[str(bus_name)] = AudioServer.get_bus_volume_db(index)
	var rest: float = GameData.num(duck, "padrao_db", 0.0)
	_duck_span = 0.0
	for key: Variant in _duck_events:
		_duck_span = maxf(_duck_span, absf(float(_duck_events[key]) - rest))
	_duck_attack_rate = _duck_span / maxf(GameData.num(duck, "ataque_s", 0.02), 0.001)
	_duck_release_rate = _duck_span / maxf(GameData.num(duck, "soltura_s", 0.3), 0.001)
	_duck_db = rest
	_duck_applied = rest


# Um evento da lista começou: o abaixamento dele fica por "segura_s".
func _duck_note(event: StringName) -> void:
	if _duck_events.has(str(event)):
		var duck: Dictionary = _web_cfg.get("duck_by_code", {})
		_duck_hold[str(event)] = GameData.num(duck, "segura_s", 0.25)


# Anda a rampa de abaixamento: vale o MAIOR desvio entre os eventos ativos (não a soma), desce com
# o ataque e sobe com a soltura, e vai para o volume dos barramentos Music e Ambience.
func _duck_step(delta: float) -> void:
	if _duck_events.is_empty() or _duck_base.is_empty():
		return
	var duck: Dictionary = _web_cfg.get("duck_by_code", {})
	var rest: float = GameData.num(duck, "padrao_db", 0.0)
	var target: float = rest
	for key: Variant in _duck_hold.keys():
		var left: float = float(_duck_hold[key]) - delta
		if left <= 0.0:
			_duck_hold.erase(key)
			continue
		_duck_hold[key] = left
		var db: float = float(_duck_events[key])
		if absf(db - rest) > absf(target - rest):
			target = db
	var deeper: bool = absf(target - rest) > absf(_duck_db - rest)
	var rate: float = _duck_attack_rate if deeper else _duck_release_rate
	_duck_db = move_toward(_duck_db, target, rate * delta)
	if not is_equal_approx(_duck_db, _duck_applied):
		_duck_applied = _duck_db
		for bus_name: Variant in _duck_base:
			var index: int = AudioServer.get_bus_index(str(bus_name))
			if index >= 0:
				AudioServer.set_bus_volume_db(index, float(_duck_base[bus_name]) + _duck_db)


## Quanto a música e o ambiente estão abaixados agora, em dB (0 ou negativo).
func duck_db() -> float:
	return _duck_db


# ---------------------------------------------------------------- ajudas da medida (AudioProbe)
# Só a sonda de medida do navegador (?audio_teste=1) usa estas; o jogo normal não chama.

## Verdadeiro se o evento existe no manifesto (sem aviso no console se não existir).
func has_event(event: StringName) -> bool:
	return _events.get(str(event), null) is Dictionary


## Verdadeiro se o evento é posicional no manifesto (toca num AudioStreamPlayer2D quando tem ponto).
func is_positional(event: StringName) -> bool:
	var spec: Variant = _events.get(str(event), null)
	return spec is Dictionary and bool((spec as Dictionary).get("positional", false))


## O ponto de escuta, no mesmo espaço do "at" de play().
func listener_point() -> Vector2:
	return _listener()


## O abaixamento que o evento pede para a música e o ambiente, em dB (NAN se ele não abaixa nada).
func duck_target_db(event: StringName) -> float:
	if not _duck_events.has(str(event)):
		return NAN
	return float(_duck_events[str(event)])


## Aciona só o abaixamento do evento, SEM tocar o som dele: dá para medir a queda da música sem o
## efeito somado na medida. Falso se o evento não abaixa nada.
func duck_only(event: StringName) -> bool:
	if not _duck_events.has(str(event)):
		return false
	_duck_note(event)
	return true


## Começa a música de luta sozinha (base, sem tensão), como ao entrar na primeira sala. Falso se
## ela não existe. Só para a medida; o jogo a liga pela sala.
func start_measurement_music() -> bool:
	if _fight_player == null or _fight_player.stream == null:
		return false
	_fight_enter()
	return true


# Ao sair: os barramentos voltam ao volume de base (um diretor novo não herda o abaixamento).
func _restore_buses() -> void:
	for bus_name: Variant in _duck_base:
		var index: int = AudioServer.get_bus_index(str(bus_name))
		if index >= 0:
			AudioServer.set_bus_volume_db(index, float(_duck_base[bus_name]))


# ---------------------------------------------------------------- ligações com o jogo

func _link(signal_ref: Signal, handler: Callable) -> void:
	if signal_ref.is_connected(handler):
		return
	signal_ref.connect(handler)
	_links.append([signal_ref, handler])


func _unbind_room() -> void:
	for pair: Array in _links:
		var signal_ref: Signal = pair[0]
		var handler: Callable = pair[1]
		if is_instance_valid(signal_ref.get_object()) and signal_ref.is_connected(handler):
			signal_ref.disconnect(handler)
	_links.clear()
	for id: Variant in _telegraphs:
		release(_telegraphs[id], 0.05)
	_telegraphs.clear()
	# [B] Hora Parada
	_frozen_target = 0.0
	_suspended_telegraphs.clear()
	_estalo_sounded = false
	# [/B]
	for index: Variant in _ambience_players:
		release(_ambience_players[index], AMBIENCE_FADE)
	_ambience_players.clear()
	_vent_left.clear()
	_rusty.clear()
	_stopped.clear()
	_room = null
	_world = null
	_scenery = null
	_sources = []


func _bind_hero(hero: Hero) -> void:
	if hero == null or hero == _hero:
		return
	_hero = hero
	hero.damaged.connect(_on_hero_damaged)
	hero.dodged.connect(_on_hero_dodged)
	hero.attack_started.connect(_on_hero_attack_started)
	hero.special_started.connect(_on_hero_special_started)
	hero.special_ready.connect(_on_hero_special_ready)
	hero.card_effect.connect(_on_card_effect)
	hero.hit_avoided.connect(_on_hero_hit_avoided)
	_seen_charges = -1


func _on_hero_damaged(_actor: Actor, _strike: Strike) -> void:
	play(&"hero_hurt")


func _on_hero_dodged(_origin: Vector2, _direction: Vector2) -> void:
	play(&"hero_dodge")
	# Passo Duplo: da 2ª esquiva em diante (a carga que já estava gasta quando esta começou).
	if _hero != null and _has_card(&"pressa_esquiva") and _hero.max_dodge_charges() - _hero.dodge_charges() >= 2:
		play(&"card_passo_duplo_segundo")
	# Passo em Eco: o zumbido que sobe no começo da esquiva (a explosão sai do card_effect).
	if _has_card(&"eco_esquiva"):
		play(&"card_passo_eco_armar")


# Um golpe atravessou o herói invencível na esquiva (a esquiva "certa", item E1 de design/inimigos-tiros.md).
func _on_hero_hit_avoided(_strike: Strike) -> void:
	play(&"hero_dodge_close")


func _on_hero_attack_started(combo_index: int) -> void:
	play(&"hero_attack_heavy" if combo_index >= 2 else &"hero_attack_light")
	# Golpe Arrastado: o fio do golpe; o 3º do combo (o tranco que trava o alvo) toca no lugar dele.
	if _has_card(&"pausa_ataque"):
		play(&"card_golpe_arrastado_trava" if combo_index >= 2 else &"card_golpe_arrastado")
	# Mão Ligeira: um fio de ar a cada golpe do combo mais rápido.
	if _has_card(&"pressa_ataque"):
		play(&"card_mao_ligeira_fio")


func _on_hero_special_started() -> void:
	# Badalada Oxidante: o sino abafado e rouco toca no lugar do brilho do sino (não soma ao hero_special).
	play(&"card_badalada_oxidante_anel" if _has_card(&"ferrugem_especial") else &"hero_special")


func _on_hero_special_ready() -> void:
	play(&"hero_special_ready")


# --- Sons de carta (P9, 02/12/2026) ---------------------------------------------------------------------------------

# O herói tem esta carta equipada (id de cards.json)?
func _has_card(card_id: StringName) -> bool:
	if _hero == null or not is_instance_valid(_hero):
		return false
	for modifier: CombatModifier in _hero.modifiers():
		if modifier.card_id == card_id:
			return true
	return false


# Passo Duplo: uma carga de esquiva voltou. Sem a carta (1 carga) não toca, e trocar de cartas ou de herói (as
# cargas máximas mudam) só reajusta a conta, sem som.
func _watch_dodge_charges() -> void:
	if _hero == null or not is_instance_valid(_hero):
		_seen_charges = -1
		return
	var charges: int = _hero.dodge_charges()
	var max_charges: int = _hero.max_dodge_charges()
	var regained: bool = _seen_charges >= 0 and max_charges == _seen_max_charges and charges > _seen_charges
	if regained and max_charges > 1 and _has_card(&"pressa_esquiva"):
		play(&"card_passo_duplo_carga")
	_seen_charges = charges
	_seen_max_charges = max_charges


# Gancho único dos efeitos de carta (Hero.card_effect). O que sai do estado de um inimigo (ferrugem que pega, Parado
# que começa e acaba, pulso) toca em _on_status_changed e _on_rust_pulsed; aqui ficam os efeitos que a carta anuncia.
func _on_card_effect(card_id: StringName, kind: StringName, at: Vector2, data: Dictionary) -> void:
	match kind:
		Hero.EFFECT_ECO_LANDS:
			match card_id:
				&"eco_especial":
					play(&"card_badalada_dupla_eco", _ground_to_global(at))
				&"eco_ataque":
					play(&"card_golpe_eco_fantasma")
				&"eco_esquiva":
					play(&"card_passo_eco_explode")
				&"combo_pos_imagem":
					play(&"combo_pos_imagem_golpe")
		Hero.EFFECT_STRIP_BORN:
			play(&"card_rastro_ferrugem_arrasto")
		Hero.EFFECT_STACK:
			# Só quem pisa no rastro (a Lâmina e a Oxidante já têm o seu som pelo estado do inimigo).
			if card_id == &"ferrugem_esquiva":
				play(&"card_rastro_ferrugem_chiado", _ground_to_global(at))
		Hero.EFFECT_WINDOW_ARMED:
			# Janela armada vem do Instante Perfeito (a Lento) e da Pós-imagem (o zumbido do combo).
			if card_id == &"pausa_esquiva":
				play(&"card_instante_perfeito")
			elif card_id == &"combo_pos_imagem":
				play(&"combo_pos_imagem_armar")
		Hero.EFFECT_RECHARGE:
			# Recarga também vem do Instante Perfeito (só para o HUD); a faísca e a pronta são da Badalada Rápida.
			if card_id != &"pressa_especial":
				return
			# Badalada Rápida: a faísca sobe com a barra (1 a 3); ao zerar a recarga, o clique de pronta.
			var progress: float = 1.0 - (_hero.special_cooldown_ratio() if _hero != null else 0.0)
			_play_progress(&"card_badalada_rapida_faisca", progress)
			if float(data.get("cooldown_left", 1.0)) <= 0.0:
				play(&"card_badalada_rapida_pronta")
		Hero.EFFECT_COMBO:
			match card_id:
				&"combo_estilhaco":
					play(&"combo_estilhaco")
				&"combo_tempo_guardado":
					play(&"combo_tempo_guardado")


# Toca um evento "por_progresso": o arquivo 1 até 1/3 da barra, o 2 até 2/3, o 3 depois.
func _play_progress(event: StringName, progress: float) -> Node:
	_pick_hint = 0 if progress <= 1.0 / 3.0 else (1 if progress <= 2.0 / 3.0 else 2)
	var player: Node = play(event)
	_pick_hint = -1
	return player


func _ground_to_global(at: Vector2) -> Vector2:
	return _world.ground_to_global(at) if _world != null else NOWHERE


# O estado de um inimigo mudou (EnemyStatus.changed): a ferrugem que pega (a 1ª pilha) e o Parado que começa e que
# acaba. Renovar ou somar pilha não toca de novo. Inimigo que morre perde os estados sem som.
func _on_status_changed(kind: StringName, stacks: int, _seconds_left: float, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	var id: int = enemy.get_instance_id()
	if kind == EnemyStatus.FERRUGEM:
		if stacks > 0 and not _rusty.has(id):
			_rusty[id] = true
			if enemy.is_alive():
				play(&"card_lamina_corroida_pega", enemy.global_position)
		elif stacks <= 0:
			_rusty.erase(id)
	elif kind == EnemyStatus.PARADO:
		if stacks > 0 and not _stopped.has(id):
			_stopped[id] = true
			play(&"card_badalada_muda_para", enemy.global_position)
		elif stacks <= 0 and _stopped.has(id):
			_stopped.erase(id)
			if enemy.is_alive():
				play(&"card_badalada_muda_solta", enemy.global_position)


# Um pulso de ferrugem num inimigo (EnemyStatus.pulsed). O limite de vozes e o intervalo mínimo vêm do manifesto.
func _on_rust_pulsed(_stacks: int, _damage: float, enemy: Enemy) -> void:
	if is_instance_valid(enemy):
		# Fricção: o pulso acelerado (0,33 s) toca no lugar do pulso da Lâmina Corroída.
		play(&"combo_friccao_pulso" if _has_card(&"combo_friccao") else &"card_lamina_corroida_pulso", enemy.global_position)


func _on_wave_started(index: int, _total: int) -> void:
	if index >= 1:
		play(&"ui_wave")
		_raise_tension()


func _on_room_cleared(_stats: Dictionary) -> void:
	play(&"ui_room_cleared")
	_fight_to(&"room_cleared", &"off")
	_clock_to_music(false)


func _on_hero_defeated(_stats: Dictionary) -> void:
	play(&"hero_death")
	_fight_to(&"hero_defeated", &"off")
	_clock_to_music(false)


func _on_spawn_warning_started(point: Vector2) -> void:
	if _world != null:
		play(&"enemy_spawn_warning", _world.ground_to_global(point))


func _on_gate_opened() -> void:
	if _world != null and _world.elevator != null:
		var pad: ElevatorPad = _world.elevator
		play(&"elevator_power_on", pad.to_global(Iso.to_screen(pad.rect.get_center())))


func _on_enemy_added(enemy: Enemy) -> void:
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.noticed_hero.connect(_raise_tension)
	enemy.telegraph_started.connect(_on_telegraph_started.bind(enemy))
	enemy.telegraph_cancelled.connect(_on_telegraph_cancelled.bind(enemy))
	enemy.struck.connect(_on_struck.bind(enemy))
	enemy.projectile_fired.connect(_on_projectile_fired.bind(enemy))
	enemy.status.changed.connect(_on_status_changed.bind(enemy))
	enemy.status.pulsed.connect(_on_rust_pulsed.bind(enemy))
	# [B] Hora Parada
	if enemy is Vigia:
		_bind_boss(enemy as Vigia)
	# [/B]


func _on_enemy_damaged(_actor: Actor, strike: Strike) -> void:
	if strike.kind != Strike.KIND_ATTACK and strike.kind != Strike.KIND_SPECIAL:
		return
	play(&"hero_hit_enemy_heavy" if strike.heavy else &"hero_hit_enemy")


func _on_enemy_died(enemy: Enemy) -> void:
	_stop_telegraph(enemy)
	var event: StringName = _enemy_event(enemy, "death")
	if event != &"":
		play(event, enemy.global_position)


func _on_telegraph_started(enemy: Enemy) -> void:
	_raise_tension()
	var event: StringName = _enemy_event(enemy, "telegraph")
	if event == &"":
		return
	_stop_telegraph(enemy)
	var player: Node = play(event, enemy.global_position)
	if player != null:
		_telegraphs[enemy.get_instance_id()] = player


func _on_telegraph_cancelled(enemy: Enemy) -> void:
	_stop_telegraph(enemy)
	play(&"enemy_telegraph_cancelled", enemy.global_position)


func _on_struck(enemy: Enemy) -> void:
	_telegraphs.erase(enemy.get_instance_id())
	var event: StringName = _enemy_event(enemy, "strike")
	if event != &"":
		play(event, enemy.global_position)
	if _enemy_event(enemy, "recover") != &"":
		_awaiting_recover[enemy.get_instance_id()] = enemy


# A brecha do inimigo começou (Enemy.State.RECOVERING depois do golpe): toca uma vez por brecha. O inimigo não tem sinal
# para isso; só quem golpeou e tem "recover" no manifesto é olhado, e sai da lista ao entrar na brecha ou ao desistir.
func _watch_recover() -> void:
	if _awaiting_recover.is_empty():
		return
	for id: int in _awaiting_recover.keys():
		# Variant primeiro: converter um inimigo já liberado (sala trocada no meio do golpe) dá erro a cada quadro.
		var entry: Variant = _awaiting_recover[id]
		if not is_instance_valid(entry):
			_awaiting_recover.erase(id)
			continue
		var enemy: Enemy = entry as Enemy
		if enemy == null or not enemy.is_alive():
			_awaiting_recover.erase(id)
		elif enemy.state == Enemy.State.RECOVERING:
			_awaiting_recover.erase(id)
			play(_enemy_event(enemy, "recover"), enemy.global_position)
		elif enemy.state != Enemy.State.STRIKING:
			_awaiting_recover.erase(id)


func _on_projectile_fired(projectile: Projectile, enemy: Enemy) -> void:
	var shot: StringName = _enemy_event(enemy, "shot")
	if shot != &"":
		play(shot, enemy.global_position)
	var loop: StringName = _enemy_event(enemy, "projectile")
	var player: Node = null
	if loop != &"":
		var voices: Array = _live_voices(loop)
		var limit: int = maxi(1, int(GameData.num(_spec(loop), "max_voices", 4.0)))
		if voices.size() < limit:
			player = start_loop(loop, projectile, Vector2.ZERO)
			if player != null:
				voices.append(player)
	# O ponteiro bate num pilar e crava (ou cai): o laço para e, ao cravar, o toque do metal.
	projectile.stuck.connect(_on_projectile_stopped.bind(player, _enemy_event(enemy, "projectile_stick")))
	projectile.landed.connect(_on_projectile_stopped.bind(player, &""))


func _on_projectile_stopped(projectile: Projectile, _at: Vector2, loop_player: Variant, stick: StringName) -> void:
	if loop_player != null:
		release(loop_player, 0.05)
	if stick != &"" and is_instance_valid(projectile):
		play(stick, projectile.global_position)


# O anúncio parou antes do fim (cancelado ou inimigo morto): o som dele para.
func _stop_telegraph(enemy: Enemy) -> void:
	var id: int = enemy.get_instance_id()
	if _telegraphs.has(id):
		release(_telegraphs[id], 0.05)
		_telegraphs.erase(id)


# Nome do evento de um inimigo (enemy_<chave>_<parte>); vazio se o inimigo não tem chave ou o
# manifesto não tem o evento.
func _enemy_event(enemy: Enemy, part: String) -> StringName:
	# [B] Hora Parada
	if enemy is Vigia:
		return _boss_event(enemy as Vigia, part)
	# [/B]
	var keys: Dictionary = _cfg.get("enemy_keys", {})
	var key: String = str(keys.get(str(enemy.enemy_id), ""))
	if key.is_empty():
		return &""
	var event: String = "enemy_%s_%s" % [key, part]
	return StringName(event) if _events.has(event) else &""


# ---------------------------------------------------------------- subida

func _on_ascent_started(_from_floor: int, _to_floor: int) -> void:
	var spec: Dictionary = _spec(&"elevator_ascent")
	release(_ascent_loop, GameData.num(spec, "fade_out_s", 0.6))
	_ascent_loop = start_loop(&"elevator_ascent", null, NOWHERE, GameData.num(spec, "fade_in_s", 0.4))
	_ascent_music_start()
	_fight_to(&"room_cleared", &"off")
	_clock_to_music(false)
	if _base_loop != null and is_instance_valid(_base_loop):
		_fade(_base_loop, SILENT_DB, GameData.num(spec, "fade_in_s", 0.4))


func _on_ascent_finished(_floor_number: int) -> void:
	var spec: Dictionary = _spec(&"elevator_ascent")
	play(&"elevator_arrival")
	release(_ascent_loop, GameData.num(spec, "fade_out_s", 0.6))
	_ascent_loop = null
	_ascent_music_stop()
	var base_spec: Dictionary = _spec(&"amb_room_base")
	if _base_loop != null and is_instance_valid(_base_loop):
		_fade(_base_loop, GameData.num(base_spec, "volume_db", 0.0), 1.0)
	if _pending_fight:
		_pending_fight = false
		_fight_enter()


func _ascent_music_start() -> void:
	var music: Dictionary = (_cfg.get("music", {}) as Dictionary).get("ascent", {})
	var stream: AudioStream = _stream(str(music.get("file", "")))
	if stream == null:
		return
	if "loop" in stream:
		stream.set("loop", true)
	if _ascent_music == null:
		_ascent_music = AudioStreamPlayer.new()
		_ascent_music.name = "AscentMusic"
		_ascent_music.bus = StringName(str(music.get("bus", "Music")))
		_ascent_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(_ascent_music)
	_ascent_music.stream = stream
	_ascent_music.volume_db = SILENT_DB
	_ascent_music.play()
	_fade(_ascent_music, GameData.num(music, "volume_db", 0.0), GameData.num(music, "fade_in_s", 0.5))


func _ascent_music_stop() -> void:
	if _ascent_music == null or not _ascent_music.playing:
		return
	var music: Dictionary = (_cfg.get("music", {}) as Dictionary).get("ascent", {})
	var tween: Tween = _fade(_ascent_music, SILENT_DB, GameData.num(music, "fade_out_s", 1.0))
	tween.finished.connect(_ascent_music.stop)


# ---------------------------------------------------------------- música de luta

func _build_music() -> void:
	var fight: Dictionary = (_cfg.get("music", {}) as Dictionary).get("fight", {})
	_fight_player = AudioStreamPlayer.new()
	_fight_player.name = "FightMusic"
	_fight_player.bus = StringName(str(fight.get("bus", "Music")))
	# Música sempre em stream (os efeitos de barramento só valem em stream), sem depender do
	# padrão do projeto.
	_fight_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_fight_player)
	var layers: Dictionary = fight.get("layers", {})
	var base: AudioStream = _stream(str(layers.get("base", "")))
	var tension: AudioStream = _stream(str(layers.get("tension", "")))
	if base != null and tension != null:
		_fight_sync = AudioStreamSynchronized.new()
		_fight_sync.stream_count = 2
		_fight_sync.set_sync_stream(0, base)
		_fight_sync.set_sync_stream(1, tension)
		_fight_player.stream = _fight_sync
	else:
		# Sem as camadas: a soma pronta, sem tensão separada.
		_fight_player.stream = _stream(str(fight.get("fallback", "")))


# A música de luta começa do zero: base entra, tensão espera.
func _fight_enter() -> void:
	if _fight_player == null or _fight_player.stream == null:
		return
	_tense = false
	_set_layer(SILENT_DB, 0)
	_set_layer(SILENT_DB, 1)
	_fight_player.volume_db = 0.0
	_fight_player.play()
	_fight_to(&"room_started", &"base")
	_clock_to_music(true)


func _raise_tension() -> void:
	if _tense or fight_state == &"off":
		return
	_tense = true
	_fight_to(&"first_alert_or_wave_2", &"tension")


# Leva as duas camadas aos volumes do estado do manifesto, com o fade dele. Se o estado é de
# silêncio, a música para no fim do fade.
func _fight_to(state: StringName, label: StringName) -> void:
	var fight: Dictionary = (_cfg.get("music", {}) as Dictionary).get("fight", {})
	var spec: Dictionary = (fight.get("states", {}) as Dictionary).get(str(state), {})
	if spec.is_empty():
		return
	fight_state = label
	if _fight_tween != null and _fight_tween.is_valid():
		_fight_tween.kill()
	var targets: Array[float] = [GameData.num(spec, "base_db", 0.0), GameData.num(spec, "tension_db", SILENT_DB)]
	var fade: float = maxf(GameData.num(spec, "fade_s", 1.0), 0.01)
	_fight_tween = create_tween()
	_fight_tween.set_parallel(true)
	for i: int in 2:
		_fight_tween.tween_method(_set_layer.bind(i), _fight_layers_db[i], targets[i], fade)
	if label == &"off":
		_fight_tween.chain().tween_callback(_fight_player.stop)


func _set_layer(value: float, index: int) -> void:
	_fight_layers_db[index] = value
	if _fight_sync != null:
		_fight_sync.set_sync_stream_volume(index, value)
	elif index == 0 and _fight_player != null:
		_fight_player.volume_db = value


# O tique-taque do ambiente cala quando a música de luta toca (ela já carrega o tique-taque).
func _clock_to_music(music_on: bool) -> void:
	var spec: Dictionary = _spec(&"amb_clock_tick")
	if spec.is_empty() or _clock_loop == null or not is_instance_valid(_clock_loop):
		return
	var db: float = GameData.num(spec, "volume_db_with_music", SILENT_DB) if music_on \
			else GameData.num(spec, "volume_db", 0.0)
	_fade(_clock_loop, db, GameData.num(spec, "fade_s", 1.0))


# ---------------------------------------------------------------- ambiente de cenário

# Laços gerais, que passam de sala em sala: base da sala e tique-taque. Começam uma vez só.
func _start_base_loop() -> void:
	if _base_loop == null or not is_instance_valid(_base_loop):
		_base_loop = start_loop(&"amb_room_base", null, NOWHERE, 1.0, false)


func _start_clock_loop() -> void:
	if _clock_loop == null or not is_instance_valid(_clock_loop):
		_clock_loop = start_loop(&"amb_clock_tick", null, NOWHERE, 1.0, false)
		_clock_to_music(fight_state != &"off")


func _refresh_kind(kind: StringName, listener: Vector2) -> void:
	var event: StringName = StringName("amb_%s" % kind)
	var spec: Dictionary = _spec(event)
	if spec.is_empty():
		return
	var limit: int = maxi(1, int(GameData.num(spec, "max_voices", 3.0)))
	var reach: float = GameData.num(spec, "max_distance_px", 600.0)
	var ranked: Array = []
	for i: int in _sources.size():
		if _sources[i]["kind"] != kind:
			continue
		var at: Vector2 = _sources[i]["at"]
		var distance: float = _scenery.to_global(at).distance_to(listener)
		if distance <= reach:
			ranked.append([distance, i])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var wanted: Dictionary = {}
	for rank: int in mini(limit, ranked.size()):
		wanted[int(ranked[rank][1])] = true
	for index: Variant in _ambience_players.keys():
		if _sources[int(index)]["kind"] == kind and not wanted.has(index):
			release(_ambience_players[index], AMBIENCE_FADE)
			_ambience_players.erase(index)
	for index: Variant in wanted:
		if _ambience_players.has(index) and is_instance_valid(_ambience_players[index]):
			continue
		if _starts_left <= 0:
			_ramp = true
			return
		_starts_left -= 1
		var player: Node = start_loop(event, _scenery, _sources[int(index)]["at"], AMBIENCE_FADE)
		if player != null:
			_ambience_players[index] = player


# Cada ralo sorteia quando solta o próximo jato.
func _start_vents() -> void:
	var spec: Dictionary = _spec(&"amb_steam_vent")
	var interval: Array = spec.get("interval_s", [6.0, 14.0])
	for i: int in _sources.size():
		if _sources[i]["kind"] == &"steam_vent":
			_vent_left[i] = _rng.randf_range(float(interval[0]) * 0.3, float(interval[1]))


func _tick_vents(elapsed: float, listener: Vector2) -> void:
	if _vent_left.is_empty():
		return
	var spec: Dictionary = _spec(&"amb_steam_vent")
	var interval: Array = spec.get("interval_s", [6.0, 14.0])
	var reach: float = GameData.num(spec, "max_distance_px", 700.0)
	for index: Variant in _vent_left.keys():
		var left: float = float(_vent_left[index]) - elapsed
		if left > 0.0:
			_vent_left[index] = left
			continue
		_vent_left[index] = _rng.randf_range(float(interval[0]), float(interval[1]))
		var at: Vector2 = _scenery.to_global(_sources[int(index)]["at"])
		if at.distance_to(listener) <= reach:
			play(&"amb_steam_vent", at)


# ---------------------------------------------------------------- Hora Parada
# [B] Hora Parada

## O quanto o efeito "frozen" está aplicado agora: 0 (som normal) a 1 (música e ambiente
## abafados). Testes e depuração.
func time_frozen_mix() -> float:
	return _frozen_mix


## Corte atual do passa-baixa de um barramento do efeito (Music, Ambience); 0 se ele não tem
## o filtro ou o filtro está desligado.
func time_lowpass_hz(bus_name: String) -> float:
	var filter: AudioEffectLowPassFilter = _time_filters.get(bus_name, null)
	if filter == null:
		return 0.0
	var index: int = AudioServer.get_bus_index(bus_name)
	for i: int in AudioServer.get_bus_effect_count(index):
		if AudioServer.get_bus_effect(index, i) == filter:
			return filter.cutoff_hz if AudioServer.is_bus_effect_enabled(index, i) else 0.0
	return 0.0


# O efeito de tempo: um passa-baixa (desligado) em cada barramento da lista de time_effects.frozen.
# Warnings nunca está nela: o aviso de perigo nunca é abafado.
func _setup_time_effects() -> void:
	var spec: Dictionary = _time_spec()
	for bus_name: Variant in spec.get("buses", []):
		var index: int = AudioServer.get_bus_index(str(bus_name))
		if index < 0 or str(bus_name) == WARNINGS_BUS or _time_filters.has(str(bus_name)):
			continue
		var filter: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
		filter.cutoff_hz = _open_cutoff_hz()
		AudioServer.add_bus_effect(index, filter)
		AudioServer.set_bus_effect_enabled(index, AudioServer.get_bus_effect_count(index) - 1, false)
		_time_filters[str(bus_name)] = filter


func _remove_time_effects() -> void:
	_frozen_mix = 0.0
	_frozen_target = 0.0
	_apply_time_effects()
	for bus_name: Variant in _time_filters:
		var index: int = AudioServer.get_bus_index(str(bus_name))
		if index < 0:
			continue
		for i: int in range(AudioServer.get_bus_effect_count(index) - 1, -1, -1):
			if AudioServer.get_bus_effect(index, i) == _time_filters[bus_name]:
				AudioServer.remove_bus_effect(index, i)
	_time_filters.clear()


func _time_spec() -> Dictionary:
	var effects: Dictionary = _cfg.get("time_effects", {})
	return effects.get("frozen", {})


func _open_cutoff_hz() -> float:
	return 20500.0


# Anda o efeito até o alvo, no tempo "fade_s" do manifesto (0,08 s).
func _step_time_effects(delta: float) -> void:
	if is_equal_approx(_frozen_mix, _frozen_target):
		return
	var fade: float = maxf(GameData.num(_time_spec(), "fade_s", 0.08), 0.001)
	_frozen_mix = move_toward(_frozen_mix, _frozen_target, delta / fade)
	_apply_time_effects()


func _apply_time_effects() -> void:
	var spec: Dictionary = _time_spec()
	var closed: float = GameData.num(spec, "lowpass_hz", 900.0)
	var open: float = _open_cutoff_hz()
	# O corte desce em escala de oitavas (por ouvido, não em Hz lineares).
	var cutoff: float = exp(lerpf(log(open), log(closed), _frozen_mix))
	for bus_name: Variant in _time_filters:
		var filter: AudioEffectLowPassFilter = _time_filters[bus_name]
		var index: int = AudioServer.get_bus_index(str(bus_name))
		if index < 0:
			continue
		filter.cutoff_hz = cutoff
		for i: int in AudioServer.get_bus_effect_count(index):
			if AudioServer.get_bus_effect(index, i) == filter:
				AudioServer.set_bus_effect_enabled(index, i, _frozen_mix > 0.0)
	_apply_time_pitch(GameData.num(spec, "pitch_scale", 1.0))


# O tom também cai: o barramento não tem escala de tom, então vai nos players de Music e Ambience.
func _apply_time_pitch(target: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var buses: Array = _time_spec().get("buses", [])
	for kind: String in ["AudioStreamPlayer", "AudioStreamPlayer2D"]:
		for node: Node in tree.root.find_children("*", kind, true, false):
			if not buses.has(str(node.get("bus"))):
				continue
			if not node.has_meta(&"pitch_base"):
				if _frozen_mix <= 0.0:
					continue
				node.set_meta(&"pitch_base", float(node.get("pitch_scale")))
			var base: float = float(node.get_meta(&"pitch_base"))
			node.set("pitch_scale", base * lerpf(1.0, target, _frozen_mix))
			if _frozen_mix <= 0.0:
				node.remove_meta(&"pitch_base")


func _on_time_stop_started() -> void:
	play(&"time_stop_start")
	_frozen_target = 1.0
	_estalo_sounded = false
	# Os avisos de golpe também ficam parados: o som para e volta de onde estava no fim da parada.
	_suspended_telegraphs.clear()
	for id: Variant in _telegraphs.keys():
		var instance: Object = instance_from_id(int(id))
		if instance is Enemy:
			_suspended_telegraphs.append(instance as Enemy)
		release(_telegraphs[id], 0.05)
	_telegraphs.clear()


func _on_time_stop_ended() -> void:
	play(&"time_stop_end")
	_frozen_target = 0.0
	_estalo_sounded = false
	# Aqui o aviso já foi ajustado (estalo_done vem antes): o som volta de T - telegraph_left().
	for enemy: Enemy in _suspended_telegraphs:
		if is_instance_valid(enemy) and enemy.state == Enemy.State.TELEGRAPH:
			var event: StringName = _enemy_event(enemy, "telegraph")
			if event == &"":
				continue
			var from: float = GameData.num(enemy.config, "telegraph") - enemy.telegraph_left()
			var player: Node = play(event, enemy.global_position, from)
			if player != null:
				_telegraphs[enemy.get_instance_id()] = player
	_suspended_telegraphs.clear()


func _on_time_stop_marked(enemy: Variant) -> void:
	if is_instance_valid(enemy):
		play(&"time_stop_mark", (enemy as Node2D).global_position)


func _on_time_stop_pulse(enemy: Variant) -> void:
	if not _estalo_sounded:
		_estalo_sounded = true
		play(&"time_stop_estalo")
	if is_instance_valid(enemy):
		play(&"time_stop_estalo_pulse", (enemy as Node2D).global_position)


func _on_time_stop_ready() -> void:
	play(&"time_stop_ready")


func _on_time_stop_denied() -> void:
	play(&"time_stop_denied")


# O Vigia: o aviso e o golpe de cada letra tocam os eventos boss_vigia_* (audio_events.json). A
# Estocada (D) toca o aviso a cada círculo e o golpe a cada batida; a trava do aviso é do som.
const _BOSS_TELEGRAPH: Dictionary = {
	"A": &"boss_vigia_telegraph_sweep", "B": &"boss_vigia_telegraph_pendulum",
	"C": &"boss_vigia_telegraph_bell", "D": &"boss_vigia_telegraph_stab",
}
const _BOSS_STRIKE: Dictionary = {"A": &"boss_vigia_sweep", "B": &"boss_vigia_pendulum", "C": &"boss_vigia_bell"}


func _boss_event(boss: Vigia, part: String) -> StringName:
	var attack: VigiaAttack = boss.current_attack
	if attack == null:
		return &""
	var table: Dictionary = _BOSS_TELEGRAPH if part == "telegraph" else (_BOSS_STRIKE if part == "strike" else {})
	var event: StringName = table.get(attack.letter, &"")
	return event if event != &"" and _events.has(str(event)) else &""


func _bind_boss(boss: Vigia) -> void:
	boss.entered.connect(func() -> void: play(&"boss_vigia_entrance"))
	boss.ring_spawned.connect(func() -> void: play(&"boss_vigia_ring"))
	boss.phase_changed.connect(func(_index: int) -> void: play(&"boss_vigia_phase2"))
	boss.boss_defeated.connect(func() -> void: play(&"boss_vigia_fall"))
	# O 1º círculo da Estocada já tocou com o começo do aviso; os outros tocam o seu.
	boss.circle_started.connect(func(index: int) -> void:
		if index > 0:
			play(&"boss_vigia_telegraph_stab", boss.global_position))
	boss.circle_struck.connect(func(_index: int) -> void: play(&"boss_vigia_stab", boss.global_position))
	# A lamina cai (stab_fall_s antes do golpe, 1 por circulo) e crava.
	boss.circle_stab_falling.connect(func(_index: int) -> void: play(&"boss_vigia_stab_land", boss.global_position))
# [/B]
