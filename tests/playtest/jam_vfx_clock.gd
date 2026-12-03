extends Node
## Relógio do roteiro jam_vfx_demo: anota a hora do seu _process (a prioridade diz se é o primeiro ou o último).
var stamp: int = 0


func _process(_delta: float) -> void:
	stamp = Time.get_ticks_usec()
