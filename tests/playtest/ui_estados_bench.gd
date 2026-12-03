extends SceneTree
## Microteste do custo de script dos ícones de estado (sem janela): quanto leva montar as entradas de 14 inimigos x 3 estados.
func _initialize() -> void:
	var holders: Array = []
	for i: int in 14:
		var h: Node2D = (load("res://tests/unit/enemy_with_status_double.gd") as GDScript).new()
		var st: RefCounted = h.get(&"status")
		st.apply(&"parado", 1, 1.5)
		st.apply(&"lento", 1, 3.0)
		st.apply(&"ferrugem", 5, 4.0)
		holders.append(h)
	var kinds: Array[StringName] = [&"parado", &"lento", &"ferrugem"]
	var n: int = 500
	var t0: int = Time.get_ticks_usec()
	for k: int in n:
		for h: Node2D in holders:
			EnemyStatusIcons.entries_for(h.get(&"status"), Vector2.ZERO, "inimigo", kinds, 0.0, 0.0)
	var t1: int = Time.get_ticks_usec()
	print("[bench] entries_for 14 inimigos: %.0f us/quadro" % (float(t1 - t0) / n))
	t0 = Time.get_ticks_usec()
	for k: int in n:
		for h: Node2D in holders:
			EnemyStatusIcons.enemy_origin(h)
	t1 = Time.get_ticks_usec()
	print("[bench] enemy_origin 14: %.0f us/quadro" % (float(t1 - t0) / n))
	t0 = Time.get_ticks_usec()
	for k: int in n:
		for h: Node2D in holders:
			for kind: StringName in kinds:
				StatusIconAtlas.icon_cell(kind, 0.5)
				StatusIconAtlas.cell_rect(3)
	t1 = Time.get_ticks_usec()
	print("[bench] icon_cell+cell_rect 42: %.0f us/quadro" % (float(t1 - t0) / n))
	var status: RefCounted = holders[0].get(&"status")
	t0 = Time.get_ticks_usec()
	for k: int in n * 14:
		status.seconds_left(&"parado")
		status.total(&"parado")
		status.stacks(&"parado")
	t1 = Time.get_ticks_usec()
	print("[bench] 3 consultas ao status x 42: %.0f us/quadro" % (float(t1 - t0) / n * 3.0))
	quit()
