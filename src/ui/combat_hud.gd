class_name CombatHud
extends CanvasLayer
## HUD do combate: vida do herói, recarga do especial "Badalada", carga da
## esquiva, andar e onda atuais, setas de borda para o que está fora da tela
## (design/combate-e-cartas.md, seção 6.5, item 5), o relógio da torre durante a
## cena de subida e as mensagens de vitória, derrota e pausa.
##
## Só mostra: lê o herói, a sala e a tentativa, nunca muda o jogo. Fica em
## CanvasLayer: não anda, não treme e não sofre o zoom da câmera.
## Cores e tamanho mínimo de texto (22 px) em design/direcao-de-arte.md, seção 2.
## Letras (fonte, tamanho, cor, contorno e posição de cada texto): design/hud-letras.md;
## as fontes vêm de UiFonts. Cinzel Bold leva só a palavra curta, já em caixa alta; todo número
## é Alegreya Sans com algarismos alinhados e de largura igual (lnum, tnum), 2 px maior que a
## palavra ao lado; Alegreya Sans leva o resto. Números no jeito do idioma (UiFonts.decimal:
## "28,4 s" em português, "28.4 s" em inglês).
## Todo texto passa por tr() com as chaves de locales/ui.csv (dono: [2] Líder de Localização).
## No jam, a morte e o fim da torre não são mais do HUD: são as telas de RunScreens
## ("Dia {n}.", "Continua."), e a linha de controles foi para o título.

const LAYER_INDEX: int = 20
const VIEW: Vector2 = Vector2(1920.0, 1080.0)
const HEALTH_BAR: Rect2 = Rect2(40.0, 70.0, 440.0, 30.0)
const SPECIAL_BAR: Rect2 = Rect2(40.0, 146.0, 300.0, 16.0)
## O painel começa em x 640: o número da vida, que termina em x 616, fica fora dele.
const MESSAGE_PANEL: Rect2 = Rect2(640.0, 30.0, 640.0, 250.0)
## Margem de dentro do painel de mensagem; o texto que não couber quebra em outra linha.
const MESSAGE_MARGIN: float = 24.0
const DODGE_PIP_AT: Vector2 = Vector2(372.0, 154.0)
const DODGE_PIP_RADIUS: float = 9.0
## O anel de recarga do Instante Perfeito em volta do ponto da Esquiva: folga do ponto e espessura.
const RECHARGE_RING_GAP: float = 7.0
const RECHARGE_RING_WIDTH: float = 3.0
# A moldura da vida (ui_hud_vida_moldura_480x56.png: janela livre de 454 x 30 em (13, 13)), a da Badalada
# (ui_hud_especial_moldura_320x32.png: janela de 314 x 26 em (3, 3)) e as cargas da Esquiva (ícones de 32 px).
# Com a moldura desligada em ui_hud_animado.json, valem HEALTH_BAR, SPECIAL_BAR e DODGE_PIP_AT de antes.
const HEALTH_FRAMED: Rect2 = Rect2(40.0, 70.0, 454.0, 30.0)
const HEALTH_FRAME_INSET: Vector2 = Vector2(13.0, 13.0)
const SPECIAL_FRAMED: Rect2 = Rect2(40.0, 153.0, 314.0, 26.0)
const SPECIAL_FRAME_INSET: Vector2 = Vector2(3.0, 3.0)
const PIP_FRAMED_AT: Vector2 = Vector2(380.0, 166.0)
const PIP_ICON_PX: float = 32.0
const HEALTH_NUMBER_FRAMED: Vector2 = Vector2(520.0, 85.0)
const HEALTH_TITLE_FRAMED: Vector2 = Vector2(40.0, 28.0)
const SPECIAL_LABEL_FRAMED: Vector2 = Vector2(40.0, 112.0)
const FONT_TEXT: int = 24
const FONT_SMALL: int = 22
const FONT_TITLE: int = 64
## Tamanhos de design/hud-letras.md, seção 3.
const FONT_HEALTH: int = 30
const FONT_FLOOR: int = 32
const FONT_WAVE: int = 26
const FONT_BODY: int = 26
const FONT_PANEL_TITLE: int = 46
## Contorno de tinta por fora da letra: 6 px no título e no número grande, 5 px no resto.
const OUTLINE_TITLE: int = 6
const OUTLINE_TEXT: int = 5
## Onde ficam os textos de canto: o número da vida à direita da barra (centro na altura dela),
## o rótulo da vida e o do especial acima das barras, andar e onda alinhados em x 1880.
const HEALTH_NUMBER_AT: Vector2 = Vector2(496.0, 85.0)
const HEALTH_TITLE_AT: Vector2 = Vector2(40.0, 40.0)
const SPECIAL_LABEL_AT: Vector2 = Vector2(40.0, 114.0)
const DODGE_LABEL_AT: Vector2 = Vector2(392.0, 138.0)
const FLOOR_RIGHT: float = 1880.0
const FLOOR_TOP: float = 36.0
const WAVE_TOP: float = 82.0
const CLOCK_TOP: float = 122.0
## Letra de marfim apagada (rótulo de recarga): 85% do marfim, já misturada com a noite.
const LABEL_DIM_OPACITY: float = 0.85
## Tempo do clarão do "pronta" da Badalada ao completar a carga.
const SPECIAL_FLASH_SECONDS: float = 0.4
## Distância das setas de borda até a borda da tela, em px.
const ARROW_INSET: float = 64.0
const ARROW_SIZE: float = 26.0
## Só os últimos inimigos ganham seta (seção 6.5, item 5).
const ARROW_LAST_ENEMIES: int = 2
const CLOCK_AT: Vector2 = Vector2(960.0, 150.0)
const CLOCK_RADIUS: float = 76.0
## Mostrador e ponteiro da torre (direção de arte, seção 7). Sem eles, o relógio
## desenhado pelo código.
const CLOCK_DIAL: String = "res://assets/art/ui/ui_hud_torre_mostrador_128.png"
const CLOCK_HAND: String = "res://assets/art/ui/ui_hud_torre_ponteiro_128.png"

