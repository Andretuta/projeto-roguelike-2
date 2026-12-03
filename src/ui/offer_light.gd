class_name OfferLight
extends Control
## A camada de luz da tela de oferta de cartas: as faíscas da virada, o halo da carta escolhida e a esfera de luz que
## voa até o herói (núcleo marfim, halo e rastro na cor do naipe). Tudo desenhado aqui, num canvas item só, com mistura
## aditiva (sem shader: roda no navegador). Só mostra: quem manda é a CardOfferScreen (advance e as chamadas abaixo).
## O dono é o [2] Programador de UI e HUD.

const IVORY: Color = Color("f4ead5")
const SPARK_LIFE: float = 0.38
const SPARK_SPEED_MIN: float = 120.0
const SPARK_SPEED_MAX: float = 300.0
const MAX_TRAIL: int = 28
const MAX_SPARKS: int = 48

var _sparks: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _head_visible: bool = false
var _head_pos: Vector2 = Vector2.ZERO
var _head_color: Color = Palette.GOLD
var _head_scale: float = 1.0
var _halo_alpha: float = 0.0
var _halo_pos: Vector2 = Vector2.ZERO
var _halo_radius: float = 0.0
var _halo_color: Color = Palette.GOLD
var _clock: float = 0.0
var _core_radius: float = 24.0
var _halo_outer: float = 80.0
var _trail_seconds: float = 0.3
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	name = "OfferLight"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	self.material = material
	_rng.seed = 7
	set_process(false)


## Limpa tudo (nova oferta ou tela fechada).
func reset() -> void:
	_sparks.clear()
	_trail.clear()
	_head_visible = false
	_halo_alpha = 0.0
	set_process(false)
	queue_redraw()


## Faíscas na cor do naipe saindo de pos (a virada da carta e a chegada da luz no herói).
func burst(pos: Vector2, color: Color, count: int) -> void:
	for i: int in count:
		if _sparks.size() >= MAX_SPARKS:
			_sparks.remove_at(0)
		var angle: float = _rng.randf() * TAU
		var speed: float = _rng.randf_range(SPARK_SPEED_MIN, SPARK_SPEED_MAX)
		_sparks.append({"pos": pos, "vel": Vector2(cos(angle), sin(angle)) * speed, "age": 0.0, "color": color})
	set_process(true)
	queue_redraw()


## O halo aditivo em volta da carta que foi escolhida (alpha 0 desliga).
func set_halo(pos: Vector2, radius: float, color: Color, alpha: float) -> void:
	_halo_pos = pos
	_halo_radius = radius
	_halo_color = color
	_halo_alpha = alpha
	queue_redraw()


## A esfera de luz em pos (escala 1 = tamanho final); deixa um ponto no rastro.
func set_head(pos: Vector2, color: Color, head_scale: float, trail_seconds: float) -> void:
	_head_visible = true
	_head_pos = pos
	_head_color = color
	_head_scale = head_scale
	_trail_seconds = maxf(trail_seconds, 0.01)
	_trail.append({"pos": pos, "age": 0.0})
	while _trail.size() > MAX_TRAIL:
		_trail.remove_at(0)
	set_process(true)
	queue_redraw()


## O tamanho da esfera em px (raio do núcleo e do halo maior); o halo do meio é 0,58 do maior.
func set_sizes(core_radius: float, halo_radius: float) -> void:
	_core_radius = maxf(core_radius, 1.0)
	_halo_outer = maxf(halo_radius, _core_radius)
	queue_redraw()


## Some com a esfera (o rastro termina de sumir sozinho).
func hide_head() -> void:
	_head_visible = false
	queue_redraw()


## Verdadeiro enquanto há algo vivo para desenhar (faíscas, rastro, esfera ou halo).
func is_active() -> bool:
	return _head_visible or not _sparks.is_empty() or not _trail.is_empty() or _halo_alpha > 0.0


func spark_count() -> int:
	return _sparks.size()


func trail_count() -> int:
	return _trail.size()


func head_visible() -> bool:
	return _head_visible


func core_radius() -> float:
	return _core_radius


func halo_radius() -> float:
	return _halo_outer


func head_position() -> Vector2:
	return _head_pos


func _process(delta: float) -> void:
	advance(delta)


## Anda o tempo das faíscas e do rastro (a tela chama a cada quadro; os testes chamam na mão).
func advance(delta: float) -> void:
	_clock += delta
	var index: int = 0
	while index < _sparks.size():
		var spark: Dictionary = _sparks[index]
		spark["age"] = float(spark["age"]) + delta
		spark["pos"] = (spark["pos"] as Vector2) + (spark["vel"] as Vector2) * delta
		spark["vel"] = (spark["vel"] as Vector2) * maxf(0.0, 1.0 - 3.0 * delta) + Vector2(0.0, 220.0) * delta
		if float(spark["age"]) >= SPARK_LIFE:
			_sparks.remove_at(index)
		else:
			index += 1
	index = 0
	while index < _trail.size():
		_trail[index]["age"] = float(_trail[index]["age"]) + delta
		if float(_trail[index]["age"]) >= _trail_seconds:
			_trail.remove_at(index)
		else:
			index += 1
	if not is_active():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _halo_alpha > 0.0:
		draw_circle(_halo_pos, _halo_radius, Color(_halo_color, 0.16 * _halo_alpha))
		draw_circle(_halo_pos, _halo_radius * 0.7, Color(_halo_color, 0.22 * _halo_alpha))
	# O rastro: segmentos que afinam e apagam com a idade.
	for i: int in range(1, _trail.size()):
		var a: Dictionary = _trail[i - 1]
		var b: Dictionary = _trail[i]
		var life: float = 1.0 - clampf(float(b["age"]) / _trail_seconds, 0.0, 1.0)
		if life <= 0.0:
			continue
		draw_line(a["pos"], b["pos"], Color(_head_color, 0.7 * life), 4.0 + _core_radius * 1.4 * life * _head_scale, true)
	for spark: Dictionary in _sparks:
		var life: float = 1.0 - clampf(float(spark["age"]) / SPARK_LIFE, 0.0, 1.0)
		draw_circle(spark["pos"], 2.0 + 4.0 * life, Color(spark["color"], 0.9 * life))
	if _head_visible:
		var pulse: float = 1.0 + 0.06 * sin(_clock * 30.0)
		var s: float = _head_scale * pulse
		draw_circle(_head_pos, _halo_outer * s, Color(_head_color, 0.22))
		draw_circle(_head_pos, _halo_outer * 0.58 * s, Color(_head_color, 0.45))
		draw_circle(_head_pos, _core_radius * s, IVORY)
