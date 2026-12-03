class_name TowerRun
extends Node
## Uma tentativa na torre: a sequência de andares e a cena de subida entre eles.
##
## Cena de subida (design/combate-e-cartas.md, seção 6.4; forma técnica em
## production/TIME.md, item "Cena de subida", ADR-0002): ninguém sobe de verdade.
## O piso do elevador, o herói e os efeitos ficam parados no mundo; o cenário da
## sala antiga desce acelerando, o poço passa, e o cenário da sala nova desce de
## cima freando até encaixar. Com o herói em cima do piso o tempo todo: ele anda,
## ataca e esquiva, e a vida sobe aos poucos.
##
## Troca de origem: quando a sala antiga já saiu da tela e a nova ainda não
## entrou, a sala nova é montada com a entrada dela (o piso de chegada) no lugar
## do elevador, e herói, câmera, fundo e poço passam de um mundo para o outro no
## mesmo quadro, pelo mesmo vetor. Nada pula na tela.
##
## Carregamento: os recursos da sala seguinte são pedidos em segundo plano quando
## a sala é limpa; a troca só acontece com eles prontos. Se faltar, o poço
## continua passando. Pular (segurar a esquiva, depois de a cena ter sido vista
## uma vez na sessão) também só vale com a sala pronta.
##
## Recomeço (depois da vitória no topo ou da derrota): montar a sala nova, rodar o
## primeiro quadro dela e tirar a velha num só quadro dava 30 a 38 ms. Agora a tela
## escurece (ScreenFade) e o trabalho se divide em três quadros atrás da cortina:
## montar a sala nova (parada), ligá-la (1º quadro de processo) e tirar a velha.
##
## Sorteio da tentativa (RunPlan, design/fase-2-mecanicas-e-roguelike.md, seção 3.5): com
## enable_draw(), cada tentativa nasce com uma semente e dela saem a ordem dos andares
## ("tower.shuffle"), a variante de ondas de cada sala, as ofertas de carta e os pontos de
## surgimento. Sem ele (testes e sondas), os andares ficam na ordem dos dados, tudo A.
##
## Cartas (L3, 01/12): com enable_offers(), cada sala vencida (menos a última) abre a tela de
## oferta antes da subida: o TowerRun sorteia 3 cartas (CardOffer.roll, com o fluxo de ofertas
## do plano), avisa por offer_opened e espera choose_card(). O baralho (deck) vive na tentativa:
## a morte o zera. Sem enable_offers() (testes, sondas, o robô), nada disso acontece.
##
## Oferta da Porta (design/versao-jam-dados.md §6, regra 7; 02/12/2026): com enable_offers() e saved_deaths
## igual ou maior que "jam.door_offer_from_deaths", a tentativa abre com uma oferta ANTES da sala 1: o herói já
## está na sala, os inimigos ficam segurados (hold_enemies) e o relógio "Na hora" não anda. Só cartas Novas, com a
## regra da 1ª oferta (3 naipes e 1 de Ataque), sorteada pelo fluxo "porta" da semente. Ela É a 1ª oferta da
## partida: a de depois da sala 1 segue as regras 1 a 4. is_door_offer() diz qual das duas está aberta.
##
## Hora da Sala (design/roguelike-variedade-jam.md, item 1; 02/12/2026): com enable_draw(), as posições 2 a 4 ganham, pelo
## fluxo "horas" da semente, uma Hora cada (plan.hours; "tower.hours" em combat_rooms.json). A sala recebe o id e os dados
## dela (CombatRoom.hour_id e hour_cfg) e aplica a regra; a oferta depois da sala garante 1 carta do naipe da Hora, e as
## cartas do naipe entram com +1 nível (item "hour_bonus", soma com o "Na hora"). offer_hour() diz qual Hora vale na
## oferta aberta.
##
## Números em assets/data/combat_rooms.json, bloco "tower" ("ascent", "restart", "shuffle", "hours") e
## assets/data/jam.json, bloco "offer_screen".

## Uma sala nova começou: no começo da tentativa, no recomeço e na troca de
## origem da subida (ainda com a cena em andamento).
signal room_started(room: CombatRoom)
## A subida começou, do andar from_floor para o to_floor (a partir de 1).
signal ascent_started(from_floor: int, to_floor: int)
## O elevador chegou ao andar dado (a partir de 1).
signal ascent_finished(floor_number: int)
## A última sala da torre foi limpa: a tentativa chegou ao fim (no jam, a tela
## "Continua."). stats: os da sala (CombatRoom.room_cleared).
signal run_finished(stats: Dictionary)
## O herói morreu. stats: os da sala (CombatRoom.hero_defeated).
signal hero_fell(stats: Dictionary)
## A tela de oferta de cartas abre: offer é o resultado de CardOffer.roll ({id, slot, kind,
## level_after} por carta) e on_time diz se a sala foi limpa "Na hora" (a carta escolhida entra
## 1 nível acima). Quem mostra a tela chama choose_card().
signal offer_opened(offer: Array, on_time: bool)
## O jogador escolheu: o resultado de CardDeck.take ({id, slot, level, kind}).
signal card_taken(taken: Dictionary)

