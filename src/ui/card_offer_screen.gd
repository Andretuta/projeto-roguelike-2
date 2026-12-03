class_name CardOfferScreen
extends CanvasLayer
## A tela de oferta de cartas (design/fase-2-mecanicas-e-roguelike.md, 3.2; L3): depois de cada sala
## vencida o jogo para, escurece e mostra 3 cartas; o jogador escolhe uma e a subida segue.
##
## Cada carta é a moldura 480x720 de design/direcao-de-arte.md ("Moldura das cartas"), no tamanho do arquivo:
## ilustração atrás (ou a placa com o ícone do naipe, quando o arquivo ui_carta_arte_<id>_392x256.png não
## existe), base, faixa do título na cor do naipe, ícone do naipe e da vaga, título, pinos de nível e a
## descrição. A carta de combo (2 naipes) leva a faixa e os ícones divididos nas duas cores.
## Sobre a tela de 1920 x 1080 as 3 cartas ocupam 1560 px; na janela de 1280 x 720 tudo encolhe a 2/3.
##
## Só mostra e avisa: quem sorteia e quem põe a carta no baralho é o TowerRun (offer_opened e
## choose_card). A Main liga uma coisa à outra e para o tempo do jogo enquanto a tela está aberta.
## Escolher: setas (ou A e D) e Enter, E ou o botão de interagir do controle; as teclas 1, 2 e 3; ou
## o clique. O Espaço e o botão da esquiva não escolhem (quem estava apertando esquiva não escolhe sem
## querer), e nada escolhe nos "input_lock" segundos depois de abrir (jam.json, bloco offer_screen).
## Todo texto vem de locales/ por chave; os números passam por UiFonts.integer.
## Letras: Cinzel Bold só em palavra curta; Alegreya Sans no resto; nada abaixo de 22 px (a descrição
## desce até 20 px só se não couber em 5 linhas).
## O dono é o [2] Programador de UI e HUD (pacote P6 do plano da fase 2).

## O jogador escolheu a carta de índice index (a Main chama TowerRun.choose_card).
signal card_chosen(index: int)
## O foco passou para a carta de índice index (som de passagem, quando existir o evento).
signal focus_moved(index: int)
## A tela abriu (som de abertura, quando existir o evento).
signal shown
## A tela abriu com count cartas; on_time = true quando a oferta é a do "Na hora" (+1 nível na carta escolhida).
## Só aviso, para o som (ui_card_na_hora); sai logo depois de shown.
signal offer_shown(on_time: bool, count: int)
## O jogador escolheu: {index, id, slot, kind, level, on_time, leveled_up}. kind é "nova", "melhoria" ou "troca";
## level é o nível que a carta mostrava na tela (já com o "Na hora"); leveled_up é verdadeiro se a escolha sobe
## o nível (melhoria ou "Na hora"). Só aviso, para o som (ui_card_sobe_nivel e ui_card_troca); sai junto com
## card_chosen, antes dele. Quem põe a carta no baralho continua sendo o TowerRun.
signal card_picked(info: Dictionary)
## Uma carta acabou de virar (a face aparece, no ponto zero da escala em x): para o som (ui_card_flip). index vai da esquerda
## para a direita.
signal card_flipped(index: int)
## A carta escolhida virou esfera de luz e saiu rumo ao herói (som ui_card_luz). color é a cor do naipe.
signal card_light_started(index: int, color: Color)
## A luz chegou no herói: a aura (CardFx.aura_da_escolha, se existir) e o som ui_card_aura.
signal card_light_arrived(color: Color)

const LAYER_INDEX: int = 45
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
const CARD_SIZE: Vector2 = CardArt.CARD_SIZE
## A emenda de tinta no título do combo (bicolor): topo e altura, em px da carta de 480 x 720.
const SEAM_TOP: float = 347.0
const SEAM_HEIGHT: float = 63.0
const SEAL_CENTER: Vector2 = Vector2(392.0, 433.0)
const SEAL_SIZE: float = 56.0
const SEAL_FONT: int = 28
## O selo "+1 nível" da Hora da Sala: à esquerda dos pontos de nível (o "Na hora" fica à direita). Fundo de tinta e aro na cor do naipe.
const HOUR_SEAL_CENTER: Vector2 = Vector2(88.0, 433.0)
const FONT_HOUR_BANNER: int = 30
const CARD_GAP: float = 60.0
const CARDS_TOP: float = 158.0
const TITLE_AT: float = 36.0
const BANNER_AT: float = 104.0
const HINT_AT: float = 1010.0
const FONT_TITLE: int = 60
const FONT_BANNER: int = 34
const FONT_KIND: int = 30
const FONT_CARD_TITLE: int = 32
const FONT_CARD_TITLE_MIN: int = 22
const FONT_DESC: int = 24
const FONT_DESC_MIN: int = 20
const FONT_SMALL: int = 24
const FONT_HINT: int = 26
const OUTLINE: int = 5
const FOCUS_SCALE: float = 1.04
const DIM: float = 0.78
const RISE_PX: float = 28.0
const CARD_STAGGER: float = 0.06
const DESC_MARGIN: float = 12.0
const DESC_MAX_LINES: int = 5
## As fases da tela: as cartas entrando e virando, o repouso (foco e escolha) e a escolha em andamento (a luz voando).
enum Phase { INTRO, IDLE, PICKED }
const MIN_FLIP_SCALE: float = 0.02
const KIND_COLORS: Dictionary = {
	"nova": Color("3fe0e8"),
	"melhoria": Color("f2c94c"),
	"troca": Color("c8683a"),
}

var _open: bool = false
var _lock_left: float = 0.0
var _focus: int = 0
var _veil: ColorRect = null
var _title: Label = null
var _banner: Label = null
## A linha da Hora da Sala sob o título ("Hora Pesada: cartas de Ferrugem entram +1 nível"), só quando há carta com hour_bonus.
var _hour_banner: Label = null
var _hint: Label = null
var _cards: Array[Dictionary] = []
var _tweens: Array[Tween] = []
var _cfg: Dictionary = {}
var _on_time: bool = false
var _phase: Phase = Phase.IDLE
var _anim_t: float = 0.0
var _intro_total: float = 0.0
var _focus_amt: Array[float] = []
var _pick_t: float = 0.0
var _pick_index: int = -1
var _pick_color: Color = Palette.GOLD
var _pick_from: Vector2 = Vector2.ZERO
var _pick_launched: bool = false
var _pick_arrived: bool = false
var _arrived_t: float = 0.0
## A camada de luz (faíscas, halo, esfera e rastro) por cima das cartas.
var _light: OfferLight = null


