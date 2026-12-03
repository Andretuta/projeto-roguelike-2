class_name TitleBackdrop
extends Control
## O fundo vivo do menu (e o céu da tela de carregamento). [2] Programador Líder, 02/12/2026; números em
## assets/data/ui_menu.json (bloco "titulo"), direção de arte em design/direcao-de-arte.md seção 9.
##
## Camadas de trás para frente: céu, engrenagens soltas, a camada "torre" (com os ponteiros do relógio em tique de
## 1 s), vigas, faíscas douradas e a "frente" (cantos escuros). Cada camada anda um pouco diferente com o mouse
## (paralaxe) e, sem mouse, o conjunto vai e volta sozinho bem devagar. As camadas têm 110% da tela.
##
## A arte vem do Ilustrador (ui_menu_fundo_*, ui_carga_*). Enquanto um arquivo não existe, vale a "reserva" dos
## dados (arte que já está no jogo) ou um desenho de código: nada quebra e a troca é só pôr o arquivo.
## Tudo aqui é transformação de nó (nada se redesenha por quadro), então o custo é de poucas chamadas de desenho.

const VIEW: Vector2 = UiMenuData.VIEW
## A metade vertical do curso da paralaxe (a tela é mais larga que alta e a margem de cima é menor).
const VERTICAL_SHARE: float = 0.5

var _layers: Array[Dictionary] = []
var _gears: Array[Dictionary] = []
var _minute_hand: Node2D = null
var _hour_hand: Node2D = null
var _tick_seconds: float = 1.0
var _tick_degrees: float = 6.0
var _tick_anim_seconds: float = 0.14
var _time: float = 0.0
var _target: Vector2 = Vector2.ZERO
var _current: Vector2 = Vector2.ZERO
var _follow: float = 5.0
var _drift: float = 0.0
var _drift_period: float = 18.0
var _parallax_on: bool = true
var _hands_on: bool = false


func _init() -> void:
	name = "Backdrop"
	size = VIEW
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


## Monta as camadas do bloco "titulo" dos dados. sky_only: só o céu (a tela de carregamento).
## extra_darken: escurece o céu mais (0 a 1) além do "escurece" dos dados.
func build(cfg: Dictionary, sky_only: bool = false, extra_darken: float = 0.0) -> void:
	_clear()
	var parallax_cfg: Dictionary = UiMenuData.sub(cfg, "paralaxe")
	_parallax_on = bool(parallax_cfg.get("enabled", true))
	_follow = maxf(0.1, GameData.num(parallax_cfg, "suaviza", 5.0))
	_drift = GameData.num(parallax_cfg, "deriva", 0.35)
	_drift_period = maxf(1.0, GameData.num(parallax_cfg, "deriva_s", 18.0))
	var margin: float = GameData.num(parallax_cfg, "escala", 1.1)
	_add_sky(UiMenuData.sub(cfg, "ceu"), margin, extra_darken)
	if sky_only:
		return
	_add_gears(UiMenuData.sub(cfg, "engrenagens"))
	var tower: Node2D = _add_tower(cfg, margin)
	_add_beams_and_front(cfg, margin, tower)
	_add_sparks(UiMenuData.sub(cfg, "faiscas"))
	_apply(0.0)


## Para onde a paralaxe aponta: x e y de -1 a 1 (o mouse em relação ao centro da tela).
func set_parallax(target: Vector2) -> void:
	_target = target.clamp(Vector2(-1.0, -1.0), Vector2(1.0, 1.0)) if _parallax_on else Vector2.ZERO


## Quantas engrenagens soltas estão girando (para os testes).
func gear_count() -> int:
	return _gears.size()


## Os ponteiros do relógio existem (para os testes).
func has_hands() -> bool:
	return _hands_on


## O ângulo do ponteiro de minuto, em graus (para os testes).
func minute_angle_degrees() -> float:
	return rad_to_deg(_minute_hand.rotation) if _minute_hand != null else 0.0


