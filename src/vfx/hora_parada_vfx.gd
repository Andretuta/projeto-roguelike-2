class_name HoraParadaVfx
extends Node2D
## O visual da Hora Parada (versão do jam, design/versao-jam.md item 6; [2]
## Artista Técnico, 01/12/2026). Só o visual: quem decide quando o tempo para,
## quem foi marcado e quando o Estalo solta é a lógica do jogo.
##
## Como ligar (a lógica só chama estes métodos):
##   var vfx := HoraParadaVfx.create(world)   # uma vez por sala; fica em world.fx
##   vfx.begin_stop()                         # o tempo parou: a tela esfria
##   vfx.mark(enemy)                          # cada golpe num parado: Marca ciano
##   vfx.release(hero, alvos)                 # o Estalo: risco, estouros e clarão
##   vfx.end_stop()                           # o tempo volta (release já chama)
##   vfx.reached(enemy) -> sinal              # o risco chegou neste alvo (hora do dano)
##   vfx.clear()                              # troca de sala, morte
## Contrato do reached (combinado com o [2] Diretor Técnico, 01/12/2026): vem UMA
## vez para CADA alvo passado ao release, na ordem, também para quem morreu ou
## sumiu antes ou no meio do Estalo (aí o argumento pode estar liberado: confira
## com is_instance_valid; o parâmetro não tem tipo de propósito). Com "enabled":
## false vem também, 0,05 s por alvo, sem desenho. clear() solta na hora os que
## faltam. Quem recebe o reached não precisa soltar o dano por outro caminho.
## Os números estão em assets/data/vfx_jam.json, "hora_parada".
##
## A tela fria e o clarão usam o screen_grade.gdshader (o único passe que lê a
## tela, abaixo do HUD): nada disto cobre o HUD. Se o passe estiver desligado
## (scenery_kits.json, "screen": enabled false), a tela fria vira uma camada de
## multiplicar e o clarão some. Corre no relógio real: a pausa de acerto e o
## tempo parado não congelam o próprio efeito.

signal reached(enemy)

const DATA_PATH: String = "res://assets/data/vfx_jam.json"
## Intervalo entre os reached quando o visual está desligado.
const PLAIN_STEP_S: float = 0.05

## Verdadeiro para avançar só por step(), sem _process (fotos de teste).
var manual_clock: bool = false

var _cfg: Dictionary = {}
var _freeze_cfg: Dictionary = {}
var _enabled: bool = true
var _freeze: float = 0.0
var _freeze_target: float = 0.0
var _flash: float = 0.0
var _grade: ShaderMaterial = null
var _fallback: ColorRect = null
var _marks: Dictionary = {}
var _estalos: Array[HoraParadaEstalo] = []
# reached que faltam: {"at": segundos no relógio do Estalo, "enemy": alvo}.
var _pending: Array[Dictionary] = []
var _release_clock: float = 0.0


## Cria o efeito dentro de world.fx (acima dos personagens e das paredes da frente).
static func create(world: Node) -> HoraParadaVfx:
	var vfx: HoraParadaVfx = HoraParadaVfx.new()
	vfx.name = "HoraParadaVfx"
	var host: Node = world.get(&"fx") if world.get(&"fx") != null else world
	host.add_child(vfx)
	return vfx


func _ready() -> void:
	_cfg = GameData.load_json(DATA_PATH).get("hora_parada", {})
	_enabled = bool(_cfg.get("enabled", true))
	_freeze_cfg = _cfg.get("freeze", {})
	_grade = _find_grade()
	if _grade != null:
		_grade.set_shader_parameter("freeze_tint", Color(str(_freeze_cfg.get("tint", "9eb5e0"))))
		_grade.set_shader_parameter("freeze_desat", GameData.num(_freeze_cfg, "desaturate", 0.75))
		_grade.set_shader_parameter("freeze_darken", GameData.num(_freeze_cfg, "darken", 0.12))
		_grade.set_shader_parameter("freeze_contrast", GameData.num(_freeze_cfg, "contrast", 0.92))
		_grade.set_shader_parameter("keep_cyan", GameData.num(_freeze_cfg, "keep_cyan", 1.0))
		_grade.set_shader_parameter("freeze_keep_light", GameData.num(_freeze_cfg, "keep_light", 0.6))
		_grade.set_shader_parameter("flash_color", Color(str(_cfg.get("estalo", {}).get("flash_color", "dffcff"))))