var _hero: Hero = null
var _room: CombatRoom = null
var _run: TowerRun = null
var _motion: HudMotion = HudMotion.new()
var _relogio: HudRelogio = null
var _frame_life: Texture2D = null
var _frame_special: Texture2D = null
var _pip_full: Texture2D = null
var _pip_empty: Texture2D = null
var _gauges: Control = null
var _corda_meter: CordaMeter = null  # [B] Hora Parada
var _card_slots: CardSlots = null
var _dial: Texture2D = null
var _hand: Texture2D = null
var _health_title: Label = null
var _health_label: Label = null
var _special_label: HudRichLabel = null
var _dodge_label: HudRichLabel = null
var _special_charged: bool = true
var _special_flash_left: float = 0.0
var _floor_label: HudRichLabel = null
var _wave_label: HudRichLabel = null
## O relógio "Na hora" (hud.relogio): tempo da sala / meta. Some na sala sem relógio (o mostrador do Vigia).
var _clock_label: HudRichLabel = null
var _clock_key: String = ""
## A Hora da Sala: a linha abaixo do relógio e a faixa de chegada (HoraDaSalaHud).
var _hour_hud: HoraDaSalaHud = null
var _room_started_for: CombatRoom = null
# Instante Perfeito: o mod que sabe quanto falta da recarga e o total, em segundos (vem do aviso janela_armada).
var _recharge_mod: Object = null
var _recharge_total: float = 1.0
## Quantas vezes o texto do relógio foi refeito (os testes conferem que não é a cada quadro).
var _clock_updates: int = 0
var _hint_label: Label = null
var _ride_label: Label = null
var _message_panel: Panel = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _pause_label: Label = null
var _pause_veil: ColorRect = null


func _init() -> void:
	layer = LAYER_INDEX


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	_motion.advance_life(delta, _hero.health / maxf(_hero.max_health, 0.001))
	_motion.advance_special(delta, 1.0 - _hero.special_cooldown_ratio())
	_motion.advance_dodge(delta, _hero.max_dodge_charges(), _hero.dodge_charges(), _hero.dodge_recharge_left())
	_health_label.text = UiFonts.fraction(ceili(_hero.health), int(_hero.max_health))
	_update_special(delta)
	_update_dodge()
	_update_ride_text()
	_update_clock()
	_gauges.queue_redraw()
	_relogio.visible = relogio_on()
	if relogio_on():
		_relogio.queue_redraw()
		_shake_labels()


# Relógio "Na hora": lê o relógio da sala quadro a quadro (só a Hora Parada o para). Ciano dentro da meta, marfim
# apagado depois dela. Sala sem relógio (par_seconds 0): escondido.
func _update_clock() -> void:
	var shown: bool = _room != null and is_instance_valid(_room) and _room.has_clock()
	_clock_label.visible = shown
	if not shown:
		_clock_key = ""
		return
	# Só refaz o texto quando o segundo mostrado, a meta ou a cor mudam (não a cada quadro).
	var color: Color = Palette.TIME_CYAN if _room.is_on_time() else _dim_ivory()
	var text: String = "%s / %s" % [clock_text(_room.clock_seconds()), clock_text(_room.par_seconds())]
	var key: String = "%s|%s" % [text, color.to_html()]
	if key == _clock_key:
		return
	_clock_key = key
	_clock_updates += 1
	_clock_label.show_parts(tr("hud.relogio").to_upper(), text, color)


## Segundos como m:ss (0:38); os segundos inteiros que já passaram, sem arredondar para cima.
static func clock_text(seconds: float) -> String:
	var whole: int = maxi(0, int(floor(seconds + 1e-6)))
	return "%d:%02d" % [whole / 60, whole % 60]