enum Stage { NONE, LEAVING, ARRIVING }
## Passos do recomeço: escurecendo; sala nova montada e parada (a velha ainda
## existe); sala nova ligada; clareando.
enum RestartStep { NONE, FADING_OUT, MOUNTED, STARTED, FADING_IN }

const ROOM_SCENE_PATH: String = "res://scenes/rooms/combat_room.tscn"
## Menor velocidade do cenário no fim da chegada, em px/s, para o encaixe terminar.
const MIN_ARRIVE_SPEED: float = 40.0
## Quanto o cenário tem de andar, em px, para estar fora da tela: a troca de
## origem só acontece depois disso. Vale para o zoom mínimo (0,85).
const CLEAR_DISTANCE_PX: float = 1500.0

## A sala atual.
var room: CombatRoom = null
## Andar atual, a partir de 0 (índice em "floors").
var floor_index: int = 0
var stage: Stage = Stage.NONE
## Fonte de comandos do herói para as salas novas (testes). Sem ela, o jogador.
var hero_input_source: HeroInputSource = null
## Quanto custou montar a última sala na árvore, em ms (orçamento: 8 ms).
var last_mount_ms: float = 0.0
## Qual torre: "" é a do jogo (a do jam); "salao" e as outras de tower.variants
## ficam para os testes. Trocar antes de entrar na árvore (ou chamar use_tower).
var tower_name: String = ""
## Multiplicador do dano que o herói NOVO de cada tentativa leva (a misericórdia
## do jam, posta pela Main a partir do JamSave). O herói que sobe leva o dele.
var hero_damage_scale: float = 1.0
## Verdadeiro quando alguém mostra a tela final (a Main do jam, com "Continua."): a
## sala do topo não recomeça com E; o recomeço vem de restart().
var final_screen: bool = false
## Mortes que o salvamento guarda (a Main põe a partir do JamSave, como hero_damage_scale). Com
## "jam.door_offer_from_deaths" ou mais, a tentativa abre com a Oferta da Porta. O padrão 0 nunca abre
## (testes e sondas).
var saved_deaths: int = 0

## Verdadeiro quando cada tentativa sorteia o plano (Main liga; veja enable_draw).
var draw_enabled: bool = false
## Verdadeiro quando as salas vencidas abrem a oferta de cartas (Main liga; veja enable_offers).
var offers_enabled: bool = false
## As cartas do herói nesta tentativa (uma por vaga). Zera na morte e a cada tentativa nova.
var deck: CardDeck = CardDeck.new()
## A oferta aberta agora (vazia se não há), a aguardar choose_card().
var offer: Array[Dictionary] = []
## O plano da tentativa de agora: ordem, variantes, semente e fluxos de acaso.
var plan: RunPlan = null

## A cena de subida já foi vista inteira nesta sessão (vale entre tentativas).
static var seen_ascent: bool = false

# Os andares nos dados (a ordem de combat_rooms.json) e os que podem trocar de lugar.
var _base_floors: Array = []
var _shuffle: Array = []
# "tower.hours" dos dados (as Horas da Sala) e a Hora da oferta aberta agora (&"" sem Hora).
var _hours_cfg: Dictionary = {}
var _offer_hour: StringName = &""
var _variant_counts: Array[int] = []
# Semente pedida (-1: uma nova a cada tentativa) e quantas tentativas já saíram dela.
var _seed_override: int = -1
var _attempts: int = 0
var _seed_source: RandomNumberGenerator = RandomNumberGenerator.new()
# Oferta de cartas: segundos que faltam para a tela abrir (-1: nenhuma a caminho), se a sala
# foi limpa "Na hora", quantas ofertas a tentativa já abriu e as cartas recusadas da última.
var _offer_wait: float = -1.0
# Fim da torre com espera (final_delay da sala do topo): segundos que faltam para run_finished
# (-1: nenhuma) e as stats que ele leva.
var _final_wait: float = -1.0
var _final_stats: Dictionary = {}
var _offer_on_time: bool = false
var _offers_opened: int = 0
# Oferta da Porta: armada (a sala espera a tela abrir), segundos que faltam e se a oferta aberta agora é a dela.
var _door_pending: bool = false
var _door_wait: float = -1.0
var _door_open: bool = false
# Ofertas elegíveis a combo que vieram seguidas sem combo (a garantia "combo_pity_after" da oferta). Zera a cada tentativa.
var _combo_dry: int = 0
var _refused: Array[StringName] = []
var _offer_cfg: Dictionary = {}
# Os andares da tentativa de agora, na ordem do plano.
var _floors: Array = []
var _ascent: Dictionary = {}
var _restart_cfg: Dictionary = {}
var _ride_time: float = 0.0
var _height_start: float = 0.0
var _height: float = 0.0
var _speed: float = 0.0
var _remaining: float = 0.0
var _healed: float = 0.0
# O herói caiu nesta tentativa e o recomeço ainda não veio: a subida em curso congela (ver _on_hero_defeated).
var _hero_down: bool = false
# A cura total da subida em curso: ascent_heal da sala de destino, se ela tiver, senão tower.ascent.heal (corte do jam v2: a subida
# para o Vigia cura até o teto; as outras +10). Fixada ao começar a subida.
var _heal_total: float = 0.0
var _skip_hold: float = 0.0
var _requested: Array[String] = []
var _loaded: Array[Resource] = []
# Aquecimento da 1ª sala enquanto o título está na tela (first_room_warmup.gd); null sem ele ou depois da sala montada.
var _warmup: FirstRoomWarmup = null
var _fade: ScreenFade = null
var _restart_step: RestartStep = RestartStep.NONE
# Sala velha de um recomeço, esperando o quadro seguinte para sair.
var _leaving_room: CombatRoom = null


