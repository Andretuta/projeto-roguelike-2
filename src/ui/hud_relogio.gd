class_name HudRelogio
extends Control
## O HUD em forma de relógio de bolso (design/hud-relogio-espec.md, do Diretor de Arte; pedido do usuário: o poder e a vida
## "num formato de relógio"). Uma peça só no canto de cima à esquerda, de fora para dentro: o aro de latão da caixa, o canal da
## VIDA (um arco vermelho que dá a volta e recua no sentido anti-horário ao perder vida) e o mostrador do PODER (a Badalada
## é o ponteiro do minuto e a cunha de ouro; a Hora Parada é o ponteiro da hora). As cargas da Esquiva são rebites grandes
## presos ao aro. Tudo desenhado aqui, num canvas item só, sem shader (roda no navegador). Só mostra: lê o herói, o CombatHud
## (HudMotion) e a Hora Parada; nada muda o jogo. Chaves e medidas em assets/data/ui_hud_animado.json, bloco "relogio";
## desligado, o CombatHud volta às barras retas. O dono é o [2] Programador de UI e HUD.

const SPAN_CHANNEL: float = 12.0
const ARC_START: float = -PI * 0.5
const HOUR_BRASS: Color = Color("ffe2a8")
const FALLBACK_CENTER: Vector2 = Vector2(136.0, 124.0)

var _hud: CombatHud = null
var _stop: HoraParada = null
var _flash_left: float = 0.0


## Cria o relógio como filho de parent e liga ao CombatHud.
static func create(parent: Control, hud: CombatHud) -> HudRelogio:
	var clock: HudRelogio = HudRelogio.new()
	clock.name = "HudRelogio"
	clock.set_anchors_preset(Control.PRESET_TOP_LEFT)
	clock.position = Vector2.ZERO
	clock.size = Vector2(300.0, 300.0)
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock._hud = hud
	parent.add_child(clock)
	return clock


# ---------------------------------------------------------------- as medidas (do dado)

static func center() -> Vector2:
	var value: Variant = HudMotion.block("relogio").get("centro", null)
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	return FALLBACK_CENTER


static func point_of(key: String, fallback: Vector2) -> Vector2:
	var value: Variant = HudMotion.block("relogio").get(key, null)
	if value is Array and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	return fallback


static func radius(key: String, fallback: float) -> float:
	return HudMotion.num("relogio", key, fallback)


## O ponto à distância r do centro, no ângulo graus contado do XII no sentido horário.
static func at_degrees(distance: float, degrees: float) -> Vector2:
	var angle: float = deg_to_rad(degrees)
	return center() + Vector2(sin(angle), -cos(angle)) * distance


## O centro da carga de índice index da Esquiva (count cargas): presas ao aro a partir das 4 horas, de 20 em 20 graus no
## sentido horário (de 16 em 16 com mais de 4).
static func pip_position(index: int, count: int) -> Vector2:
	var step: float = radius("passo_cargas_graus", 20.0) if count <= 4 else radius("passo_cargas_muitas_graus", 16.0)
	return at_degrees(radius("raio_cargas", 112.0), 120.0 + float(index) * step)


## Liga à Hora Parada da sala (o ponteiro da hora); a anterior é solta.
func bind_stop(stop: HoraParada) -> void:
	if _stop != null and is_instance_valid(_stop) and _stop.corda_full.is_connected(_on_full):
		_stop.corda_full.disconnect(_on_full)
	_stop = stop
	_flash_left = 0.0
	if _stop != null:
		_stop.corda_full.connect(_on_full)
	queue_redraw()


func _on_full() -> void:
	_flash_left = 0.4


func _process(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)


## Onde o ponteiro da hora está, de 0 a 1 de volta (a corda cheia = 1; parado, o tempo que falta); 0 sem Hora Parada.
func hour_ratio() -> float:
	if _stop == null or not is_instance_valid(_stop):
		return 0.0
	if _stop.is_stopped():
		return clampf(_stop.time_left() / maxf(_stop.duration(), 0.001), 0.0, 1.0)
	return clampf(_stop.corda / maxf(_stop.corda_max(), 0.001), 0.0, 1.0)


func hour_color() -> Color:
	if _stop == null or not is_instance_valid(_stop):
		return Color.WHITE
	if _stop.is_stopped():
		return HOUR_BRASS
	if _flash_left > 0.0:
		return Palette.TIME_GLOW
	return Color.WHITE


# ------------------------------------------------------------------------------ o desenho