func _init() -> void:
	layer = LAYER_INDEX
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_cfg = GameData.jam().get("offer_screen", {})
	_build()
	_hide_all()
	# Pacote de teste do navegador (feature "teste_web"): deixa o robô provar esta tela. Fora dele nada acontece.
	if WebTestHook.wanted():
		var hook: WebTestHook = WebTestHook.new()
		hook.name = "WebTestHook"
		add_child(hook)
		hook.bind(get_parent(), self)


func _process(delta: float) -> void:
	if _open and _lock_left > 0.0:
		_lock_left = maxf(0.0, _lock_left - delta)
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var number: int = _number_key(event as InputEventKey)
		if number >= 1 and number <= _cards.size():
			get_viewport().set_input_as_handled()
			_try_choose(number - 1)
			return
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		get_viewport().set_input_as_handled()
		_move_focus(-1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		get_viewport().set_input_as_handled()
		_move_focus(1)
	elif (event.is_action_pressed(&"ui_accept") and not event.is_action_pressed(&"dodge")) \
			or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_try_choose(_focus)


## Abre a tela com a oferta do TowerRun (itens {id, slot, kind, level_after}); deck serve para
## dizer que carta sai numa troca. door: é a Oferta da Porta (antes da sala 1; título próprio, nunca "Na hora"). on_time: a carta escolhida entra 1 nível acima ("Na hora").
func show_offer(offer: Array, deck: CardDeck, on_time: bool, door: bool = false, hour: StringName = &"") -> void:
	_stop_tweens()
	_clear_cards()
	_hide_all()
	if offer.is_empty():
		return
	_open = true
	_focus = 0
	_lock_left = GameData.num(_cfg, "input_lock", 0.6)
	_title.text = tr("oferta.porta.titulo" if door else "oferta.titulo")
	_banner.text = tr("oferta.na_hora")
	_hint.text = tr("oferta.dica")
	var count: int = offer.size()
	var hour_suit: String = _hour_suit_of(offer, hour)
	var left: float = (VIEW.x - (float(count) * CARD_SIZE.x + float(count - 1) * CARD_GAP)) * 0.5
	for index: int in count:
		var origin: Vector2 = Vector2(left + float(index) * (CARD_SIZE.x + CARD_GAP), CARDS_TOP)
		_cards.append(_build_card(index, offer[index], deck, on_time, origin, hour_suit != ""))
	_veil.visible = true
	_title.visible = true
	_hint.visible = true
	_banner.visible = on_time
	_show_hour_banner(hour, hour_suit, on_time)
	var fade_in: float = maxf(GameData.num(_cfg, "fade_in", 0.25), 0.001)
	var tween: Tween = _tween()
	_veil.color.a = 0.0
	_title.modulate.a = 0.0
	_banner.modulate.a = 0.0
	_hour_banner.modulate.a = 0.0
	_hint.modulate.a = 0.0
	tween.tween_property(_veil, "color:a", GameData.num(_cfg, "veil_alpha", 0.74), fade_in)
	tween.parallel().tween_property(_title, "modulate:a", 1.0, fade_in)
	tween.parallel().tween_property(_banner, "modulate:a", 1.0, fade_in)
	tween.parallel().tween_property(_hour_banner, "modulate:a", 1.0, fade_in)
	tween.parallel().tween_property(_hint, "modulate:a", 1.0, fade_in)
	_light.reset()
	move_child(_light, get_child_count() - 1)
	_begin_intro(count)
	if _phase != Phase.INTRO:
		# Sem a entrada e sem a virada (chaves desligadas em ui_oferta_cartas.json): as cartas sobem com fade, como antes.
		for index: int in count:
			var panel: Control = _cards[index]["panel"]
			panel.modulate.a = 0.0
			var base: Vector2 = _cards[index]["origin"]
			panel.position = base + Vector2(0.0, RISE_PX)
			var rise: Tween = _tween()
			rise.tween_interval(CARD_STAGGER * float(index))
			rise.tween_property(panel, "modulate:a", 1.0, fade_in)
			rise.parallel().tween_property(panel, "position", base, fade_in).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_on_time = on_time
	_refresh_focus()
	shown.emit()
	offer_shown.emit(on_time, count)


## Verdadeiro enquanto a tela está aberta.
func is_open() -> bool:
	return _open


## Verdadeiro quando a tela está aberta e já passou o tempo em que nada escolhe.
func can_choose() -> bool:
	return _open and _lock_left <= 0.0


## Índice da carta em foco.
func focus_index() -> int:
	return _focus


## Quantas cartas a tela mostra.
func card_count() -> int:
	return _cards.size()


## O meio da carta de índice index, no lugar onde ela fica em repouso, em px da tela de 1920 × 1080 (o robô clica ali).
func card_point(index: int) -> Vector2:
	if index < 0 or index >= _cards.size():
		return Vector2.ZERO
	return Rect2(_cards[index]["origin"], CARD_SIZE).get_center()


## O retângulo da carta de índice index (o corpo de 480 x 720, sem as letras de baixo), em px da tela de 1920 × 1080.
func card_rect(index: int) -> Rect2:
	if index < 0 or index >= _cards.size():
		return Rect2()
	return Rect2(_cards[index]["origin"], CARD_SIZE)


## Diz o que a carta de índice index mostra, para os testes: {art: bool (ilustração de verdade), suits: Array,
## title_size: int, desc_size: int, desc_lines: int, level: int, bicolor: bool}.
func card_info(index: int) -> Dictionary:
	if index < 0 or index >= _cards.size():
		return {}
	var card: Dictionary = _cards[index]
	return {
		"art": card["has_art"], "suits": card["suits"], "title_size": card["title_size"],
		"desc_size": card["desc_size"], "desc_lines": card["desc_lines"], "level": card["level"],
		"bicolor": (card["suits"] as Array).size() > 1,
	}


## O mesmo que o jogador escolher a carta de índice index (o robô usa se o clique não pegar).
## Vale só com a tela aberta e fora dos primeiros segundos.
func choose(index: int) -> void:
	_try_choose(index)


# Escolhe a carta: avisa, a carta escolhida vira luz e voa até o herói (ou, com a chave desligada, cresce e some) e a
# tela some. O tempo do jogo volta pela Main (card_chosen). Um clique durante a entrada só revela tudo.
func _try_choose(index: int) -> void:
	if _open and _phase == Phase.INTRO:
		skip_intro()
		return
	if not can_choose() or index < 0 or index >= _cards.size():
		return
	_open = false
	_stop_tweens()
	if OfferMotion.enabled("escolha"):
		_start_pick(index)
	else:
		_close_old_way(index)
	var picked: Dictionary = _cards[index]["pick"]
	card_picked.emit(picked)
	card_chosen.emit(index)


# O jeito de antes (ui_oferta_cartas.json, escolha.ligado = falso): a carta escolhida cresce e some, as outras somem.
func _close_old_way(index: int) -> void:
	var fade_out: float = maxf(GameData.num(_cfg, "fade_out", 0.2), 0.001)
	var glow_time: float = maxf(GameData.num(CardArt.hud_cfg(), "carta_brilho_s", 0.45), 0.001)
	for other: int in _cards.size():
		var panel: Control = _cards[other]["panel"]
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tween: Tween = _tween()
		if other == index:
			_glow_chosen(_cards[other], glow_time)
			tween.tween_property(panel, "scale", Vector2.ONE * 1.12, fade_out * 0.6)
			tween.parallel().tween_property(panel, "modulate:a", 0.0, maxf(fade_out, glow_time)).set_delay(maxf(0.0, glow_time - fade_out) * 0.5)
		else:
			tween.tween_property(panel, "modulate:a", 0.0, fade_out * 0.6)
	var closing: Tween = _tween()
	closing.tween_property(_veil, "color:a", 0.0, fade_out)
	closing.parallel().tween_property(_title, "modulate:a", 0.0, fade_out)
	closing.parallel().tween_property(_banner, "modulate:a", 0.0, fade_out)
	closing.parallel().tween_property(_hour_banner, "modulate:a", 0.0, fade_out)
	closing.parallel().tween_property(_hint, "modulate:a", 0.0, fade_out)
	closing.tween_interval(maxf(0.0, glow_time - fade_out))
	closing.tween_callback(_finish_close)


# Brilho da carta escolhida: a moldura e a sombra viram a cor do naipe e a sombra abre enquanto a carta some
# (vfx_jam.json, "cartas" > "hud": carta_brilho_s e carta_brilho_px; proposta do Artista Técnico).
func _glow_chosen(card: Dictionary, seconds: float) -> void:
	var glow: Panel = card["glow"]
	var color: Color = card["color"]
	var box: StyleBoxFlat = glow.get_theme_stylebox(&"panel") as StyleBoxFlat
	box.border_color = color
	box.shadow_color = Palette.alpha(color, 0.85)
	glow.visible = true
	var spread: int = int(GameData.num(CardArt.hud_cfg(), "carta_brilho_px", 14.0)) * 3
	_tween().tween_property(box, "shadow_size", spread, seconds)
	card["glowing"] = true


func _finish_close() -> void:
	if not _open:
		_clear_cards()
		_hide_all()
		_light.reset()
		_phase = Phase.IDLE
		var slots: CardSlots = _card_slots()
		if slots != null:
			slots.release_lit()


func _move_focus(step: int) -> void:
	if _cards.is_empty():
		return
	var next: int = posmod(_focus + step, _cards.size())
	_set_focus(next)


func _set_focus(index: int) -> void:
	if index == _focus or index < 0 or index >= _cards.size():
		return
	_focus = index
	_refresh_focus()
	focus_moved.emit(index)


func _refresh_focus() -> void:
	for index: int in _cards.size():
		var focused: bool = index == _focus
		(_cards[index]["glow"] as Control).visible = focused
		var key_label: Label = _cards[index]["key"]
		key_label.add_theme_color_override(&"font_color", _cards[index]["kind_color"] if focused else (_cards[index]["kind_color"] as Color).lerp(Palette.SLATE, 0.45))
	if _phase == Phase.PICKED:
		return
	if _focus_amt.size() != _cards.size():
		_focus_amt.clear()
		for index: int in _cards.size():
			_focus_amt.append(1.0 if index == _focus else 0.0)
	_apply_cards()


func _on_card_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_try_choose(index)


func _on_card_hover(index: int) -> void:
	if _open:
		_set_focus(index)


static func _number_key(event: InputEventKey) -> int:
	match event.physical_keycode:
		KEY_1, KEY_KP_1:
			return 1
		KEY_2, KEY_KP_2:
			return 2
		KEY_3, KEY_KP_3:
			return 3
	return 0


# --- Movimento: as cartas entram viradas, viram uma a uma, o foco, a escolha e a luz (ui_oferta_cartas.json) ---


# Começa a entrada: as cartas caem viradas (verso) em leque e viram uma a uma. Sem a entrada e sem a virada, nada disso.
func _begin_intro(count: int) -> void:
	_anim_t = 0.0
	_pick_index = -1
	_intro_total = OfferMotion.intro_seconds(count)
	_focus_amt.clear()
	for index: int in count:
		_focus_amt.append(1.0 if index == _focus else 0.0)
		_cards[index]["flipped"] = false
		_cards[index]["flash_t"] = 99.0
	if _intro_total <= 0.0:
		_phase = Phase.IDLE
		return
	_phase = Phase.INTRO
	_lock_left = maxf(_lock_left, _intro_total)


## Anda o tempo da tela em delta segundos (o _process chama a cada quadro; os testes e as fotos chamam na mão).
func advance(delta: float) -> void:
	if _cards.is_empty() and _phase != Phase.PICKED:
		return
	for card: Dictionary in _cards:
		card["flash_t"] = float(card.get("flash_t", 99.0)) + delta
	_light.advance(delta)
	match _phase:
		Phase.INTRO:
			_anim_t += delta
			_fire_flips()
			if _anim_t >= _intro_total:
				_anim_t = _intro_total
				_phase = Phase.IDLE
			_apply_cards()
		Phase.IDLE:
			_follow_focus(delta)
			_apply_cards()
		Phase.PICKED:
			_pick_step(delta)


## Pula o que falta da entrada e da virada (o clique durante a virada revela tudo na hora). Depois, só uma guarda curta
## contra a escolha sem querer (clique_pula_guarda_s).
func skip_intro() -> void:
	if _phase != Phase.INTRO:
		return
	_anim_t = _intro_total
	_fire_flips()
	_phase = Phase.IDLE
	_lock_left = minf(_lock_left, float(OfferMotion.cfg().get("clique_pula_guarda_s", 0.12)))
	_apply_cards()


## Estamos na entrada (cartas ainda caindo ou virando)?
func is_intro_running() -> bool:
	return _phase == Phase.INTRO


## A escolha está em andamento (a carta virou luz e voa)?
func is_pick_running() -> bool:
	return _phase == Phase.PICKED


## Quanto de cada carta já virou (0 = verso, 1 = face), para os testes e as fotos.
func flip_progress(index: int) -> float:
	if index < 0 or index >= _cards.size():
		return 0.0
	return _flip_u(index, _anim_t if _phase == Phase.INTRO else 1.0e6)


## A camada de luz (os testes olham o rastro e as faíscas).
func light_layer() -> OfferLight:
	return _light


func _flip_u(index: int, t: float) -> float:
	if not OfferMotion.enabled("virada"):
		return 1.0
	var start: float = OfferMotion.num("virada", "comeca_s", 0.3) + float(index) * OfferMotion.num("virada", "intervalo_s", 0.15)
	return clampf((t - start) / maxf(OfferMotion.num("virada", "duracao_s", 0.28), 0.001), 0.0, 1.0)


# O som e o brilho de cada carta no ponto zero da virada: a face aparece, lampejo marfim e faíscas do naipe.
func _fire_flips() -> void:
	for index: int in _cards.size():
		var card: Dictionary = _cards[index]
		if bool(card.get("flipped", false)):
			continue
		if _flip_u(index, _anim_t) < 0.5:
			continue
		card["flipped"] = true
		card["flash_t"] = 0.0
		_light.burst(Rect2(card["origin"], CARD_SIZE).get_center(), card["color"], int(OfferMotion.num("virada", "faiscas", 10.0)))
		card_flipped.emit(index)


# A transição suave do foco (0 a 1 por carta).
func _follow_focus(delta: float) -> void:
	var speed: float = OfferMotion.num("foco", "suavidade", 14.0)
	for index: int in _cards.size():
		var target: float = 1.0 if index == _focus else 0.0
		if index >= _focus_amt.size():
			_focus_amt.append(target)
		_focus_amt[index] = move_toward(_focus_amt[index], target, maxf(speed, 0.01) * delta)


# Põe em cada carta a posição, o giro, a escala e a cor do instante: queda em leque, virada, foco.
func _apply_cards() -> void:
	var count: int = _cards.size()
	for index: int in count:
		_apply_card(index, count)


func _apply_card(index: int, count: int) -> void:
	var card: Dictionary = _cards[index]
	var panel: Control = card["panel"]
	if not is_instance_valid(panel):
		return
	var intro: bool = _phase == Phase.INTRO
	var t: float = _anim_t if intro else 1.0e6
	var origin: Vector2 = card["origin"]
	var offset: Vector2 = Vector2.ZERO
	var tilt: float = 0.0
	var alpha: float = 1.0
	if OfferMotion.enabled("entrada"):
		var fall: float = maxf(OfferMotion.num("entrada", "cai_s", 0.35), 0.001)
		var td: float = (t - float(index) * OfferMotion.num("entrada", "escalona_s", 0.09)) / fall
		var k: float = 1.0 - OfferMotion.ease_out_spring(td, OfferMotion.num("entrada", "mola", 0.1))
		var mid: float = float(count - 1) * 0.5
		var spread: float = (float(index) - mid) / maxf(mid, 1.0)
		offset = Vector2((VIEW.x * 0.5 - (origin.x + CARD_SIZE.x * 0.5)) * 0.6, -OfferMotion.num("entrada", "sobe_px", 320.0)) * k
		tilt = spread * OfferMotion.num("entrada", "leque_graus", 9.0) * k
		alpha = clampf(td * 5.0, 0.0, 1.0)
	var u: float = _flip_u(index, t)
	var face: bool = OfferMotion.face_up(u) if OfferMotion.enabled("virada") else true
	var flip_x: float = maxf(OfferMotion.flip_scale(u), MIN_FLIP_SCALE) if OfferMotion.enabled("virada") else 1.0
	# Foco: só depois que a carta virou.
	var amt: float = _focus_amt[index] if index < _focus_amt.size() and u >= 1.0 else 0.0
	var focus_scale: float = 1.0
	var shade: float = 1.0
	if OfferMotion.enabled("foco"):
		offset.y -= OfferMotion.num("foco", "sobe_px", 12.0) * amt
		var side: float = 0.0 if count <= 1 else (float(index) - float(count - 1) * 0.5) / (float(count - 1) * 0.5)
		tilt += (side if absf(side) > 0.01 else 1.0) * OfferMotion.num("foco", "inclina_graus", 1.2) * amt
		focus_scale = lerpf(1.0, FOCUS_SCALE, amt)
		if u >= 1.0:
			shade = lerpf(OfferMotion.num("foco", "escurece", 0.62), 1.0, amt)
	elif u >= 1.0:
		var focused: bool = index == _focus
		focus_scale = FOCUS_SCALE if focused else 1.0
		shade = 1.0 if focused else DIM
	panel.pivot_offset = CARD_SIZE * 0.5
	panel.position = origin + offset
	panel.rotation_degrees = tilt
	panel.scale = Vector2(focus_scale * flip_x, focus_scale)
	panel.modulate = Color(shade, shade, shade, alpha)
	_show_face(card, face)
	# O lampejo marfim da virada.
	var flash: Control = card["flash"]
	var flash_s: float = maxf(OfferMotion.num("virada", "lampejo_s", 0.06), 0.001)
	var flash_t: float = float(card.get("flash_t", 99.0))
	flash.modulate.a = OfferMotion.num("virada", "lampejo_alfa", 0.5) * (1.0 - flash_t / flash_s) if flash_t < flash_s else 0.0


# O verso aparece enquanto a carta não virou; o que fica fora do corpo (número e tipo, brilho) só com a face.
func _show_face(card: Dictionary, face: bool) -> void:
	(card["back"] as Control).visible = not face
	var alpha: float = 1.0 if face else 0.0
	(card["key"] as Control).modulate.a = alpha
	(card["glow"] as Control).modulate.a = alpha
	var swap_label: Node = (card["panel"] as Control).get_node_or_null("Swap")
	if swap_label != null:
		(swap_label as CanvasItem).modulate.a = alpha


# --- A escolha: halo, a carta vira esfera de luz e voa até o herói ---


func _start_pick(index: int) -> void:
	_phase = Phase.PICKED
	_pick_t = 0.0
	_pick_index = index
	_pick_launched = false
	_pick_arrived = false
	_arrived_t = 0.0
	var card: Dictionary = _cards[index]
	_pick_color = card["color"]
	_pick_from = (card["panel"] as Control).position + CARD_SIZE * 0.5
	for other: int in _cards.size():
		(_cards[other]["panel"] as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O brilho do naipe na moldura abre enquanto a carta encolhe (vfx_jam.json, cartas > hud).
	_glow_chosen(card, maxf(OfferMotion.num("escolha", "encolhe_s", 0.2), 0.001))
	var slots: CardSlots = _card_slots()
	if slots != null:
		slots.hold_lit_for(OfferMotion.pick_seconds() + 0.4)


func _pick_step(delta: float) -> void:
	_pick_t += delta
	var shrink: float = maxf(OfferMotion.num("escolha", "encolhe_s", 0.2), 0.001)
	var fly: float = maxf(OfferMotion.num("escolha", "voo_s", 0.45), 0.001)
	# O véu e as letras somem logo, para a luz voar sobre o jogo.
	var veil_k: float = clampf(_pick_t / maxf(OfferMotion.num("escolha", "veu_some_s", 0.3), 0.001), 0.0, 1.0)
	_veil.color.a = GameData.num(_cfg, "veil_alpha", 0.74) * (1.0 - veil_k)
	for item: CanvasItem in [_title, _banner, _hour_banner, _hint]:
		item.modulate.a = 1.0 - veil_k
	if veil_k >= 1.0:
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_step_other_cards()
	var tk: float = clampf(_pick_t / shrink, 0.0, 1.0)
	var chosen: Control = _cards[_pick_index]["panel"] if _pick_index >= 0 and _pick_index < _cards.size() else null
	if chosen != null and is_instance_valid(chosen):
		chosen.scale = Vector2.ONE * lerpf(FOCUS_SCALE, 0.1, OfferMotion.ease_in(tk))
		chosen.modulate.a = 1.0 - OfferMotion.smooth(clampf((tk - 0.55) / 0.45, 0.0, 1.0))
		chosen.pivot_offset = CARD_SIZE * 0.5
		if not _pick_launched:
			_light.set_halo(_pick_from, lerpf(330.0, 70.0, OfferMotion.ease_in(tk)), _pick_color, 1.0 - 0.3 * tk)
	if _pick_t >= shrink and not _pick_launched:
		_pick_launched = true
		if chosen != null and is_instance_valid(chosen):
			chosen.visible = false
		_light.set_halo(_pick_from, 0.0, _pick_color, 0.0)
		card_light_started.emit(_pick_index, _pick_color)
	if _pick_launched and not _pick_arrived:
		var u: float = clampf((_pick_t - shrink) / fly, 0.0, 1.0)
		var target: Vector2 = _hero_point()
		var control: Vector2 = (_pick_from + target) * 0.5 + Vector2(0.0, -OfferMotion.num("escolha", "curva_px", 170.0))
		var pos: Vector2 = OfferMotion.curve(_pick_from, control, target, OfferMotion.ease_in_quad(u))
		_light.set_sizes(OfferMotion.num("escolha", "nucleo_px", 24.0), OfferMotion.num("escolha", "halo_px", 80.0))
		_light.set_head(pos, _pick_color, lerpf(1.0, 0.8, u), OfferMotion.num("escolha", "rastro_s", 0.12))
		if u >= 1.0:
			_arrive(target)
	elif _pick_arrived:
		_arrived_t += delta
		var wait: float = OfferMotion.num("escolha", "chegada_s", 0.3)
		if _arrived_t >= wait and (not _light.is_active() or _arrived_t >= wait + 0.6):
			_close_after_pick()


# As outras cartas escurecem e descem (e, se a chave pedir, viram de costas ao cair).
func _step_other_cards() -> void:
	var fall_s: float = maxf(OfferMotion.num("escolha", "outras_s", 0.4), 0.001)
	var k: float = clampf(_pick_t / fall_s, 0.0, 1.0)
	var darken: float = OfferMotion.num("escolha", "outras_escurecem", 0.35)
	for index: int in _cards.size():
		if index == _pick_index:
			continue
		var card: Dictionary = _cards[index]
		var panel: Control = card["panel"]
		if not is_instance_valid(panel):
			continue
		var shade: float = lerpf(1.0, darken, clampf(_pick_t / 0.12, 0.0, 1.0))
		panel.modulate = Color(shade, shade, shade, 1.0 - OfferMotion.smooth(clampf((k - 0.4) / 0.6, 0.0, 1.0)))
		panel.position = (card["origin"] as Vector2) + Vector2(0.0, OfferMotion.num("escolha", "outras_descem_px", 520.0) * OfferMotion.ease_in(k))
		panel.rotation_degrees = 0.0
		if bool(OfferMotion.block("escolha").get("outras_viram", false)):
			var u: float = clampf(k * 1.6, 0.0, 1.0)
			panel.scale = Vector2(maxf(OfferMotion.flip_scale(u), MIN_FLIP_SCALE), 1.0)
			_show_face(card, u < 0.5)


# A luz chegou: faíscas no herói, a aura (se o CardFx já tem), a vaga do HUD acende e o aviso para o som.
func _arrive(target: Vector2) -> void:
	_pick_arrived = true
	_arrived_t = 0.0
	_light.hide_head()
	_light.burst(target, _pick_color, int(OfferMotion.num("virada", "faiscas", 10.0)))
	var fx: Object = _card_fx()
	if fx != null and fx.has_method(&"aura_da_escolha"):
		fx.call(&"aura_da_escolha", _pick_color)
	var slots: CardSlots = _card_slots()
	if slots != null:
		slots.release_lit()
	card_light_arrived.emit(_pick_color)


func _close_after_pick() -> void:
	_phase = Phase.IDLE
	_finish_close()


# O ponto do herói na tela de 1920 x 1080 (um pouco acima dos pés); sem herói, o meio de baixo da tela.
func _hero_point() -> Vector2:
	var room: Object = _main_room()
	if room != null:
		var hero: Variant = room.get(&"hero")
		if hero is Node2D and is_instance_valid(hero):
			return (hero as Node2D).get_global_transform_with_canvas().origin - Vector2(0.0, OfferMotion.num("escolha", "heroi_acima_px", 90.0))
	return Vector2(VIEW.x * 0.5, VIEW.y * 0.62)


func _main_room() -> Object:
	var host: Node = get_parent()
	if host == null:
		return null
	var room: Variant = host.get(&"room")
	return room if room is Object and is_instance_valid(room) else null


# O CardFx da sala (Artista Técnico), onde a aura da escolha mora, ou null.
func _card_fx() -> Object:
	var room: Object = _main_room()
	if room == null:
		return null
	var world: Variant = room.get(&"world")
	if world == null or not (world is Object):
		return null
	var fx: Variant = (world as Object).get(&"fx")
	if fx == null or not (fx is Object):
		return null
	var cards: Variant = (fx as Object).get(&"cards")
	return cards if cards is Object and is_instance_valid(cards) else null


func _card_slots() -> CardSlots:
	var host: Node = get_parent()
	if host == null:
		return null
	var hud: Variant = host.get(&"hud")
	return (hud as CombatHud).card_slots() if hud is CombatHud and is_instance_valid(hud) else null


# --- Montagem ---


func _build() -> void:
	_veil = ColorRect.new()
	_veil.name = "Veil"
	_veil.size = VIEW
	_veil.color = Palette.INK
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_veil)
	_title = _label(self, "Title", Rect2(0.0, TITLE_AT, VIEW.x, 80.0), UiFonts.title(), FONT_TITLE, Palette.GOLD)
	_banner = _label(self, "Banner", Rect2(0.0, BANNER_AT, VIEW.x, 50.0), UiFonts.text_bold(), FONT_BANNER, Palette.TIME_CYAN)
	_hour_banner = _label(self, "HourBanner", Rect2(0.0, BANNER_AT, VIEW.x, 50.0), UiFonts.text_bold(), FONT_HOUR_BANNER, Palette.IVORY)
	_hint = _label(self, "Hint", Rect2(160.0, HINT_AT, VIEW.x - 320.0, 40.0), UiFonts.text(), FONT_HINT,
			Palette.IVORY.lerp(Palette.SLATE, 0.25))
	_light = OfferLight.new()
	add_child(_light)


# Uma carta, de trás para a frente: brilho do foco, ilustração (ou a placa do naipe), base, faixa na cor do
# naipe, ícones do naipe e da vaga, título, pinos de nível e descrição. Debaixo da carta: número e tipo.
func _build_card(index: int, item: Dictionary, deck: CardDeck, on_time: bool, origin: Vector2, hour: bool = false) -> Dictionary:
	var id: StringName = StringName(str(item.get("id", "")))
	var cfg: Dictionary = CardFactory.card_cfg(id)
	var kind: String = str(item.get("kind", "nova"))
	var suits: Array[String] = CardArt.suits_of_cfg(cfg)
	var color: Color = Palette.suit(suits[0] if not suits.is_empty() else "")
	# O combo tem nível único e nunca ganha o "Na hora" (+1 nível), nem pinos.
	var is_combo: bool = str(item.get("slot", "")) == "combo"
	var on_time_card: bool = on_time and not is_combo
	var level: int = mini(int(item.get("level_after", 1)) + (1 if on_time_card else 0), CardFactory.max_level())
	var name_key: String = str(cfg.get("name_key", "card.%s" % id))
	var slot_pt: String = str(cfg.get("slot", ""))
	var root: Control = Control.new()
	root.name = "Card%d" % (index + 1)
	root.size = CARD_SIZE
	root.position = origin
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_card_gui_input.bind(index))
	root.mouse_entered.connect(_on_card_hover.bind(index))
	add_child(root)
	root.add_child(_glow())
	var glow: Control = root.get_child(0)
	_tint_glow(glow as Panel, color)
	var art: Texture2D = CardArt.illustration(str(id))
	if art != null:
		var picture: TextureRect = _texture(root, "Art", art, Rect2(CardArt.ART_AT, CardArt.ART_SIZE))
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	else:
		_add_reserve(root, suits)
	_texture(root, "Frame", CardArt.frame_base(), Rect2(Vector2.ZERO, CARD_SIZE))
	_add_band(root, suits)
	_add_suit_icons(root, suits)
	var slot_texture: Texture2D = CardArt.slot_icon(slot_pt)
	if slot_texture != null:
		var slot_rect: Rect2 = Rect2(CardArt.SLOT_CENTER - Vector2.ONE * CardArt.SLOT_SIZE * 0.5, Vector2.ONE * CardArt.SLOT_SIZE)
		_texture(root, "SlotIcon", slot_texture, slot_rect).modulate = Palette.IVORY
	var title_label: Label = _label(root, "Name", CardArt.TITLE_RECT, UiFonts.title(), FONT_CARD_TITLE, Palette.INK)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_constant_override(&"outline_size", 0)
	title_label.text = tr(name_key)
	var title_size: int = _fit_single_line(title_label, FONT_CARD_TITLE, FONT_CARD_TITLE_MIN, CardArt.TITLE_RECT.size.x)
	if not is_combo:
		_add_pips(root, level)
	if on_time_card:
		_add_on_time_seal(root)
	var hour_card: bool = hour and int(item.get("hour_bonus", 0)) > 0 and not is_combo
	if hour_card:
		_add_hour_seal(root, color)
	var desc_label: Label = _label(root, "Description", Rect2(CardArt.DESC_RECT.position + Vector2.ONE * DESC_MARGIN,
			CardArt.DESC_RECT.size - Vector2.ONE * DESC_MARGIN * 2.0), UiFonts.text(), FONT_DESC, Palette.IVORY)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.text = tr("%s.desc.%d" % [name_key, level])
	desc_label.add_theme_constant_override(&"outline_size", 3)
	var desc_fit: Dictionary = _fit_wrapped(desc_label, FONT_DESC, FONT_DESC_MIN)
	var kind_color: Color = KIND_COLORS.get(kind, Palette.IVORY)
	var key_label: Label = _label(root, "Key", Rect2(0.0, CARD_SIZE.y + 10.0, CARD_SIZE.x, 40.0), UiFonts.title(), FONT_KIND, kind_color)
	key_label.text = "%s  ·  %s" % [UiFonts.integer(index + 1), tr("oferta.tipo.%s" % kind).to_upper()]
	if kind == "troca":
		var old_id: StringName = deck.card_in(StringName(str(item.get("slot", ""))))
		var old_name: String = tr(str(CardFactory.card_cfg(old_id).get("name_key", ""))) if old_id != &"" else ""
		var swap_label: Label = _label(root, "Swap", Rect2(20.0, CARD_SIZE.y + 52.0, CARD_SIZE.x - 40.0, 34.0), UiFonts.text(), FONT_SMALL,
				Palette.COPPER.lerp(Palette.IVORY, 0.4))
		swap_label.text = tr("oferta.troca_de") % old_name
	var back: Control = _make_back()
	root.add_child(back)
	var flash: Panel = _make_flash()
	root.add_child(flash)
	var pick: Dictionary = {"index": index, "id": id, "slot": StringName(str(item.get("slot", ""))), "kind": StringName(kind),
			"level": level, "on_time": on_time_card, "hour": hour_card, "leveled_up": kind == "melhoria" or on_time_card or hour_card}
	return {"pick": pick, "panel": root, "origin": origin, "color": color, "key": key_label, "glow": glow, "kind_color": kind_color,
			"back": back, "flash": flash, "has_art": art != null, "suits": suits, "title_size": title_size, "desc_size": int(desc_fit["size"]),
			"desc_lines": int(desc_fit["lines"]), "level": level}


