extends GutTest
## Contrato do sinal reached do HoraParadaVfx (versão do jam; combinado com o [2]
## Diretor Técnico em 01/12/2026): vem uma vez para cada alvo do release, na
## ordem, também para quem foi liberado antes ou no meio do Estalo; clear()
## solta os que faltam; release() já devolve o tempo (end_stop). Sem janela:
## os alvos são Node2D simples e o relógio anda por step().

var _vfx: HoraParadaVfx = null
var _got: Array = []


func before_each() -> void:
	_got.clear()
	_vfx = HoraParadaVfx.new()
	_vfx.manual_clock = true
	add_child_autofree(_vfx)
	_vfx.reached.connect(func(enemy: Variant) -> void: _got.append(enemy))


func _targets(count: int) -> Array:
	var out: Array = []
	for i: int in count:
		var node: Node2D = Node2D.new()
		node.position = Vector2(100.0 * float(i + 1), 0.0)
		add_child_autofree(node)
		out.append(node)
	return out


func test_reached_once_per_target_in_order() -> void:
	var hero: Node2D = autofree(Node2D.new())
	add_child(hero)
	var targets: Array = _targets(4)
	for target: Node2D in targets:
		_vfx.mark(target)
	_vfx.begin_stop()
	assert_true(_vfx.is_stopped())
	_vfx.release(hero, targets)
	assert_false(_vfx.is_stopped(), "release já chama end_stop")
	for i: int in 30:
		_vfx.step(0.02)
	assert_eq(_got.size(), 4)
	assert_eq(_got, targets, "na ordem dada")


func test_reached_also_for_freed_targets() -> void:
	var targets: Array = _targets(3)
	for target: Node2D in targets:
		_vfx.mark(target)
	(targets[0] as Node2D).free()
	_vfx.release(null, targets)
	(targets[2] as Node2D).free()
	for i: int in 30:
		_vfx.step(0.02)
	assert_eq(_got.size(), 3, "um reached por alvo, vivo ou não")
	assert_false(is_instance_valid(_got[0]))
	assert_true(is_instance_valid(_got[1]))


func test_clear_flushes_pending() -> void:
	var targets: Array = _targets(5)
	_vfx.release(null, targets)
	_vfx.step(0.001)
	_vfx.clear()
	assert_eq(_got.size(), 5)
