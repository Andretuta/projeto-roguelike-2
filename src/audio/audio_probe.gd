class_name AudioProbe
extends Node
## Modo de teste do som no navegador: mede o atraso entre o jogo mandar tocar e o som sair.
##
## Só liga com a chave "?audio_teste=1" no endereço da página (só na web; combina com
## "?audio=stream" e "?audio=sample", que o AudioDirector já lê). Sem a chave este nó nem é criado e
## o jogo não muda em nada.
##
## O que faz, depois do clique do título (que também destrava o som no navegador):
##   - a partida não começa: sem sala, sem inimigos, sem música e sem ambiente (a Main só liga a
##     sonda no lugar de começar a torre);
##   - espera START_DELAY_S (o som de começar do título acaba) e o registro das amostras terminar;
##   - toca EVENT (hero_hit_enemy) COUNT vezes, uma a cada INTERVAL_S, por relógio fixo do jogo
##     (soma dos deltas, sem acumular erro); o primeiro arquivo do evento e sem variação de tom
##     (AudioDirector.measurement), para a medida não variar com o arquivo sorteado;
##   - o instante de cada golpe é marcado DENTRO do jogo, com performance.now() do navegador, no
##     mesmo quadro e logo antes do play (não é o instante do clique de um robô);
##   - deixa tudo em window.timerush_audio_teste para a página ler (ver publish_setup).
##
## O que a página lê em window.timerush_audio_teste:
##   estado          "esperando" (antes do primeiro golpe), "tocando", "pronto" (1,0 s depois do último)
##   plays           performance.now() em ms de cada golpe, um por play, em ordem
##   ctx_tempo_s     AudioContext.currentTime no mesmo instante (null se o contexto não é alcançável)
##   tipo_de_voz     como a voz de cada golpe tocou: 1 stream, 2 amostra, 0 padrão, -1 nada tocou
##   falhas          quantos golpes não tiveram voz
##   atrasos_de_quadro  quantos golpes saíram atrasados por quadro longo (relógio refeito)
##   modo            "stream", "sample" ou "padrao" (o que o manifesto manda)
##   contexto        foto do AudioContext (estado, taxa, latências, saída), refeita ao fim
##   volume_db_da_voz  o volume_db que cada voz tinha ao tocar (null se nada tocou)
##   ganhos          por golpe em AMOSTRA, o ganho que o navegador aplica de fato (por barramento da
##                   voz: l, r, l_db, r_db do volume da voz e barramento_db; mais master_db); null nos
##                   golpes em stream. É o que decide se o volume do player chega à voz de amostra.
##   volume_pedido_db  o ?audio_vol= da página (null se não foi pedido)
##   latencia_motor_s, taxa_motor_hz, estava_mudo, tempo_zero_ms, total, intervalo_s, evento, versao
##
## Chave extra "?audio_vol=-16": todo evento toca com esse volume (dB), nos dois modos, no lugar do
## manifesto. Com o mesmo volume, o pico tem de cair igual em stream e em amostra.
## A sonda também desliga o mudo geral do jogo (o botão de som do título): medida muda não mede.
## A janela de cada golpe para o detector é de plays[i] até plays[i+1] (o último, até +INTERVAL_S).
##
## Chaves extras (01/12/2026, pedido do Release Manager; valem só com ?audio_teste=1):
##   ?audio_evento=ui_click   toca este evento do manifesto no lugar de hero_hit_enemy (um evento que
##                            não existe é ignorado e fica o padrão). Vale o volume, o barramento e o
##                            modo (stream ou amostra) que o manifesto e o ?audio= mandam.
##   ?audio_em=x,y            para eventos posicionais: o ponto de som, em px, a partir do ouvinte
##                            (ex.: 300,0 = à direita). Sem a chave, um evento posicional toca no
##                            ouvinte (0,0): é um AudioStreamPlayer2D do mesmo jeito.
##   ?audio_modo=abaixa       a medida da Badalada SEM o efeito: liga a música de luta sozinha e, a
##                            cada golpe, aciona só o abaixamento do evento (?audio_evento=hero_special),
##                            sem tocar o som dele. O analisador vê só a música cair (e voltar). Espera
##                            MUSIC_DELAY_S antes do primeiro, para a música entrar inteira.
## Em tipo_de_voz o abaixamento sem som é 3 (não conta como falha). A página lê também modo_de_medida
## ("golpe" ou "abaixamento"), posicional (true se o golpe toca no ponto) e abaixamento_pedido_db.

## Emitido quando o último golpe e a espera depois dele acabaram.
signal finished

