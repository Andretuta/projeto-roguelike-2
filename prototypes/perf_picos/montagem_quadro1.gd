extends SceneTree
## PROVA (descartável) do [2] Programador Líder, 30/11/2026: o que custa no 1º quadro de
## uma sala recém-montada (mapa de luz, peças pendentes). Sem render:
##   godot --headless --path . -s res://prototypes/perf_picos/montagem_quadro1.gd

func _initialize() -> void:
	_run.call_deferred()


func _ms(from: int) -> float:
	return float(Time.get_ticks_usec() - from) / 1000.0


func _run() -> void:
	await process_frame
	var holder: Node = Node.new()
	root.add_child(holder)
	var scene: PackedScene = load("res://scenes/rooms/combat_room.tscn")
	for i: int in 4:
		var room: CombatRoom = scene.instantiate()
		room.room_id = "salao_andar_1"
		holder.add_child(room)
		room.set_process(false)
		room.world.set_process(false)
		var scenery: Node = room.world.find_children("*", "RoomScenery", true, false)[0]
		scenery.set_process(false)
		var lm: RefCounted = scenery.get("_light_map")
		var pending: Array = scenery.get("_pending")
		print("sala %d: mapa de luz %dx%d linhas, peças pendentes %d" % [i, lm.get("_w"), lm.get("_h"), pending.size()])
		var t: int = Time.get_ticks_usec()
		var finished: bool = lm.call("step")
		print("   mapa de luz, 1º step: %.2f ms (acabou: %s)" % [_ms(t), str(finished)])
		var steps: int = 1
		var worst: float = 0.0
		var total: float = 0.0
		while not lm.call("is_done"):
			var ts: int = Time.get_ticks_usec()
			lm.call("step")
			var d: float = _ms(ts)
			worst = maxf(worst, d)
			total += d
			steps += 1
		print("   mapa de luz, demais %d steps: total %.2f ms, pior %.2f ms" % [steps - 1, total, worst])
		if not pending.is_empty():
			var job: Dictionary = pending[0]
			var tp: int = Time.get_ticks_usec()
			scenery.call("_finish_machine", job)
			print("   1ª peça pendente: %.2f ms" % _ms(tp))
		var tl: int = Time.get_ticks_usec()
		scenery.call("_light_decals")
		print("   _light_decals: %.2f ms" % _ms(tl))
		var tw: int = Time.get_ticks_usec()
		room.world.step(0.016)
		print("   world.step: %.2f ms" % _ms(tw))
		var tr: int = Time.get_ticks_usec()
		room._process(0.016)
		print("   room._process: %.2f ms" % _ms(tr))
		await process_frame
		room.queue_free()
		await process_frame
	quit()