func _ready() -> void:
	_seed_source.randomize()
	_offer_cfg = GameData.jam().get("offer_screen", {})
	_read_tower()
	_fade = ScreenFade.new()
	_fade.name = "Fade"
	add_child(_fade)


func _process(delta: float) -> void:
	_tick_warmup()
	_tick_offer_wait(delta)
	_tick_final_wait(delta)
	_tick_door_wait(delta)
	if _restart_step != RestartStep.NONE:
		_tick_restart()
		return
	# Herói caído: a subida para onde está (a sala velha espera restart_delay, 2,95 s, para pedir o recomeço; a troca de sala
	# vem aos ~2,5 s e levaria o herói morto para uma sala que ninguém recomeça, bloqueio do jam de 03/12).
	if stage == Stage.NONE or _hero_down:
		return
	_ride_time += delta
	_heal(_heal_total * delta / maxf(duration(), 0.001))
	if _wants_skip(delta):
		_skip()
		return
	if stage == Stage.LEAVING:
		_tick_leaving(delta)
	else:
		_tick_arriving(delta)


## Começa (ou recomeça) a tentativa no andar dado, com um herói novo.
func start(index: int = 0) -> void:
	_cancel_restart()
	_drop_requested()
	_final_wait = -1.0
	_hero_down = false
	# Partida nova: a Corda da Hora Parada volta a 100 (ela vive a partida inteira).
	HoraParada.forget_run()
	if room != null:
		room.queue_free()
		room = null
	stage = Stage.NONE
	_draw_plan()
	floor_index = clampi(index, 0, maxi(0, _floors.size() - 1))
	room = _make_room(floor_index, null, {}, Vector2.INF)
	_finish_warmup()
	_arm_door_offer()
	room_started.emit(room)


## Aquecimento da 1ª sala: enquanto o título está na tela, pede em segundo plano os arquivos que a sala lê no clique
## (lista e chave "enabled" em assets/data/first_room_warmup.json) e os guarda até o start() montar a sala. A Main chama
## depois de pôr o título. Sem efeito se a chave está desligada ou a torre já começou. cfg só para testes. Sem janela
## (--headless) e sem lista dada (o jogo, não um teste) também não faz nada: ver FirstRoomWarmup.skipped_here.
func warm_first_room(cfg: Dictionary = {}) -> bool:
	if room != null or _warmup != null:
		return false
	if cfg.is_empty() and FirstRoomWarmup.skipped_here():
		return false
	_warmup = FirstRoomWarmup.create(cfg)
	return _warmup != null


## O progresso real do aquecimento da 1ª sala, de 0 a 1 (1 sem aquecimento ou depois da sala montada): é o que a tela
## de carregamento mostra (src/ui/loading_screen.gd).
func first_room_progress() -> float:
	return _warmup.progress() if _warmup != null else 1.0


# Um quadro do aquecimento; some quando a sala montou e o que ainda carregava terminou.
func _tick_warmup() -> void:
	if _warmup != null and not _warmup.pump() and _warmup.is_released():
		_warmup = null


# A sala montou: o que o aquecimento guardava já está na mão dela; solta o resto.
func _finish_warmup() -> void:
	if _warmup != null:
		_warmup.release()


## Liga o sorteio da tentativa. seed_value: a semente da primeira tentativa (--seed=N);
## as seguintes usam N + 1, N + 2, ... (uma sessão inteira se repete com uma semente
## só). Menor que 0: uma semente nova, ao acaso, a cada tentativa. Vale a partir do
## próximo start() ou recomeço.
func enable_draw(seed_value: int = -1) -> void:
	draw_enabled = true
	_seed_override = seed_value
	_attempts = 0


## Liga a oferta de cartas: depois de cada sala vencida que tem andar acima, a tela abre e a
## subida espera a escolha (choose_card). A Main liga; o robô de playtest joga sem ela a menos
## que receba --com-oferta.
func enable_offers() -> void:
	offers_enabled = true


## Verdadeiro desde que a sala foi vencida até o jogador escolher (a tela vai abrir, ou está
## aberta): a subida espera. Vale também para a Oferta da Porta, da sala armada até a escolha.
func is_offer_active() -> bool:
	return not offer.is_empty() or _offer_wait >= 0.0 or _door_pending


## Verdadeiro se a tentativa de agora abre com a Oferta da Porta: as ofertas estão ligadas e as mortes do
## salvamento chegam a "jam.door_offer_from_deaths" (0 ou menos nos dados desliga a Porta).
func door_offer_applies() -> bool:
	if not offers_enabled:
		return false
	var from: int = int(GameData.num(GameData.jam(), "door_offer_from_deaths", 1.0))
	return from > 0 and saved_deaths >= from


## A Hora da Sala que vale na oferta aberta agora (o id; &"" sem Hora, sem oferta aberta ou na Oferta da Porta): a tela
## mostra "hora.<id>.nome" e o selo "+1 nível" nos itens que trazem "hour_bonus".
func offer_hour() -> StringName:
	return _offer_hour if not offer.is_empty() and not _door_open else &""


