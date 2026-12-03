extends GutTest


func test_ataque1_norte_draws_two_frames_per_combat_phase() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	assert_not_null(sprite)
	if sprite == null:
		return
	var aim: Vector2 = Iso.input_to_ground(Vector2.UP)
	var times: Array[float] = [0.05, 0.15, 0.25, 0.35, 0.45, 0.55]
	for frame: int in times.size():
		sprite.play_phases("ataque1", 0.2, 0.2, 0.2, times[frame], aim)
		assert_eq(sprite.shown_side(), "norte")
		assert_false(sprite.flip_h)
		assert_eq(sprite.frame_index(), frame)
	assert_eq(sprite.texture.resource_path.get_file(), "char_heroi_ataque1_norte_256.png")
	var normal: Texture2D = sprite._material.get_shader_parameter("normal_tex") as Texture2D
	assert_not_null(normal)
	if normal != null:
		assert_eq(normal.resource_path.get_file(), "char_heroi_ataque1_norte_n_256.png")


func test_ataque1_keeps_existing_views_and_impact_frame_elsewhere() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	assert_not_null(sprite)
	if sprite == null:
		return
	var inputs: Array[Vector2] = [Vector2.RIGHT, Vector2(1, 1), Vector2.DOWN, Vector2(-1, 1),
		Vector2.LEFT, Vector2(-1, -1), Vector2(1, -1)]
	for direction: Vector2 in inputs:
		var aim: Vector2 = Iso.input_to_ground(direction.normalized())
		sprite.play_phases("ataque1", 0.2, 0.2, 0.2, 0.25, aim)
		assert_eq(sprite.shown_side(), "ne" if direction.y < 0.0 else "se", str(direction))
		assert_eq(sprite.flip_h, direction.x < 0.0, str(direction))
		# 02/12 17:10: se e ne passaram a 6 quadros (2 + 2 + 2); 0,25 s cai no 1º quadro do golpe, o quadro 2.
		assert_eq(sprite.frame_index(), 2)