# O brilho do foco na cor do naipe (direção de arte: a borda ganha o brilho do naipe).
func _tint_glow(glow: Panel, color: Color) -> void:
	var box: StyleBoxFlat = glow.get_theme_stylebox(&"panel") as StyleBoxFlat
	box.border_color = color
	box.shadow_color = Palette.alpha(color, 0.45)


# O verso da carta: a textura do dado (ui_oferta_cartas.json, verso.textura) ou, se o arquivo não existe, um verso
# desenhado (placa azul-noite com borda de latão).
func _make_back() -> Control:
	var path: String = str(OfferMotion.block("verso").get("textura", ""))
	var texture: Texture2D = load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null
	var back: Control
	if texture != null:
		var picture: TextureRect = TextureRect.new()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.texture = texture
		back = picture
	else:
		var plate: Panel = Panel.new()
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Palette.NIGHT_DEEP
		box.border_color = Palette.BRASS
		box.set_border_width_all(10)
		box.set_corner_radius_all(30)
		plate.add_theme_stylebox_override(&"panel", box)
		back = plate
	back.name = "Back"
	back.position = Vector2.ZERO
	back.size = CARD_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.visible = false
	return back


# O lampejo marfim de 60 ms na hora da virada: uma placa arredondada por cima da carta.
func _make_flash() -> Panel:
	var flash: Panel = Panel.new()
	flash.name = "Flash"
	flash.position = Vector2.ZERO
	flash.size = CARD_SIZE
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = OfferLight.IVORY
	box.set_corner_radius_all(30)
	flash.add_theme_stylebox_override(&"panel", box)
	flash.modulate.a = 0.0
	return flash


