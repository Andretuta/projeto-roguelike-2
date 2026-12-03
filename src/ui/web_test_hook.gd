class_name WebTestHook
extends Node
## Gancho de teste do navegador, só para o pacote de TESTE (feature de exportação "teste_web"): deixa um robô
## de navegador provar a tela de escolha de carta no pacote web sem jogar a mão. NUNCA liga no pacote do jam
## nem no jogo normal: sem a feature "teste_web" e sem a web, wanted() é falso e a tela nem cria este nó.
## Não dá vantagem a ninguém: só existe no pacote de teste, que não vai para o itch.io (production/release).
##
## Fala com a página por duas variáveis de window (o robô escreve um comando, o jogo escreve o estado):
##   window.timerush_teste_cmd = "limpar"   -> mata os inimigos que estão vivos pelo caminho normal de dano
##       (CombatWorld.enemies, Actor.take_hit); a sala termina sozinha e a oferta abre pelo fluxo de verdade.
##       Repita até a oferta abrir: a próxima onda só nasce depois que a anterior some.
##   window.timerush_teste_cmd = "morrer"  -> o herói leva dano mortal pelo caminho normal (Actor.take_hit): a queda,
##       a tela de morte e a sala nova acontecem de verdade. Espera o herói estar de pé (pedido fica pendente).
##   window.timerush_teste_cmd = "escolher:<i>" -> escolhe a carta de índice i da oferta (o mesmo caminho do clique).
##       Espera a oferta aceitar a escolha.
##   window.timerush_teste_cmd = "jogar_de_novo" -> aperta "Jogar de novo" (RunScreens.press_play_again). Espera o botão.
##   window.timerush_teste_cmd = "subir" -> anda o herói até o elevador (pela fonte de comandos dele, como o teclado) e,
##       em cima do piso com a sala vencida, sobe pelo caminho normal (a mesma saída que a tecla E pede:
##       CombatRoom.phase LEAVING + ascent_requested -> TowerRun.begin_ascent, com a cena de subida). Fica pendente.
##   window.timerush_teste_estado = {...}  -> 10 vezes por segundo: fase (titulo, carregando, luta, oferta, morte,
##       final), andar, onda, vida, mortes, recomecos, pode_jogar_de_novo, pedido (o comando que ainda espera) e
##       o resto do snapshot (vagas, cartas, escolhas).
## O dono é o [2] Programador de UI e HUD (autorização do chefe para a rota web, 02/12/2026).
## Teste: tests/unit/test_ui_web_test_hook.gd.

const FEATURE: StringName = &"teste_web"
const STATE_VAR: String = "timerush_teste_estado"
const CMD_VAR: String = "timerush_teste_cmd"
const POLL_SECONDS: float = 0.1

var _main: Node = null
var _screen: CardOfferScreen = null
var _clock: float = 0.0
var _picks: Array[Dictionary] = []
# Comando que ainda não foi cumprido (morrer, escolher, jogar_de_novo): tenta a cada leitura até dar certo.
var _pedido: String = ""
var _mortes: int = 0
var _recomecos: int = 0
var _aguarda_recomeco: bool = false
# Quando o "subir" anda até o elevador: a fonte de comandos original do herói, para devolver depois.
var _andando: PassoAteOElevador = null
var _andando_heroi: Hero = null


## Verdadeiro só na web com a feature "teste_web" (o pacote de teste).
static func wanted() -> bool:
	return allowed_for(OS.has_feature("web"), OS.has_feature(FEATURE))


static func allowed_for(is_web: bool, has_test_feature: bool) -> bool:
	return is_web and has_test_feature


## Liga ao jogo (main: o nó com "run" e "hud") e à tela de oferta.
func bind(main: Node, screen: CardOfferScreen) -> void:
	_main = main
	_screen = screen
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen.card_picked.connect(_on_picked)
	var run: TowerRun = _run()
	if run != null:
		run.hero_fell.connect(_on_hero_fell)
		run.run_finished.connect(_on_run_finished)
		run.room_started.connect(_on_room_started)


func _process(delta: float) -> void:
	_clock += delta
	if _clock < POLL_SECONDS:
		return
	_clock = 0.0
	var command: Variant = JavaScriptBridge.eval("(window.%s || '')" % CMD_VAR)
	if str(command) != "":
		JavaScriptBridge.eval("window.%s = ''" % CMD_VAR)
		if str(command) == "limpar":
			clear_enemies(_room())
		else:
			_pedido = str(command)
	if _pedido != "" and _cumpre(_pedido):
		_pedido = ""
	# Um "subir" que foi trocado por outro pedido devolve o controle do herói.
	if _andando != null and _pedido != "subir":
		_solta_entrada()
	var state: Dictionary = snapshot(_screen, _deck(), _room(), _picks)
	state.merge(_estado_da_partida())
	state["pedido"] = _pedido
	JavaScriptBridge.eval("window.%s = %s" % [STATE_VAR, JSON.stringify(state)])