func _process(delta: float) -> void:
	_time += delta
	_apply(delta)


func _apply(delta: float) -> void:
	var goal: Vector2 = _target
	if _parallax_on and _drift > 0.0:
		var phase: float = _time * TAU / _drift_period
		goal += Vector2(sin(phase), cos(phase * 0.7) * 0.6) * _drift
	var blend: float = 1.0 if delta <= 0.0 else 1.0 - exp(-_follow * delta)
	_current = _current.lerp(goal, blend)
	for layer: Dictionary in _layers:
		var node: Node2D = layer["node"]
		var depth: float = float(layer["depth"])
		node.position = Vector2(_current.x * depth, _current.y * depth * VERTICAL_SHARE)
	for gear: Dictionary in _gears:
		var node: Node2D = gear["node"]
		var depth: float = float(gear["depth"])
		var home: Vector2 = gear["home"]
		node.position = home + Vector2(_current.x * depth, _current.y * depth * VERTICAL_SHARE)
		node.rotation += float(gear["speed"]) * delta
	if _hands_on:
		var step: float = floorf(_time / _tick_seconds)
		var into: float = (_time - step * _tick_seconds) / maxf(0.01, _tick_anim_seconds)
		var degrees: float = (step + UiMenuData.ease_out_spring(into)) * _tick_degrees
		_minute_hand.rotation = deg_to_rad(degrees)
		_hour_hand.rotation = deg_to_rad(degrees / 12.0)


func _clear() -> void:
	for child: Node in get_children():
		child.queue_free()
	_layers.clear()
	_gears.clear()
	_minute_hand = null
	_hour_hand = null
	_hands_on = false


func _add_sky(cfg: Dictionary, margin: float, extra_darken: float) -> void:
	var group: Node2D = Node2D.new()
	group.name = "Ceu"
	add_child(group)
	var texture: Texture2D = UiMenuData.texture(str(cfg.get("arte", "")), str(cfg.get("reserva", "")))
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = "Arte"
	if texture != null:
		sprite.texture = texture
		sprite.position = VIEW * 0.5
		sprite.scale = Vector2.ONE * _cover_scale(texture, margin)
	else:
		sprite.texture = _night_texture()
		sprite.position = VIEW * 0.5
		sprite.scale = Vector2(VIEW.x * margin / 256.0, VIEW.y * margin / 144.0)
	var dark: float = clampf(GameData.num(cfg, "escurece", 0.0) + extra_darken, 0.0, 0.9)
	sprite.modulate = Color(1.0 - dark, 1.0 - dark, 1.0 - dark * 0.85, 1.0)
	group.add_child(sprite)
	_layers.append({"node": group, "depth": GameData.num(cfg, "paralaxe_px", 10.0)})


func _add_gears(cfg: Dictionary) -> void:
	if not UiMenuData.is_on(cfg):
		return
	var reserve_path: String = str(cfg.get("reserva", ""))
	var tint: Color = UiMenuData.color(cfg, "tinta_reserva", Palette.BRASS)
	for entry: Dictionary in UiMenuData.entries(cfg, "lista"):
		var art: String = str(entry.get("arte", ""))
		var texture: Texture2D = UiMenuData.texture(art, reserve_path)
		if texture == null:
			continue
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "Engrenagem%d" % _gears.size()
		sprite.texture = texture
		sprite.scale = Vector2.ONE * (GameData.num(entry, "px", 256.0) / float(texture.get_width()))
		var color: Color = Color.WHITE if UiMenuData.has_art(art) else tint
		color.a = clampf(GameData.num(entry, "alfa", 0.3), 0.0, 1.0)
		sprite.modulate = color
		sprite.rotation = float(_gears.size()) * 0.7
		add_child(sprite)
		var turn_seconds: float = maxf(1.0, GameData.num(entry, "volta_s", 75.0))
		_gears.append({
			"node": sprite,
			"home": GameData.vec2(entry, "pos", VIEW * 0.5),
			"depth": GameData.num(entry, "paralaxe_px", 16.0),
			"speed": TAU / turn_seconds * signf(GameData.num(entry, "sentido", 1.0)),
		})


