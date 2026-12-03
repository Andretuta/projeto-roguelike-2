extends Node
## Console falso para tests/unit/test_dev_tools_gate.gd: anota os comandos
## registrados e tem as mesmas chaves do LimboConsole que o DevToolsGate mexe
## ("enabled" e as duas opções que gravam arquivo).


class FakeOptions:
	extends RefCounted
	var autoexec_script: String = "user://autoexec.lcs"
	var persist_history: bool = true


var enabled: bool = true
var commands: PackedStringArray = []
var _options: FakeOptions = FakeOptions.new()


func register_command(_callable: Callable, command_name: String = "", _description: String = "") -> void:
	commands.append(command_name)


func info(_text: String) -> void:
	pass


func error(_text: String) -> void:
	pass
