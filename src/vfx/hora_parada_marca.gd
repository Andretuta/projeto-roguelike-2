class_name HoraParadaMarca
extends Node2D
## A Marca da Hora Parada sobre um inimigo golpeado com o tempo parado (versão do
## jam, item 6; [2] Artista Técnico, 01/12/2026). Um mostrador pequeno em ciano
## acima da cabeça, com um ponteiro parado e um ponto por golpe guardado; cada
## golpe novo faz o mostrador saltar. Desenhado com _draw (sem textura e sem
## shader novo). Quem cria e move é o HoraParadaVfx; a borda ciano no boneco
## vem do actor_sprite.gdshader ("mark_color"). Desenho em triângulos (VfxTris).

var target: Node2D = null
## Falso quando o HoraParadaVfx desenha esta Marca junto com as outras.
var draw_self: bool = true
var hits: int = 0
var cfg: Dictionary = {}

var _color: Color = Color("3fe0e8")
var _ink: Color = Color("0b0c16")
var _age: float = 0.0
var _pop: float = 1.0


func setup(data: Dictionary) -> void:
	cfg = data
	_color = Color(str(cfg.get("color", "3fe0e8")))
	_ink = Color(str(cfg.get("ink", "0b0c16")))


## Mais um golpe guardado: o mostrador salta.
func add_hit() -> void:
	hits += 1
	_pop = 0.0


## Avança a animação (segundos de relógio real) e segue o alvo.
func step(delta: float) -> void:
	_age += delta
	_pop = minf(1.0, _pop + delta / maxf(GameData.num(cfg, "pop_s", 0.14), 0.01))
	if target != null and is_instance_valid(target):
		var height: float = 96.0
		if target.has_method(&"center_height_px"):
			height = float(target.call(&"center_height_px")) * 2.0
		position = target.position - Vector2(0.0, height + GameData.num(cfg, "above_head_px", 30.0))
	if draw_self:
		queue_redraw()


func _draw() -> void:
	if draw_self:
		var tris: VfxTris = VfxTris.new()
		build(tris, Vector2.ZERO)
		tris.commit(self)


## Põe os triângulos da Marca em tris, com o centro em at. O HoraParadaVfx junta
## todas as Marcas numa chamada de desenho só.
func build(tris: VfxTris, at: Vector2) -> void:
	var radius: float = GameData.num(cfg, "radius_px", 15.0)
	var pulse: float = 1.0 + GameData.num(cfg, "pulse", 0.06) * sin(_age * TAU * GameData.num(cfg, "pulse_hz", 1.6))
	var pop: float = 1.0 + 0.4 * (1.0 - _pop) * (1.0 - _pop)
	var r: float = radius * pulse * pop
	var hot: Color = _color.lerp(Color.WHITE, 0.7 * (1.0 - _pop))
	tris.disc(at, r + 3.0, Color(_ink, 0.7), 20)
	tris.ring(at, r, 3.0, hot, 24)
	for i: int in 4:
		var a: float = float(i) * TAU / 4.0
		tris.line(at + Vector2.from_angle(a) * (r - 5.0), at + Vector2.from_angle(a) * (r - 1.5), 2.0, hot)
	# Ponteiro parado (o tempo não anda).
	tris.line(at, at + Vector2.from_angle(-PI * 0.36) * (r - 4.0), 2.5, hot)
	tris.disc(at, 2.5, hot, 8)
	# Um ponto por golpe guardado, num arco acima do mostrador.
	var pips: int = mini(hits, int(GameData.num(cfg, "max_pips", 6)))
	for i: int in pips:
		var a: float = -PI * 0.5 + (float(i) - float(pips - 1) * 0.5) * 0.42
		var p: Vector2 = at + Vector2.from_angle(a) * (r + 8.0)
		tris.disc(p, 3.6, Color(_ink, 0.8), 10)
		tris.disc(p, 2.6, hot, 10)