# A camada "torre": a arte do Ilustrador (ou nada) e, em cima, o mostrador fantasma de código (só sem a arte) e os
# ponteiros do relógio em tique.
func _add_tower(cfg: Dictionary, margin: float) -> Node2D:
	var group: Node2D = Node2D.new()
	group.name = "Torre"
	add_child(group)
	var depth: float = 24.0
	var has_tower_art: bool = false
	var art_to_screen: float = 1.0
	var art_texture_size: Vector2 = Vector2.ZERO
	for layer_cfg: Dictionary in UiMenuData.entries(cfg, "camadas"):
		if str(layer_cfg.get("id", "")) == "torre":
			depth = GameData.num(layer_cfg, "paralaxe_px", depth)
			var art: Texture2D = UiMenuData.texture(str(layer_cfg.get("arte", "")))
			if art != null:
				has_tower_art = true
				art_to_screen = _cover_scale(art, margin)
				art_texture_size = art.get_size()
				var sprite: Sprite2D = Sprite2D.new()
				sprite.name = "Arte"
				sprite.texture = art
				sprite.position = VIEW * 0.5
				sprite.scale = Vector2.ONE * art_to_screen
				group.add_child(sprite)
	_layers.append({"node": group, "depth": depth})
	var hands_cfg: Dictionary = UiMenuData.sub(cfg, "ponteiros")
	if not UiMenuData.is_on(hands_cfg):
		return group
	var center: Vector2 = GameData.vec2(hands_cfg, "centro", Vector2(1500.0, 380.0))
	var radius: float = GameData.num(hands_cfg, "raio_px", 230.0)
	var opacity: float = clampf(GameData.num(hands_cfg, "alfa", 0.55), 0.0, 1.0)
	# Com a camada da torre do Ilustrador, os ponteiros são os do mostrador gigante que ela já traz (e não um segundo
	# relógio): centro e raio vêm dos dados, medidos na arte de "arte_px" (o Diretor de Arte mede no bruto, +-15 px).
	var in_art: Dictionary = UiMenuData.sub(hands_cfg, "mostrador_na_arte")
	if has_tower_art and not in_art.is_empty():
		var art_px: Vector2 = GameData.vec2(in_art, "arte_px", Vector2(2112.0, 1188.0))
		var ratio: Vector2 = Vector2(art_texture_size.x / maxf(1.0, art_px.x), art_texture_size.y / maxf(1.0, art_px.y))
		var at: Vector2 = GameData.vec2(in_art, "centro", art_px * 0.5)
		center = VIEW * 0.5 + (at * ratio - art_texture_size * 0.5) * art_to_screen
		radius = GameData.num(in_art, "raio_px", 130.0) * ratio.x * art_to_screen
		opacity = clampf(GameData.num(in_art, "alfa", 0.9), 0.0, 1.0)
	var hands: Node2D = Node2D.new()
	hands.name = "Ponteiros"
	hands.position = center
	hands.modulate = Color(1.0, 1.0, 1.0, opacity)
	group.add_child(hands)
	if not has_tower_art and bool(hands_cfg.get("mostrador_fantasma", true)):
		var dial: GhostDial = GhostDial.new()
		dial.name = "MostradorFantasma"
		dial.radius = radius
		hands.add_child(dial)
	_hour_hand = _make_hand(UiMenuData.sub(hands_cfg, "hora"), radius, 0.62, 16.0)
	_hour_hand.name = "PonteiroHora"
	hands.add_child(_hour_hand)
	_minute_hand = _make_hand(UiMenuData.sub(hands_cfg, "minuto"), radius, 0.88, 10.0)
	_minute_hand.name = "PonteiroMinuto"
	hands.add_child(_minute_hand)
	_tick_seconds = maxf(0.1, GameData.num(hands_cfg, "tique_s", 1.0))
	_tick_degrees = GameData.num(hands_cfg, "tique_grau", 6.0)
	_tick_anim_seconds = GameData.num(hands_cfg, "tique_anim_s", 0.14)
	_hands_on = true
	return group


