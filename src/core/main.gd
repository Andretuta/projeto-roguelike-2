extends Node
## Cena inicial: o título, a tentativa na torre (TowerRun), o HUD, as telas da
## tentativa (abertura, morte com "Dia {n}." e final "Continua.") e a pausa. É o
## único lugar que conhece ao mesmo tempo o jogo, o HUD, as telas e o JamSave.
##
## Ordem do jogo do jam (design/versao-jam.md): título -> clique -> sala 1 -> subida
## -> ... -> sala 4 -> "Continua." -> jogar de novo. Morrer: a queda do herói (0,8 s), tela escura
## depois de 0,55 s, "Dia {n}.", fala do Relojoeiro e o herói de pé na sala 1 em 3,5 s. Nada toca antes do clique
## do título (no navegador o clique é o que destrava o som).
##
## Argumentos depois de "--" na linha de comando:
##   --debug-ai          mostra o estado de cada inimigo e registra as transições
##   --start-floor=N     começa a tentativa no andar N (a partir de 1), para testes
##   --room=<sala>       abre só essa sala de combat_rooms.json (por exemplo casa_pesos_1);
##                       o mesmo vale pelo dado "tower.start_room" (o argumento ganha)
##   --torre=<nome>      usa outra torre de tower.variants (salao: o salão de antes)
##   --seed=N            a semente da primeira tentativa (as outras usam N+1, N+2...); sem
##                       ela, cada tentativa sorteia a sua. Ela fica no log: "[tentativa]"
##   --sem-titulo        começa direto, sem a tela de título
##   --sem-salvar        não grava mortes nem o mudo (o robô já liga sozinho)
##   --autoplay=<modo>   liga o robô de playtest (tests/playtest/autoplay_bot.gd)
##   --com-oferta        o robô de playtest joga COM a tela de oferta de cartas (sem este argumento ele
##                       joga sem ela: a oferta não abre e o elevador sobe como antes)
## Quando outra cena instancia esta (sondas e testes), o título não aparece.
## Na página (web), "?audio_teste=1" troca a partida pela medida de som (AudioProbe).

## Uma sala nova começou: no começo, depois de cada recomeço e na troca de sala
## da cena de subida.
signal room_started(room: CombatRoom)

const HUD_SCENE: PackedScene = preload("res://scenes/ui/combat_hud.tscn")
const AUTOPLAY_SCRIPT: String = "res://tests/playtest/autoplay_bot.gd"
const AUTOPLAY_ARG: String = "--autoplay"
const START_FLOOR_ARG: String = "--start-floor="
const ROOM_ARG: String = "--room="
const TOWER_ARG: String = "--torre="
const SEED_ARG: String = "--seed="
const NO_TITLE_ARG: String = "--sem-titulo"
const OFFER_ARG: String = "--com-oferta"
const SAVE_ARG: String = "--salvar"

