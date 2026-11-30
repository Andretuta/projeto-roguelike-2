extends GutTest
## Prova do GUT (instalado em 30/11/2026 pelo [2] Diretor Técnico): a conferência
## "Projeção e transformações do kit" de tests/smoke/combat_sim_check.gd, escrita
## como teste do GUT. Números de production/TIME.md, itens "Chão, mundo e câmera"
## e "Cenário modular".
##
## Rodar, na raiz do projeto (sem janela):
##   godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit


func test_piso_do_salao_mede_3349_por_1674_px() -> void:
	var width: float = Iso.to_screen(Vector2(44.0, 0.0)).x - Iso.to_screen(Vector2(0.0, 30.0)).x
	var depth: float = Iso.to_screen(Vector2(44.0, 30.0)).y
	assert_almost_eq(width, 3349.0, 1.0, "largura do piso do Salão em px")
	assert_almost_eq(depth, 1674.0, 1.0, "fundo do piso do Salão em px")


func test_ida_e_volta_chao_mundo() -> void:
	var back: Vector2 = Iso.to_ground(Iso.to_screen(Vector2(3.5, 7.25)))
	assert_lt(back.distance_to(Vector2(3.5, 7.25)), 0.001)


func test_comando_mantem_a_velocidade() -> void:
	assert_almost_eq(Iso.input_to_ground(Vector2.RIGHT).length(), 1.0, 0.001)


func test_textura_de_piso_64_px_por_u() -> void:
	var on_floor: Vector2 = Iso.floor_transform(Vector2(2.0, 1.0)) * Vector2(64.0, 128.0)
	assert_lt(on_floor.distance_to(Iso.to_screen(Vector2(3.0, 3.0))), 0.01, str(on_floor))


func test_textura_de_parede_anda_no_chao_e_sobe_sem_achatar() -> void:
	var on_wall: Vector2 = Iso.wall_transform(Vector2(2.0, 0.0), true) * Vector2(64.0, -100.0)
	var expected: Vector2 = Iso.to_screen(Vector2(3.0, 0.0)) + Vector2(0.0, -100.0)
	assert_lt(on_wall.distance_to(expected), 0.01, str(on_wall))