# O brilho dourado do foco: só uma borda e sombra em volta do corpo da carta.
func _glow() -> Panel:
	var glow: Panel = Panel.new()
	glow.name = "Glow"
	glow.position = Vector2(-6.0, -6.0)
	glow.size = CARD_SIZE + Vector2(12.0, 12.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	box.border_color = Palette.GOLD
	box.set_border_width_all(5)
	box.set_corner_radius_all(30)
	box.shadow_color = Palette.alpha(Palette.GOLD, 0.45)
	box.shadow_size = 22
	glow.add_theme_stylebox_override(&"panel", box)
	return glow


# A reserva, sem ilustração: a janela em azul-noite com o ícone do naipe grande e apagado (2 ícones no combo).
func _add_reserve(parent: Control, suits: Array[String]) -> void:
	var plate: ColorRect = ColorRect.new()
	plate.name = "Reserve"
	plate.position = CardArt.ART_AT
	plate.size = CardArt.ART_SIZE
	plate.color = Palette.NIGHT_DEEP
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(plate)
	var center: Vector2 = CardArt.ART_AT + CardArt.ART_SIZE * 0.5
	var big: float = 150.0 if suits.size() <= 1 else 120.0
	for slot: int in suits.size():
		var texture: Texture2D = CardArt.suit_icon(suits[slot])
		if texture == null:
			continue
		var offset: float = 0.0 if suits.size() <= 1 else (-70.0 if slot == 0 else 70.0)
		var rect: Rect2 = Rect2(center + Vector2(offset, 0.0) - Vector2.ONE * big * 0.5, Vector2.ONE * big)
		_texture(parent, "ReserveIcon%d" % (slot + 1), texture, rect).modulate = Palette.alpha(Palette.suit(suits[slot]), 0.5)


# A faixa do título pintada na cor do naipe; no combo, a metade esquerda numa cor e a direita na outra.
func _add_band(parent: Control, suits: Array[String]) -> void:
	var band: Texture2D = CardArt.frame_band()
	if band == null:
		return
	if suits.size() <= 1:
		_texture(parent, "Band", band, Rect2(Vector2.ZERO, CARD_SIZE)).modulate = Palette.suit(suits[0] if not suits.is_empty() else "")
		return
	for half: int in 2:
		var clip: Control = Control.new()
		clip.name = "BandHalf%d" % (half + 1)
		clip.clip_contents = true
		clip.position = Vector2(CARD_SIZE.x * 0.5 * float(half), 0.0)
		clip.size = Vector2(CARD_SIZE.x * 0.5, CARD_SIZE.y)
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(clip)
		_texture(clip, "Band", band, Rect2(Vector2(-CARD_SIZE.x * 0.5 * float(half), 0.0), CARD_SIZE)).modulate = Palette.suit(suits[half])
	# 2 px de tinta na emenda das duas cores do título, para a emenda não cortar a palavra (pedido do Diretor de Arte).
	var seam: ColorRect = ColorRect.new()
	seam.name = "BandSeam"
	seam.color = Palette.INK
	seam.position = Vector2(CARD_SIZE.x * 0.5 - 1.0, SEAM_TOP)
	seam.size = Vector2(2.0, SEAM_HEIGHT)
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(seam)


# O ícone de cada naipe no lugar do losango igual: no medalhão do canto, na cor do naipe (no combo, os dois lado a lado).
func _add_suit_icons(parent: Control, suits: Array[String]) -> void:
	for slot: int in suits.size():
		var texture: Texture2D = CardArt.suit_icon(suits[slot])
		if texture == null:
			continue
		var size_px: float = CardArt.SUIT_SIZE if suits.size() <= 1 else 36.0
		var center: Vector2 = CardArt.SUIT_CENTER
		if suits.size() > 1:
			center += Vector2(-19.0 if slot == 0 else 19.0, 0.0)
		_texture(parent, "SuitIcon%d" % (slot + 1), texture, Rect2(center - Vector2.ONE * size_px * 0.5, Vector2.ONE * size_px)).modulate = Palette.suit(suits[slot])


# Os pinos de nível nos 3 aros da moldura: dourados até o nível da carta, o resto fica o aro vazio.
func _add_pips(parent: Control, level: int) -> void:
	var texture: Texture2D = CardArt.pip()
	if texture == null:
		return
	for pip: int in mini(CardFactory.max_level(), CardArt.PIP_CENTERS.size()):
		var rect: Rect2 = Rect2(CardArt.PIP_CENTERS[pip] - Vector2.ONE * CardArt.PIP_SIZE * 0.5, Vector2.ONE * CardArt.PIP_SIZE)
		var node: TextureRect = _texture(parent, "Pip%d" % (pip + 1), texture, rect)
		node.modulate = Palette.GOLD if pip < level else Palette.alpha(Palette.IVORY, 0.0)


# O selo "Na hora" (+1 nível): um disco de ouro com "+1", à direita dos pontos de nível, nas 3 cartas da oferta.
func _add_on_time_seal(parent: Control) -> void:
	var size_px: float = SEAL_SIZE
	var seal: Panel = Panel.new()
	seal.name = "OnTimeSeal"
	seal.position = Vector2(SEAL_CENTER.x - size_px * 0.5, SEAL_CENTER.y - size_px * 0.5)
	seal.size = Vector2.ONE * size_px
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Palette.GOLD
	style.border_color = Palette.INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(int(size_px * 0.5))
	seal.add_theme_stylebox_override(&"panel", style)
	parent.add_child(seal)
	var label: Label = _label(seal, "Plus", Rect2(Vector2.ZERO, seal.size), UiFonts.numbers_bold(), SEAL_FONT, Palette.INK)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override(&"outline_size", 0)
	label.text = "+1"


# O selo "+1 nível" da Hora da Sala: um disco de tinta com aro e "+1" na cor do naipe da Hora, à esquerda dos pontos.
# Diferente do "Na hora" (disco de ouro à direita): quem lê vê dois bônus, cada um no seu lugar.
func _add_hour_seal(parent: Control, suit_color: Color) -> void:
	var size_px: float = SEAL_SIZE
	var seal: Panel = Panel.new()
	seal.name = "HourSeal"
	seal.position = Vector2(HOUR_SEAL_CENTER.x - size_px * 0.5, HOUR_SEAL_CENTER.y - size_px * 0.5)
	seal.size = Vector2.ONE * size_px
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Palette.INK
	style.border_color = suit_color
	style.set_border_width_all(4)
	style.set_corner_radius_all(int(size_px * 0.5))
	seal.add_theme_stylebox_override(&"panel", style)
	parent.add_child(seal)
	var label: Label = _label(seal, "Plus", Rect2(Vector2.ZERO, seal.size), UiFonts.numbers_bold(), SEAL_FONT, suit_color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override(&"outline_size", 0)
	label.text = "+1"


# O naipe da Hora, se algum item da oferta traz hour_bonus (a Porta e a oferta sem Hora: ""). hour é o id da Hora.
func _hour_suit_of(offer: Array, hour: StringName) -> String:
	if hour == &"":
		return ""
	for item: Variant in offer:
		if item is Dictionary and int((item as Dictionary).get("hour_bonus", 0)) > 0 and str((item as Dictionary).get("slot", "")) != "combo":
			# O item limpo não traz o naipe: a carta comum tem 1 naipe, e é o da Hora.
			var suits: Array[String] = CardArt.suits_of_cfg(CardFactory.card_cfg(StringName(str((item as Dictionary).get("id", "")))))
			return suits[0] if not suits.is_empty() else ""
	return ""


# A linha da Hora sob o título; com o "Na hora" também aberto, as duas dividem a linha (a do "Na hora" à esquerda).
func _show_hour_banner(hour: StringName, suit: String, on_time: bool) -> void:
	_hour_banner.visible = suit != ""
	_banner.position.x = 0.0
	_banner.size.x = VIEW.x
	_hour_banner.position.x = 0.0
	_hour_banner.size.x = VIEW.x
	if suit == "":
		return
	_hour_banner.text = tr("oferta.hora_bonus").format({"hora": tr("hora.%s.nome" % hour), "naipe": tr("naipe.%s" % suit)})
	_hour_banner.add_theme_color_override(&"font_color", Palette.suit(suit))
	if on_time:
		_banner.size.x = VIEW.x * 0.5 - 40.0
		_hour_banner.position.x = VIEW.x * 0.5 - 40.0
		_hour_banner.size.x = VIEW.x * 0.5 + 40.0


func _texture(parent: Control, node_name: String, texture: Texture2D, rect: Rect2) -> TextureRect:
	var node: TextureRect = TextureRect.new()
	node.name = node_name
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.texture = texture
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


# Diminui a letra do título até caber em uma linha (nunca abaixo de min_px); devolve o tamanho usado.
func _fit_single_line(label: Label, start_px: int, min_px: int, width: float) -> int:
	var font: Font = label.get_theme_font(&"font")
	var size_px: int = start_px
	while size_px > min_px and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px).x > width - 8.0:
		size_px -= 1
	label.add_theme_font_size_override(&"font_size", size_px)
	return size_px


# Diminui a descrição até caber em DESC_MAX_LINES linhas; devolve {size, lines}.
func _fit_wrapped(label: Label, start_px: int, min_px: int) -> Dictionary:
	var font: Font = label.get_theme_font(&"font")
	var size_px: int = start_px
	var lines: int = _wrapped_lines(font, label.text, label.size.x, size_px)
	while size_px > min_px and lines > DESC_MAX_LINES:
		size_px -= 1
		lines = _wrapped_lines(font, label.text, label.size.x, size_px)
	label.add_theme_font_size_override(&"font_size", size_px)
	return {"size": size_px, "lines": lines}


static func _wrapped_lines(font: Font, text: String, width: float, size_px: int) -> int:
	var line_height: float = font.get_height(size_px)
	var box: Vector2 = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, size_px)
	return maxi(1, int(round(box.y / maxf(line_height, 1.0))))


func _label(parent: Node, label_name: String, rect: Rect2, font: Font, size_px: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = label_name
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size_px)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", OUTLINE)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _clear_cards() -> void:
	for card: Dictionary in _cards:
		var panel: Control = card["panel"]
		if is_instance_valid(panel):
			panel.queue_free()
	_cards.clear()


func _hide_all() -> void:
	_open = false
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	for item: CanvasItem in [_veil, _title, _banner, _hour_banner, _hint]:
		item.visible = false
		item.modulate.a = 1.0


func _tween() -> Tween:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tweens.append(tween)
	return tween


func _stop_tweens() -> void:
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
