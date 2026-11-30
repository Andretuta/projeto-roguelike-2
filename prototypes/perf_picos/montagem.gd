extends SceneTree
## PROVA (descartável) do [2] Programador Líder, 30/11/2026: mede quanto custa montar
## a sala do jogo, por etapa, várias vezes seguidas (a 1ª é a fria). Sem render:
##   godot --headless --path . -s res://prototypes/perf_picos/montagem.gd

func _initialize() -> void:
	_run.call_deferred()


func _ms(from: int) -> float:
	return float(Time.get_ticks_usec() - from) / 1000.0


func _run() -> void:
	await process_frame
	var holder: Node = Node.new()
	root.add_child(holder)
	for i: int in 5:
		var t0: int = Time.get_ticks_usec()
		var scene: PackedScene = load("res://scenes/rooms/combat_room.tscn")
		var t1: float = _ms(t0)
		var room: CombatRoom = scene.instantiate()
		var t2: float = _ms(t0)
		room.room_id = "salao_andar_1"
		holder.add_child(room)
		var t3: float = _ms(t0)
		print("montagem %d: load %.2f ms, instanciar %.2f ms, _ready (add_child) %.2f ms, total %.2f ms" % [
				i, t1, t2 - t1, t3 - t2, t3])
		await process_frame
		var t4: int = Time.get_ticks_usec()
		room.queue_free()
		await process_frame
		print("   sair: %.2f ms (quadro que libera)" % _ms(t4))
	quit()
