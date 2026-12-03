extends GutTest
## O número que entra rolando (src/ui/roll_label.gd; usado pelo "Dia 4.381." do src/ui/run_screens.gd). [2] Programador Líder,
## 02/12/2026. Regras conferidas: o `text` é SEMPRE o final (a animação não muda conteúdo); durante o rolar o Label esconde o
## desenho dele e depois o devolve; só os dígitos rolam (o ponto não); a troca rola só o que muda; sem o número no texto nada
## anima e nada se perde. Sem janela.


func _label(text_value: String) -> RollLabel:
	var label: RollLabel = RollLabel.new()
	label.size = Vector2(1920.0, 100.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", UiFonts.title())
	label.add_theme_font_size_override(&"font_size", 72)
	label.add_theme_color_override(&"font_color", Palette.IVORY)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", 6)
	label.text = text_value
	add_child_autofree(label)
	return label


func test_the_entrance_never_changes_the_text_and_hands_the_drawing_back_when_it_lands() -> void:
	var label: RollLabel = _label("Dia 4.381.")
	watch_signals(label)
	assert_true(label.roll_in("4.381", 0.1, 0.02, 6), "O número está no texto: anima.")
	assert_true(label.is_rolling())
	assert_eq(label.text, "Dia 4.381.", "Regra: o conteúdo é o mesmo durante a animação.")
	assert_almost_eq(label.get_theme_color(&"font_color").a, 0.0, 0.001, "O Label esconde o desenho dele enquanto o número rola (a classe desenha no lugar).")
	await wait_for_signal(label.landed, 2.0)
	assert_signal_emit_count(label, "landed", 1)
	assert_false(label.is_rolling())
	assert_eq(label.text, "Dia 4.381.")
	assert_eq(label.get_theme_color(&"font_color"), Palette.IVORY, "No fim a cor da letra volta...")
	assert_eq(label.get_theme_color(&"font_outline_color"), Palette.INK, "...e a do contorno.")


func test_only_digits_roll_not_the_separator() -> void:
	var label: RollLabel = _label("Dia 4.381.")
	label.roll_in("4.381", 0.2, 0.05, 6)
	assert_eq(label.rolled_digits(), 4, "4 dígitos rolam; o ponto de milhar fica parado.")
	var english: RollLabel = _label("Day 1,234.")
	english.roll_in("1,234", 0.2, 0.05, 6)
	assert_eq(english.rolled_digits(), 4, "Em inglês (vírgula) também.")


func test_the_change_rolls_only_the_digits_that_change() -> void:
	var one: RollLabel = _label("Dia 4.382.")
	assert_true(one.roll_to("4.381", "4.382", 0.2, 0.05))
	assert_eq(one.rolled_digits(), 1, "4.381 para 4.382: só o último dígito.")
	var carry: RollLabel = _label("Dia 4.390.")
	assert_true(carry.roll_to("4.389", "4.390", 0.2, 0.05))
	assert_eq(carry.rolled_digits(), 2, "4.389 para 4.390: o último e o da dezena (vai um).")
	var same: RollLabel = _label("Dia 4.381.")
	assert_false(same.roll_to("4.381", "4.381", 0.2, 0.05), "Nada mudou: nada anima.")
	assert_false(same.is_rolling())
	assert_eq(same.get_theme_color(&"font_color"), Palette.IVORY, "e nada fica escondido.")


func test_another_size_enters_like_a_new_number() -> void:
	var label: RollLabel = _label("Dia 10.000.")
	assert_true(label.roll_to("9.999", "10.000", 0.2, 0.05))
	assert_eq(label.rolled_digits(), 5, "Mudou o tamanho (9.999 para 10.000): todos os dígitos entram.")


func test_without_the_number_in_the_text_nothing_animates_and_nothing_is_lost() -> void:
	var label: RollLabel = _label("Continua.")
	assert_false(label.roll_in("4.381", 0.2, 0.05, 6), "O número não está no texto.")
	assert_false(label.is_rolling())
	assert_eq(label.text, "Continua.")
	assert_eq(label.get_theme_color(&"font_color"), Palette.IVORY)
	assert_false(label.roll_in("", 0.2, 0.05, 6), "Número vazio: nada.")
	assert_false(label.roll_in("abc", 0.2, 0.05, 6), "Sem dígito: nada.")


func test_stop_roll_lands_everything_at_once() -> void:
	var label: RollLabel = _label("Dia 4.381.")
	label.roll_in("4.381", 5.0, 1.0, 6)
	label.stop_roll()
	assert_false(label.is_rolling(), "stop_roll() encerra (a tela nova começando não herda o rolar da anterior).")
	assert_eq(label.get_theme_color(&"font_color"), Palette.IVORY)
	assert_eq(label.text, "Dia 4.381.")


func test_a_second_roll_replaces_the_first_without_leaving_the_label_hidden() -> void:
	var label: RollLabel = _label("Dia 4.381.")
	label.roll_in("4.381", 5.0, 1.0, 6)
	label.text = "Dia 4.382."
	assert_true(label.roll_to("4.381", "4.382", 0.05, 0.0))
	await wait_seconds(0.3)
	assert_false(label.is_rolling())
	assert_eq(label.get_theme_color(&"font_color"), Palette.IVORY, "Depois do último pouso o Label desenha sozinho de novo.")