## Verdadeiro se a oferta aberta agora é a da Porta (antes da sala 1): a tela mostra "oferta.porta.titulo" no
## lugar de "oferta.titulo", e a escolha não tem "Na hora".
func is_door_offer() -> bool:
	return _door_open and not offer.is_empty()


## O jogador escolheu a carta de índice index da oferta aberta. Põe no baralho (com +1 nível se
## a sala foi limpa "Na hora"), equipa no herói e libera a subida. Devolve o resultado de
## CardDeck.take ({id, slot, level, kind}); vazio se não há oferta aberta ou o índice não existe. Na Oferta da
## Porta não há +1 nível, e a escolha solta os inimigos da sala 1 (depois de "door_release_hold").
func choose_card(index: int) -> Dictionary:
	if offer.is_empty() or index < 0 or index >= offer.size():
		return {}
	var chosen: Dictionary = offer[index]
	# O bônus: +1 se a sala foi limpa "Na hora" e os níveis da Hora da Sala (item "hour_bonus"); o baralho limita ao N3.
	var bonus: int = (1 if _offer_on_time else 0) + int(chosen.get("hour_bonus", 0))
	var taken: Dictionary = deck.take(StringName(chosen["id"]), bonus)
	if room != null and is_instance_valid(room.hero):
		deck.bind(room.hero)
	_refused.clear()
	for other: Dictionary in offer:
		if other["id"] != chosen["id"]:
			_refused.append(StringName(other["id"]))
	offer = []
	_offer_on_time = false
	if _door_open:
		_door_open = false
		_release_door_hold()
	else:
		_unblock_ascent()
	card_taken.emit(taken)
	return taken


## Troca de torre ("" = a do jogo; "salao" = a do salão, para testes) e recomeça
## nela, no andar 1. O console chama com "torre salao".
func use_tower(variant: String) -> void:
	tower_name = variant
	_read_tower()
	start(0)


## Recomeça a tentativa no andar 1 com a cortina, como depois da derrota (o botão
## "Jogar de novo" da tela final).
func restart() -> void:
	_on_restart_requested()


## Começa a tentativa numa sala só, de qualquer sala de combat_rooms.json (a Casa dos
## Pesos, para ver a arte do nível 1 no jogo): essa sala passa a ser o único andar, então
## vencer ou morrer recomeça nela. Sem nome, volta aos andares da torre de agora. Só os
## testes e o console chegam aqui; o jogo de sempre começa pelo start().
func start_room(room_id: String = "") -> void:
	if room_id == "":
		_read_tower()
	elif GameData.has_room(room_id):
		_set_floors([room_id], [])
	else:
		push_error("TowerRun: sala desconhecida: %s" % room_id)
		return
	start(0)


## Verdadeiro enquanto um recomeço está em andamento (cortina descendo, sala nova
## montada esperando a velha sair, cortina subindo).
func is_restarting() -> bool:
	return _restart_step != RestartStep.NONE


## Opacidade da cortina de agora, de 0 a 1 (para os testes).
func fade_alpha() -> float:
	return _fade.alpha() if _fade != null else 0.0


## Quantos andares a torre tem.
func floor_count() -> int:
	return _floors.size()


## Os nomes das salas da torre de agora, na ordem dos andares.
func floor_ids() -> Array:
	return _floors.duplicate()


func _read_tower() -> void:
	var tower: Dictionary = GameData.tower(tower_name)
	_set_floors(tower.get("floors", []), tower.get("shuffle", []))
	_ascent = tower.get("ascent", {})
	_restart_cfg = tower.get("restart", {})
	_hours_cfg = tower.get("hours", {})


# Guarda os andares dos dados e o que cada sala tem de variantes (uma vez; o sorteio de
# cada tentativa só usa isso). Sem sorteio, os andares valem como estão.
func _set_floors(floor_ids: Array, shuffle: Array) -> void:
	_base_floors = floor_ids.duplicate()
	_shuffle = shuffle.duplicate(true)
	_variant_counts.clear()
	for id: Variant in _base_floors:
		_variant_counts.append(RunPlan.variant_count(GameData.room(str(id))))
	_floors = _base_floors.duplicate()
	plan = RunPlan.plain(_base_floors)


# Sorteia o plano da tentativa que vai começar (ou deixa os andares como nos dados).
func _draw_plan() -> void:
	if draw_enabled:
		var seed_value: int = _seed_source.randi() & 0x7fffffff
		if _seed_override >= 0:
			seed_value = _seed_override + _attempts
		_attempts += 1
		plan = RunPlan.draw(_base_floors, _shuffle, _variant_counts, seed_value, _hours_cfg)
		print("[tentativa] %s" % plan.describe())
	else:
		plan = RunPlan.plain(_base_floors)
	_floors = plan.floors.duplicate()
	# Tentativa nova: as cartas e a conta das ofertas voltam ao começo.
	deck.clear()
	offer = []
	_offer_wait = -1.0
	_offer_on_time = false
	_offers_opened = 0
	_refused.clear()
	_door_pending = false
	_door_wait = -1.0
	_door_open = false
	_combo_dry = 0


