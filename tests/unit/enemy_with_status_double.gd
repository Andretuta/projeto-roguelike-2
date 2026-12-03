extends Node2D
## Inimigo de mentira com um status de mentira (StatusDouble), para testar a camada de ícones de estado.

const StatusDouble: GDScript = preload("res://tests/unit/status_double.gd")

var status: RefCounted = StatusDouble.new()