# Badalada: ciano quando carregada (claro por 0,4 s no instante em que completa), marfim
# apagado enquanto carrega, com os segundos que faltam (número em Alegreya, com vírgula).
func _update_special(delta: float) -> void:
	var title: String = tr("hud.badalada").to_upper()
	var left: float = _hero.special_cooldown_left()
	var charged: bool = left <= 0.0
	if charged and not _special_charged:
		_special_flash_left = SPECIAL_FLASH_SECONDS
	_special_charged = charged
	_special_flash_left = maxf(0.0, _special_flash_left - delta)
	if charged:
		var glow: Color = Palette.TIME_GLOW if _special_flash_left > 0.0 else Palette.TIME_CYAN
		_special_label.show_parts("%s  %s" % [title, tr("hud.pronta").to_upper()], "", glow)
	else:
		_special_label.show_parts(title, _seconds_text(left), _dim_ivory())


# Esquiva: ouro com a carga pronta; sem ela, marfim apagado e os segundos que faltam.
func _update_dodge() -> void:
	if not relogio_on():
		_dodge_label.position.x = _dodge_label_x()
	var title: String = tr("hud.esquiva").to_upper()
	if _hero.dodge_charges() > 0:
		_dodge_label.show_parts(title, "", Palette.GOLD)
	else:
		_dodge_label.show_parts(title, _seconds_text(_hero.dodge_recharge_left()), _dim_ivory())


# "28,4 s" (em inglês "28.4 s"): segundos com uma casa, para a recarga.
func _seconds_text(seconds: float) -> String:
	return tr("hud.segundos").format({"s": UiFonts.decimal(seconds)})


# Marfim a 85%, já misturado com o fundo de noite: um tom opaco, para o contorno de tinta
# não aparecer através da letra.
func _dim_ivory() -> Color:
	return Palette.IVORY.lerp(Palette.NIGHT_DEEP, 1.0 - LABEL_DIM_OPACITY)


## Liga o HUD a uma sala e ao herói dela. Pode ser chamado de novo a cada sala.
func bind(room: CombatRoom) -> void:
	var same_hero: bool = _hero == room.hero
	_room = room
	_hero = room.hero
	_card_slots.bind_hero(_hero)
	if not same_hero or _room_started_for != room:
		_card_slots.play_entry()
	_room_started_for = room
	if not _hero.card_effect.is_connected(_on_card_effect):
		_hero.card_effect.connect(_on_card_effect)
	if not same_hero:
		_recharge_mod = null
		_motion.reset_life(_hero.health / maxf(_hero.max_health, 0.001))
	_message_panel.visible = false
	_hint_label.text = ""
	# A Hora da sala: a linha fica; a faixa só quando o herói chegou (fim da subida; sem subida, já).
	_hour_hud.show_room(room)
	if _run == null or _run.stage == TowerRun.Stage.NONE:
		_hour_hud.play_banner(room)
	_floor_label.show_parts(tr("hud.andar").to_upper(), UiFonts.integer(room.floor_number), Palette.GOLD)
	_wave_label.show_parts("", "", Palette.IVORY)
	_special_charged = _hero.special_cooldown_left() <= 0.0
	_special_flash_left = 0.0
	_corda_meter.bind(room.world.time_stop)  # [B] Hora Parada
	_relogio.bind_stop(room.world.time_stop)
	room.wave_started.connect(_on_wave_started)
	room.room_cleared.connect(_on_room_cleared)
	_watch_enemy_status(room.world)
	if room.wave_index >= 0:
		_on_wave_started(room.wave_index, room.wave_count())


# Ícones de estado sobre cada inimigo (P7a): uma camada só por sala (EnemyStatusLayer) desenha os de todos, os que já
# estão na sala e os que entrarem. O Vigia mostra os dele na barra (BossBar). Inimigo sem status (antes do EnemyStatus
# do Líder) não entra. O atlas é montado aqui, ao ligar a sala, para não travar na primeira aparição.
func _watch_enemy_status(world: CombatWorld) -> void:
	if world == null:
		return
	StatusIconAtlas.texture()
	DigitAtlas.ensure(self)
	if world.get_node_or_null("StatusLayer") == null:
		EnemyStatusLayer.create(world, world.enemies)
	# Números de dano flutuantes: também um nó só por sala, ligado a quem apanha.
	if world.get_node_or_null("DamageNumbers") == null:
		DamageNumbers.create(world, world.enemies)


## A Hora da Sala na tela (só leitura; os testes e as fotos usam).
func hour_hud() -> HoraDaSalaHud:
	return _hour_hud


## As vagas de carta (para quem liga o som ao sinal slot_lit; só leitura).
func card_slots() -> CardSlots:
	return _card_slots


## Liga o HUD à tentativa na torre, para mostrar a cena de subida.
func bind_run(run: TowerRun) -> void:
	_run = run
	_card_slots.bind(run.deck)
	run.offer_opened.connect(_on_offer_opened)
	run.card_taken.connect(_on_card_taken)
	run.ascent_started.connect(_on_ascent_started)
	run.ascent_finished.connect(_on_ascent_finished)


## Mostra ou esconde o aviso de pausa.
func set_paused(paused: bool) -> void:
	_pause_label.visible = paused
	_pause_veil.visible = paused