## Duração da subida com a sala seguinte já carregada, em segundos.
func duration() -> float:
	return GameData.num(_ascent, "leave_time", 1.2) + GameData.num(_ascent, "cruise_time", 2.6) \
			+ GameData.num(_ascent, "arrive_time", 1.2)


## Quanto da subida já passou, de 0 a 1 (0 fora da subida).
func ascent_ratio() -> float:
	if stage == Stage.NONE:
		return 0.0
	return clampf(_ride_time / maxf(duration(), 0.001), 0.0, 1.0)


## Verdadeiro se segurar a esquiva agora pula a cena.
func can_skip() -> bool:
	return stage != Stage.NONE and seen_ascent and (stage == Stage.ARRIVING or _next_ready())


## Começa a subida para o andar seguinte. Chamado quando a sala pede.
func begin_ascent() -> void:
	if stage != Stage.NONE or room == null or floor_index + 1 >= _floors.size() or _hero_down:
		return
	_request_next()
	stage = Stage.LEAVING
	_ride_time = 0.0
	_speed = 0.0
	_healed = 0.0
	_heal_total = _heal_for_ascent()
	_skip_hold = 0.0
	_height_start = room.world.tower_height()
	_height = _height_start
	room.world.begin_ride(room.world.elevator)
	# O portão fecha (a grade sobe), a sala de agora vira um andar lá embaixo e a
	# placa do andar seguinte passa na parede do vão no meio da subida, na altura
	# da troca de sala.
	var shaft_cfg: Dictionary = GameData.shaft()
	var grate: Dictionary = shaft_cfg.get("grate", {})
	room.world.elevator.move_grate(true, GameData.num(grate, "rise_seconds", 0.6))
	room.world.backdrop.add_floor_below(_height_start)
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	var climb_to_swap: float = 0.5 * cruise * GameData.num(_ascent, "leave_time", 1.2) 			+ cruise * GameData.num(_ascent, "cruise_time", 2.6) * 0.5
	room.world.shaft.set_plaque(TowerShaft.roman(floor_index + 2), _height_start + climb_to_swap)
	ascent_started.emit(floor_index + 1, floor_index + 2)


# A sala antiga desce acelerando até a velocidade de cruzeiro e some. A troca de
# origem acontece no meio do cruzeiro, com a sala seguinte carregada.
func _tick_leaving(delta: float) -> void:
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	var leave_time: float = maxf(GameData.num(_ascent, "leave_time", 1.2), 0.001)
	_speed = minf(cruise, _speed + cruise / leave_time * delta)
	_height += _speed * delta
	var dropped: float = _height - _height_start
	room.world.set_ride(dropped, _height, clampf(_ride_time / leave_time, 0.0, 1.0))
	var swap_at: float = leave_time + GameData.num(_ascent, "cruise_time", 2.6) * 0.5
	if _ride_time >= swap_at and dropped >= CLEAR_DISTANCE_PX and _next_ready():
		_swap_rooms()


# A sala nova desce de cima, em cruzeiro e depois freando, até encaixar.
func _tick_arriving(delta: float) -> void:
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	var arrive_time: float = maxf(GameData.num(_ascent, "arrive_time", 1.2), 0.001)
	var brake_distance: float = 0.5 * cruise * arrive_time
	if _remaining > brake_distance:
		_speed = cruise
	else:
		_speed = maxf(MIN_ARRIVE_SPEED, sqrt(2.0 * (cruise / arrive_time) * _remaining))
	var moved: float = minf(_remaining, _speed * delta)
	_remaining -= moved
	_height += moved
	room.world.set_ride(-_remaining, _height, clampf(_remaining / brake_distance, 0.0, 1.0))
	if _remaining <= 0.0:
		_arrive()


# Troca de origem: sala antiga -> sala nova, com a entrada da nova no lugar do
# elevador. Herói, câmera, fundo e poço passam juntos, no mesmo quadro.
func _swap_rooms() -> void:
	var old_room: CombatRoom = room
	var old_world: CombatWorld = old_room.world
	var old_camera: RoomCamera = old_world.camera
	var hero: Hero = old_room.hero
	var old_feet: Vector2 = hero.position
	var on_pad: Vector2 = hero.ground_pos - old_world.elevator.rect.position
	var next_cfg: Dictionary = GameData.room(str(_floors[floor_index + 1]))
	var arrival: Rect2 = GameData.rect(next_cfg, "arrival_pad", Rect2(Vector2.ZERO, old_world.elevator.rect.size))
	var height: float = _height
	old_room.release_hero()
	var inherited: Dictionary = old_world.release_backdrops()
	floor_index += 1
	hero.move_origin(arrival.position + on_pad)
	var started: int = Time.get_ticks_usec()
	room = _make_room(floor_index, hero, inherited, hero.ground_pos)
	last_mount_ms = float(Time.get_ticks_usec() - started) / 1000.0
	_loaded.clear()
	room.world.camera.adopt(old_camera, old_feet, hero.position)
	room.world.adopt_tower_height(height)
	room.world.hold_enemies(INF)
	if room.world.arrival_pad != null:
		room.world.arrival_pad.move_grate(true, 0.0)
	var cruise: float = GameData.num(_ascent, "cruise_speed_px", 900.0)
	_remaining = cruise * GameData.num(_ascent, "cruise_time", 2.6) * 0.5 \
			+ 0.5 * cruise * GameData.num(_ascent, "arrive_time", 1.2)
	_remaining = maxf(_remaining, CLEAR_DISTANCE_PX)
	stage = Stage.ARRIVING
	room.world.set_ride(-_remaining, _height, 1.0)
	old_room.queue_free()
	# Ao entrar na arena do Vigia, sai da memória a arte do que ela não usa (inimigos comuns, tiro); o herói fica. Na volta a
	# uma sala comum a arte é lida de novo, sob demanda.
	if VigiaArena.is_arena(next_cfg):
		VigiaArena.release()
	room_started.emit(room)