## Nome da chave na página (?audio_teste=1).
const PAGE_KEY: String = "audio_teste"
const VOLUME_KEY: String = "audio_vol"
const WINDOW_NAME: String = "timerush_audio_teste"
const EVENT_KEY: String = "audio_evento"
const MODE_KEY: String = "audio_modo"
const AT_KEY: String = "audio_em"
## O evento de sempre (o que vale sem ?audio_evento=).
const EVENT: StringName = &"hero_hit_enemy"
const COUNT: int = 30
const INTERVAL_S: float = 1.0
## Depois do clique, espera isto antes do primeiro golpe: o som de começar do título acaba antes.
const START_DELAY_S: float = 2.0
## Com a música ligada (?audio_modo=abaixa): a base entra em 1,5 s; o resto é folga.
const MUSIC_DELAY_S: float = 5.0
## tipo_de_voz de um golpe que só acionou o abaixamento (sem som).
const KIND_DUCK: int = 3
const LAYER_INDEX: int = 120

enum State { IDLE, WAITING, SHOOTING, DONE }

var state: State = State.IDLE
## Instante (ms, performance.now na web) de cada golpe, marcado no mesmo quadro do play.
var marks: Array[float] = []
## Como cada voz tocou: 1 stream, 2 amostra, 0 padrão, -1 nada tocou.
var voice_types: Array[int] = []
## O volume_db que cada voz tinha ao tocar (NAN se nada tocou).
var voice_volumes: Array[float] = []
var failures: int = 0
var late_frames: int = 0
## Em que segundo do relógio da sonda (soma dos deltas desde o clique) saiu cada golpe.
var shot_times: Array[float] = []
## Fala com a página (JavaScriptBridge). Os testes desligam e usam o relógio da máquina.
var js: bool = OS.has_feature("web")
## Quem toca o golpe e devolve a voz. O padrão é audio.play(EVENT); os testes trocam.
var play_fn: Callable = Callable()
var audio: AudioDirector = null
## O evento de cada golpe (?audio_evento=; sem a chave, hero_hit_enemy).
var event: StringName = EVENT
## Deslocamento do ponto de som a partir do ouvinte (?audio_em=); NOWHERE = não pedido.
var event_offset: Vector2 = AudioDirector.NOWHERE
## ?audio_modo=abaixa: música sozinha e só o abaixamento do evento, sem o som dele.
var duck_only: bool = false

var _elapsed: float = 0.0
var _next_at: float = 0.0
var _start_delay: float = START_DELAY_S
var _label: Label = null


## Só para testes na área de trabalho (tests/smoke/audio_probe_check.gd): faz wanted() dizer sim
## sem a página. O jogo nunca liga isto.
static var forced: bool = false


## Verdadeiro se a página tem "?audio_teste=1". Fora da web é sempre falso (salvo o forced dos testes).
static func wanted() -> bool:
	if forced:
		return true
	if not OS.has_feature("web"):
		return false
	return parse_key(JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s')" % PAGE_KEY))


## "1" liga; qualquer outra coisa (ou nada) não.
static func parse_key(value: Variant) -> bool:
	return value != null and str(value).strip_edges() == "1"


## O valor de "?audio_vol=" em dB (de -80 a +6); NAN se não veio ou não vale.
static func parse_volume(value: Variant) -> float:
	if value == null:
		return NAN
	var text: String = str(value).strip_edges()
	if not text.is_valid_float():
		return NAN
	var db: float = text.to_float()
	return db if db >= -80.0 and db <= 6.0 else NAN


static func page_volume() -> float:
	if not OS.has_feature("web"):
		return NAN
	return parse_volume(JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s')" % VOLUME_KEY))


## O valor de "?audio_evento=": só letras minúsculas, números e "_"; qualquer outra coisa é vazio
## (nada vem da página para dentro do jogo sem passar por aqui).
static func parse_event(value: Variant) -> StringName:
	if value == null:
		return &""
	var text: String = str(value).strip_edges().to_lower()
	if text.is_empty() or text.length() > 64:
		return &""
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		var ok: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57) or code == 95
		if not ok:
			return &""
	return StringName(text)


## "?audio_modo=abaixa" liga o modo da música sozinha; qualquer outra coisa não.
static func parse_mode(value: Variant) -> bool:
	return value != null and str(value).strip_edges().to_lower() == "abaixa"


## "?audio_em=x,y" em px (de -4000 a 4000); NOWHERE se não veio ou não vale.
static func parse_offset(value: Variant) -> Vector2:
	if value == null:
		return AudioDirector.NOWHERE
	var parts: PackedStringArray = str(value).strip_edges().split(",")
	if parts.size() != 2 or not parts[0].strip_edges().is_valid_float() or not parts[1].strip_edges().is_valid_float():
		return AudioDirector.NOWHERE
	var point: Vector2 = Vector2(parts[0].strip_edges().to_float(), parts[1].strip_edges().to_float())
	if absf(point.x) > 4000.0 or absf(point.y) > 4000.0:
		return AudioDirector.NOWHERE
	return point


static func _page_value(key: String) -> Variant:
	if not OS.has_feature("web"):
		return null
	return JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s')" % key)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


## Liga a sonda ao diretor de áudio e o põe em modo de medida.
func bind(director: AudioDirector) -> void:
	audio = director
	audio.measurement = true
	if js:
		audio.measurement_volume_db = page_volume()
		apply_page_keys(_page_value(EVENT_KEY), _page_value(MODE_KEY), _page_value(AT_KEY))


## Aplica ?audio_evento=, ?audio_modo= e ?audio_em= (os textos crus da página). Evento que não existe
## no manifesto é ignorado: fica o padrão.
func apply_page_keys(event_text: Variant, mode_text: Variant, offset_text: Variant) -> void:
	var wanted: StringName = parse_event(event_text)
	if wanted != &"":
		if audio != null and audio.has_event(wanted):
			event = wanted
		else:
			print("AudioProbe: evento '%s' não existe no manifesto; fica %s" % [wanted, event])
	duck_only = parse_mode(mode_text)
	event_offset = parse_offset(offset_text)


## Chamada quando o título começa: arma o relógio e publica o estado para a página.
func begin() -> void:
	if state != State.IDLE:
		return
	var was_muted: bool = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, false)
	state = State.WAITING
	_elapsed = 0.0
	_start_delay = START_DELAY_S
	if duck_only and audio != null and audio.start_measurement_music():
		_start_delay = MUSIC_DELAY_S
	_next_at = _start_delay
	_build_label()
	publish_setup(was_muted)
	set_process(true)
	print("AudioProbe: medida ligada (%d golpes de %s a cada %.1f s, modo %s, medida %s)" % [
			COUNT, event, INTERVAL_S, mode_name(), measure_name()])