func _on_wave_started(index: int, total: int) -> void:
	_wave_label.show_parts(tr("hud.onda").to_upper(), UiFonts.fraction(index + 1, total), Palette.IVORY)


# Com um andar acima, nada de painel no meio da tela: o jogador precisa ver o caminho
# até o elevador. Na última sala, quem fala é a tela final (RunScreens). Tempo e vida
# perdida saíram da tela no jam (número de teste; o robô ainda os escreve no console).
# Com a oferta de cartas a caminho o elevador está travado: o aviso só diz que a sala foi vencida,
# e o resto volta quando a carta é escolhida.
func _on_room_cleared(_stats: Dictionary) -> void:
	if _room != null and _room.has_next_floor:
		if _run != null and _run.is_offer_active():
			_hint_label.text = tr("hud.sala_vencida")
		else:
			_hint_label.text = "%s\n%s" % [tr("hud.sala_vencida"), tr("hud.suba_elevador")]


# A tela de oferta cobre o jogo: o aviso do chão sai de baixo dela.
func _on_offer_opened(_offer: Array, _on_time: bool) -> void:
	_hint_label.text = ""
	_hour_hud.hide_banner()


func _on_card_taken(_taken: Dictionary) -> void:
	if _room != null and _room.has_next_floor:
		_hint_label.text = "%s\n%s" % [tr("hud.sala_vencida"), tr("hud.suba_elevador")]


func _on_ascent_started(_from_floor: int, _to_floor: int) -> void:
	_hint_label.text = ""


func _on_ascent_finished(_floor_number: int) -> void:
	_ride_label.text = ""
	if _room != null and is_instance_valid(_room):
		_hour_hud.play_banner(_room)


func _update_ride_text() -> void:
	if _run == null or _run.stage == TowerRun.Stage.NONE:
		if _ride_label.text != "":
			_ride_label.text = ""
		return
	var to_floor: int = _run.floor_index + 1 if _run.stage == TowerRun.Stage.ARRIVING else _run.floor_index + 2
	var text: String = tr("hud.subindo").format({"n": UiFonts.integer(to_floor)})
	if _run.can_skip():
		text += "\n" + tr("hud.pular")
	_ride_label.text = text


func _show_message(title: String, subtitle: String) -> void:
	_title_label.text = title
	_subtitle_label.text = subtitle
	_message_panel.visible = true


