extends GutTest
## Shape.RING (Programador Líder, 01/12/2026): a faixa entre inner_reach e reach, para a Badalada do
## Vigia (production/hora-parada-e-vigia-espec.md, golpe C). Quem está dentro do raio de dentro ou
## fora do de fora não é acertado; o corpo do alvo conta pelo raio dele; a cópia leva o raio de dentro.

const BODY: float = 0.1


func _ring(inner: float, outer: float) -> Strike:
	var ring: Strike = Strike.new()
	ring.shape = Strike.Shape.RING
	ring.origin = Vector2(10.0, 10.0)
	ring.inner_reach = inner
	ring.reach = outer
	return ring


func test_ring_hits_only_the_band() -> void:
	var ring: Strike = _ring(6.0, 7.0)
	assert_false(ring.contains(Vector2(10.0, 10.0), BODY), "no centro: dentro do raio de dentro")
	assert_false(ring.contains(Vector2(13.0, 10.0), BODY), "a 3 U: dentro do raio de dentro")
	assert_false(ring.contains(Vector2(15.8, 10.0), BODY), "a 5,8 U: o corpo ainda não chega à faixa")
	assert_true(ring.contains(Vector2(16.5, 10.0), BODY), "a 6,5 U: na faixa")
	assert_true(ring.contains(Vector2(10.0, 16.9), BODY), "a 6,9 U, em outra direção: na faixa")
	assert_false(ring.contains(Vector2(17.5, 10.0), BODY), "a 7,5 U: fora do raio de fora")


func test_ring_counts_the_body_radius_on_both_edges() -> void:
	var ring: Strike = _ring(6.0, 7.0)
	assert_true(ring.contains(Vector2(15.95, 10.0), BODY), "centro a 5,95 U: o corpo toca a faixa por dentro")
	assert_true(ring.contains(Vector2(17.05, 10.0), BODY), "centro a 7,05 U: o corpo toca a faixa por fora")
	assert_false(ring.contains(Vector2(17.2, 10.0), BODY), "centro a 7,2 U: o corpo já saiu")


func test_ring_ignores_direction_and_arc() -> void:
	var ring: Strike = _ring(6.0, 7.0)
	ring.direction = Vector2.LEFT
	ring.arc_degrees = 10.0
	assert_true(ring.contains(Vector2(16.5, 10.0), BODY), "o anel acerta em todas as direções")
	assert_true(ring.contains(Vector2(3.5, 10.0), BODY), "também atrás")


func test_duplicate_keeps_inner_reach() -> void:
	var copy: Strike = _ring(6.0, 7.0).duplicate_strike()
	assert_eq(copy.shape, Strike.Shape.RING)
	assert_eq(copy.inner_reach, 6.0)
	assert_eq(copy.reach, 7.0)


func test_arc_and_circle_ignore_inner_reach() -> void:
	var circle: Strike = Strike.new()
	circle.shape = Strike.Shape.CIRCLE
	circle.origin = Vector2(10.0, 10.0)
	circle.reach = 2.0
	circle.inner_reach = 1.5
	assert_true(circle.contains(Vector2(10.5, 10.0), BODY), "círculo: inner_reach não vale")
