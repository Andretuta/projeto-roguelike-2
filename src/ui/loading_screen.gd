class_name LoadingScreen
extends CanvasLayer
## A transição do título para o jogo e a tela de carregamento. [2] Programador Líder, 02/12/2026; números em
## assets/data/ui_menu.json (bloco "carga"); direção em design/direcao-de-arte.md seção 9.
##
## O clique do título fecha uma íris em forma de mostrador (IrisWipe) sobre a tela. Com a tela coberta:
##   - se o aquecimento da 1ª sala já acabou (o caso de quem leu o título): nada de tela de carregamento, o sinal
##     ready_for_game sai na hora (a Main monta a sala atrás da íris) e reveal() abre a íris no jogo;
##   - se ainda falta arquivo: a tela de carregamento aparece e o progresso é o REAL do aquecimento (arquivos
##     recolhidos / arquivos da lista, FirstRoomWarmup.progress), nunca uma barra falsa. Quando chega a 100% (e a
##     tela ficou visível ao menos "visivel_min_s", para não piscar) o sinal sai.
## Nunca trava: se o progresso não anda por "parado_max_s", ou o total passa de "espera_max_s", o sinal sai mesmo
## assim (a sala lê o que faltar sozinha, como antes do aquecimento) e as animações seguem por tempo, não por progresso.
## Nenhuma espera inventada: só a íris (iris_fecha_s) e, quando a tela aparece, o mínimo para não piscar.

## A íris fechou e o aquecimento acabou (ou o prazo): a Main pode montar a sala agora, atrás da tela.
signal ready_for_game
## A íris começou a abrir (a sala já está montada atrás): a Main solta daqui a abertura do jogo ("Dia 4.381.") quando a tela de
## carregamento apareceu, para o título não embaralhar com o mostrador que sai.
signal revealing
## A íris abriu: a tela pode sair.
signal finished
## A tela de carregamento APARECEU de verdade (o aquecimento ainda faltava quando a íris fechou): é a hora de começar o som
## do carregamento. No caminho rápido (sem tela) este sinal e o loading_done nunca saem. Quem toca o som é o áudio
## (AudioDirector.bind_loading), não esta tela.
signal loading_started
## A espera acabou (100% ou o prazo) e a tela vai sair: é a hora de parar o som do carregamento (e do "pronto"). Sai uma
## vez, sempre depois do loading_started; também sai se a tela for tirada da árvore no meio, para o som nunca ficar preso.
signal loading_done

const LAYER_INDEX: int = 80
## Quadros que esperamos depois de a sala montar antes de abrir a íris: o quadro da montagem é longo, e a íris
## (um tween) pularia a abertura inteira de uma vez se começasse nele.
const SETTLE_FRAMES: int = 3
## Quadros mostrando 100% antes de avisar a Main (o quadro seguinte trava na montagem da sala).
const SHOW_FRAMES: int = 2

enum Phase { IDLE, CLOSING, LOADING, READY, HANDED, WAITING_ROOM, REVEALING, DONE }

var _cfg: Dictionary = {}
var _iris: IrisWipe = null
var _phase: Phase = Phase.IDLE
var _progress: Callable = Callable()
var _waited: float = 0.0
var _stalled: float = 0.0
var _last_progress: float = 0.0
var _shown_seconds: float = 0.0
var _shown_progress: float = 0.0
var _frames_left: int = 0
var _timed_out: bool = false
var _content: Control = null
var _view: LoadingView = null
# loading_started saiu e loading_done ainda não (o som do carregamento está "aberto").
var _audio_open: bool = false
## Troca de números (só nos testes): vale por cima do bloco "carga" dos dados.
var config_override: Dictionary = {}
## Segundos de tela de carregamento visível (para as medidas e os testes).
var visible_seconds: float = 0.0


func _init() -> void:
	name = "Loading"
	layer = LAYER_INDEX
	process_mode = Node.PROCESS_MODE_ALWAYS


## A tela está ligada nos dados ("carga.enabled").
static func enabled() -> bool:
	return UiMenuData.is_on(UiMenuData.section("carga"))


## Começa: fecha a íris. progress é um Callable sem argumentos que devolve de 0 a 1 (o aquecimento real); inválido
## vale 1 (nada a esperar).
func start(progress: Callable) -> void:
	if _phase != Phase.IDLE:
		return
	_cfg = UiMenuData.section("carga")
	for key: Variant in config_override:
		_cfg[key] = config_override[key]
	_progress = progress
	_iris = IrisWipe.new()
	_iris.center = GameData.vec2(_cfg, "iris_centro", Vector2(960.0, 640.0))
	add_child(_iris)
	_phase = Phase.CLOSING
	_iris.close(GameData.num(_cfg, "iris_fecha_s", 0.4)).finished.connect(_on_closed, CONNECT_ONE_SHOT)