func _draw() -> void:
	var hero: Hero = _hud.hero_ref() if _hud != null else null
	if hero == null or not is_instance_valid(hero):
		return
	var motion: HudMotion = _hud.motion()
	var c: Vector2 = center()
	var shake: Vector2 = motion.shake_offset()
	draw_set_transform(shake, 0.0, Vector2.ONE)
	var rim_r: float = radius("raio_caixa", 96.0)
	var channel_in: float = radius("raio_canal_interno", 64.0)
	var channel_out: float = radius("raio_canal_externo", 84.0)
	var dial_r: float = radius("raio_mostrador", 64.0)
	var width: float = radius("largura_arco", 16.0)
	var case_texture: Texture2D = HudMotion.texture("relogio_caixa")
	var dial: Texture2D = HudMotion.texture("relogio_mostrador")
	var rim_rect: Rect2 = Rect2(c - Vector2.ONE * rim_r, Vector2.ONE * rim_r * 2.0)
	# Enquanto a peça da caixa não existe, o mostrador grande serve de aro (o disco do canal cobre o miolo).
	if case_texture == null and dial != null:
		draw_texture_rect(dial, rim_rect, false)
	draw_circle(c, channel_out, Palette.NIGHT_DEEP)
	var dividers: PackedVector2Array = PackedVector2Array()
	for hour: int in 12:
		dividers.append(at_degrees(channel_in, float(hour) * 30.0))
		dividers.append(at_degrees(channel_out, float(hour) * 30.0))
	draw_multiline(dividers, Palette.alpha(Palette.INK, 0.8), 2.0)
	_draw_life(c, motion, (channel_in + channel_out) * 0.5, width)
	if case_texture != null:
		draw_texture_rect(case_texture, rim_rect, false)
	if dial != null:
		draw_texture_rect(dial, Rect2(c - Vector2.ONE * dial_r, Vector2.ONE * dial_r * 2.0), false)
	_draw_wedge(c, motion, radius("raio_cunha", 55.0))
	_draw_hands(c, motion, shake)
	_draw_ready_ring(c, motion, dial_r)
	_draw_pips(hero, motion)


func _draw_life(c: Vector2, motion: HudMotion, mid: float, width: float) -> void:
	var life: float = motion.life_ratio
	var trail: float = motion.trail_ratio
	if trail > life:
		_arc(c, mid, trail, Palette.IVORY, width)
	var wave: float = motion.low_wave()
	var alpha: float = lerpf(1.0, 0.6, wave)
	# O clarão de apanhar mistura o marfim na própria cor do arco (uma chamada de desenho a menos que um arco por cima).
	var tone: Color = Palette.DANGER.lerp(Palette.IVORY, motion.flash_alpha())
	_arc(c, mid, life, Palette.alpha(tone, alpha), width)
	if motion.is_low():
		var ring: float = 0.35 * (0.4 + 0.6 * wave)
		draw_arc(c, radius("raio_caixa", 96.0) + 1.0, 0.0, TAU, 64, Palette.alpha(Palette.DANGER, ring), 3.0, true)


# O arco de ratio de volta a partir do XII, no sentido horário.
func _arc(c: Vector2, distance: float, ratio: float, color: Color, width: float) -> void:
	if ratio <= 0.0005:
		return
	var points: int = maxi(8, int(72.0 * clampf(ratio, 0.0, 1.0)) + 2)
	draw_arc(c, distance, ARC_START, ARC_START + TAU * clampf(ratio, 0.0, 1.0), points, color, width, false)


# A cunha ciana (a cor do tempo): do XII até o ponteiro do minuto, por cima do mostrador. Pronta, ela respira junto com o anel.
func _draw_wedge(c: Vector2, motion: HudMotion, wedge_r: float) -> void:
	var ratio: float = clampf(motion.special_shown, 0.0, 1.0)
	if ratio <= 0.003:
		return
	var steps: int = maxi(3, int(48.0 * ratio) + 2)
	var points: PackedVector2Array = PackedVector2Array()
	points.append(c)
	for i: int in steps + 1:
		var angle: float = ARC_START + TAU * ratio * float(i) / float(steps)
		points.append(c + Vector2(cos(angle), sin(angle)) * wedge_r)
	draw_colored_polygon(points, Palette.alpha(Palette.TIME_CYAN, motion.wedge_alpha()))


