class_name LoadingView
extends Control
## O que a tela de carregamento mostra (a LoadingScreen cuida de QUANDO; esta classe cuida do desenho). [2] Programador
## Líder, 02/12/2026; números em assets/data/ui_menu.json (bloco "carga"), direção de arte em design/direcao-de-arte.md §9:
## "mostrador no centro, ponteiro de minuto = progresso real, engrenagens engatadas, 'Carregando' em Cinzel; nada de
## barra genérica".
##
##   - o céu do menu, escurecido (TitleBackdrop só com o céu);
##   - o mostrador: o ponteiro de minuto dá a volta inteira de 0 a 100% do progresso REAL (set_progress) e o de hora anda
##     1/12 dele; embaixo dos ponteiros, a porcentagem;
##   - duas correntes de 3 engrenagens ENGATADAS (uma de cada lado): vizinhas giram em sentidos opostos, na razão inversa
##     dos dentes, e a fase dos dentes é calculada (meshed_angle), então um dente sempre cai no vão do outro;
##   - o herói correndo no lugar (o loop de 10 quadros da corrida de perfil) sobre um trilho que passa para trás na cadência
##     da passada;
##   - "Carregando" com 3 pontinhos que andam, e uma dica de jogo que troca a cada poucos segundos (chaves carga.dica.N;
##     chave que falta na tabela é pulada).
## Nada daqui é uma espera: as animações só aparecem enquanto a sala de verdade ainda carrega.
## Sem a arte do Ilustrador (mostrador, ponteiros, engrenagens) vale um desenho de código; com ela, a troca é pôr o arquivo.

const VIEW: Vector2 = UiMenuData.VIEW
const MAX_TIPS: int = 16

var _cfg: Dictionary = {}
var _progress: float = 0.0
var _time: float = 0.0
var _backdrop: TitleBackdrop = null
var _dial: DialDraw = null
# O tique do 100% (carga.mostrador.tique): um brilho dourado curto e um solavanco do ponteiro de minuto; só uma vez.
var _tick_on: bool = false
var _tick_seconds: float = 0.15
var _tick_kick: float = 0.04
var _tick_alpha: float = 0.9
var _tick_color: Color = Color("F2C94C")
var _tick_clock: float = -1.0
var _tick_done: bool = false
var _trains: Array[Dictionary] = []
var _gears_on: bool = false
var _hero: Sprite2D = null
var _hero_frames: int = 10
var _hero_fps: float = 20.0
var _hero_time: float = 0.0
var _hero_home: Vector2 = Vector2.ZERO
## Deslocamento do herói em relação à casa dele (a entrada vem da esquerda, a saída vai para a direita).
var _hero_offset: float = 0.0
var _rail: RailDraw = null
var _title: Label = null
var _title_text: String = ""
var _percent: Label = null
var _dot_seconds: float = 0.35
var _tips: Array[String] = []
var _tip_label: Label = null
var _tip_index: int = 0
var _tip_in: float = 0.0
var _tip_seconds: float = 4.0
var _tip_fade_out: float = 0.2
var _tip_fade_in: float = 0.3
var _tip_fading: bool = false
var _tween: Tween = null
var _tip_tween: Tween = null
var _leaving: bool = false


func _init() -> void:
	name = "Conteudo"
	size = VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Monta tudo a partir do bloco "carga" dos dados. tip_start: a dica da vez (-1 sorteia uma).
func build(cfg: Dictionary, tip_start: int = -1) -> void:
	_cfg = cfg
	_build_sky()
	_build_gears(UiMenuData.sub(cfg, "engrenagens"))
	_build_dial(UiMenuData.sub(cfg, "mostrador"))
	_build_hero(UiMenuData.sub(cfg, "heroi"))
	_build_title(UiMenuData.sub(cfg, "titulo"))
	_build_tips(UiMenuData.sub(cfg, "dicas"), tip_start)


## O progresso real (0 a 1) que o mostrador mostra.
func set_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	if _tick_on and not _tick_done and _progress >= 0.999:
		_tick_done = true
		_tick_clock = 0.0


