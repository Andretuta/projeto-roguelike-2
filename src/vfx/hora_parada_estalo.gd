class_name HoraParadaEstalo
extends Node2D
## O clarão do Estalo (versão do jam, item 6; [2] Artista Técnico, 01/12/2026):
## quando o dano guardado solta, um risco de luz sai do herói e passa por cada
## inimigo marcado, na ordem; onde ele passa, um estouro (anel deitado no chão,
## raios e um miolo branco), tudo numa chamada de desenho (VfxTris). O clarão da tela inteira fica no screen_grade
## (abaixo do HUD) e é ligado pelo HoraParadaVfx. Desenhado com _draw; some
## sozinho no fim.

signal reached(index: int)
signal finished

var cfg: Dictionary = {}
## Pontos do risco, em px do mundo: o primeiro é o herói; os outros, os alvos.
var points: PackedVector2Array = PackedVector2Array()
## O ponto do chão (em U) de cada alvo, para o anel; mesmo tamanho de points - 1.
var grounds: PackedVector2Array = PackedVector2Array()

var _time: float = 0.0
var _hit_at: PackedFloat32Array = PackedFloat32Array()
var _reached: int = 0
var _color: Color = Color("3fe0e8")
var _core: Color = Color("e8ffff")
var _ink: Color = Color("0b0c16")


func setup(data: Dictionary, path: PackedVector2Array, ground_points: PackedVector2Array) -> void:
	cfg = data
	points = path
	grounds = ground_points
	_color = Color(str(cfg.get("color", "3fe0e8")))
	_core = Color(str(cfg.get("core", "e8ffff")))
	_ink = Color(str(cfg.get("ink", "0b0c16")))
	# O risco anda com velocidade constante: cada alvo é atingido quando a
	# cabeça chega nele.
	var total: float = 0.0
	var lengths: PackedFloat32Array = PackedFloat32Array()
	for i: int in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
		lengths.append(total)
	var travel: float = GameData.num(cfg, "streak_s", 0.2)
	for length: float in lengths:
		_hit_at.append(travel * (length / maxf(total, 1.0)))


## Em quantos segundos o risco chega em cada alvo (mesma ordem de points[1:]).
func hit_times() -> PackedFloat32Array:
	return _hit_at


func life() -> float:
	return GameData.num(cfg, "streak_s", 0.2) + maxf(GameData.num(cfg, "streak_fade_s", 0.16), GameData.num(cfg, "burst_s", 0.3))


## Avança (segundos de relógio real). Emite reached(i) quando o risco chega no alvo i.
func step(delta: float) -> void:
	_time += delta
	while _reached < _hit_at.size() and _time >= _hit_at[_reached]:
		reached.emit(_reached)
		_reached += 1
	queue_redraw()
	if _time >= life():
		finished.emit()
		queue_free()


func _draw() -> void:
	var tris: VfxTris = VfxTris.new()
	_build(tris)
	tris.commit(self)


func _build(tris: VfxTris) -> void:
	if points.size() < 2:
		return
	var travel: float = GameData.num(cfg, "streak_s", 0.2)
	var fade_s: float = GameData.num(cfg, "streak_fade_s", 0.16)
	var head: float = clampf(_time / travel, 0.0, 1.0)
	var fade: float = 1.0 - clampf((_time - travel) / fade_s, 0.0, 1.0)
	if fade > 0.0:
		var path: PackedVector2Array = _path_until(head)
		var width: float = GameData.num(cfg, "streak_width_px", 14.0)
		tris.strip(path, width + 6.0, Color(_ink, 0.55 * fade))
		tris.strip(path, width, Color(_color, fade))
		tris.strip(path, width * 0.4, Color(_core, fade))
	var burst_s: float = GameData.num(cfg, "burst_s", 0.3)
	var radius_u: float = GameData.num(cfg, "burst_radius_u", 1.1)
	var rays: int = int(GameData.num(cfg, "rays", 6.0))
	var ray_px: float = GameData.num(cfg, "ray_px", 44.0)
	for i: int in _hit_at.size():
		var age: float = _time - _hit_at[i]
		if age < 0.0 or age > burst_s:
			continue
		var p: float = age / burst_s
		var out: float = 1.0 - pow(1.0 - p, 3.0)
		var alpha: float = 1.0 - p
		var center: Vector2 = points[i + 1]
		var ground: Vector2 = grounds[i] if i < grounds.size() else Iso.to_ground(center)
		# Anel deitado no chão (elipse 2:1 da projeção, como os avisos de área).
		var radius_px: float = radius_u * Iso.UNIT_PX * lerpf(0.3, 1.0, out)
		tris.ring(Iso.to_screen(ground), radius_px, 7.0, Color(_ink, 0.5 * alpha), 32, 0.5)
		tris.ring(Iso.to_screen(ground), radius_px, 4.0, Color(_color, alpha), 32, 0.5)
		# Raios curtos e miolo branco nos primeiros quadros.
		for k: int in rays:
			var dir: Vector2 = Vector2.from_angle(float(k) * TAU / float(rays) + 0.35)
			var a: Vector2 = center + dir * ray_px * lerpf(0.2, 0.7, out)
			var b: Vector2 = center + dir * ray_px * lerpf(0.5, 1.15, out)
			tris.line(a, b, 4.0, Color(_color, alpha))
			tris.line(a, b, 1.5, Color(_core, alpha))
		if p < 0.3:
			tris.disc(center, 22.0 * (1.0 - p / 0.3) + 6.0, Color(_core, 1.0 - p / 0.3), 16)


# O caminho do risco do início até a fração head (0 a 1) do comprimento total.
func _path_until(head: float) -> PackedVector2Array:
	var total: float = 0.0
	for i: int in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	var wanted: float = total * head
	var out: PackedVector2Array = PackedVector2Array([points[0]])
	var walked: float = 0.0
	for i: int in range(1, points.size()):
		var seg: float = points[i - 1].distance_to(points[i])
		if walked + seg >= wanted:
			out.append(points[i - 1].lerp(points[i], (wanted - walked) / maxf(seg, 0.001)))
			return out
		walked += seg
		out.append(points[i])
	return out
