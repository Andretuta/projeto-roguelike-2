extends GutTest


func _idle_at(sprite: ActorSprite, angle: float) -> void:
	var direction: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(angle))
	sprite.play_clock("idle", 0.0, Iso.input_to_ground(direction))


func test_idle_uses_ground_sectors_and_keeps_the_side_at_the_boundary() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	# [Chefe 02/12 15:30] Este teste mede os setores e a margem com TODAS as vistas valendo; a regra "vistas_fora"
	# (parado se/ne antigo fora) tem o teste dela mais abaixo.
	sprite._wheel = sprite._wheel.duplicate(true)
	sprite._wheel.erase("vistas_fora")
	# [Chefe 02/12] O parado de lado (l) entrou: o setor da direita mostra o perfil, não mais a diagonal.
	_idle_at(sprite, -22.4)
	assert_eq(sprite.shown_side(), "l")
	_idle_at(sprite, -22.6)
	assert_eq(sprite.shown_side(), "l", "a margem evita piscar")
	_idle_at(sprite, -28.6)
	assert_eq(sprite.shown_side(), "ne")
	sprite.play_clock("idle", 0.0, Vector2.ZERO)
	assert_eq(sprite.shown_side(), "ne", "sem direção conserva a vista")
	_idle_at(sprite, -16.4)
	assert_eq(sprite.shown_side(), "l")
	var fresh: ActorSprite = autofree(ActorSprite.make("heroi"))
	fresh._wheel = fresh._wheel.duplicate(true)
	fresh._wheel.erase("vistas_fora")
	_idle_at(fresh, -22.6)
	assert_eq(fresh.shown_side(), "ne", "sem setor anterior, a borda vale 22,5°")


func test_missing_views_try_the_closest_available_sector() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	sprite._wheel = sprite._wheel.duplicate(true)
	sprite._wheel.erase("vistas_fora")
	var sectors: Array = sprite._wheel["setores"]
	sectors[2] = [{"vista": "vista_teste_ausente"}]
	sectors[3] = [{"vista": "vista_teste_ausente"}]
	sectors[4] = [{"vista": "ne", "espelho": true}]
	_idle_at(sprite, 90.0)
	assert_eq(sprite.shown_side(), "se", "a diagonal vizinha vem antes da tira a 90°")
	assert_false(sprite.flip_h)
	sectors[1] = []
	_idle_at(sprite, 90.0)
	assert_eq(sprite.shown_side(), "ne", "sem vizinhos imediatos, amplia a busca")
	assert_true(sprite.flip_h)


func test_switching_strip_width_updates_the_shader_even_at_the_same_frame() -> void:
	var sprite: ActorSprite = autofree(ActorSprite.make("heroi"))
	var right: Vector2 = Iso.input_to_ground(Vector2.RIGHT)
	sprite.play_clock("idle", 0.0, right)
	var first_width: int = sprite.texture.get_width()
	sprite.play_phase("corrida", 0.0, right)
	assert_eq(sprite.frame_index(), 0)
	var next_width: int = sprite.texture.get_width()
	assert_ne(first_width, next_width, "6 quadros do idle e 10 do perfil")
	var uv: Vector4 = sprite.material.get_shader_parameter("frame_uv")
	assert_almost_eq(uv.z, 256.0 / float(next_width), 0.0001)


## [Chefe 02/12 17:00] O parado se/ne do desenho NOVO entrou: a diagonal volta a ter a vista 3/4 dela. A regra
## "vistas_fora" (tirar vistas de uma animação) segue no código e é conferida aqui com a roda mudada em memória.
func test_the_diagonal_idle_uses_its_own_view_and_views_can_be_left_out() -> void:
	var expected: Array = [[0.0, "l", false], [45.0, "se", false], [90.0, "s", false], [135.0, "se", true],
			[180.0, "l", true], [225.0, "ne", true], [270.0, "norte", false], [315.0, "ne", false]]
	for row: Array in expected:
		var fresh: ActorSprite = autofree(ActorSprite.make("heroi"))
		_idle_at(fresh, float(row[0]))
		assert_eq(fresh.shown_side(), str(row[1]), "parado a %d°" % int(row[0]))
		assert_eq(fresh.flip_h, bool(row[2]), "espelho a %d°" % int(row[0]))
	var without: Array = [[45.0, "l", false], [135.0, "l", true], [225.0, "l", true], [315.0, "l", false]]
	for row: Array in without:
		var fresh: ActorSprite = autofree(ActorSprite.make("heroi"))
		fresh._wheel = fresh._wheel.duplicate(true)
		fresh._wheel["vistas_fora"] = {"idle": ["se", "ne"]}
		_idle_at(fresh, float(row[0]))
		assert_eq(fresh.shown_side(), str(row[1]), "com se/ne fora, parado a %d°" % int(row[0]))
		assert_eq(fresh.flip_h, bool(row[2]), "com se/ne fora, espelho a %d°" % int(row[0]))
		fresh.play_phase("corrida", 0.0, Iso.input_to_ground(Vector2.RIGHT.rotated(deg_to_rad(float(row[0])))))
		assert_true(["se", "ne"].has(fresh.shown_side()), "a corrida não é afetada")
