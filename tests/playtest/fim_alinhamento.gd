extends Node
## Confere que o número desenhado pela RollLabel (src/ui/roll_label.gd) cai no MESMO pixel do desenho do próprio Label: o texto
## "Dia 4.382." normal, e o mesmo texto com o rolar parado no instante em que todos os dígitos acabaram de pousar (o `_clock` posto
## quase no fim). Imprime quantos pixels diferem. [2] Programador Líder, 02/12/2026. Sem janela:
##   python tools/run_hidden.py --timeout 60 -- --windowed --resolution 1280x720 --rendering-driver opengl3 res://tests/playtest/fim_alinhamento.tscn

var _label: RollLabel = null


func _ready() -> void:
	_run.call_deferred()


func _make(text_value: String) -> RollLabel:
	var label: RollLabel = RollLabel.new()
	label.size = Vector2(1920.0, 100.0)
	label.position = Vector2(0.0, 490.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_override(&"font", UiFonts.title())
	label.add_theme_font_size_override(&"font_size", 72)
	label.add_theme_color_override(&"font_color", Palette.IVORY)
	label.add_theme_color_override(&"font_outline_color", Palette.INK)
	label.add_theme_constant_override(&"outline_size", 6)
	label.text = text_value
	return label


func _run() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.04, 0.04, 0.08)
	back.size = Vector2(1920.0, 1080.0)
	layer.add_child(back)
	var report: PackedStringArray = PackedStringArray()
	for text_value: String in ["Dia 4.382.", "Day 12,345.", "Dia 10."]:
		_label = _make(text_value)
		layer.add_child(_label)
		await get_tree().process_frame
		await get_tree().process_frame
		var plain: Image = get_viewport().get_texture().get_image()
		var number: String = text_value.get_slice(" ", 1).trim_suffix(".")
		_label.roll_in(number, 10.0, 0.0, 4)
		_label.set_process(false)
		_label.set("_clock", 9.999)
		_label.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		var rolled: Image = get_viewport().get_texture().get_image()
		var diff: int = 0
		var worst: float = 0.0
		for y: int in plain.get_height():
			for x: int in plain.get_width():
				var a: Color = plain.get_pixel(x, y)
				var b: Color = rolled.get_pixel(x, y)
				var d: float = maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
				if d > 0.04:
					diff += 1
				worst = maxf(worst, d)
		report.append("%s: pixels diferentes %d (pior diferença de canal %.2f)" % [text_value, diff, worst])
		if text_value == "Dia 4.382.":
			plain.save_png(ProjectSettings.globalize_path("res://production/qa/evidence/fim-animado/alinhamento-label-proprio.png"))
			rolled.save_png(ProjectSettings.globalize_path("res://production/qa/evidence/fim-animado/alinhamento-desenho-do-rolar.png"))
		_label.stop_roll()
		_label.queue_free()
		await get_tree().process_frame
	for line: String in report:
		print("[alinhamento] %s" % line)
	get_tree().quit(0)