func _draw_hands(c: Vector2, motion: HudMotion, shake: Vector2) -> void:
	var hand_scale: float = radius("escala_ponteiro", 0.2)
	var hour_texture: Texture2D = HudMotion.texture("ponteiro_hora")
	var minute_texture: Texture2D = HudMotion.texture("ponteiro_minuto")
	if hour_texture != null and _stop != null and is_instance_valid(_stop):
		var angle: float = TAU * hour_ratio()
		draw_set_transform(c + shake, angle, Vector2.ONE * hand_scale)
		var half: Vector2 = hour_texture.get_size() * 0.5
		var tint: Color = hour_color()
		draw_texture(hour_texture, -half, Color.WHITE)
		if tint != Color.WHITE:
			# No clarão de completar (ciano claro) ou parada (latão claro): um fio de cor sobre a haste, que a textura em latão
			# não deixa tingir. Fora disso o latão normal, com o contorno de tinta do próprio arquivo: não some contra a cunha.
			draw_line(Vector2(0.0, -half.y + 140.0), Vector2(0.0, 0.0), Palette.alpha(Color("0b0c16"), 0.9), 16.0)
			draw_line(Vector2(0.0, -half.y + 140.0), Vector2(0.0, 0.0), Palette.alpha(tint, 0.9), 14.0)
	if minute_texture != null:
		var turn: float = TAU * clampf(motion.special_shown, 0.0, 1.0) + deg_to_rad(motion.special_kick_degrees())
		draw_set_transform(c + shake, turn, Vector2.ONE * hand_scale)
		draw_texture(minute_texture, -minute_texture.get_size() * 0.5, Color.WHITE)
	draw_set_transform(shake, 0.0, Vector2.ONE)


func _draw_ready_ring(c: Vector2, motion: HudMotion, dial_r: float) -> void:
	var alpha: float = motion.ready_ring_alpha()
	if alpha <= 0.0:
		return
	var fresh: float = clampf(1.0 - motion.ready_age() / maxf(radius("pronta_brilho_s", 0.45), 0.001), 0.0, 1.0)
	var color: Color = Palette.GOLD.lerp(HOUR_BRASS, fresh)
	draw_arc(c, dial_r + 1.0, 0.0, TAU, 64, Palette.alpha(color, alpha), 4.0, true)


# As cargas da Esquiva: rebites grandes presos ao aro (vazio, cheio revelado de baixo para cima, estouro e brilho).
func _draw_pips(hero: Hero, motion: HudMotion) -> void:
	var count: int = maxi(1, hero.max_dodge_charges())
	var full: Texture2D = HudMotion.texture("carga_cheia")
	var empty: Texture2D = HudMotion.texture("carga_vazia")
	var fills: Array[float] = []
	# Primeiro os brilhos, depois todos os vazios, depois todos os cheios: as peças com a mesma textura saem juntas
	# (menos chamadas de desenho).
	for index: int in count:
		var fill: float = motion.pip_fill(index) if HudMotion.enabled("cargas") else (1.0 if index < hero.dodge_charges() else 0.0)
		fills.append(fill)
		var glow: float = motion.pip_glow(index)
		if glow > 0.0:
			draw_circle(pip_position(index, count), 16.0 * (1.0 + 0.9 * glow), Palette.alpha(Palette.TIME_GLOW, 0.35 * glow))
	if full == null or empty == null:
		for index: int in count:
			var pop_round: float = motion.pip_pop(index)
			var tone: Color = Palette.TIME_CYAN if fills[index] >= 0.5 else Palette.alpha(Palette.SLATE, 0.8)
			draw_circle(pip_position(index, count), 12.0 * pop_round, Palette.BRASS)
			draw_circle(pip_position(index, count), 9.0 * pop_round, tone)
	else:
		for index: int in count:
			var side: float = 32.0 * motion.pip_pop(index)
			draw_texture_rect(empty, Rect2(pip_position(index, count) - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		for index: int in count:
			if fills[index] <= 0.0:
				continue
			var part: float = clampf(fills[index], 0.0, 1.0)
			var size_px: float = 32.0 * motion.pip_pop(index)
			var top_left: Vector2 = pip_position(index, count) - Vector2.ONE * size_px * 0.5
			draw_texture_rect_region(full, Rect2(top_left.x, top_left.y + size_px * (1.0 - part), size_px, size_px * part),
					Rect2(0.0, 32.0 * (1.0 - part), 32.0, 32.0 * part))
	var progress: float = _hud.recharge_progress()
	if progress < 1.0:
		var ring_at: Vector2 = pip_position(0, count)
		var ring_r: float = 16.0 + CombatHud.RECHARGE_RING_GAP
		draw_arc(ring_at, ring_r, 0.0, TAU, 32, Palette.alpha(Palette.INK, 0.8), CombatHud.RECHARGE_RING_WIDTH + 2.0)
		draw_arc(ring_at, ring_r, ARC_START, ARC_START + TAU * progress, 32, Palette.TIME_CYAN, CombatHud.RECHARGE_RING_WIDTH)
