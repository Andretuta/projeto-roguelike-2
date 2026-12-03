extends RefCounted
## Dublê do EnemyStatus (assinatura de production/fase-2-ordem-de-trabalho.md 7.2b) para testar a interface
## antes de o código do Programador Líder chegar. Quando ele chegar, os testes de UI passam a usar o de verdade.

signal changed(kind: StringName, stacks: int, seconds_left: float)
signal pulsed(stacks: int, damage: float)

var _left: Dictionary = {}
var _total: Dictionary = {}
var _stacks: Dictionary = {}
var paused: bool = false


func apply(kind: StringName, stack_count: int, seconds: float) -> void:
	_left[kind] = seconds
	_total[kind] = seconds
	_stacks[kind] = stack_count
	changed.emit(kind, stack_count, seconds)


func end(kind: StringName) -> void:
	_left[kind] = 0.0
	_stacks[kind] = 0
	changed.emit(kind, 0, 0.0)


func tick(seconds: float) -> void:
	if paused:
		return
	for kind: Variant in _left.keys():
		_left[kind] = maxf(0.0, float(_left[kind]) - seconds)


func seconds_left(kind: StringName) -> float:
	return float(_left.get(kind, 0.0))


func total(kind: StringName) -> float:
	return float(_total.get(kind, 0.0))


func stacks(kind: StringName) -> int:
	return int(_stacks.get(kind, 0))


func is_paused() -> bool:
	return paused