## A entrada: tudo aparece em entra_s; o mostrador cresce com um pouco de mola e o herói vem correndo da esquerda.
func enter() -> void:
	var seconds: float = maxf(0.05, GameData.num(_cfg, "entra_s", 0.3))
	modulate.a = 0.0
	if _dial != null:
		_dial.scale = Vector2.ONE * 0.88
	_hero_offset = -GameData.num(UiMenuData.sub(_cfg, "heroi"), "entra_px", 360.0)
	_kill_tween()
	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "modulate:a", 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _dial != null:
		_tween.tween_property(_dial, "scale", Vector2.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_hero_offset", 0.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## A saída (junto da íris que abre): o herói arranca para a direita, o mostrador encolhe um pouco e tudo some em seconds.
func leave(seconds: float) -> void:
	if _leaving:
		return
	_leaving = true
	var span: float = maxf(0.05, seconds)
	_kill_tween()
	_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "modulate:a", 0.0, span).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _dial != null:
		_tween.tween_property(_dial, "scale", Vector2.ONE * 0.94, span).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "_hero_offset", GameData.num(UiMenuData.sub(_cfg, "heroi"), "sai_px", 640.0), span) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(_on_left)


func is_leaving() -> bool:
	return _leaving


func _on_left() -> void:
	visible = false
	set_process(false)


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _process(delta: float) -> void:
	tick(delta)


## Anda a animação (a _process chama; os testes chamam à mão).
func tick(delta: float) -> void:
	_time += delta
	_tick_gears()
	_tick_hero(delta)
	_tick_title()
	_tick_tips(delta)
	_tick_dial(delta)
	if _dial != null:
		_dial.progress = _progress
		_dial.queue_redraw()
	if _percent != null:
		_percent.text = "%d%%" % int(round(_progress * 100.0))
	if _rail != null:
		_rail.scroll = fmod(_rail.scroll + _rail.speed * delta, _rail.spacing)
		_rail.queue_redraw()


# --- as peças -------------------------------------------------------------------------------------------------

func _build_sky() -> void:
	var title_cfg: Dictionary = UiMenuData.section("titulo")
	var base: float = GameData.num(UiMenuData.sub(title_cfg, "ceu"), "escurece", 0.0)
	var wanted: float = GameData.num(_cfg, "ceu_escurece", 0.5)
	_backdrop = TitleBackdrop.new()
	add_child(_backdrop)
	_backdrop.build(title_cfg, true, maxf(0.0, wanted - base))


func _build_dial(cfg: Dictionary) -> void:
	if not UiMenuData.is_on(cfg):
		return
	_dial = DialDraw.new()
	_dial.name = "Mostrador"
	_dial.position = GameData.vec2(cfg, "centro", Vector2(960.0, 330.0))
	_dial.radius = GameData.num(cfg, "diametro_px", 400.0) * 0.5
	_dial.face = UiMenuData.texture(str(cfg.get("arte", "")))
	var hands: Dictionary = UiMenuData.sub(cfg, "ponteiros")
	_dial.hour_ratio = GameData.num(UiMenuData.sub(hands, "hora"), "fracao_da_volta", 1.0 / 12.0)
	_dial.minute_art = UiMenuData.texture(str(UiMenuData.sub(hands, "minuto").get("arte", "")))
	_dial.hour_art = UiMenuData.texture(str(UiMenuData.sub(hands, "hora").get("arte", "")))
	var tick_cfg: Dictionary = UiMenuData.sub(cfg, "tique")
	_tick_on = UiMenuData.is_on(tick_cfg)
	_tick_seconds = GameData.num(tick_cfg, "duracao_s", 0.15)
	_tick_kick = GameData.num(tick_cfg, "pulo", 0.04)
	_tick_alpha = GameData.num(tick_cfg, "alfa", 0.9)
	_tick_color = UiMenuData.color(tick_cfg, "cor", Color("F2C94C"))
	add_child(_dial)
	if bool(cfg.get("porcentagem", true)):
		var size_px: int = int(GameData.num(cfg, "porcentagem_px", 34.0))
		_percent = Label.new()
		_percent.name = "Porcentagem"
		_percent.text = "0%"
		_percent.position = Vector2(0.0, GameData.num(cfg, "porcentagem_topo_px", 580.0))
		_percent.size = Vector2(VIEW.x, float(size_px) * 1.6)
		_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_percent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_percent.add_theme_font_override(&"font", UiFonts.numbers_bold())
		_percent.add_theme_font_size_override(&"font_size", size_px)
		_percent.add_theme_color_override(&"font_color", Color(Palette.IVORY, 0.9))
		_percent.add_theme_color_override(&"font_outline_color", Palette.INK)
		_percent.add_theme_constant_override(&"outline_size", 6)
		add_child(_percent)


