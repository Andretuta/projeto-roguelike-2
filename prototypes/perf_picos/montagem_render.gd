extends SceneTree
## PROVA (descartável) do [2] Programador Líder, 30/11/2026: quadro a quadro, quanto custa
## montar uma sala nova COM render (o 1º desenho dela é caro?). Sempre por run_hidden.py:
##   python tools/run_hidden.py --timeout 120 -- --windowed --resolution 1280x720 \
##       -s res://prototypes/perf_picos/montagem_render.gd -- [--oculta]
## --oculta: a sala nova entra com as camadas escondidas e aparece no quadro seguinte.

var _hide: bool = false
var _last: int = 0
var _pre: int = 0
var _post: int = 0


func _initialize() -> void:
	_hide = OS.get_cmdline_user_args().has("--oculta")
	_run.call_deferred()


func _tick(label: String) -> void:
	var now: int = Time.get_ticks_usec()
	print("   %s: %.2f ms desde o quadro anterior" % [label, float(now - _last) / 1000.0])
	_last = now


func _layers(node: Node, shown: bool) -> void:
	if node is CanvasLayer:
		(node as CanvasLayer).visible = shown
	if node is CanvasItem and node.get_parent() is CombatRoom:
		(node as CanvasItem).visible = shown
	for child: Node in node.get_children():
		_layers(child, shown)


func _run() -> void:
	print("[montagem] driver %s, sala nova %s" % [RenderingServer.get_current_rendering_driver_name(), "oculta no 1º quadro" if _hide else "visível"])
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _post = Time.get_ticks_usec())
	await process_frame
	var holder: Node = Node.new()
	root.add_child(holder)
	var scene: PackedScene = load("res://scenes/rooms/combat_room.tscn")
	var keep: CombatRoom = null
	for i: int in 6:
		for k: int in 20:
			await process_frame
		_last = Time.get_ticks_usec()
		var t0: int = Time.get_ticks_usec()
		var room: CombatRoom = scene.instantiate()
		room.room_id = "salao_andar_1"
		holder.add_child(room)
		var mount_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		if _hide:
			_layers(room, false)
		print("montagem %d: _ready %.2f ms" % [i, mount_ms])
		var t_after: int = Time.get_ticks_usec()
		await process_frame
		print("   do fim da montagem até o desenho: %.2f ms (resto do processo, física e chamadas adiadas); desenho: %.2f ms; do desenho ao quadro seguinte: %.2f ms" % [
				float(_pre - t_after) / 1000.0, float(_post - _pre) / 1000.0, float(Time.get_ticks_usec() - _post) / 1000.0])
		_tick("quadro da montagem (monta + desenha)")
		if _hide:
			_layers(room, true)
		await process_frame
		_tick("1º quadro depois")
		await process_frame
		_tick("2º quadro depois")
		var t4: int = Time.get_ticks_usec()
		if keep != null:
			keep.queue_free()
		keep = room
		await process_frame
		_tick("quadro em que a sala anterior sai")
	quit()