var run: TowerRun = null
var room: CombatRoom = null
var hud: CombatHud = null
var audio: AudioDirector = null
var screens: RunScreens = null
## A tela de oferta de cartas (depois de cada sala vencida, antes da subida).
var offer_screen: CardOfferScreen = null
## A tela de título (null quando a partida começa direto).
var title: TitleScreen = null
## A sonda de medida do som no navegador (só com ?audio_teste=1 na página; senão null).
var probe: AudioProbe = null
## A íris e a tela de carregamento entre o clique do título e a sala 1 (null fora desse trecho).
var loading: LoadingScreen = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Palette.NIGHT_DEEP)
	if _has_arg(AUTOPLAY_ARG) and not _has_arg(SAVE_ARG):
		# O robô não mexe no dia nem no mudo de quem joga nesta máquina.
		JamSave.persist = false
	AudioServer.set_bus_mute(0, JamSave.muted())
	_start_autoplay_if_asked()
	run = TowerRun.new()
	run.name = "Run"
	run.process_mode = Node.PROCESS_MODE_PAUSABLE
	run.tower_name = _arg_value(TOWER_ARG)
	run.hero_damage_scale = JamSave.mercy_scale()
	run.saved_deaths = JamSave.deaths()
	run.final_screen = true
	# Cada tentativa sorteia a ordem e as ondas; --seed=N repete a partida.
	run.enable_draw(int(_arg_value(SEED_ARG)) if _has_arg(SEED_ARG) else -1)
	# A oferta de cartas abre no jogo; o robô de playtest só a enfrenta com --com-oferta.
	if not _has_arg(AUTOPLAY_ARG) or _has_arg(OFFER_ARG):
		run.enable_offers()
	add_child(run)
	var grade: ScreenGrade = ScreenGrade.new()
	grade.name = "ScreenGrade"
	grade.setup(GameData.screen_finish())
	add_child(grade)
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.bind_run(run)
	screens = RunScreens.new()
	screens.name = "Screens"
	add_child(screens)
	offer_screen = CardOfferScreen.new()
	offer_screen.name = "OfferScreen"
	add_child(offer_screen)
	run.offer_opened.connect(_on_offer_opened)
	offer_screen.card_chosen.connect(_on_card_chosen)
	audio = AudioDirector.new()
	audio.name = "Audio"
	add_child(audio)
	audio.bind_run(run)
	audio.bind_screens(screens)
	audio.bind_offer(offer_screen)
	audio.bind_card_slots(hud.card_slots())
	run.room_started.connect(_on_room_started)
	run.hero_fell.connect(_on_hero_fell)
	run.run_finished.connect(_on_run_finished)
	screens.play_again_pressed.connect(run.restart)
	if _wants_title():
		title = TitleScreen.new()
		title.name = "Title"
		add_child(title)
		run.warm_first_room()
		audio.bind_title(title)
		if AudioProbe.wanted():
			# Medida de som no navegador (?audio_teste=1): no lugar da partida, a sonda.
			_start_audio_probe()
		else:
			title.started.connect(_on_title_started, CONNECT_ONE_SHOT)
	else:
		_begin(false)


func _unhandled_input(event: InputEvent) -> void:
	if title != null and not title.has_begun():
		return
	# A íris do clique cobre o jogo: a pausa só vale depois que ela abriu.
	if loading != null:
		return
	# Com a tela de oferta aberta o jogo já está parado: a pausa não se mistura com ela.
	if offer_screen != null and offer_screen.is_open():
		return
	if event.is_action_pressed(&"pause"):
		get_tree().paused = not get_tree().paused
		hud.set_paused(get_tree().paused)


# Modo de teste do som (src/audio/audio_probe.gd): depois do clique do título a torre não começa;
# a sonda toca o golpe do herói 30 vezes, sem música, sem ambiente e sem inimigos.
func _start_audio_probe() -> void:
	probe = AudioProbe.new()
	probe.name = "AudioProbe"
	add_child(probe)
	probe.bind(audio)
	hud.visible = false
	title.started.connect(probe.begin, CONNECT_ONE_SHOT)


# Monta a torre e começa a tentativa. Na primeira partida do save (nenhuma morte,
# nenhuma chegada ao fim), a abertura: "Dia 4.381." e "De novo você.".
func _begin(with_opening: bool = true, opening_delay: float = 0.0) -> void:
	var only_room: String = _start_room()
	if only_room != "":
		run.start_room(only_room)
	else:
		run.start(_start_floor())
	if with_opening and JamSave.deaths() == 0 and JamSave.wins() == 0:
		_show_opening(opening_delay)


func _show_opening(delay: float = 0.0) -> void:
	var cfg: Dictionary = GameData.jam()
	screens.show_opening(JamSave.day(), str(cfg.get("opening_line", "hist.abertura")),
			GameData.num(cfg, "opening_seconds", 3.0), delay)


# O clique do título. Com a tela de carregamento ligada (assets/data/ui_menu.json, "carga"), a íris fecha sobre o título,
# a sala 1 é montada atrás dela quando o aquecimento acabou (a tela mostra o progresso real se ainda faltar) e a íris
# abre no jogo. Desligada, a sala é montada no clique, como antes.
func _on_title_started() -> void:
	if not LoadingScreen.enabled() or title == null:
		_begin()
		return
	title.hold_after_start = true
	loading = LoadingScreen.new()
	add_child(loading)
	# O som do carregamento (laço enquanto a tela aparece, "pronto" ao acabar) é do áudio, que escuta os sinais
	# loading_started / loading_done desta tela; sem o método ainda no AudioDirector, a tela segue muda.
	if audio != null and audio.has_method(&"bind_loading"):
		audio.call(&"bind_loading", loading)
	loading.ready_for_game.connect(_on_loading_ready, CONNECT_ONE_SHOT)
	loading.finished.connect(_on_loading_finished, CONNECT_ONE_SHOT)
	loading.start(Callable(run, "first_room_progress"))


