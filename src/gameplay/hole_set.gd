class_name HoleSet
extends RefCounted
## Buracos macios num material, para o que fica na frente de um personagem sem
## virar vidro: o objeto continua opaco e só abre uma elipse em volta de quem está
## atrás dele (shader front_wall_fade: até 8 elipses, centro no mundo em px, raios
## em px, queda até "min_alpha" com borda em degradê). Cada buraco abre e fecha em
## "open_seconds". Usado pelos pilares; as paredes da frente têm a conta própria
## (FrontWalls), com o mesmo shader.

const SHADER: Shader = preload("res://src/shaders/front_wall_fade.gdshader")
const MAX_HOLES: int = 8

## Material para pôr nos nós que ganham buraco.
var material: ShaderMaterial = ShaderMaterial.new()

var _pad: float = 14.0
var _open_speed: float = 1.0 / 0.12
# Buracos vivos: id -> {"center", "radii", "open" (0 a 1), "seen" (este quadro)}.
var _holes: Dictionary = {}


## min_alpha: opacidade no centro do buraco; softness: parte do raio que é borda;
## pad_px: folga em volta do retângulo da figura; open_seconds: abre e fecha.
func _init(min_alpha: float = 0.1, softness: float = 0.55, pad_px: float = 14.0, open_seconds: float = 0.12) -> void:
	material.shader = SHADER
	material.set_shader_parameter("min_alpha", min_alpha)
	material.set_shader_parameter("softness", softness)
	_pad = pad_px
	_open_speed = 1.0 / maxf(open_seconds, 0.01)
	_send([])


## Quem o objeto deve deixar ver neste quadro: cada item {"id", "rect"}, com o
## retângulo da figura em px do mundo, já em ordem de prioridade.
func watch(items: Array[Dictionary], delta: float) -> void:
	for key: Variant in _holes:
		var hole: Dictionary = _holes[key]
		hole["seen"] = false
	var taken: int = 0
	for item: Dictionary in items:
		if taken >= MAX_HOLES:
			break
		taken += 1
		var area: Rect2 = item["rect"]
		var hole: Dictionary = _holes.get(item["id"], {"open": 0.0})
		hole["center"] = area.get_center()
		hole["radii"] = area.size * 0.5 + Vector2(_pad, _pad)
		hole["seen"] = true
		_holes[item["id"]] = hole
	var list: Array[Vector4] = []
	for key: Variant in _holes.keys():
		var hole: Dictionary = _holes[key]
		var opening: float = move_toward(float(hole["open"]), 1.0 if bool(hole["seen"]) else 0.0, _open_speed * delta)
		hole["open"] = opening
		if opening <= 0.0 and not bool(hole["seen"]):
			_holes.erase(key)
			continue
		if list.size() < MAX_HOLES:
			var center: Vector2 = hole["center"]
			var radii: Vector2 = hole["radii"]
			list.append(Vector4(center.x, center.y, radii.x * opening, radii.y * opening))
	_send(list)


## Buracos abertos agora (para os testes).
func count() -> int:
	return int(material.get_shader_parameter("hole_count"))


func _send(list: Array[Vector4]) -> void:
	var count_now: int = list.size()
	var packed: Array[Vector4] = list.duplicate()
	while packed.size() < MAX_HOLES:
		packed.append(Vector4.ZERO)
	material.set_shader_parameter("holes", packed)
	material.set_shader_parameter("hole_count", count_now)