# O tique do 100%: o brilho sobe depressa e some em tique_s; o ponteiro dá um solavanco curto e volta ao XII. O relógio do tique anda
# no máximo 1/30 s por quadro, para o quadro longo da montagem da sala não comer o brilho antes de alguém vê-lo.
func _tick_dial(delta: float) -> void:
	if _dial == null:
		return
	if _tick_clock < 0.0:
		_dial.glow = 0.0
		_dial.kick = 0.0
		return
	_tick_clock += minf(delta, 1.0 / 30.0)
	var t: float = _tick_clock / maxf(0.02, _tick_seconds)
	if t >= 1.0:
		_tick_clock = -1.0
		_dial.glow = 0.0
		_dial.kick = 0.0
		return
	var envelope: float = t / 0.25 if t < 0.25 else pow(1.0 - (t - 0.25) / 0.75, 2.0)
	_dial.glow = envelope * _tick_alpha
	_dial.glow_color = _tick_color
	_dial.kick = _tick_kick * sin(t * PI)


func _build_gears(cfg: Dictionary) -> void:
	_gears_on = UiMenuData.is_on(cfg)
	if not _gears_on:
		return
	var chain: Array[Dictionary] = UiMenuData.entries(cfg, "lista")
	if chain.is_empty():
		_gears_on = false
		return
	var scale_value: float = GameData.num(cfg, "escala", 2.0)
	var opacity: float = clampf(GameData.num(cfg, "alfa", 0.85), 0.0, 1.0)
	var turn_seconds: float = maxf(1.0, GameData.num(cfg, "volta_s", 14.0))
	var mirrors: Array[bool] = [false]
	if bool(cfg.get("espelhar", true)):
		mirrors.append(true)
	for mirrored: bool in mirrors:
		var gears: Array[Dictionary] = []
		var center: Vector2 = Vector2.ZERO
		var previous_pitch: float = 0.0
		for i: int in chain.size():
			var entry: Dictionary = chain[i]
			var teeth: int = maxi(3, int(GameData.num(entry, "dentes", 12.0)))
			var pitch: float = GameData.num(entry, "passo_px", GameData.num(entry, "px", 200.0) * 0.22)
			var line_angle: float = 0.0
			if i == 0:
				center = GameData.vec2(entry, "pos", Vector2(200.0, 880.0))
				if mirrored:
					center.x = VIEW.x - center.x
			else:
				line_angle = deg_to_rad(GameData.num(entry, "angulo_grau", -40.0))
				if mirrored:
					line_angle = PI - line_angle
				center += Vector2(cos(line_angle), sin(line_angle)) * (previous_pitch + pitch) * scale_value
			previous_pitch = pitch
			var node: Node2D = _make_gear(entry, teeth, pitch, scale_value, opacity)
			node.name = "Engrenagem%s%d" % ["D" if mirrored else "E", i]
			node.position = center
			add_child(node)
			gears.append({
				"node": node, "teeth": teeth, "phase": deg_to_rad(GameData.num(entry, "fase_grau", 0.0)),
				"line": line_angle,
			})
		_trains.append({"gears": gears, "sign": -1.0 if mirrored else 1.0, "turn": turn_seconds})