func _process(delta: float) -> void:
	_elapsed += delta
	match state:
		State.WAITING:
			if _elapsed >= _start_delay and (audio == null or audio.samples_pending() == 0):
				state = State.SHOOTING
				_next_at = _elapsed
				_set_state_on_page("tocando")
				_step()
		State.SHOOTING:
			_step()


## O relógio fixo: um golpe a cada INTERVAL_S; um quadro longo não faz dois golpes juntos.
func _step() -> void:
	if state != State.SHOOTING or _elapsed < _next_at:
		return
	if marks.size() < COUNT:
		_shoot()
		_next_at += INTERVAL_S
		if _next_at < _elapsed:
			late_frames += 1
			_next_at = _elapsed + INTERVAL_S
	else:
		state = State.DONE
		_set_state_on_page("pronto")
		print("AudioProbe: pronto (%d golpes, %d sem voz)" % [marks.size(), failures])
		finished.emit()


# O instante é marcado imediatamente antes do play, no mesmo quadro.
func _shoot() -> void:
	shot_times.append(_elapsed)
	_mark()
	var voice: Node = null
	var kind: int = -1
	if play_fn.is_valid():
		voice = play_fn.call() as Node
	elif audio != null and duck_only:
		kind = KIND_DUCK if audio.duck_only(event) else -1
	elif audio != null:
		voice = audio.play(event, play_point())
	if voice != null:
		kind = int(voice.get("playback_type"))
	if kind < 0:
		failures += 1
	voice_types.append(kind)
	var volume: float = float(voice.get("volume_db")) if voice != null else NAN
	voice_volumes.append(volume)
	if js:
		JavaScriptBridge.eval("window.timerush_audio_voz(%d, %s)" % [kind, "null" if is_nan(volume) else str(volume)])
	_update_label()


func _mark() -> void:
	var raw: Variant = JavaScriptBridge.eval("window.timerush_audio_marca()") if js else null
	marks.append(float(raw) if raw != null else float(Time.get_ticks_usec()) / 1000.0)


## "stream", "sample" ou "padrao" (o manifesto manda), como o diretor de áudio está agora.
func mode_name() -> String:
	if audio != null and audio.forced_playback != "":
		return audio.forced_playback
	return "padrao"


## "golpe" (toca o som do evento) ou "abaixamento" (só a música cai, sem o som).
func measure_name() -> String:
	return "abaixamento" if duck_only else "golpe"


## Onde o golpe toca: o ponto pedido em ?audio_em= a partir do ouvinte; um evento posicional sem a
## chave toca no ouvinte; os outros, sem ponto (NOWHERE).
func play_point() -> Vector2:
	if audio == null:
		return AudioDirector.NOWHERE
	if event_offset != AudioDirector.NOWHERE:
		return audio.listener_point() + event_offset
	if audio.is_positional(event):
		return audio.listener_point()
	return AudioDirector.NOWHERE