func _arrive() -> void:
	stage = Stage.NONE
	seen_ascent = true
	_heal(_heal_total - _healed)
	room.world.end_ride()
	room.world.hold_enemies(GameData.num(_ascent, "arrival_hold", 1.5))
	# O portão abre: a grade desce enquanto os inimigos ainda esperam.
	if room.world.arrival_pad != null:
		var grate: Dictionary = GameData.shaft().get("grate", {})
		room.world.arrival_pad.move_grate(false, GameData.num(grate, "lower_seconds", 0.8))
	ascent_finished.emit(floor_index + 1)


# Pular: segurar a esquiva pelo tempo de "skip_hold", depois de a cena ter sido
# vista uma vez na sessão e só com a sala seguinte pronta.
func _wants_skip(delta: float) -> bool:
	if not seen_ascent or not Input.is_action_pressed(&"dodge"):
		_skip_hold = 0.0
		return false
	_skip_hold += delta
	return _skip_hold >= GameData.num(_ascent, "skip_hold", 0.5) and can_skip()


func _skip() -> void:
	if stage == Stage.LEAVING:
		_swap_rooms()
	_height += _remaining
	_remaining = 0.0
	_arrive()


# A cura desta subida: o "ascent_heal" da sala de destino vale no lugar de tower.ascent.heal (o corte do jam cura até o teto antes do Vigia).
func _heal_for_ascent() -> float:
	var base: float = GameData.num(_ascent, "heal", 25.0)
	if floor_index + 1 >= _floors.size():
		return base
	return GameData.num(GameData.room(str(_floors[floor_index + 1])), "ascent_heal", base)


# A cura da subida vem aos poucos e vale inteira mesmo se a cena for pulada.
func _heal(amount: float) -> void:
	var given: float = clampf(amount, 0.0, _heal_total - _healed)
	if given <= 0.0 or room == null or room.hero == null:
		return
	_healed += given
	room.hero.heal(given)


func _make_room(index: int, hero: Hero, inherited: Dictionary, hero_start: Vector2) -> CombatRoom:
	var scene: PackedScene = load(ROOM_SCENE_PATH)
	var new_room: CombatRoom = scene.instantiate()
	new_room.room_id = str(_floors[index]) if index < _floors.size() else new_room.room_id
	new_room.floor_number = index + 1
	# O número do andar vem da posição (a sala 3 trocada com a 2 é o andar 2); numa sala só
	# (start_room), vale o "floor" dos dados.
	new_room.floor_override = index + 1 if _floors.size() > 1 else 0
	new_room.wave_variant = plan.variant_at(index) if plan != null else 0
	new_room.hour_id = plan.hour_at(index) if plan != null else &""
	new_room.hour_cfg = RunPlan.hour_cfg(_hours_cfg, new_room.hour_id)
	new_room.spawn_rng = plan.spawn_rng(index) if plan != null and plan.drawn else null
	new_room.has_next_floor = index + 1 < _floors.size()
	new_room.restart_at_top = not final_screen
	new_room.hero_input_source = hero_input_source
	new_room.hero_damage_scale = hero_damage_scale
	new_room.carried_hero = hero
	new_room.inherited = inherited
	new_room.hero_start_override = hero_start
	new_room.arriving = hero != null
	add_child(new_room)
	new_room.restart_requested.connect(_on_restart_requested, CONNECT_DEFERRED)
	new_room.ascent_requested.connect(begin_ascent)
	new_room.room_cleared.connect(_on_room_cleared)
	new_room.hero_defeated.connect(_on_hero_defeated)
	return new_room


func _on_room_cleared(stats: Dictionary) -> void:
	# Sala vencida antes de a Porta abrir (a tela ainda esperava): a oferta normal de depois da sala vale no lugar.
	_door_pending = false
	_door_wait = -1.0
	_request_next()
	if floor_index + 1 >= _floors.size():
		var wait: float = GameData.num(GameData.room(str(_floors[floor_index])), "final_delay", 0.0)
		if wait > 0.0:
			_final_wait = wait
			_final_stats = stats
		else:
			run_finished.emit(stats)
	elif offers_enabled:
		# A subida espera a escolha: a sala não deixa o elevador subir até lá.
		room.ascent_blocked = true
		_offer_wait = GameData.num(_offer_cfg, "open_delay", 0.8)
		_offer_on_time = bool(stats.get("on_time", false))


func _on_hero_defeated(stats: Dictionary) -> void:
	# Morrer zera as cartas (design 3.2): o herói fica sem nenhuma, e a oferta que estava a caminho cai.
	_hero_down = true
	_final_wait = -1.0
	deck.clear()
	if room != null and is_instance_valid(room.hero):
		deck.bind(room.hero)
	offer = []
	_offer_wait = -1.0
	_door_pending = false
	_door_wait = -1.0
	_door_open = false
	hero_fell.emit(stats)