# Com a arte do Ilustrador, um sprite; sem ela, uma engrenagem de código com os mesmos dentes (e a fase 0).
func _make_gear(entry: Dictionary, teeth: int, pitch: float, scale_value: float, opacity: float) -> Node2D:
	var art: Texture2D = UiMenuData.texture(str(entry.get("arte", "")))
	if art != null:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = art
		sprite.scale = Vector2.ONE * scale_value
		sprite.modulate.a = opacity
		return sprite
	var drawn: GearDraw = GearDraw.new()
	drawn.teeth = teeth
	drawn.pitch_radius = pitch * scale_value
	drawn.modulate.a = opacity
	return drawn


func _build_hero(cfg: Dictionary) -> void:
	if not UiMenuData.is_on(cfg):
		return
	var strip: Texture2D = UiMenuData.texture(str(cfg.get("arte", "")))
	var feet: Vector2 = GameData.vec2(cfg, "pos_pes", Vector2(960.0, 850.0))
	var speed: float = GameData.num(cfg, "chao_px_s", 400.0)
	var width: float = GameData.num(cfg, "trilho_largura_px", 760.0)
	_rail = RailDraw.new()
	_rail.name = "Trilho"
	_rail.position = Vector2(feet.x - width * 0.5, feet.y + 2.0)
	_rail.width = width
	_rail.speed = speed
	add_child(_rail)
	if strip == null:
		return
	_hero_frames = maxi(1, int(GameData.num(cfg, "quadros", 10.0)))
	_hero_fps = maxf(1.0, GameData.num(cfg, "qps", 20.0))
	var frame_px: Vector2 = GameData.vec2(cfg, "quadro_px", Vector2(256.0, 256.0))
	var pivot: Vector2 = GameData.vec2(cfg, "pe_no_quadro", Vector2(128.0, 224.0))
	var hero_scale: float = GameData.num(cfg, "escala", 1.0)
	_hero = Sprite2D.new()
	_hero.name = "Heroi"
	_hero.texture = strip
	_hero.hframes = _hero_frames
	_hero.centered = false
	_hero.scale = Vector2.ONE * hero_scale
	_hero_home = feet - pivot * hero_scale
	_hero.position = _hero_home
	_hero.frame = 0
	_hero.region_enabled = false
	# O quadro tem frame_px; hframes divide a tira em partes iguais (2560 / 10 = 256).
	if frame_px.x * float(_hero_frames) != float(strip.get_width()):
		_hero.hframes = maxi(1, int(round(float(strip.get_width()) / maxf(1.0, frame_px.x))))
		_hero_frames = _hero.hframes
	add_child(_hero)


func _build_title(cfg: Dictionary) -> void:
	_title_text = tr("carga.titulo")
	_dot_seconds = maxf(0.1, GameData.num(cfg, "pontos_s", 0.35))
	var size_px: int = int(GameData.num(cfg, "fonte_px", 52.0))
	var font: Font = UiFonts.title()
	var widest: float = font.get_string_size(_title_text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px).x
	_title = Label.new()
	_title.name = "Carregando"
	_title.text = _title_text
	_title.position = Vector2((VIEW.x - widest) * 0.5, GameData.num(cfg, "topo_px", 556.0))
	_title.size = Vector2(widest + 8.0, font.get_height(size_px) + 8.0)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_override(&"font", font)
	_title.add_theme_font_size_override(&"font_size", size_px)
	_title.add_theme_color_override(&"font_color", Palette.IVORY)
	_title.add_theme_color_override(&"font_outline_color", Palette.INK)
	_title.add_theme_constant_override(&"outline_size", 8)
	add_child(_title)