func _make_hand(cfg: Dictionary, radius: float, length_share: float, width: float) -> Node2D:
	var texture: Texture2D = UiMenuData.texture(str(cfg.get("arte", "")))
	if texture != null:
		var holder: Node2D = Node2D.new()
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		var pivot: Vector2 = GameData.vec2(cfg, "pivo", Vector2(texture.get_width(), texture.get_height()) * 0.5)
		sprite.position = -pivot
		holder.scale = Vector2.ONE * (radius * 2.0 / maxf(1.0, GameData.num(cfg, "px", float(texture.get_width()))))
		holder.add_child(sprite)
		return holder
	var hand: HandDraw = HandDraw.new()
	hand.length = radius * length_share
	hand.width = width
	return hand


func _add_beams_and_front(cfg: Dictionary, margin: float, _tower: Node2D) -> void:
	for layer_cfg: Dictionary in UiMenuData.entries(cfg, "camadas"):
		var layer_id: String = str(layer_cfg.get("id", ""))
		if layer_id == "torre":
			continue
		var group: Node2D = Node2D.new()
		group.name = layer_id.capitalize()
		add_child(group)
		var art: Texture2D = UiMenuData.texture(str(layer_cfg.get("arte", "")))
		if art != null:
			var sprite: Sprite2D = Sprite2D.new()
			sprite.name = "Arte"
			sprite.texture = art
			sprite.position = VIEW * 0.5
			sprite.scale = Vector2.ONE * _cover_scale(art, margin)
			group.add_child(sprite)
		elif layer_id == "vigas":
			group.add_child(BeamsDraw.new())
		elif layer_id == "frente":
			var vignette: Sprite2D = Sprite2D.new()
			vignette.name = "Cantos"
			vignette.texture = _vignette_texture()
			vignette.position = VIEW * 0.5
			vignette.scale = Vector2(VIEW.x * margin / 256.0, VIEW.y * margin / 144.0)
			group.add_child(vignette)
		_layers.append({"node": group, "depth": GameData.num(layer_cfg, "paralaxe_px", 40.0)})
		# As faíscas ficam entre as vigas e a frente: a frente é a última camada do arquivo, então as faíscas
		# entram depois da última camada que não é a frente (ver _add_sparks).


func _add_sparks(cfg: Dictionary) -> void:
	if not UiMenuData.is_on(cfg):
		return
	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.name = "Faiscas"
	var dot_px: int = 16
	sparks.texture = UiMenuData.soft_dot(dot_px)
	sparks.amount = maxi(1, int(GameData.num(cfg, "quantidade", 16.0)))
	sparks.lifetime = maxf(1.0, GameData.num(cfg, "vida_s", 11.0))
	sparks.lifetime_randomness = 0.35
	sparks.preprocess = sparks.lifetime
	sparks.local_coords = true
	sparks.position = VIEW * 0.5
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = VIEW * 0.5
	sparks.direction = Vector2.UP
	sparks.spread = 14.0
	sparks.gravity = Vector2.ZERO
	var speeds: Variant = cfg.get("sobe_px_s", [18, 36])
	var slow: float = 18.0
	var fast: float = 36.0
	if speeds is Array and (speeds as Array).size() >= 2:
		slow = float((speeds as Array)[0])
		fast = float((speeds as Array)[1])
	sparks.initial_velocity_min = slow
	sparks.initial_velocity_max = fast
	var size_px: float = GameData.num(cfg, "tamanho_px", 14.0)
	sparks.scale_amount_min = size_px / float(dot_px) * 0.5
	sparks.scale_amount_max = size_px / float(dot_px)
	var tint: Color = UiMenuData.color(cfg, "cor", Palette.GOLD)
	var opacity: float = clampf(GameData.num(cfg, "alfa", 0.32), 0.0, 1.0)
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	ramp.colors = PackedColorArray([
		Color(tint, 0.0), Color(tint, opacity), Color(tint, opacity), Color(tint, 0.0)])
	sparks.color_ramp = ramp
	sparks.emitting = true
	# Entre as vigas e a frente: as faíscas ficam atrás dos cantos escuros.
	var front: Node = get_node_or_null("Frente")
	add_child(sparks)
	if front != null:
		move_child(sparks, front.get_index())