# Conta o tempo até a tela de oferta abrir. O tempo que passa do prazo não faz falta: a tela só abre.
func _tick_offer_wait(delta: float) -> void:
	if _offer_wait < 0.0:
		return
	_offer_wait -= delta
	if _offer_wait <= 0.0:
		_open_offer()


# Conta a espera do fim da torre (o Vigia caiu: o vidro quebra antes da tela final).
func _tick_final_wait(delta: float) -> void:
	if _final_wait < 0.0:
		return
	_final_wait -= delta
	if _final_wait <= 0.0:
		_final_wait = -1.0
		run_finished.emit(_final_stats)


# Arma a Oferta da Porta na sala que acabou de ser montada (início da tentativa ou recomeço): a sala espera, com os
# inimigos segurados (e por isso o relógio "Na hora" parado), e a tela abre depois de "open_delay", já com a cortina
# do recomeço aberta (_tick_door_wait).
func _arm_door_offer() -> void:
	_door_pending = false
	_door_open = false
	_door_wait = -1.0
	if not door_offer_applies() or room == null or room.world == null:
		return
	_door_pending = true
	_door_wait = GameData.num(_offer_cfg, "open_delay", 0.8)
	room.world.pin_enemies()  # preso: nem o fim da Hora Parada (hold_enemies) solta


# Conta o tempo até a Porta abrir. Com a cortina do recomeço fechada o jogo não está à vista: a conta espera.
func _tick_door_wait(delta: float) -> void:
	if not _door_pending or _restart_step != RestartStep.NONE:
		return
	_door_wait -= delta
	if _door_wait <= 0.0:
		_open_door_offer()


# Sorteia e abre a Oferta da Porta: só cartas Novas, 3 naipes e 1 de Ataque, pelo fluxo "porta" da semente. Ela é a
# 1ª oferta da partida (_offers_opened sobe) e nunca vale "Na hora".
func _open_door_offer() -> void:
	_door_pending = false
	_door_wait = -1.0
	var rolled: Array[Dictionary] = CardOffer.roll(deck, plan.door_rng, _refused, true, true)
	if rolled.is_empty():
		_release_door_hold()
		return
	_offers_opened += 1
	_door_open = true
	_offer_on_time = false
	offer = rolled
	offer_opened.emit(offer, false)


# Solta os inimigos da sala 1 depois da Porta, com uma pausa curta ("door_release_hold"): o relógio "Na hora" só
# começa quando ela acaba.
func _release_door_hold() -> void:
	if room != null and is_instance_valid(room) and room.world != null:
		room.world.release_pinned_enemies(GameData.num(_offer_cfg, "door_release_hold", 0.6))


# Sorteia e abre a oferta. Sem nada a oferecer (todas as cartas no nível máximo), só libera a subida.
func _open_offer() -> void:
	_offer_wait = -1.0
	var combos_possible: bool = not CardOffer.eligible_combos(deck).is_empty()
	var hour: Dictionary = _hour_for_offer()
	var rolled: Array[Dictionary] = CardOffer.roll(deck, plan.offers_rng, _refused, _offers_opened == 0, false, _combo_dry, hour)
	if rolled.is_empty():
		_unblock_ascent()
		return
	_offer_hour = room.hour_id if not hour.is_empty() else &""
	if combos_possible:
		_combo_dry = 0 if _has_combo(rolled) else _combo_dry + 1
	_offers_opened += 1
	offer = rolled
	offer_opened.emit(offer, _offer_on_time)


# A Hora da sala que acabou de ser vencida, para a oferta ({} sem Hora): o naipe, o fluxo da carta garantida e os níveis.
func _hour_for_offer() -> Dictionary:
	if plan == null or room == null or not is_instance_valid(room) or room.hour_id == &"" or room.hour_suit() == &"":
		return {}
	return {
		"suit": room.hour_suit(),
		"rng": plan.hour_rng,
		"guaranteed": bool(_hours_cfg.get("offer_guaranteed_suit", true)),
		"bonus_levels": int(_hours_cfg.get("offer_suit_card_bonus_levels", 1)),
	}


# Verdadeiro se a oferta traz um combo (item da 4ª vaga).
func _has_combo(items: Array[Dictionary]) -> bool:
	for item: Dictionary in items:
		if item["slot"] == CardDeck.COMBO_SLOT:
			return true
	return false


func _unblock_ascent() -> void:
	_offer_wait = -1.0
	if room != null and is_instance_valid(room):
		room.ascent_blocked = false


# A sala pediu o recomeço: escurece a tela; a sala nova só é montada com ela escura.
# Com "fade_out" 0 nos dados, recomeça direto como antes.
func _on_restart_requested() -> void:
	if _restart_step != RestartStep.NONE:
		return
	var fade_out: float = GameData.num(_restart_cfg, "fade_out", 0.25)
	if fade_out <= 0.0 or _fade == null:
		start(0)
		return
	_restart_step = RestartStep.FADING_OUT
	_fade.fade_to(1.0, fade_out)


