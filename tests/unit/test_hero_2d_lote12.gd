extends GutTest

const NE: Vector2 = Vector2(0.0, -1.0)
const SE: Vector2 = Vector2(1.0, 0.0)
const NO: Vector2 = Vector2(-1.0, 0.0)


func test_badalada_uses_its_own_strips_in_both_views() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	assert_not_null(sprite)
	if sprite == null:
		return
	for facing: Vector2 in [NE, NO, SE]:
		sprite.play_phases("especial", 0.18, 0.10, 0.27, 0.20, facing)
		# 02/12 17:50: a Badalada ne nova tem 3 quadros de preparo (fases 3 + 1 + 2); o impacto é o quadro 3. A se segue 2 + 1 + 3.
		assert_eq(sprite.frame_index(), 2 if facing == SE else 3, "o impacto tem um quadro")
		assert_eq(sprite.animation_name(), "especial")
		assert_eq(sprite.shown_animation(), "especial")
		assert_eq(sprite.shown_side(), "se" if facing == SE else "ne")
		assert_eq(sprite.flip_h, facing == NO)
		var want: String = "char_heroi_especial_%s_256.png" % sprite.shown_side()
		assert_eq(sprite.texture.resource_path.get_file(), want)
		var normal: Texture2D = sprite._material.get_shader_parameter("normal_tex") as Texture2D
		assert_not_null(normal)
		if normal != null:
			assert_eq(normal.resource_path.get_file(), "char_heroi_especial_%s_n_256.png" % sprite.shown_side())


func test_hurt_and_death_use_the_new_strips_in_both_views() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	assert_not_null(sprite)
	if sprite == null:
		return
	for facing: Vector2 in [NE, SE]:
		sprite.play_clock("dano", 0.2, facing)
		assert_eq(sprite.shown_animation(), "dano")
		# 02/12 17:50: dano novo = 4 quadros a 16 qps (os mesmos 0,25 s); 0,2 s cai no quadro 3.
		assert_eq(sprite.frame_index(), 3)
		sprite.play_span("morte", 1.0, facing)
		assert_eq(sprite.shown_animation(), "morte")
		assert_eq(sprite.frame_index(), 9)
		var side: String = "ne" if facing == NE else "se"
		assert_eq(sprite.texture.resource_path.get_file(), "char_heroi_morte_%s_256.png" % side)
		var normal: Texture2D = sprite._material.get_shader_parameter("normal_tex") as Texture2D
		assert_not_null(normal)
		if normal != null:
			assert_eq(normal.resource_path.get_file(), "char_heroi_morte_%s_n_256.png" % side)