func _cover_scale(texture: Texture2D, margin: float) -> float:
	return maxf(VIEW.x * margin / float(texture.get_width()), VIEW.y * margin / float(texture.get_height()))


func _night_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Palette.NIGHT)
	gradient.set_color(1, Palette.INK)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.35)
	texture.fill_to = Vector2(1.1, 1.1)
	texture.width = 256
	texture.height = 144
	return texture


# Cantos escuros: transparente no meio, tinta nas bordas.
func _vignette_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(Palette.INK, 0.0), Color(Palette.INK, 0.0), Color(Palette.INK, 0.8)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 144
	return texture


## O mostrador de código (só enquanto a camada "torre" do Ilustrador não existe): fantasma, só para os ponteiros
## terem onde andar.
class GhostDial extends Node2D:
	var radius: float = 230.0

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(Palette.NIGHT_DEEP, 0.7))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Palette.BRASS, 10.0, true)
		draw_arc(Vector2.ZERO, radius - 18.0, 0.0, TAU, 96, Palette.BRASS_DARK, 3.0, true)
		for i: int in 60:
			var angle: float = TAU * float(i) / 60.0
			var direction: Vector2 = Vector2(sin(angle), -cos(angle))
			var major: bool = i % 5 == 0
			var inner: float = radius - (50.0 if major else 32.0)
			draw_line(direction * inner, direction * (radius - 26.0), Color(Palette.GOLD, 0.8 if major else 0.4),
					5.0 if major else 2.0, true)
		draw_circle(Vector2.ZERO, 14.0, Palette.BRASS)


## Um ponteiro de código: aponta para cima (ângulo 0) e gira em volta do centro.
class HandDraw extends Node2D:
	var length: float = 200.0
	var width: float = 10.0

	func _draw() -> void:
		var half: float = width * 0.5
		var shape: PackedVector2Array = PackedVector2Array([
			Vector2(0.0, -length), Vector2(half, -length * 0.25), Vector2(half * 0.6, length * 0.14),
			Vector2(-half * 0.6, length * 0.14), Vector2(-half, -length * 0.25)])
		draw_colored_polygon(shape, Palette.BRASS)
		draw_polyline(PackedVector2Array([shape[0], shape[1], shape[2], shape[3], shape[4], shape[0]]), Palette.INK, 2.0, true)
		draw_circle(Vector2.ZERO, half * 1.1, Palette.GOLD)


## As vigas de código (só enquanto a camada "vigas" do Ilustrador não existe): uma em cima e uma embaixo.
class BeamsDraw extends Node2D:
	func _draw() -> void:
		var wide: float = UiMenuData.VIEW.x + 400.0
		for top: bool in [true, false]:
			var y: float = -40.0 if top else UiMenuData.VIEW.y - 44.0
			draw_rect(Rect2(-200.0, y, wide, 84.0), Color(Palette.INK, 0.92))
			var edge_y: float = y + 84.0 if top else y
			draw_line(Vector2(-200.0, edge_y), Vector2(wide - 200.0, edge_y), Color(Palette.BRASS, 0.85), 3.0)
			var x: float = -160.0
			while x < wide - 200.0:
				draw_circle(Vector2(x, y + 42.0), 5.0, Color(Palette.BRASS, 0.7))
				x += 120.0