func _exit_tree() -> void:
	if _grade != null:
		_grade.set_shader_parameter("freeze", 0.0)
		_grade.set_shader_parameter("flash", 0.0)


## O tempo parou.
func begin_stop() -> void:
	if _enabled:
		_freeze_target = 1.0


## O tempo voltou.
func end_stop() -> void:
	_freeze_target = 0.0


## Verdadeiro enquanto a tela está fria (ou esfriando).
func is_stopped() -> bool:
	return _freeze_target > 0.0


## Um golpe no inimigo parado: cria a Marca ou soma um ponto nela, e a borda
## do boneco fica ciano.
func mark(enemy: Node2D) -> void:
	if not _enabled or enemy == null:
		return
	var marca: HoraParadaMarca = _marks.get(enemy)
	if marca == null:
		marca = HoraParadaMarca.new()
		marca.name = "Marca"
		marca.setup(_cfg.get("mark", {}))
		marca.target = enemy
		marca.draw_self = false
		add_child(marca)
		_marks[enemy] = marca
		_set_rim(enemy, true)
	marca.add_hit()
	marca.step(0.0)


## Quantos golpes guardados no inimigo (0 se não marcado).
func hits_on(enemy: Node2D) -> int:
	var marca: HoraParadaMarca = _marks.get(enemy)
	return marca.hits if marca != null else 0


## O Estalo: o risco sai do herói e passa pelos alvos na ordem dada (padrão,
## com a lista vazia: os marcados, cada vez o mais perto de onde o risco está).
## Tira as Marcas, dá o clarão e já chama end_stop(). O sinal reached(enemy)
## diz quando cada alvo é atingido (veja o contrato no topo).
func release(hero: Node2D, targets: Array = []) -> void:
	var order: Array = targets if not targets.is_empty() else _nearest_chain(hero, _marks.keys())
	var path: PackedVector2Array = PackedVector2Array()
	var grounds: PackedVector2Array = PackedVector2Array()
	var drawn: Array = []
	if hero != null and is_instance_valid(hero):
		path.append(_body(hero))
	for value: Variant in order:
		if not is_instance_valid(value) or not value is Node2D:
			continue
		var enemy: Node2D = value
		if path.is_empty():
			path.append(_body(enemy))
		path.append(_body(enemy))
		var ground: Variant = enemy.get(&"ground_pos")
		grounds.append(ground if ground is Vector2 else Iso.to_ground(enemy.position))
		drawn.append(enemy)
	_drop_marks()
	end_stop()
	_flush_pending()
	_release_clock = 0.0
	if not _enabled or drawn.is_empty():
		for k: int in order.size():
			_pending.append({"at": PLAIN_STEP_S * float(k), "enemy": order[k]})
		return
	var estalo: HoraParadaEstalo = HoraParadaEstalo.new()
	estalo.name = "Estalo"
	var estalo_cfg: Dictionary = _cfg.get("estalo", {})
	estalo.setup(estalo_cfg, path, grounds)
	var times: PackedFloat32Array = estalo.hit_times()
	var k_drawn: int = 0
	var last: float = 0.0
	for value: Variant in order:
		# Quem já não existia ao soltar recebe o reached logo, na sua vez.
		if k_drawn < drawn.size() and is_same(value, drawn[k_drawn]):
			last = times[k_drawn]
			k_drawn += 1
		_pending.append({"at": last, "enemy": value})
	estalo.tree_exited.connect(func() -> void: _estalos.erase(estalo))
	add_child(estalo)
	_estalos.append(estalo)
	_flash = GameData.num(estalo_cfg, "flash_peak", 0.4)
	_apply_screen()


## Tira tudo na hora (troca de sala, morte). Os reached que faltavam saem agora.
func clear() -> void:
	_drop_marks()
	_flush_pending()
	for estalo: HoraParadaEstalo in _estalos:
		estalo.queue_free()
	_estalos.clear()
	_freeze = 0.0
	_freeze_target = 0.0
	_flash = 0.0
	_apply_screen()


func _process(delta: float) -> void:
	if not manual_clock:
		step(delta)