func _build_tips(cfg: Dictionary, tip_start: int) -> void:
	if not UiMenuData.is_on(cfg):
		return
	var top: int = mini(MAX_TIPS, int(GameData.num(cfg, "quantas", 8.0)))
	for i: int in range(1, top + 1):
		var key: String = "carga.dica.%d" % i
		if tr(key) != key:
			_tips.append(key)
	if _tips.is_empty():
		return
	_tip_seconds = maxf(1.0, GameData.num(cfg, "troca_s", 4.0))
	_tip_fade_out = maxf(0.05, GameData.num(cfg, "some_s", 0.2))
	_tip_fade_in = maxf(0.05, GameData.num(cfg, "aparece_s", 0.3))
	if tip_start >= 0:
		_tip_index = tip_start % _tips.size()
	else:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		_tip_index = rng.randi_range(0, _tips.size() - 1)
	var size_px: int = int(GameData.num(cfg, "fonte_px", 34.0))
	var width: float = GameData.num(cfg, "largura_px", 1100.0)
	_tip_label = Label.new()
	_tip_label.name = "Dica"
	_tip_label.text = tr(_tips[_tip_index])
	_tip_label.position = Vector2((VIEW.x - width) * 0.5, GameData.num(cfg, "topo_px", 928.0))
	_tip_label.size = Vector2(width, float(size_px) * 2.6)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label.add_theme_font_override(&"font", UiFonts.text_bold())
	_tip_label.add_theme_font_size_override(&"font_size", size_px)
	_tip_label.add_theme_color_override(&"font_color", Palette.IVORY)
	_tip_label.add_theme_color_override(&"font_outline_color", Palette.INK)
	_tip_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_tip_label)
	_tip_in = _tip_seconds


# --- por quadro -----------------------------------------------------------------------------------------------

func _tick_gears() -> void:
	if not _gears_on:
		return
	for train: Dictionary in _trains:
		var gears: Array = train["gears"]
		var sign_value: float = float(train["sign"])
		var turn: float = float(train["turn"])
		var angle: float = sign_value * TAU * _time / turn
		var previous: Dictionary = {}
		for gear: Dictionary in gears:
			if not previous.is_empty():
				angle = meshed_angle(angle, int(previous["teeth"]), float(previous["phase"]), float(gear["line"]),
						int(gear["teeth"]), float(gear["phase"]))
			(gear["node"] as Node2D).rotation = angle
			previous = gear


func _tick_hero(delta: float) -> void:
	if _hero == null:
		return
	_hero_time += delta
	_hero.frame = int(floorf(_hero_time * _hero_fps)) % _hero_frames
	_hero.position = _hero_home + Vector2(_hero_offset, 0.0)


func _tick_title() -> void:
	if _title == null:
		return
	var dots: int = int(floorf(_time / _dot_seconds)) % 4
	_title.text = _title_text + ".".repeat(dots)


func _tick_tips(delta: float) -> void:
	if _tip_label == null or _tips.size() < 2:
		return
	_tip_in -= delta
	if not _tip_fading and _tip_in <= 0.0:
		_tip_fading = true
		_kill_tip_tween()
		var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(_tip_label, "modulate:a", 0.0, _tip_fade_out)
		tween.tween_callback(_next_tip)
		tween.tween_property(_tip_label, "modulate:a", 1.0, _tip_fade_in)
		tween.tween_callback(func() -> void: _tip_fading = false)
		_tip_tween = tween


func _kill_tip_tween() -> void:
	if _tip_tween != null:
		_tip_tween.kill()
		_tip_tween = null


func _next_tip() -> void:
	_tip_index = (_tip_index + 1) % _tips.size()
	_tip_label.text = tr(_tips[_tip_index])
	_tip_in = _tip_seconds


# --- para os testes e fotos -----------------------------------------------------------------------------------

## O ângulo do ponteiro de minuto, em radianos (0 = 12 horas, para a direita é positivo).
## O brilho do tique agora, de 0 a 1 (0 fora do tique; para os testes).
func tick_glow() -> float:
	return _dial.glow if _dial != null else 0.0


## O tique do 100% já aconteceu neste carregamento (para os testes).
func tick_happened() -> bool:
	return _tick_done


## O ângulo do ponteiro de hora (radianos, 0 = XII; para os testes).
func hour_angle() -> float:
	return _progress * TAU * (_dial.hour_ratio if _dial != null else 0.0)


func minute_angle() -> float:
	return _progress * TAU


func tip_count() -> int:
	return _tips.size()


func tip_index() -> int:
	return _tip_index


func tip_text() -> String:
	return _tip_label.text if _tip_label != null else ""


func hero_frame() -> int:
	return _hero.frame if _hero != null else -1