func _build() -> void:
	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_gauges = Control.new()
	_gauges.name = "Gauges"
	_gauges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gauges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauges.draw.connect(_draw_gauges)
	root.add_child(_gauges)
	_corda_meter = CordaMeter.create(root)  # [B] Hora Parada
	_relogio = HudRelogio.create(root, self)
	_card_slots = CardSlots.create(root)
	_health_title = _make_label(root, HEALTH_TITLE_AT, FONT_SMALL, UiFonts.title(), OUTLINE_TEXT)
	_health_title.text = tr("hud.vida").to_upper()
	_health_title.add_theme_color_override(&"font_color", _dim_ivory())
	# O número da vida é marfim; o vermelho é só da barra. Alegreya Sans Bold com lnum e tnum.
	_health_label = _make_label(root, HEALTH_NUMBER_AT - Vector2(0.0, 22.0), FONT_HEALTH, UiFonts.numbers_bold(), OUTLINE_TEXT)
	_health_label.size = Vector2(120.0, 44.0)
	_health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_special_label = _make_word_label(root, Rect2(SPECIAL_LABEL_AT, Vector2(300.0, 36.0)), FONT_TEXT,
			OUTLINE_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_dodge_label = _make_word_label(root, Rect2(DODGE_LABEL_AT, Vector2(248.0, 36.0)), FONT_TEXT,
			OUTLINE_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_floor_label = _make_word_label(root, Rect2(FLOOR_RIGHT - 400.0, FLOOR_TOP, 400.0, 44.0), FONT_FLOOR,
			OUTLINE_TITLE, HORIZONTAL_ALIGNMENT_RIGHT)
	_wave_label = _make_word_label(root, Rect2(FLOOR_RIGHT - 400.0, WAVE_TOP, 400.0, 40.0), FONT_WAVE,
			OUTLINE_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_clock_label = _make_word_label(root, Rect2(FLOOR_RIGHT - 400.0, CLOCK_TOP, 400.0, 36.0), FONT_WAVE - 2,
			OUTLINE_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	_clock_label.visible = false
	_hour_hud = HoraDaSalaHud.create(root)
	# As frases com número usam a Alegreya com lnum e tnum inteira: os recursos só mexem nos
	# algarismos, as letras saem iguais.
	_hint_label = _make_label(root, Vector2(460.0, 930.0), FONT_BODY, UiFonts.numbers_bold(), OUTLINE_TEXT)
	_hint_label.size = Vector2(1000.0, 84.0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_label = _make_label(root, Vector2(460.0, 244.0), FONT_BODY, UiFonts.numbers_bold(), OUTLINE_TEXT)
	_ride_label.size = Vector2(1000.0, 84.0)
	_ride_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_message(root)
	refresh_layout()
	# Pausa que escurece a cena (polimento, item 8): um véu atrás do aviso, em cima do resto do HUD.
	_pause_veil = ColorRect.new()
	_pause_veil.name = "PauseVeil"
	_pause_veil.size = VIEW
	_pause_veil.color = Palette.alpha(Palette.INK, 0.55)
	_pause_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_veil.visible = false
	root.add_child(_pause_veil)
	_pause_label = _make_label(root, Vector2(0.0, 300.0), FONT_TITLE, UiFonts.title(), OUTLINE_TITLE)
	_pause_label.size = Vector2(VIEW.x, 100.0)
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.add_theme_color_override(&"font_color", Palette.GOLD)
	_pause_label.text = tr("hud.pausado")
	_pause_label.visible = false


func _build_message(root: Control) -> void:
	_message_panel = Panel.new()
	_message_panel.name = "Message"
	_message_panel.position = MESSAGE_PANEL.position
	_message_panel.size = MESSAGE_PANEL.size
	_message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Palette.alpha(Palette.NIGHT_DEEP, 0.88)
	style.border_color = Palette.BRASS
	style.set_border_width_all(2)
	_message_panel.add_theme_stylebox_override(&"panel", style)
	_message_panel.visible = false
	root.add_child(_message_panel)
	var inner_width: float = MESSAGE_PANEL.size.x - MESSAGE_MARGIN * 2.0
	_title_label = _make_label(_message_panel, Vector2(MESSAGE_MARGIN, 24.0), FONT_PANEL_TITLE, UiFonts.title(), OUTLINE_TITLE)
	_title_label.size = Vector2(inner_width, 90.0)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_color_override(&"font_color", Palette.GOLD)
	# Texto corrido com número: Alegreya Regular com lnum e tnum. O que não couber em 592 px
	# quebra em outra linha.
	_subtitle_label = _make_label(_message_panel, Vector2(MESSAGE_MARGIN, 132.0), FONT_BODY, UiFonts.numbers_regular(), OUTLINE_TEXT)
	_subtitle_label.size = Vector2(inner_width, 100.0)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# Rótulo de uma linha com palavra em Cinzel e número em Alegreya Sans (HudRichLabel).
func _make_word_label(parent: Control, box: Rect2, word_px: int, outline: int, align: HorizontalAlignment) -> HudRichLabel:
	var label: HudRichLabel = HudRichLabel.new()
	parent.add_child(label)
	label.setup(box, word_px, outline, align)
	return label


func _make_label(parent: Control, at: Vector2, font_size: int, font: Font = null, outline: int = OUTLINE_TEXT) -> Label:
	var label: Label = Label.new()
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override(&"font", font if font != null else UiFonts.text())
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Palette.IVORY)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", outline)
	parent.add_child(label)
	return label


## Refaz a posição das barras, das cargas e dos textos ao lado delas conforme o ui_hud_animado.json (molduras ligadas
## ou não). Os testes chamam depois de mudar o dado.
func refresh_layout() -> void:
	_corda_meter.visible = not relogio_on()
	_card_slots.set_top_offset(HudMotion.num("relogio", "vagas_descem_px", 24.0) if relogio_on() else 0.0)
	if relogio_on():
		_health_title.position = HudRelogio.point_of("titulo_em", Vector2(252.0, 48.0))
		_health_label.position = HudRelogio.point_of("numero_em", Vector2(252.0, 88.0))
		_special_label.position = HudRelogio.point_of("badalada_em", Vector2(252.0, 140.0))
		_dodge_label.position = HudRelogio.point_of("esquiva_em", Vector2(270.0, 178.0))
		return
	_frame_life = HudMotion.texture("vida") if HudMotion.flag("vida", "moldura") else null
	_frame_special = HudMotion.texture("especial") if HudMotion.flag("especial", "moldura") else null
	var icons: bool = HudMotion.flag("cargas", "icones")
	_pip_full = HudMotion.texture("carga_cheia") if icons else null
	_pip_empty = HudMotion.texture("carga_vazia") if icons else null
	if _pip_full == null or _pip_empty == null:
		_pip_full = null
		_pip_empty = null
	_health_title.position = HEALTH_TITLE_FRAMED if _frame_life != null else HEALTH_TITLE_AT
	_health_label.position = (HEALTH_NUMBER_FRAMED if _frame_life != null else HEALTH_NUMBER_AT) - Vector2(0.0, 22.0)
	_special_label.position = SPECIAL_LABEL_FRAMED if _frame_special != null else SPECIAL_LABEL_AT
	_dodge_label.position = Vector2(_dodge_label_x(), _dodge_label_y())


## O HUD em forma de relógio está ligado (ui_hud_animado.json, relogio.ligado)? Desligado = as barras retas de antes.
func relogio_on() -> bool:
	return HudMotion.enabled("relogio")


## O relógio de bolso desenhado (só leitura; os testes e as fotos usam).
func relogio() -> HudRelogio:
	return _relogio


## O herói que o HUD lê agora (ou null).
func hero_ref() -> Hero:
	return _hero if _hero != null and is_instance_valid(_hero) else null


# O tranco de apanhar sacode também o título e o número, que são parte da peça.
func _shake_labels() -> void:
	var shake: Vector2 = _motion.shake_offset()
	_health_title.position = HudRelogio.point_of("titulo_em", Vector2(252.0, 48.0)) + shake
	_health_label.position = HudRelogio.point_of("numero_em", Vector2(252.0, 88.0)) + shake


## Onde a barra de vida está agora (a janela de dentro da moldura, ou a barra simples de antes).
func health_rect() -> Rect2:
	return HEALTH_FRAMED if _frame_life != null else HEALTH_BAR


func special_rect() -> Rect2:
	return SPECIAL_FRAMED if _frame_special != null else SPECIAL_BAR


## O centro da primeira carga da Esquiva.
func pip_origin() -> Vector2:
	if relogio_on():
		return HudRelogio.pip_position(0, 1 if _hero == null else maxi(1, _hero.max_dodge_charges()))
	return PIP_FRAMED_AT if _frame_special != null else DODGE_PIP_AT


func _pip_step() -> float:
	return HudMotion.num("cargas", "espaco_px", 36.0)


func _dodge_label_x() -> float:
	var count: int = maxi(1, _hero.max_dodge_charges()) if _hero != null and is_instance_valid(_hero) else 1
	var first: float = pip_origin().x
	return first + float(count - 1) * _pip_step() + (PIP_ICON_PX * 0.5 + 12.0 if _pip_full != null else DODGE_PIP_RADIUS + 11.0)


func _dodge_label_y() -> float:
	return pip_origin().y - 28.0 if _frame_special != null else DODGE_LABEL_AT.y


func motion() -> HudMotion:
	return _motion


func _draw_gauges() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	if not relogio_on():
		_draw_health()
		_draw_special()
		_draw_pips()
		_draw_recharge_ring()
	_draw_edge_arrows()
	_draw_tower_clock()


# A vida: fundo escuro, o rastro marfim da perda (que espera e escorre), o vermelho, a moldura de engrenagens e, por cima,
# o clarão ao apanhar e o contorno que pulsa com vida baixa. Tranco: a barra inteira (e o número) treme ao apanhar.
func _draw_health() -> void:
	var shake: Vector2 = _motion.shake_offset()
	var rect: Rect2 = health_rect()
	rect.position += shake
	_health_label.position = (HEALTH_NUMBER_FRAMED if _frame_life != null else HEALTH_NUMBER_AT) - Vector2(0.0, 22.0) + shake
	if _frame_life == null:
		_draw_bar(rect, _motion.life_ratio, Palette.DANGER, _motion.trail_ratio)
		_overlay_health(rect, rect.grow(4.0))
		return
	_gauges.draw_rect(rect, Palette.NIGHT_DEEP)
	_fill_bar(rect, _motion.life_ratio, Palette.DANGER, _motion.trail_ratio)
	_overlay_health(rect, Rect2(rect.position - HEALTH_FRAME_INSET, _frame_life.get_size()))
	_gauges.draw_texture(_frame_life, rect.position - HEALTH_FRAME_INSET)


func _overlay_health(rect: Rect2, outer: Rect2) -> void:
	var flash: float = _motion.flash_alpha()
	if flash > 0.0:
		_gauges.draw_rect(rect, Palette.alpha(Palette.IVORY, flash))
	var pulse: float = _motion.low_pulse()
	if pulse > 0.0:
		_gauges.draw_rect(outer.grow(1.0), Palette.alpha(Palette.DANGER, pulse), false, 4.0)


# A Badalada: o enchimento (esvazia depressa ao usar), a varredura de brilho ao ficar pronta e o brilho parado de pronta.
func _draw_special() -> void:
	var rect: Rect2 = special_rect()
	var charge: float = 1.0 - _hero.special_cooldown_ratio()
	var shown: float = _motion.special_shown if HudMotion.enabled("especial") else charge
	var color: Color = Palette.GOLD if shown >= 1.0 else Palette.BRASS
	if _frame_special == null:
		_draw_bar(rect, shown, color, 0.0)
	else:
		_gauges.draw_rect(rect, Palette.NIGHT_DEEP)
		_fill_bar(rect, shown, color, 0.0)
	var sweep: float = _motion.special_sweep()
	if sweep >= 0.0:
		var band_width: float = rect.size.x * 0.16
		var x: float = lerpf(rect.position.x - band_width, rect.end.x, sweep)
		var left: float = maxf(x, rect.position.x)
		var right: float = minf(x + band_width, rect.end.x)
		if right > left:
			_gauges.draw_rect(Rect2(left, rect.position.y, right - left, rect.size.y), Palette.alpha(Palette.TIME_GLOW, 0.7))
	var glow: float = _motion.special_glow()
	if glow > 0.0:
		_gauges.draw_rect(rect.grow(2.0), Palette.alpha(Palette.GOLD, glow), false, 3.0)
	if _frame_special != null:
		_gauges.draw_texture(_frame_special, rect.position - SPECIAL_FRAME_INSET)


# As cargas da Esquiva: o ícone vazio, o cheio revelado de baixo para cima conforme enche, o estouro e o brilho ao voltar.
func _draw_pips() -> void:
	var count: int = maxi(1, _hero.max_dodge_charges())
	var origin: Vector2 = pip_origin()
	for index: int in count:
		var center: Vector2 = origin + Vector2(float(index) * _pip_step(), 0.0)
		var fill: float = _motion.pip_fill(index) if HudMotion.enabled("cargas") else (1.0 if index < _hero.dodge_charges() else 0.0)
		var pop: float = _motion.pip_pop(index)
		var glow: float = _motion.pip_glow(index)
		if glow > 0.0:
			_gauges.draw_circle(center, PIP_ICON_PX * 0.5 * (1.0 + 0.9 * glow), Palette.alpha(Palette.TIME_GLOW, 0.35 * glow))
		if _pip_full == null:
			var pip: Color = Palette.TIME_CYAN if fill >= 0.5 else Palette.alpha(Palette.SLATE, 0.8)
			_gauges.draw_circle(center, (DODGE_PIP_RADIUS + 3.0) * pop, Palette.BRASS)
			_gauges.draw_circle(center, DODGE_PIP_RADIUS * pop, pip)
			continue
		var side: float = PIP_ICON_PX * pop
		var box: Rect2 = Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		_gauges.draw_texture_rect(_pip_empty, box, false)
		if fill > 0.0:
			var height: float = box.size.y * clampf(fill, 0.0, 1.0)
			var source_height: float = PIP_ICON_PX * clampf(fill, 0.0, 1.0)
			_gauges.draw_texture_rect_region(_pip_full, Rect2(box.position.x, box.end.y - height, box.size.x, height),
					Rect2(0.0, PIP_ICON_PX - source_height, PIP_ICON_PX, source_height))


# O anel da Esquiva (contrato dos avisos, 02/12/2026: um canal por fato): Hero.EFFECT_RECHARGE de uma carta da vaga da
# Esquiva (o Instante Perfeito), com data.seconds = a duração da recarga. A Badalada Rápida (vaga do Especial) também
# emite "recarga", mas com outro sentido: não conta. O mod diz quanto falta (cooldown_left). Só leitura.
func _on_card_effect(card_id: StringName, kind: StringName, _at: Vector2, data: Dictionary) -> void:
	if kind != Hero.EFFECT_RECHARGE or _hero == null or CardFactory.slot_of(card_id) != &"dodge":
		return
	for modifier: CombatModifier in _hero.modifiers():
		if modifier.card_id == card_id and modifier.has_method(&"cooldown_left"):
			_recharge_mod = modifier
			_recharge_total = maxf(float(data.get("seconds", 0.0)), 0.001)


## A fração (0 a 1) da recarga interna do Instante Perfeito que já passou; 1 = pronto (ou sem a carta).
func recharge_progress() -> float:
	if _recharge_mod == null or not is_instance_valid(_recharge_mod):
		return 1.0
	return 1.0 - clampf(float(_recharge_mod.call(&"cooldown_left")) / _recharge_total, 0.0, 1.0)


# O anel ciano da recarga do Instante Perfeito em volta do ponto da Esquiva: um aro escuro e o arco que cresce até fechar.
func _draw_recharge_ring() -> void:
	var progress: float = recharge_progress()
	if progress >= 1.0:
		return
	var radius: float = (PIP_ICON_PX * 0.5 if _pip_full != null else DODGE_PIP_RADIUS) + RECHARGE_RING_GAP
	var at: Vector2 = pip_origin()
	_gauges.draw_arc(at, radius, 0.0, TAU, 32, Palette.alpha(Palette.INK, 0.8), RECHARGE_RING_WIDTH + 2.0)
	_gauges.draw_arc(at, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, Palette.TIME_CYAN, RECHARGE_RING_WIDTH)


# Barra com moldura de latão; trail é o rastro marfim do dano recém-sofrido.
func _draw_bar(rect: Rect2, ratio: float, color: Color, trail: float) -> void:
	_gauges.draw_rect(rect.grow(4.0), Palette.BRASS)
	_gauges.draw_rect(rect, Palette.NIGHT_DEEP)
	_fill_bar(rect, ratio, color, trail)


# O rastro marfim (se trail passa de ratio) e o enchimento na cor, sem fundo nem moldura.
func _fill_bar(rect: Rect2, ratio: float, color: Color, trail: float) -> void:
	if trail > ratio:
		_gauges.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(trail, 0.0, 1.0),
				rect.size.y)), Palette.IVORY)
	_gauges.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(ratio, 0.0, 1.0),
			rect.size.y)), color)


