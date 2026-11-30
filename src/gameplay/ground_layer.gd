class_name GroundLayer
extends Node2D
## Camada de decalques: sombras de contato e avisos de golpe, desenhados no chão,
## acima do piso e abaixo de todos os personagens (direção de arte, seção 3).
## Cada ator desenha a sua parte em draw_ground(); os avisos de surgimento são do
## mundo. Na cena de subida, o que é da sala desce com o cenário (scenery_drop) e
## o que é do herói fica parado.

var world: CombatWorld = null


func _draw() -> void:
	if world == null:
		return
	var drop: Vector2 = Vector2(0.0, world.scenery_drop)
	for item: Node2D in world.ground_drawables():
		if not item.has_method(&"draw_ground"):
			continue
		draw_set_transform(Vector2.ZERO if item == world.hero else drop)
		item.call(&"draw_ground", self)
	draw_set_transform(drop)
	world.draw_spawn_marks(self)
	draw_set_transform(Vector2.ZERO)