func gear_count() -> int:
	var total: int = 0
	for train: Dictionary in _trains:
		total += (train["gears"] as Array).size()
	return total


func gear_rotation(chain_index: int, gear_index: int) -> float:
	var gears: Array = _trains[chain_index]["gears"]
	return ((gears[gear_index] as Dictionary)["node"] as Node2D).rotation


func percent_text() -> String:
	return _percent.text if _percent != null else ""


func title_text() -> String:
	return _title.text if _title != null else ""


func backdrop() -> TitleBackdrop:
	return _backdrop


# --- a conta do engate ----------------------------------------------------------------------------------------

## O ângulo de uma engrenagem engatada na anterior. prev_angle/prev_phase: a anterior (a fase é o ângulo de uma ponta de
## dente na arte, de 0 a 360/dentes); line_angle: a direção da anterior para esta (ângulos de tela, y para baixo, em radianos).
## Regra: com u = (direção da linha - giro - fase) x dentes / TAU, a soma das duas é 1/2 (módulo 1): quando uma tem um dente
## sobre a linha de centros, a outra tem um vão. Girar uma andando o outro tanto é o que mantém a soma.
static func meshed_angle(prev_angle: float, prev_teeth: int, prev_phase: float, line_angle: float, teeth: int,
		phase: float) -> float:
	var u_prev: float = (line_angle - prev_angle - prev_phase) * float(prev_teeth) / TAU
	return line_angle + PI - phase - (0.5 - u_prev) * TAU / float(teeth)


# --- desenhos -------------------------------------------------------------------------------------------------

## O mostrador: a arte (ou um desenho de código), a porcentagem e os dois ponteiros; o de minuto marca o progresso.
class DialDraw extends Node2D:
	var radius: float = 200.0
	var progress: float = 0.0
	var face: Texture2D = null
	var minute_art: Texture2D = null
	var hour_art: Texture2D = null
	var show_percent: bool = true
	var font: Font = null
	var font_px: int = 30
	# O tique do 100%: brilho (0 a 1), a cor dele e o solavanco do ponteiro de minuto (radianos).
	var glow: float = 0.0
	var glow_color: Color = Color("F2C94C")
	var kick: float = 0.0
	# Quanto da volta do ponteiro de minuto o de hora anda (1/12 num relógio de verdade; 0 deixa o de hora parado no XII).
	var hour_ratio: float = 1.0 / 12.0

	func _draw() -> void:
		var minute_angle: float = progress * TAU + kick
		var hour_angle: float = progress * TAU * hour_ratio
		if face != null:
			draw_texture_rect(face, Rect2(Vector2(-radius, -radius), Vector2(radius, radius) * 2.0), false)
		else:
			_draw_code_face()
		if show_percent and font != null:
			var text: String = "%d%%" % int(round(progress * 100.0))
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px).x
			var at: Vector2 = Vector2(-width * 0.5, radius * 0.52)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, 6, Palette.INK)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_px, Color(Palette.IVORY, 0.9))
		_draw_hand(hour_art, hour_angle, radius * 0.45, 14.0)
		_draw_hand(minute_art, minute_angle, radius * 0.88, 9.0)
		draw_circle(Vector2.ZERO, radius * 0.045, Palette.GOLD)
		draw_arc(Vector2.ZERO, radius * 0.045, 0.0, TAU, 20, Palette.INK, 2.0, true)
		if glow > 0.001:
			# Anéis de brilho (três, cada um mais largo e mais fraco) no aro do mostrador e um clarão no cubo.
			for ring: Array in [[0.97, 10.0, 0.9], [1.02, 18.0, 0.4], [1.08, 28.0, 0.16]]:
				draw_arc(Vector2.ZERO, radius * float(ring[0]), 0.0, TAU, 96, Color(glow_color, glow * float(ring[2])), float(ring[1]), true)
			draw_circle(Vector2.ZERO, radius * 0.09, Color(glow_color, glow * 0.6))

	# Ponteiro de arte (aponta para cima, pivô no centro do arquivo de 512) ou de código.
	func _draw_hand(art: Texture2D, angle: float, length: float, width: float) -> void:
		if art != null:
			var ratio: float = radius * 2.0 / 512.0
			draw_set_transform(Vector2.ZERO, angle, Vector2(ratio, ratio))
			draw_texture(art, Vector2(-256.0, -256.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var direction: Vector2 = Vector2(sin(angle), -cos(angle))
		var side: Vector2 = direction.orthogonal()
		var points: PackedVector2Array = PackedVector2Array([
			direction * length, side * width * 0.5 + direction * length * 0.12,
			-direction * length * 0.18, -side * width * 0.5 + direction * length * 0.12])
		draw_colored_polygon(points, Palette.GOLD)
		draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), Palette.INK, 2.0, true)

	func _draw_code_face() -> void:
		draw_circle(Vector2.ZERO, radius, Color(Palette.NIGHT_DEEP, 0.95))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Palette.BRASS, 10.0, true)
		draw_arc(Vector2.ZERO, radius - 22.0, -PI * 0.5, -PI * 0.5 + TAU, 96, Color(Palette.BRASS_DARK, 0.7), 6.0, true)
		if progress > 0.002:
			draw_arc(Vector2.ZERO, radius - 22.0, -PI * 0.5, -PI * 0.5 + progress * TAU, 96, Palette.GOLD, 6.0, true)
		for i: int in 12:
			var direction: Vector2 = Vector2(sin(TAU * float(i) / 12.0), -cos(TAU * float(i) / 12.0))
			var long_tick: bool = i % 3 == 0
			var outer: float = radius - 34.0
			draw_line(direction * outer, direction * (outer - (22.0 if long_tick else 12.0)), Palette.GOLD, 5.0 if long_tick else 3.0, true)