## A sala já foi montada atrás da tela: abre a íris (depois de alguns quadros, ver SETTLE_FRAMES).
func reveal() -> void:
	if _phase != Phase.HANDED:
		return
	_phase = Phase.WAITING_ROOM
	_frames_left = SETTLE_FRAMES


## Em que parte está (para os testes).
func phase_name() -> String:
	return str(Phase.keys()[_phase])


## A tela de carregamento (o conteúdo, não a íris) está visível.
func is_content_visible() -> bool:
	return _content != null and _content.visible


## O progresso que a tela mostra agora, de 0 a 1 (a leitura suavizada do real).
func shown_progress() -> float:
	return _shown_progress


## O prazo estourou e a tela seguiu sem o aquecimento acabar.
func timed_out() -> bool:
	return _timed_out


## A íris (para os testes e fotos).
func iris() -> IrisWipe:
	return _iris


func _process(delta: float) -> void:
	match _phase:
		Phase.LOADING:
			_tick_loading(delta)
		Phase.READY:
			_frames_left -= 1
			if _frames_left <= 0:
				_phase = Phase.HANDED
				ready_for_game.emit()
		Phase.WAITING_ROOM:
			_frames_left -= 1
			if _frames_left <= 0:
				_open_iris()
	if _view != null and not _view.is_leaving():
		_view.set_progress(_shown_progress)


func _exit_tree() -> void:
	_close_audio()


func _on_closed() -> void:
	if _progress_value() >= 1.0:
		_ready_now()
		return
	_phase = Phase.LOADING
	_waited = 0.0
	_stalled = 0.0
	_last_progress = _progress_value()
	_shown_progress = _last_progress
	_show_content()


func _tick_loading(delta: float) -> void:
	_waited += delta
	var value: float = _progress_value()
	if value > _last_progress + 0.0001:
		_last_progress = value
		_stalled = 0.0
	else:
		_stalled += delta
	var smooth: float = maxf(0.01, GameData.num(_cfg, "suaviza_s", 0.2))
	_shown_progress = move_toward(_shown_progress, value, delta / smooth)
	if is_content_visible():
		_shown_seconds += delta
		visible_seconds = _shown_seconds
	var min_visible: float = GameData.num(_cfg, "visivel_min_s", 0.4)
	if value >= 1.0 and _shown_progress >= 0.999 and _shown_seconds >= min_visible:
		_ready_now()
	elif _stalled >= GameData.num(_cfg, "parado_max_s", 5.0) or _waited >= GameData.num(_cfg, "espera_max_s", 12.0):
		_timed_out = true
		_ready_now()


# Tudo pronto (ou o prazo): mostra 100% por alguns quadros e avisa a Main.
func _ready_now() -> void:
	_close_audio()
	_shown_progress = 1.0 if not _timed_out else _shown_progress
	_phase = Phase.READY
	_frames_left = SHOW_FRAMES


func _open_iris() -> void:
	_phase = Phase.REVEALING
	_hide_content()
	revealing.emit()
	_iris.open(GameData.num(_cfg, "iris_abre_s", 0.4)).finished.connect(_on_opened, CONNECT_ONE_SHOT)


func _on_opened() -> void:
	_phase = Phase.DONE
	finished.emit()


func _progress_value() -> float:
	if not _progress.is_valid():
		return 1.0
	return clampf(float(_progress.call()), 0.0, 1.0)


# O conteúdo da tela de carregamento (o desenho está em loading_view.gd): só aparece se a sala ainda carrega.
func _show_content() -> void:
	_view = LoadingView.new()
	_content = _view
	add_child(_view)
	_view.build(_cfg)
	_view.set_progress(_shown_progress)
	_view.enter()
	_audio_open = true
	loading_started.emit()


# O som do carregamento fecha uma vez, e só se chegou a abrir.
func _close_audio() -> void:
	if _audio_open:
		_audio_open = false
		loading_done.emit()


# A saída: o conteúdo some junto da íris que abre (o herói arranca, o mostrador encolhe).
func _hide_content() -> void:
	if _view != null:
		_view.leave(GameData.num(_cfg, "sai_s", 0.3))


## Quanto a abertura do jogo espera depois de a íris começar a abrir: carga.titulo_atraso_s se a tela de carregamento apareceu
## (o mostrador sai nesse tempo), 0 se não apareceu (nada a desembaralhar).
func opening_delay() -> float:
	if _view == null:
		return 0.0
	return maxf(0.0, GameData.num(_cfg, "titulo_atraso_s", 0.2))


## O conteúdo (para os testes e fotos); null enquanto a tela de carregamento não apareceu.
func view() -> LoadingView:
	return _view