# Setas de borda: onda surgindo, os últimos inimigos e o elevador com a sala
# limpa, quando estão fora da tela. Vermelho só para inimigo anunciando golpe.
func _draw_edge_arrows() -> void:
	if _room == null or not is_instance_valid(_room) or _room.world == null:
		return
	var world: CombatWorld = _room.world
	if world.is_riding():
		return
	for mark: Dictionary in world.spawn_marks:
		var at: Vector2 = mark["at"]
		_draw_arrow_to(world, Iso.to_screen(at), Palette.BRASS)
	if world.enemies.size() <= ARROW_LAST_ENEMIES:
		for enemy: Enemy in world.enemies:
			var color: Color = Palette.DANGER if enemy.state == Enemy.State.TELEGRAPH else Palette.IVORY
			_draw_arrow_to(world, enemy.position - Vector2(0.0, enemy.center_height_px()), color)
	if _room.phase == CombatRoom.Phase.CLEARED and _room.has_next_floor and world.elevator != null:
		_draw_arrow_to(world, Iso.to_screen(world.elevator.center()), Palette.GOLD)


# Desenha uma seta na borda da tela apontando para um ponto do mundo, se ele
# estiver fora da tela.
func _draw_arrow_to(world: CombatWorld, world_point: Vector2, color: Color) -> void:
	var on_view: Vector2 = world.camera.to_view(world_point)
	var inner: Rect2 = Rect2(Vector2.ZERO, VIEW).grow(-ARROW_INSET * 0.5)
	if inner.has_point(on_view):
		return
	var middle: Vector2 = VIEW * 0.5
	var direction: Vector2 = (on_view - middle).normalized()
	var half: Vector2 = VIEW * 0.5 - Vector2(ARROW_INSET, ARROW_INSET)
	var factor: float = minf(half.x / maxf(absf(direction.x), 0.0001), half.y / maxf(absf(direction.y), 0.0001))
	var tip: Vector2 = middle + direction * factor
	var side: Vector2 = direction.orthogonal() * ARROW_SIZE * 0.7
	var back: Vector2 = tip - direction * ARROW_SIZE * 1.5
	var shape: PackedVector2Array = PackedVector2Array([tip, back + side, back - side])
	_gauges.draw_colored_polygon(shape, color)
	shape.append(tip)
	_gauges.draw_polyline(shape, Palette.INK, 4.0)