## Avança o efeito (segundos de relógio real).
func step(delta: float) -> void:
	var speed: float = 1.0 / maxf(GameData.num(_freeze_cfg, "in_s" if _freeze_target > _freeze else "out_s", 0.15), 0.01)
	_freeze = move_toward(_freeze, _freeze_target, delta * speed)
	var flash_s: float = GameData.num(_cfg.get("estalo", {}), "flash_s", 0.12)
	_flash = maxf(0.0, _flash - delta * GameData.num(_cfg.get("estalo", {}), "flash_peak", 0.4) / maxf(flash_s, 0.01))
	for marca: HoraParadaMarca in _marks.values():
		marca.step(delta)
	queue_redraw()
	if not _pending.is_empty():
		_release_clock += delta
		while not _pending.is_empty() and _release_clock >= float(_pending[0]["at"]):
			var entry: Dictionary = _pending.pop_front()
			reached.emit(entry["enemy"])
	for estalo: HoraParadaEstalo in _estalos.duplicate():
		if is_instance_valid(estalo):
			estalo.step(delta)
	_apply_screen()


func _drop_marks() -> void:
	for value: Variant in _marks.keys():
		if is_instance_valid(value):
			_set_rim(value as Node2D, false)
		(_marks[value] as HoraParadaMarca).queue_free()
	_marks.clear()


func _flush_pending() -> void:
	while not _pending.is_empty():
		var entry: Dictionary = _pending.pop_front()
		reached.emit(entry["enemy"])


# Todas as Marcas numa chamada de desenho só.
func _draw() -> void:
	if _marks.is_empty():
		return
	var tris: VfxTris = VfxTris.new()
	for marca: HoraParadaMarca in _marks.values():
		marca.build(tris, marca.position)
	tris.commit(self)


func _apply_screen() -> void:
	var eased: float = _freeze * _freeze * (3.0 - 2.0 * _freeze)
	if _grade != null:
		_grade.set_shader_parameter("freeze", eased)
		_grade.set_shader_parameter("flash", _flash)
		return
	if eased <= 0.0 and _fallback == null:
		return
	if _fallback == null:
		_fallback = _make_fallback()
	var tint: Color = Color(str(_freeze_cfg.get("fallback_multiply", "aabbd8")))
	_fallback.color = Color.WHITE.lerp(tint, eased)
	_fallback.visible = eased > 0.0


func _set_rim(enemy: Node2D, on: bool) -> void:
	var sprite: ActorSprite = enemy.get_node_or_null("Sprite") as ActorSprite
	if sprite == null:
		return
	var material: ShaderMaterial = sprite.material as ShaderMaterial
	var mark_cfg: Dictionary = _cfg.get("mark", {})
	var color: Color = Color(str(mark_cfg.get("color", "3fe0e8")))
	color.a = GameData.num(mark_cfg, "rim", 0.9) if on else 0.0
	material.set_shader_parameter("mark_color", color)
	material.set_shader_parameter("mark_glaze", GameData.num(mark_cfg, "glaze", 0.12))


# Os alvos em corrente: do herói ao mais perto, dele ao mais perto, e assim por diante.
func _nearest_chain(hero: Node2D, pool: Array) -> Array:
	var left: Array = pool.filter(func(n: Variant) -> bool: return is_instance_valid(n))
	var out: Array = []
	var at: Vector2 = hero.position if hero != null else Vector2.ZERO
	while not left.is_empty():
		var best: int = 0
		for i: int in left.size():
			if (left[i] as Node2D).position.distance_squared_to(at) < (left[best] as Node2D).position.distance_squared_to(at):
				best = i
		at = (left[best] as Node2D).position
		out.append(left[best])
		left.remove_at(best)
	return out


func _body(actor: Node2D) -> Vector2:
	var height: float = float(actor.call(&"center_height_px")) if actor.has_method(&"center_height_px") else 60.0
	return actor.position - Vector2(0.0, height)


# O material do passe de tela (Main/ScreenGrade/Pass), ou null.
func _find_grade() -> ShaderMaterial:
	for node: Node in get_tree().root.find_children("ScreenGrade", "CanvasLayer", true, false):
		var pass_rect: CanvasItem = node.get_node_or_null("Pass") as CanvasItem
		if pass_rect != null and pass_rect.material is ShaderMaterial:
			return pass_rect.material as ShaderMaterial
	return null


# Sem o passe de tela: uma camada de multiplicar na mesma altura (abaixo do HUD).
func _make_fallback() -> ColorRect:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "HoraParadaFria"
	layer.layer = 8
	add_child(layer)
	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blend: CanvasItemMaterial = CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	rect.material = blend
	layer.add_child(rect)
	return rect