## Mata os inimigos vivos da sala pelo dano normal (a sala acaba pelo CombatRoom, não por atalho). Devolve quantos.
static func clear_enemies(room: CombatRoom) -> int:
	if room == null or room.world == null:
		return 0
	var killed: int = 0
	for enemy: Enemy in room.world.enemies.duplicate():
		var strike: Strike = Strike.new()
		strike.kind = Strike.KIND_DOT
		strike.damage = 1000000.0
		if enemy.take_hit(strike):
			killed += 1
	return killed


## O estado que o robô lê: a tela, as vagas do baralho e a sala.
static func snapshot(screen: CardOfferScreen, deck: CardDeck, room: CombatRoom, picks: Array = []) -> Dictionary:
	var slots: Array[Dictionary] = []
	for entry: Dictionary in CardSlots.SLOTS:
		var id: StringName = deck.card_in(entry["slot"]) if deck != null else &""
		slots.append({"vaga": str(entry["slot"]), "carta": str(id), "nivel": deck.level_of(id) if (deck != null and id != &"") else 0})
	var state: Dictionary = {
		"oferta_aberta": screen != null and screen.is_open(),
		"pode_escolher": screen != null and screen.can_choose(),
		"cartas": screen.card_count() if screen != null else 0,
		"foco": screen.focus_index() if screen != null else -1,
		"vagas": slots,
		"escolhas": picks.size(),
		"ultima_escolha": picks[picks.size() - 1] if not picks.is_empty() else {},
		"sala_inimigos": room.world.enemies.size() if (room != null and room.world != null) else -1,
		"sala_onda": room.wave_index if room != null else -1,
		"pausado": screen != null and screen.is_inside_tree() and screen.get_tree().paused,
	}
	if screen != null and screen.is_open():
		var points: Array[Array] = []
		for index: int in screen.card_count():
			var point: Vector2 = screen.card_point(index)
			points.append([point.x, point.y])
		state["pontos_das_cartas"] = points
	return state


## Separa o comando do robô: "escolher:2" -> ["escolher", 2]; "morrer" -> ["morrer", -1].
static func parse_command(text: String) -> Array:
	var partes: PackedStringArray = text.split(":", true, 1)
	var nome: String = partes[0].strip_edges()
	var valor: int = int(partes[1]) if partes.size() > 1 and partes[1].is_valid_int() else -1
	return [nome, valor]


## A fase que o robô espera ver: titulo, carregando, final, morte, oferta, luta (ou sem_sala).
## modo_tela é o RunScreens.Mode (NONE, OPENING, DEATH, FINAL).
static func fase_for(titulo_aberto: bool, carregando: bool, modo_tela: int, oferta_aberta: bool, com_sala: bool) -> String:
	if titulo_aberto:
		return "titulo"
	if carregando:
		return "carregando"
	if modo_tela == RunScreens.Mode.FINAL:
		return "final"
	if modo_tela == RunScreens.Mode.DEATH:
		return "morte"
	if oferta_aberta:
		return "oferta"
	return "luta" if com_sala else "sem_sala"


## Cumpre um pedido pelo caminho normal do jogo. Devolve falso se ainda não dá (o pedido espera).
func _cumpre(pedido: String) -> bool:
	var parte: Array = parse_command(pedido)
	match str(parte[0]):
		"morrer":
			var hero: Hero = _hero()
			if hero == null or not hero.is_alive():
				return false
			var strike: Strike = Strike.new()
			strike.kind = Strike.KIND_DOT
			strike.damage = 1000000.0
			return hero.take_hit(strike)
		"escolher":
			var indice: int = int(parte[1])
			if _screen == null or not _screen.can_choose() or indice < 0 or indice >= _screen.card_count():
				return false
			_screen.choose(indice)
			return true
		"subir":
			return _sobe()
		"jogar_de_novo":
			var screens: RunScreens = _screens()
			if screens == null or not screens.can_play_again():
				return false
			screens.press_play_again()
			return true
	return true