## O trilho em que o herói corre: um fio de latão com travessas que passam para trás, sumindo nas pontas.
class RailDraw extends Node2D:
	var width: float = 760.0
	var speed: float = 400.0
	var spacing: float = 100.0
	var scroll: float = 0.0

	func _draw() -> void:
		var pieces: int = 24
		for i: int in pieces:
			var from_x: float = width * float(i) / float(pieces)
			var to_x: float = width * float(i + 1) / float(pieces)
			var middle: float = (from_x + to_x) * 0.5 / width
			var fade: float = clampf(minf(middle, 1.0 - middle) * 4.0, 0.0, 1.0)
			draw_line(Vector2(from_x, 0.0), Vector2(to_x, 0.0), Color(Palette.BRASS, 0.9 * fade), 5.0)
		var x: float = spacing - scroll
		while x < width:
			var near: float = x / width
			var fade_tie: float = clampf(minf(near, 1.0 - near) * 4.0, 0.0, 1.0)
			draw_line(Vector2(x, 6.0), Vector2(x - 10.0, 26.0), Color(Palette.BRASS_DARK, 0.9 * fade_tie), 5.0)
			x += spacing


## A engrenagem de código (só enquanto a arte do Ilustrador não existe): "teeth" dentes, pontas em fase 0.
class GearDraw extends Node2D:
	var teeth: int = 12
	var pitch_radius: float = 100.0

	func _draw() -> void:
		var tip: float = pitch_radius * 1.1
		var root: float = pitch_radius * 0.9
		var points: PackedVector2Array = PackedVector2Array()
		var step: float = TAU / float(teeth)
		for i: int in teeth:
			var angle: float = step * float(i)
			for part: Array in [[-0.34, root], [-0.2, tip], [0.2, tip], [0.34, root]]:
				var a: float = angle + step * float(part[0])
				points.append(Vector2(cos(a), sin(a)) * float(part[1]))
		draw_colored_polygon(points, Palette.BRASS_DARK)
		draw_polyline(points + PackedVector2Array([points[0]]), Palette.BRASS, 3.0, true)
		draw_arc(Vector2.ZERO, pitch_radius * 0.62, 0.0, TAU, 48, Palette.BRASS, 6.0, true)
		draw_circle(Vector2.ZERO, pitch_radius * 0.2, Palette.BRASS)
		draw_circle(Vector2.ZERO, pitch_radius * 0.08, Palette.INK)
