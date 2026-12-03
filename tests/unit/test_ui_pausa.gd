extends GutTest
## Pausa limpa (polimento, item 8): a pausa escurece a cena e a abertura ("Dia 4.381." e a fala) não fica por
## cima do aviso "Pausado". [2] Programador de UI e HUD.


func test_a_pausa_escurece_a_cena_e_mostra_o_aviso() -> void:
	var hud: CombatHud = CombatHud.new()
	add_child_autofree(hud)
	var veil: ColorRect = hud.find_child("PauseVeil", true, false)
	assert_not_null(veil, "Regra: o HUD tem o véu da pausa.")
	assert_false(veil.visible, "Regra: sem pausa não há véu.")
	hud.set_paused(true)
	assert_true(veil.visible, "Regra: pausado, a cena escurece.")
	assert_gt(veil.color.a, 0.3, "Regra: o véu da pausa escurece de verdade.")
	hud.set_paused(false)
	assert_false(veil.visible, "Regra: sem pausa o véu some.")


func test_a_abertura_se_esconde_na_pausa_e_volta_depois() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	screens.show_opening(4381, "hist.abertura", 4.0)
	var day: Label = screens.get("_day_label")
	assert_true(day.visible, "Regra: a abertura aparece.")
	screens._was_paused = true
	screens._sync_opening_with_pause()
	assert_false(day.visible, "Regra: pausado, a abertura não fica por cima do aviso de pausa.")
	screens._was_paused = false
	screens._sync_opening_with_pause()
	assert_true(day.visible, "Regra: a abertura volta quando a pausa acaba.")


func test_a_pausa_nao_mexe_nas_outras_telas() -> void:
	var screens: RunScreens = RunScreens.new()
	add_child_autofree(screens)
	screens.show_death(10, 11, "hist.abertura", 0.25, 0.0)
	var day: Label = screens.get("_day_label")
	screens._was_paused = true
	screens._sync_opening_with_pause()
	assert_true(day.visible, "Regra: a tela de morte não some com a pausa (só a abertura).")
