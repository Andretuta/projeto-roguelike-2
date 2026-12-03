extends SceneTree
## Confere, com os autoloads de verdade, se o console e o Debug Menu existem.
##   Desenvolvimento (tudo ligado):
##     godot --headless --path . -s res://tests/smoke/pacote_check.gd
##   Pacote simulado (tudo desligado):
##     godot --headless --path . -s res://tests/smoke/pacote_check.gd -- --simular-pacote
## Sai com 0 quando o resultado bate com o esperado, 1 quando não bate.

const NODES: PackedStringArray = ["DebugMenu", "LimboConsole", "TorreConsole"]

var _frames: int = 0


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 3:
		return false
	var package: bool = OS.get_cmdline_user_args().has(DevToolsGate.SIMULATE_ARG)
	var failures: int = 0
	print("[pacote] modo: %s; features: %s" % [
		"pacote simulado" if package else "desenvolvimento", ", ".join(DevToolsGate.current_features())])
	for node_name: String in NODES:
		var node: Node = root.get_node_or_null(NodePath(node_name))
		var alive: bool = node != null and not node.is_queued_for_deletion()
		var ok: bool = alive != package
		failures += 0 if ok else 1
		print("[pacote] %s %s: %s" % ["ok  " if ok else "FALHA", node_name, "ligado" if alive else "desligado"])
	var menu_gate: Node = root.get_node_or_null(^"DebugMenu")
	var menu_up: bool = menu_gate != null and menu_gate.get("menu") != null
	var menu_ok: bool = menu_up != package
	failures += 0 if menu_ok else 1
	print("[pacote] %s menu de depuração: %s" % ["ok  " if menu_ok else "FALHA", "criado" if menu_up else "não existe"])
	var console: Node = root.get_node_or_null(^"LimboConsole")
	var key_listens: bool = console != null and console.is_processing_input()
	var key_ok: bool = key_listens != package
	failures += 0 if key_ok else 1
	print("[pacote] %s tecla ` do console: %s" % ["ok  " if key_ok else "FALHA", "escuta" if key_listens else "ninguém escuta"])
	print("[pacote] %s" % ("tudo como esperado" if failures == 0 else "%d FALHA(S)" % failures))
	quit(0 if failures == 0 else 1)
	return true