func _estado_da_partida() -> Dictionary:
	var room: CombatRoom = _room()
	var hero: Hero = _hero()
	var screens: RunScreens = _screens()
	var modo: int = screens.mode if screens != null else 0
	var fase: String = fase_for(_titulo_aberto(), _main != null and _main.get(&"loading") != null, modo,
			_screen != null and _screen.is_open(), room != null)
	return {
		"fase": fase,
		"andar": room.floor_number if room != null else -1,
		"onda": room.wave_index if room != null else -1,
		"vida": hero.health if hero != null else -1.0,
		"vida_maxima": hero.max_health if hero != null else -1.0,
		"mortes": _mortes,
		"mortes_salvas": JamSave.deaths(),
		"recomecos": _recomecos,
		"pode_jogar_de_novo": screens != null and screens.can_play_again(),
		"sala_vencida": room != null and room.phase == CombatRoom.Phase.CLEARED,
		"no_elevador": room != null and room.hero != null and room.is_hero_on_elevator(),
		"pode_subir": room != null and room.phase == CombatRoom.Phase.CLEARED and room.has_next_floor
				and not room.ascent_blocked and room.is_hero_on_elevator(),
		"subindo": room != null and (room.phase == CombatRoom.Phase.LEAVING or (_run() != null and _run().stage != TowerRun.Stage.NONE)),
		"andares_total": _run().floor_count() if _run() != null else 0,
	}


func _titulo_aberto() -> bool:
	var title: Variant = _main.get(&"title") if _main != null else null
	return title is TitleScreen and not (title as TitleScreen).has_begun()


func _hero() -> Hero:
	var room: CombatRoom = _room()
	return room.hero if room != null else null


func _screens() -> RunScreens:
	return (_main.get(&"screens") as RunScreens) if _main != null else null


func _run() -> TowerRun:
	return (_main.get(&"run") as TowerRun) if _main != null else null


func _on_hero_fell(_stats: Dictionary) -> void:
	_mortes += 1
	_aguarda_recomeco = true


func _on_run_finished(_stats: Dictionary) -> void:
	_aguarda_recomeco = true


func _on_room_started(_new_room: CombatRoom) -> void:
	if _aguarda_recomeco:
		_recomecos += 1
		_aguarda_recomeco = false


## "subir": o herói anda até o elevador; em cima do piso, com a sala vencida, a saída é a mesma da tecla E.
## Sem atalho de cena: a subida é a do jogo (begin_ascent, com a cena de subida). Devolve verdadeiro quando sobe.
func _sobe() -> bool:
	var room: CombatRoom = _room()
	if room == null or room.hero == null or room.world == null or room.world.elevator == null:
		_solta_entrada()
		return false
	if room.phase != CombatRoom.Phase.CLEARED or not room.has_next_floor or room.ascent_blocked:
		_solta_entrada()
		return false
	if not room.is_hero_on_elevator():
		_anda_ate(room, room.world.elevator.center())
		return false
	_solta_entrada()
	room.phase = CombatRoom.Phase.LEAVING
	room.ascent_requested.emit()
	return true


func _anda_ate(room: CombatRoom, ponto: Vector2) -> void:
	if _andando == null:
		_andando = PassoAteOElevador.new()
		_andando.original = room.hero.input_source
		_andando_heroi = room.hero
		room.hero.input_source = _andando
	_andando.target = ponto


## Devolve a fonte de comandos original ao herói que andou (e larga o passo).
func _solta_entrada() -> void:
	if _andando == null:
		return
	if is_instance_valid(_andando_heroi):
		_andando_heroi.input_source = _andando.original
	_andando = null
	_andando_heroi = null


func _room() -> CombatRoom:
	var run: TowerRun = _run()
	return run.room if run != null else null


func _deck() -> CardDeck:
	var run: Variant = _main.get(&"run") if _main != null else null
	return (run as TowerRun).deck if run != null else null


func _on_picked(info: Dictionary) -> void:
	_picks.append({"carta": str(info.get("id", "")), "tipo": str(info.get("kind", "")), "nivel": int(info.get("level", 0)),
			"vaga": str(info.get("slot", ""))})


## Fonte de comandos que anda até um ponto do chão (em U), por cima da fonte original do herói.
class PassoAteOElevador extends HeroInputSource:
	var original: HeroInputSource = null
	var target: Vector2 = Vector2.ZERO

	func read(hero: Hero) -> HeroInput:
		var comando: HeroInput = original.read(hero) if original != null else HeroInput.new()
		var falta: Vector2 = target - hero.ground_pos
		comando.move = falta.normalized() if falta.length() > 0.5 else Vector2.ZERO
		return comando