# A íris fechou e o aquecimento acabou: monta a sala atrás da tela e manda abrir a íris.
func _on_loading_ready() -> void:
	title.dismiss()
	var delay: float = loading.opening_delay()
	if delay > 0.0:
		# A tela de carregamento apareceu: a abertura ("Dia 4.381.") sai na hora em que a íris começa a abrir e espera "delay",
		# para o título não embaralhar com o mostrador que sai (a íris ainda cobre o jogo até lá, então ninguém vê a abertura antes).
		_begin(false)
		if JamSave.deaths() == 0 and JamSave.wins() == 0:
			loading.revealing.connect(_show_opening.bind(delay), CONNECT_ONE_SHOT)
	else:
		_begin()
	loading.reveal()


func _on_loading_finished() -> void:
	loading.queue_free()
	loading = null


# Sala vencida: o tempo do jogo para e a tela mostra as 3 cartas.
func _on_offer_opened(offer: Array, on_time: bool) -> void:
	get_tree().paused = true
	offer_screen.show_offer(offer, run.deck, on_time, run.is_door_offer(), run.offer_hour())


# O jogador escolheu: o jogo volta a andar e a carta entra no herói.
func _on_card_chosen(index: int) -> void:
	get_tree().paused = false
	run.choose_card(index)


func _on_room_started(new_room: CombatRoom) -> void:
	room = new_room
	hud.bind(new_room)
	audio.bind_room(new_room)
	# Recomeço depois da morte ou da tela final: a sala nova já está montada atrás.
	screens.hide_screens(GameData.num(GameData.tower(run.tower_name).get("restart", {}), "fade_in", 0.3))
	room_started.emit(new_room)


# Morte: o dia sobe e fica salvo na hora, a misericórdia da próxima tentativa é calculada
# e a tela escura mostra o dia e a fala do Relojoeiro, depois de "death_screen_delay" s:
# a queda do herói (0,8 s) aparece antes do véu.
func _on_hero_fell(stats: Dictionary) -> void:
	var old_day: int = JamSave.day()
	var deaths: int = JamSave.add_death()
	run.hero_damage_scale = JamSave.mercy_scale()
	run.saved_deaths = deaths
	var cfg: Dictionary = GameData.jam()
	screens.show_death(old_day, JamSave.day(), JamSave.death_line_key(deaths, JamSave.wins(), bool(stats.get("boss", false))),
			GameData.num(cfg, "death_screen_fade", 0.25), GameData.num(cfg, "death_screen_delay", 0.0))


# Fim da torre: "Continua." e o dia; vencer não mexe no dia.
func _on_run_finished(stats: Dictionary) -> void:
	JamSave.add_win()
	screens.show_final(JamSave.day(), bool(stats.get("boss", false)))


# O título aparece no jogo de verdade (esta cena é a principal); some quando outra
# cena a instancia (sondas, testes) ou com --sem-titulo.
func _wants_title() -> bool:
	if _has_arg(NO_TITLE_ARG):
		return false
	return get_tree().current_scene == self


func _start_floor() -> int:
	var value: String = _arg_value(START_FLOOR_ARG)
	return maxi(0, int(value) - 1) if value != "" else 0


# A sala única pedida pelo argumento --room= ou, sem ele, por "tower.start_room" nos
# dados. Vazio: o jogo de sempre, que começa no andar 1 da torre.
func _start_room() -> String:
	var value: String = _arg_value(ROOM_ARG)
	if value != "":
		return value
	return str(GameData.tower(run.tower_name).get("start_room", ""))


func _has_arg(prefix: String) -> bool:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return true
	return false


func _arg_value(prefix: String) -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return argument.trim_prefix(prefix)
	return ""


func _start_autoplay_if_asked() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with(AUTOPLAY_ARG):
			continue
		if not ResourceLoader.exists(AUTOPLAY_SCRIPT):
			push_warning("Main: robô de playtest não encontrado em %s" % AUTOPLAY_SCRIPT)
			return
		var script: GDScript = load(AUTOPLAY_SCRIPT)
		var bot: Node = script.new()
		bot.name = "AutoplayBot"
		add_child(bot)
		bot.call(&"begin", self, argument.trim_prefix(AUTOPLAY_ARG).trim_prefix("="))
		return