# Relógio da torre na cena de subida: o ponteiro avança uma hora, do andar de
# onde se saiu ao andar aonde se chega.
func _draw_tower_clock() -> void:
	if _run == null or _run.stage == TowerRun.Stage.NONE:
		return
	var to_floor: int = _run.floor_index + 1 if _run.stage == TowerRun.Stage.ARRIVING \
			else _run.floor_index + 2
	var hour: float = float(to_floor - 1) + smoothstep(0.15, 0.85, _run.ascent_ratio())
	# Com a arte: o mostrador de 12 marcas e o ponteiro girado pela engine (pivô no
	# centro, ponta para cima). Sem ela, o relógio desenhado abaixo.
	if _dial == null and ResourceLoader.exists(CLOCK_DIAL) and ResourceLoader.exists(CLOCK_HAND):
		_dial = load(CLOCK_DIAL)
		_hand = load(CLOCK_HAND)
	if _dial != null and _hand != null:
		var span: Vector2 = Vector2(CLOCK_RADIUS, CLOCK_RADIUS) * 2.0
		_gauges.draw_texture_rect(_dial, Rect2(CLOCK_AT - span * 0.5, span), false)
		_gauges.draw_set_transform(CLOCK_AT, TAU * hour / 12.0, span / _hand.get_size())
		_gauges.draw_texture(_hand, -_hand.get_size() * 0.5)
		_gauges.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	_gauges.draw_circle(CLOCK_AT, CLOCK_RADIUS + 8.0, Palette.INK)
	_gauges.draw_circle(CLOCK_AT, CLOCK_RADIUS + 4.0, Palette.BRASS)
	_gauges.draw_circle(CLOCK_AT, CLOCK_RADIUS - 4.0, Palette.NIGHT_DEEP)
	for i: int in 12:
		var mark: Vector2 = Vector2.UP.rotated(TAU * float(i) / 12.0)
		var passed: bool = i >= 1 and i <= to_floor - 1
		_gauges.draw_line(CLOCK_AT + mark * (CLOCK_RADIUS - 22.0), CLOCK_AT + mark * (CLOCK_RADIUS - 8.0),
				Palette.GOLD if passed else Palette.BRASS_DARK, 5.0)
	var hand: Vector2 = Vector2.UP.rotated(TAU * hour / 12.0)
	_gauges.draw_line(CLOCK_AT, CLOCK_AT + hand * (CLOCK_RADIUS - 26.0), Palette.INK, 12.0)
	_gauges.draw_line(CLOCK_AT, CLOCK_AT + hand * (CLOCK_RADIUS - 28.0), Palette.GOLD, 6.0)
	_gauges.draw_circle(CLOCK_AT, 9.0, Palette.GOLD)