func _tick_restart() -> void:
	match _restart_step:
		RestartStep.FADING_OUT:
			if _fade.is_settled():
				_mount_restart()
		RestartStep.MOUNTED:
			# Quadro seguinte à montagem: a sala nova passa a rodar (o 1º processo dela
			# custa uns 10 ms, que não podem cair junto com os da montagem).
			room.process_mode = Node.PROCESS_MODE_INHERIT
			_restart_step = RestartStep.STARTED
		RestartStep.STARTED:
			# Mais um quadro: a sala velha sai e a cortina abre.
			_release_leaving_room()
			_fade.fade_to(0.0, GameData.num(_restart_cfg, "fade_in", 0.3))
			_restart_step = RestartStep.FADING_IN
		RestartStep.FADING_IN:
			if _fade.is_settled():
				_restart_step = RestartStep.NONE


# Tela escura: monta a sala nova, parada, e avisa que ela começou. A velha fica
# parada até o quadro de sair, para os custos não caírem todos num quadro só.
func _mount_restart() -> void:
	_drop_requested()
	# Recomeço depois da derrota ou da vitória: partida nova, Corda de volta a 100.
	HoraParada.forget_run()
	_hero_down = false  # o herói novo não está caído (sem isso a subida da partida nova era recusada)
	_draw_plan()
	_leaving_room = room
	if _leaving_room != null:
		_leaving_room.process_mode = Node.PROCESS_MODE_DISABLED
	stage = Stage.NONE
	floor_index = 0
	var started: int = Time.get_ticks_usec()
	room = _make_room(floor_index, null, {}, Vector2.INF)
	room.process_mode = Node.PROCESS_MODE_DISABLED
	last_mount_ms = float(Time.get_ticks_usec() - started) / 1000.0
	_arm_door_offer()
	_restart_step = RestartStep.MOUNTED
	room_started.emit(room)


func _release_leaving_room() -> void:
	if _leaving_room != null and is_instance_valid(_leaving_room):
		_leaving_room.queue_free()
	_leaving_room = null


# Um start() no meio de um recomeço (testes, robô) cancela o que estava em curso.
func _cancel_restart() -> void:
	if _restart_step == RestartStep.NONE and _leaving_room == null:
		return
	_restart_step = RestartStep.NONE
	_release_leaving_room()
	if _fade != null:
		_fade.set_alpha(0.0)


# Pede em segundo plano o que a sala seguinte usa: a cena da sala e as cenas dos
# inimigos das ondas dela.
func _request_next() -> void:
	if floor_index + 1 >= _floors.size() or not _requested.is_empty():
		return
	var paths: Array[String] = [ROOM_SCENE_PATH]
	var next_cfg: Dictionary = GameData.room(str(_floors[floor_index + 1]))
	var enemies: Dictionary = GameData.load_json(GameData.ENEMIES_PATH).get("enemies", {})
	var waves: Array = RunPlan.waves_for(next_cfg, plan.variant_at(floor_index + 1) if plan != null else 0)
	for wave: Variant in waves:
		var groups: Array = (wave as Dictionary).get("groups", [])
		for group: Variant in groups:
			var entry: Dictionary = enemies.get(str((group as Dictionary).get("enemy", "")), {})
			var path: String = str(entry.get("scene", ""))
			if path != "" and not path in paths:
				paths.append(path)
	# A arena do Vigia traz o mostrador grande (2048 x 2048): sem o pedido, a 1ª montagem da sala paga ~80 ms de
	# decodificação no quadro (medida de 01/12/2026, sem janela); pedido aqui, ele já está na memória na hora.
	if str(next_cfg.get("kind", "")) == "mostrador":
		var kit: String = str(next_cfg.get("kit", "torre01"))
		var dial: String = str(GameData.scenery_kit(kit).get("arena_dial", {}).get("piece", ""))
		if dial != "":
			for path: String in RoomKit.piece_paths(kit, dial):
				if not path in paths:
					paths.append(path)
	# O atlas do Vigia (e o da cabeça trincada) também: pesado, pedido na subida para não cair no 1º quadro da arena
	# (decisão A + M do Diretor Técnico, production/orcamento-cenario-3d.md 3.1). Sem o atlas, a lista é vazia.
	if VigiaArena.is_arena(next_cfg):
		for art_path: String in VigiaArena.preload_paths():
			if not art_path in paths:
				paths.append(art_path)
	for path: String in paths:
		if ResourceLoader.load_threaded_request(path) == OK:
			_requested.append(path)


# Solta o que foi pedido em segundo plano e não chegou a ser usado (recomeço sem
# subida, ou saída do jogo). Sem isso a carga pendente fica presa no carregador e
# vaza na saída (eram os 3 "ObjectDB instances leaked" do robô com --no-ascent:
# a cena da sala e as dos 2 inimigos). load_threaded_get espera a carga acabar.
func _drop_requested() -> void:
	for path: String in _requested:
		ResourceLoader.load_threaded_get(path)
	_requested.clear()
	_loaded.clear()


func _exit_tree() -> void:
	_drop_requested()
	if _warmup != null:
		_warmup.drain()
		_warmup = null


# Verdadeiro quando tudo o que foi pedido para a sala seguinte está carregado.
func _next_ready() -> bool:
	for path: String in _requested.duplicate():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_loaded.append(ResourceLoader.load_threaded_get(path))
		_requested.erase(path)
	return true