## Cria window.timerush_audio_teste e as funções que a sonda chama na página.
func publish_setup(was_muted: bool = false) -> void:
	if not js:
		return
	var duck_target: float = audio.duck_target_db(event) if audio != null else NAN
	JavaScriptBridge.eval(SETUP_JS % [str(event), COUNT, str(INTERVAL_S), mode_name(), str(was_muted),
			str(AudioServer.get_output_latency()), int(AudioServer.get_mix_rate()),
			"null" if audio == null or is_nan(audio.measurement_volume_db) else str(audio.measurement_volume_db),
			measure_name(), str(play_point() != AudioDirector.NOWHERE),
			"null" if is_nan(duck_target) else str(duck_target)])


func _set_state_on_page(value: String) -> void:
	if js:
		JavaScriptBridge.eval("window.timerush_audio_teste.atrasos_de_quadro = %d" % late_frames)
		JavaScriptBridge.eval("window.timerush_audio_estado('%s')" % value)


func _build_label() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = LAYER_INDEX
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24.0, 24.0)
	_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(_label)
	_update_label()


func _update_label() -> void:
	if _label != null:
		_label.text = "audio_teste %s %s  %d/%d" % [mode_name(), event, marks.size(), COUNT]


const SETUP_JS: String = """
(function () {
  var s = {
    versao: 1, evento: '%s', total: %d, intervalo_s: %s, modo: '%s', estado: 'esperando',
    estava_mudo: %s, latencia_motor_s: %s, taxa_motor_hz: %d, volume_pedido_db: %s,
    modo_de_medida: '%s', posicional: %s, abaixamento_pedido_db: %s,
    tempo_zero_ms: performance.timeOrigin,
    plays: [], ctx_tempo_s: [], tipo_de_voz: [], volume_db_da_voz: [], ganhos: [], falhas: 0,
    atrasos_de_quadro: 0, contexto: null
  };
  window.timerush_audio_teste = s;
  function achar() {
    try { if (GodotAudio && GodotAudio.ctx) { return GodotAudio.ctx; } } catch (e) {}
    try { if (window.__audioContexts && window.__audioContexts.length) { return window.__audioContexts[0]; } } catch (e) {}
    return null;
  }
  function foto() {
    var c = achar();
    if (!c) { return { disponivel: false }; }
    var r = { disponivel: true, estado: c.state, taxa_hz: c.sampleRate, latencia_base_s: c.baseLatency,
              latencia_saida_s: c.outputLatency, tempo_s: c.currentTime };
    try { var o = c.getOutputTimestamp(); r.saida_contexto_s = o.contextTime; r.saida_relogio_ms = o.performanceTime; } catch (e) {}
    return r;
  }
  window.timerush_audio_marca = function () {
    var t = performance.now();
    var c = achar();
    s.plays.push(t);
    s.ctx_tempo_s.push(c ? c.currentTime : null);
    return t;
  };
  function em_db(x) { return x > 0 ? 20 * Math.log10(x) : -200; }
  // Em amostra: o ganho que o navegador aplica DE FATO (o volume que o motor mandou para a voz e o
  // volume dos barramentos por onde ela passa). Lido logo depois do play, no mesmo quadro.
  function ganhos_da_amostra() {
    try {
      var nos = Array.from(GodotAudio.sampleNodes.values());
      var no = nos[nos.length - 1];
      if (!no) { return null; }
      var g = { barramentos: [], master_db: em_db(GodotAudio.buses[0]._gainNode.gain.value) };
      no._sampleNodeBuses.forEach(function (snb, bus) {
        g.barramentos.push({ indice: bus.getId(), l: snb._l.gain.value, r: snb._r.gain.value,
                             l_db: em_db(snb._l.gain.value), r_db: em_db(snb._r.gain.value),
                             barramento_db: em_db(bus._gainNode.gain.value) });
      });
      return g;
    } catch (e) { return { erro: String(e) }; }
  }
  window.timerush_audio_voz = function (tipo, volume_db) {
    if (tipo < 0) { s.falhas += 1; }
    s.tipo_de_voz.push(tipo);
    s.volume_db_da_voz.push(volume_db);
    s.ganhos.push(tipo === 2 ? ganhos_da_amostra() : null);
    return 1;
  };
  window.timerush_audio_estado = function (estado) {
    s.estado = estado;
    s.contexto = foto();
    return s.contexto.estado || '';
  };
  s.contexto = foto();
  return 1;
})()
"""
